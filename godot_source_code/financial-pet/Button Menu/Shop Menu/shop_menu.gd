extends Control

@onready var cashback_button: Button = $MarginContainer/PanelContainer/VBoxContainer/CashBackButton
@onready var fuel_button: Button = $MarginContainer/PanelContainer/VBoxContainer/FuelCouponButton
@onready var plus_button: Button = $MarginContainer/PanelContainer/VBoxContainer/PlusCouponButton
@onready var rocket_button: Button = $MarginContainer/PanelContainer/VBoxContainer/RocketSkin
@onready var kosmo_button: Button = $MarginContainer/PanelContainer/VBoxContainer/Kosmoskin

const RES_JSON_PATH = "res://promocod.json"
const USER_JSON_PATH = "user://promocod_save.json"

const COUPON_COST = 50 
const ROCKET_SKIN_COST = 1000
const KOSMO_SKIN_COST = 249

func _ready() -> void:
	if cashback_button: cashback_button.pressed.connect(func(): _on_coupon_button_pressed("cashback", cashback_button))
	if fuel_button: fuel_button.pressed.connect(func(): _on_coupon_button_pressed("fuel", fuel_button))
	if plus_button: plus_button.pressed.connect(func(): _on_coupon_button_pressed("plus", plus_button))
	
	if rocket_button: rocket_button.pressed.connect(_on_skin_button_pressed.bind("rocket", ROCKET_SKIN_COST, rocket_button))
	if kosmo_button: kosmo_button.pressed.connect(_on_skin_button_pressed.bind("kosmo", KOSMO_SKIN_COST, kosmo_button))
		
	var close_button = $MarginContainer/PanelContainer/VBoxContainer/CloseButton
	if close_button and not close_button.pressed.is_connected(_on_close_button_pressed):
		close_button.pressed.connect(_on_close_button_pressed)
		
	_init_local_json_storage()
	_update_buttons_ui()

func _init_local_json_storage() -> void:
	if not FileAccess.file_exists(USER_JSON_PATH) and FileAccess.file_exists(RES_JSON_PATH):
		var content = FileAccess.get_file_as_string(RES_JSON_PATH)
		var file_user = FileAccess.open(USER_JSON_PATH, FileAccess.WRITE)
		if file_user:
			file_user.store_string(content)
			file_user.close()

func _load_json_data() -> Dictionary:
	if not FileAccess.file_exists(USER_JSON_PATH):
		return {}
	var json_string = FileAccess.get_file_as_string(USER_JSON_PATH)
	var data = JSON.parse_string(json_string)
	return data if data is Dictionary else {}

func _save_json_data(data: Dictionary) -> void:
	var file = FileAccess.open(USER_JSON_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()

func get_promo_count(coupon_type: String) -> int:
	var data = _load_json_data()
	if data.is_empty() or not data.has(coupon_type):
		return 0
		
	var total_uses = 0
	for item in data[coupon_type]:
		total_uses += int(item.get("uses_left", 0))
	return total_uses

func pull_and_save_promo(coupon_type: String) -> String:
	var data = _load_json_data()
	if data.is_empty():
		return "Ошибка файла"
		
	if data.has(coupon_type) and data[coupon_type].size() > 0:
		var codes_list = data[coupon_type] as Array
		var current_promo = codes_list[0] as Dictionary 
		var uses = int(current_promo.get("uses_left", 0))
		
		if uses > 0:
			var code_to_return = str(current_promo["code"])
			current_promo["uses_left"] = uses - 1
			
			if current_promo["uses_left"] <= 0:
				codes_list.pop_at(0)
				
			_save_json_data(data)
			return code_to_return
			
	return "КОДЫ_КОНЧИЛИСЬ"

func _on_coupon_button_pressed(coupon_type: String, button: Button) -> void:
	if Globals.money >= COUPON_COST:
		var promo = pull_and_save_promo(coupon_type)
		match promo:
			"КОДЫ_КОНЧИЛИСЬ":
				button.text = "Коды закончились!"
				button.disabled = true
			"Ошибка файла":
				button.text = "Ошибка загрузки данных"
			_:
				Globals.money -= COUPON_COST
				button.text = "Код: " + promo
				button.disabled = true
				_update_main_money_label()
				_update_buttons_ui()
	else:
		button.text = "Недостаточно монет! Нужно: " + str(COUPON_COST)

func _on_skin_button_pressed(skin_name: String, cost: int, button: Button) -> void:
	if not Globals or not ("owned_skins" in Globals): return
	
	if skin_name in Globals.owned_skins:
		Globals.current_skin = "default" if Globals.current_skin == skin_name else skin_name
	elif Globals.money >= cost: 
		Globals.money -= cost
		Globals.owned_skins.append(skin_name)
		Globals.current_skin = skin_name
		_update_main_money_label()
	else:
		button.text = "Не хватает " + str(cost) + " монет!"
		return
		
	_update_buttons_ui()
	_update_panda_visuals()

func _update_buttons_ui() -> void:
	if not Globals or not ("owned_skins" in Globals) or not ("current_skin" in Globals): return

	var coupons = {
		"cashback": {"btn": cashback_button, "name": "Повышенный кэшбэк", "empty": "Кэшбэк купоны (Закончились)"},
		"fuel": {"btn": fuel_button, "name": "Купон АЗС", "empty": "Купон АЗС (Закончился)"},
		"plus": {"btn": plus_button, "name": "Газпром Плюс", "empty": "Газпром Плюс (Закончился)"}
	}
	
	for type in coupons:
		var btn = coupons[type]["btn"]
		if btn and not btn.disabled:
			var count = get_promo_count(type)
			if count > 0:
				btn.text = "%s (%d мон. / Ост: %d)" % [coupons[type]["name"], COUPON_COST, count]
			else:
				btn.text = coupons[type]["empty"]
				btn.disabled = true

	if rocket_button: 
		rocket_button.text = "Снять" if Globals.current_skin == "rocket" else "Применить" if "rocket" in Globals.owned_skins else "Скин \"РАКЕТА\" (%d монет)" % ROCKET_SKIN_COST
	if kosmo_button: 
		kosmo_button.text = "Снять" if Globals.current_skin == "kosmo" else "Применить" if "kosmo" in Globals.owned_skins else "Скин \"КОСМО\" (%d монет)" % KOSMO_SKIN_COST

func _update_panda_visuals() -> void:
	var main_scene = get_tree().current_scene
	if main_scene and main_scene.has_node("RedPanda"):
		var panda_node = main_scene.get_node("RedPanda")
		if panda_node.has_method("update_skin"):
			panda_node.update_skin()

func _update_main_money_label() -> void:
	var main_scene = get_tree().current_scene
	if main_scene:
		var money_label = main_scene.get_node_or_null("Interface/MarginContainer/VBoxContainer/HBoxContainer/HBoxContainer/MoneyLabel")
		if money_label and money_label is Label:
			money_label.text = "Финансы " + str(Globals.money)

func _on_close_button_pressed() -> void:
	queue_free()

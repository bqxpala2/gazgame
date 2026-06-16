extends Control

@onready var cashback_button: Button = $MarginContainer/PanelContainer/VBoxContainer/CashBackButton
@onready var fuel_button: Button = $MarginContainer/PanelContainer/VBoxContainer/FuelCouponButton
@onready var plus_button: Button = $MarginContainer/PanelContainer/VBoxContainer/PlusCouponButton
@onready var rocket_button: Button = $MarginContainer/PanelContainer/VBoxContainer/RocketSkin
@onready var kosmo_button: Button = $MarginContainer/PanelContainer/VBoxContainer/Kosmoskin

const RES_JSON_PATH = "res://promocod.json"
const USER_JSON_PATH = "user://promocod_save.json"

# Цены для различных товаров
const COUPON_COST = 50 
const ROCKET_SKIN_COST = 1000
const KOSMO_SKIN_COST = 249

func _ready() -> void:
	if cashback_button: cashback_button.pressed.connect(_on_cashback_button_pressed)
	if fuel_button: fuel_button.pressed.connect(_on_fuel_button_pressed)
	if plus_button: plus_button.pressed.connect(_on_plus_button_pressed)
	if rocket_button: rocket_button.pressed.connect(_on_rocket_button_pressed)
	if kosmo_button: kosmo_button.pressed.connect(_on_kosmo_button_pressed)
		
	var close_button = $MarginContainer/PanelContainer/VBoxContainer/CloseButton
	if close_button: close_button.pressed.connect(_on_close_button_pressed)
		
	_init_local_json_storage()
	_update_buttons_ui()

func _init_local_json_storage() -> void:
	if not FileAccess.file_exists(USER_JSON_PATH):
		if FileAccess.file_exists(RES_JSON_PATH):
			var file_res = FileAccess.open(RES_JSON_PATH, FileAccess.READ)
			var content = file_res.get_as_text()
			file_res.close()
			
			var file_user = FileAccess.open(USER_JSON_PATH, FileAccess.WRITE)
			file_user.store_string(content)
			file_user.close()

func _load_json_data() -> Dictionary:
	if not FileAccess.file_exists(USER_JSON_PATH):
		return {}
		
	var file = FileAccess.open(USER_JSON_PATH, FileAccess.READ)
	var json_string = file.get_as_text()
	file.close()
	
	var json = JSON.new()
	var error = json.parse(json_string)
	if error != OK:
		return {}
		
	return json.get_data() as Dictionary

func _save_json_data(data: Dictionary) -> void:
	var file = FileAccess.open(USER_JSON_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

func get_promo_count(coupon_type: String) -> int:
	var data = _load_json_data()
	if data.is_empty() or not data.has(coupon_type):
		return 0
		
	var total_uses = 0
	var codes_list = data[coupon_type] as Array
	for item in codes_list:
		total_uses += int(item["uses_left"])
		
	return total_uses

func pull_and_save_promo(coupon_type: String) -> String:
	var data = _load_json_data()
	if data.is_empty():
		return "Ошибка файла"
		
	if data.has(coupon_type) and (data[coupon_type] as Array).size() > 0:
		var codes_list = data[coupon_type] as Array
		var current_promo = codes_list[0] as Dictionary 
		var uses = int(current_promo["uses_left"])
		
		if uses > 0:
			var code_to_return = String(current_promo["code"])
			current_promo["uses_left"] = uses - 1
			
			if int(current_promo["uses_left"]) <= 0:
				codes_list.pop_at(0)
				
			_save_json_data(data)
			return code_to_return
			
	return "КОДЫ_КОНЧИЛИСЬ"

func _on_cashback_button_pressed() -> void:
	if Globals.money >= COUPON_COST:
		var promo = pull_and_save_promo("cashback")
		if promo == "КОДЫ_КОНЧИЛИСЬ":
			cashback_button.text = "Коды закончились!"
			cashback_button.disabled = true
		elif promo != "Ошибка файла":
			Globals.money -= COUPON_COST
			cashback_button.text = "Код: " + promo
			cashback_button.disabled = true
			_update_main_money_label() # Мгновенно обновляем текст на главном экране
			_update_buttons_ui()
	else:
		cashback_button.text = "Недостаточно монет! Нужно: " + str(COUPON_COST)

func _on_fuel_button_pressed() -> void:
	if Globals.money >= COUPON_COST:
		var promo = pull_and_save_promo("fuel")
		if promo == "КОДЫ_КОНЧИЛИСЬ":
			fuel_button.text = "Коды закончились!"
			fuel_button.disabled = true
		elif promo != "Ошибка файла":
			Globals.money -= COUPON_COST
			fuel_button.text = "Код: " + promo
			fuel_button.disabled = true
			_update_main_money_label() # Мгновенно обновляем текст на главном экране
			_update_buttons_ui()
	else:
		fuel_button.text = "Недостаточно монет! Нужно: " + str(COUPON_COST)

func _on_plus_button_pressed() -> void:
	if Globals.money >= COUPON_COST:
		var promo = pull_and_save_promo("plus")
		if promo == "КОДЫ_КОНЧИЛИСЬ":
			plus_button.text = "Коды закончились!"
			plus_button.disabled = true
		elif promo != "Ошибка файла":
			Globals.money -= COUPON_COST
			plus_button.text = "Код: " + promo
			plus_button.disabled = true
			_update_main_money_label() # Мгновенно обновляем текст на главном экране
			_update_buttons_ui()
	else:
		plus_button.text = "Недостаточно монет! Нужно: " + str(COUPON_COST)

func _on_rocket_button_pressed() -> void:
	if not Globals or not ("owned_skins" in Globals): return
	
	if "rocket" in Globals.owned_skins:
		Globals.current_skin = "default" if Globals.current_skin == "rocket" else "rocket"
	elif Globals.money >= ROCKET_SKIN_COST: 
		Globals.money -= ROCKET_SKIN_COST
		Globals.owned_skins.append("rocket")
		Globals.current_skin = "rocket"
		_update_main_money_label() # Мгновенно обновляем текст на главном экране
	else:
		rocket_button.text = "Не хватает " + str(ROCKET_SKIN_COST) + " монет!"
		return
		
	_update_buttons_ui()
	_update_panda_visuals()

func _on_kosmo_button_pressed() -> void:
	if not Globals or not ("owned_skins" in Globals): return
	
	if "kosmo" in Globals.owned_skins:
		Globals.current_skin = "default" if Globals.current_skin == "kosmo" else "kosmo"
	elif Globals.money >= KOSMO_SKIN_COST: 
		Globals.money -= KOSMO_SKIN_COST
		Globals.owned_skins.append("kosmo")
		Globals.current_skin = "kosmo"
		_update_main_money_label() # Мгновенно обновляем текст на главном экране
	else:
		kosmo_button.text = "Не хватает " + str(KOSMO_SKIN_COST) + " монет!"
		return
		
	_update_buttons_ui()
	_update_panda_visuals()

func _update_buttons_ui() -> void:
	if cashback_button and cashback_button.disabled == false:
		var cashback_count = get_promo_count("cashback")
		if cashback_count > 0:
			cashback_button.text = "Повышенный кэшбэк (" + str(COUPON_COST) + " мон. / Ост: " + str(cashback_count) + ")"
		else:
			cashback_button.text = "Кэшбэк купоны (Закончились)"
			cashback_button.disabled = true

	if fuel_button and fuel_button.disabled == false:
		var fuel_count = get_promo_count("fuel")
		if fuel_count > 0:
			fuel_button.text = "Купон АЗС (" + str(COUPON_COST) + " мон. / Ост: " + str(fuel_count) + ")"
		else:
			fuel_button.text = "Купон АЗС (Закончился)"
			fuel_button.disabled = true

	if plus_button and plus_button.disabled == false:
		var plus_count = get_promo_count("plus")
		if plus_count > 0:
			plus_button.text = "Газпром Плюс (" + str(COUPON_COST) + " мон. / Ост: " + str(plus_count) + ")"
		else:
			plus_button.text = "Газпром Плюс (Закончился)"
			plus_button.disabled = true

	if not Globals or not ("owned_skins" in Globals) or not ("current_skin" in Globals): return
	
	if rocket_button: 
		rocket_button.text = "Снять" if Globals.current_skin == "rocket" else "Применить" if "rocket" in Globals.owned_skins else "Скин \"РАКЕТА\" (" + str(ROCKET_SKIN_COST) + " монет)"
	if kosmo_button: 
		kosmo_button.text = "Снять" if Globals.current_skin == "kosmo" else "Применить" if "kosmo" in Globals.owned_skins else "Скин \"КОСМО\" (" + str(KOSMO_SKIN_COST) + " монет)"

func _update_panda_visuals() -> void:
	var main_scene = get_tree().current_scene
	if main_scene and main_scene.has_node("RedPanda"):
		var panda_node = main_scene.get_node("RedPanda")
		if panda_node.has_method("update_skin"):
			panda_node.update_skin()

# Функция находит MoneyLabel на главной сцене и мгновенно перезаписывает текст
func _update_main_money_label() -> void:
	var main_scene = get_tree().current_scene
	if main_scene:
		# Поиск узла по точному пути из структуры вашего первого скрипта
		var money_label = main_scene.get_node_or_null("Interface/MarginContainer/VBoxContainer/HBoxContainer/HBoxContainer/MoneyLabel")
		if money_label and money_label is Label:
			money_label.text = "Финансы " + str(Globals.money)

func _on_close_button_pressed() -> void:
	queue_free()

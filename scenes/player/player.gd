extends CharacterBody2D

const SPEED := 300.0

# Параметры переката
const DASH_SPEED_MULTIPLIER := 2.5
const DASH_DURATION := 0.3
const DASH_COOLDOWN := 1.5

# Параметры гранаты
const GRENADE_DAMAGE := 50.0
const GRENADE_RADIUS := 100.0
const GRENADE_COOLDOWN := 3.0

# Лимиты патронов по калибрам (общий запас)
const AMMO_LIMITS := {
	"12 gauge": 200,
	"9mm": 700,
	".45 ACP": 700,
	"5.45": 500,
	"7.62": 400,
}

var inventory := InventoryData.new()

# Общий запас патронов по калибрам
var ammo_reserves := {
	"12 gauge": 0,
	"9mm": 0,
	".45 ACP": 0,
	"5.45": 0,
	"7.62": 0,
}

# Патроны в магазинах: ключ — индекс слота, значение — кол-во патронов
var weapons_current_ammo: Dictionary = {}

# Перезарядка
var is_reloading := false
var reload_timer := 0.0
var reload_slot := -1

# Перекат
var is_dashing := false
var dash_timer := 0.0
var dash_cooldown := 0.0
var dash_direction := Vector2.ZERO

# Режимы огня: 0=одиночный, 1=очередь(3), 2=автомат
const FIRE_MODE_NAMES := ["Одиночный", "Очередь x3", "Автомат"]
var fire_mode := 0
var burst_shots_left := 0
var burst_timer := 0.0
const BURST_DELAY := 0.08  # Задержка между выстрелами в очереди

# Кулдаун скорострельности
var fire_cooldown := 0.0

# Граната
var grenade_cooldown := 0.0

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())
	$MultiplayerSynchronizer.set_multiplayer_authority(name.to_int())

func _ready() -> void:
	$Camera2D.enabled = is_multiplayer_authority()
	if is_multiplayer_authority():
		_init_starter_pistol()
		_init_debug_weapon()

func _init_starter_pistol() -> void:
	var pistol = load("res://resources/weapons/fn_fiveseven.tres") as WeaponData
	if pistol:
		inventory.set_weapon(InventoryData.SLOT_STARTER, pistol)
		inventory.switch_to(InventoryData.SLOT_STARTER)
		_init_magazine(InventoryData.SLOT_STARTER, pistol)

func _init_debug_weapon() -> void:
	# Дебаг-автомат для тестирования
	var debug_rifle := WeaponData.new()
	debug_rifle.weapon_name = "АК-12 (дебаг)"
	debug_rifle.type = "AR"
	debug_rifle.caliber = "5.45"
	debug_rifle.damage = 25.0
	debug_rifle.fire_rate = 0.1
	debug_rifle.magazine_size = 30
	debug_rifle.reload_time = 2.0
	debug_rifle.pellets_per_shot = 1
	debug_rifle.spread_angle = 0.0
	debug_rifle.infinite_ammo = false
	debug_rifle.has_fire_modes = true
	inventory.set_weapon(InventoryData.SLOT_WEAPON_1, debug_rifle)
	_init_magazine(InventoryData.SLOT_WEAPON_1, debug_rifle)
	add_ammo("5.45", 100)
	fire_mode = 0
	print("[Дебаг] Выдан АК-12 в Слот 1 + 100 патронов 5.45 | Режим: ", FIRE_MODE_NAMES[fire_mode])

func _init_magazine(slot: int, weapon: WeaponData) -> void:
	if weapon.infinite_ammo:
		weapons_current_ammo[slot] = weapon.magazine_size
	else:
		weapons_current_ammo[slot] = weapon.magazine_size

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return

	# Обновление кулдауна скорострельности
	if fire_cooldown > 0.0:
		fire_cooldown = maxf(0.0, fire_cooldown - delta)

	# Обновление кулдауна гранаты
	if grenade_cooldown > 0.0:
		grenade_cooldown = maxf(0.0, grenade_cooldown - delta)

	# Обновление кулдауна переката
	if dash_cooldown > 0.0:
		dash_cooldown = maxf(0.0, dash_cooldown - delta)

	# Обновление таймера перезарядки
	if is_reloading:
		reload_timer -= delta
		if reload_timer <= 0.0:
			_finish_reload()

	# Обновление таймера переката
	if is_dashing:
		dash_timer -= delta
		if dash_timer <= 0.0:
			_end_dash()

	# Обновление таймера очереди
	if burst_shots_left > 0:
		burst_timer -= delta
		if burst_timer <= 0.0:
			_fire_burst_shot()

	# Автоматический огонь — стреляем пока зажата кнопка
	if fire_mode == 2 and Input.is_action_pressed("shoot"):
		if not is_reloading and not is_dashing and fire_cooldown <= 0.0:
			var weapon := inventory.get_active_weapon()
			if weapon != null and not weapon.is_grenade:
				_fire_single_shot()

	# Движение
	if is_dashing:
		# Во время переката — ускорение в направлении рывка
		velocity = dash_direction * SPEED * DASH_SPEED_MULTIPLIER
	else:
		var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if direction:
			velocity = direction * SPEED
		else:
			velocity = Vector2.ZERO

	move_and_slide()
	look_at(get_global_mouse_position())

func _input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return

	# Переключение оружия — клавиши 1-3
	for i in range(InventoryData.SLOT_COUNT):
		if event.is_action_pressed("weapon_%d" % (i + 1)):
			_switch_weapon(i)
			return

	# Колёсико мыши — циклическое переключение
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cycle_weapon(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cycle_weapon(1)

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return

	# Стрельба
	if event.is_action_pressed("shoot"):
		_try_shoot()

	# Перезарядка (R)
	if event.is_action_pressed("reload"):
		_try_reload()

	# Удар битой
	if event.is_action_pressed("melee"):
		_try_melee()

	# Бросок гранаты (G)
	if event.is_action_pressed("throw_grenade"):
		_try_throw_grenade()

	# Перекат (Пробел)
	if event.is_action_pressed("dash"):
		_try_dash()

	# Смена режима огня (B)
	if event.is_action_pressed("switch_fire_mode"):
		_toggle_fire_mode()

# ==================== СТРЕЛЬБА ====================

func _try_shoot() -> void:
	# Проверка кулдауна скорострельности
	if fire_cooldown > 0.0:
		return

	var weapon := inventory.get_active_weapon()

	if weapon == null:
		print("[Инвентарь] Слот ", inventory.active_slot, " пуст, стрелять нельзя")
		return

	# Если идёт перезарядка — прервать её
	if is_reloading:
		_cancel_reload()

	# Граната — не стреляет
	if weapon.is_grenade:
		return

	# Режим очереди — запускаем серию
	if fire_mode == 1 and weapon.has_fire_modes:
		burst_shots_left = 3
		burst_timer = 0.0
		_fire_burst_shot()
		return

	# Одиночный или автомат — один выстрел
	_fire_single_shot()

func _fire_single_shot() -> void:
	var weapon := inventory.get_active_weapon()
	if weapon == null:
		return

	# Проверка магазина
	var current_ammo: int = weapons_current_ammo.get(inventory.active_slot, 0)
	if current_ammo <= 0:
		print("[Инвентарь] Магазин пуст! Авто-перезарядка...")
		_try_reload()
		return

	# Списываем патрон из магазина
	weapons_current_ammo[inventory.active_slot] = current_ammo - 1
	print("[Инвентарь] Стреляем из: ", weapon.weapon_name, " | Магазин: ", weapons_current_ammo[inventory.active_slot], "/", weapon.magazine_size)

	rpc_id(1, "spawn_bullet", $Muzzle.global_position, global_rotation, weapon.weapon_name)
	fire_cooldown = weapon.fire_rate

func _fire_burst_shot() -> void:
	if burst_shots_left <= 0:
		return

	var weapon := inventory.get_active_weapon()
	if weapon == null:
		burst_shots_left = 0
		return

	# Проверка магазина
	var current_ammo: int = weapons_current_ammo.get(inventory.active_slot, 0)
	if current_ammo <= 0:
		print("[Очередь] Магазин пуст, прерываем очередь")
		burst_shots_left = 0
		_try_reload()
		return
	weapons_current_ammo[inventory.active_slot] = current_ammo - 1

	burst_shots_left -= 1
	print("[Очередь] Выстрел! Осталось в очереди: ", burst_shots_left)

	rpc_id(1, "spawn_bullet", $Muzzle.global_position, global_rotation, weapon.weapon_name)
	fire_cooldown = BURST_DELAY

	# Запускаем таймер для следующего выстрела в очереди
	if burst_shots_left > 0:
		burst_timer = BURST_DELAY

func _toggle_fire_mode() -> void:
	var weapon := inventory.get_active_weapon()
	if weapon == null or not weapon.has_fire_modes:
		print("[Режим огня] Оружие не поддерживает смену режима")
		return

	fire_mode = (fire_mode + 1) % 3
	print("[Режим огня] Режим: ", FIRE_MODE_NAMES[fire_mode])

# ==================== ПЕРЕЗАРЯДКА ====================

func _try_reload() -> void:
	if is_reloading:
		return

	var weapon := inventory.get_active_weapon()
	if weapon == null:
		return

	# Магазин уже полон?
	var current_ammo: int = weapons_current_ammo.get(inventory.active_slot, 0)
	if current_ammo >= weapon.magazine_size:
		print("[Перезарядка] Магазин уже полон")
		return

	# Есть ли патроны в запасе? (infinite_ammo — запас бесконечный)
	if not weapon.infinite_ammo and ammo_reserves[weapon.caliber] <= 0:
		print("[Перезарядка] Нет патронов калибра ", weapon.caliber, " в запасе")
		return

	# Запускаем перезарядку
	is_reloading = true
	reload_timer = weapon.reload_time
	reload_slot = inventory.active_slot
	print("[Перезарядка] Начата! КД: ", weapon.reload_time, " сек | Слот: ", reload_slot)

func _finish_reload() -> void:
	is_reloading = false

	# Проверяем, что слот не сменился во время перезарядки
	if reload_slot != inventory.active_slot:
		print("[Перезарядка] Слот сменился, патроны не заряжены")
		reload_slot = -1
		return

	var weapon := inventory.get_weapon(reload_slot)
	if weapon == null:
		reload_slot = -1
		return

	# Сколько нужно патронов для полного магазина
	var current_ammo: int = weapons_current_ammo.get(reload_slot, 0)
	var needed: int = weapon.magazine_size - current_ammo
	var to_load: int
	if weapon.infinite_ammo:
		to_load = needed  # Бесконечный запас — загружаем сколько нужно
	else:
		var available: int = ammo_reserves[weapon.caliber]
		to_load = mini(needed, available)
		ammo_reserves[weapon.caliber] -= to_load
	weapons_current_ammo[reload_slot] = current_ammo + to_load
	print("[Перезарядка] Готово! Загружено ", to_load, " патронов | Магазин: ", weapons_current_ammo[reload_slot], "/", weapon.magazine_size)

	reload_slot = -1

func _cancel_reload() -> void:
	if not is_reloading:
		return
	print("[Перезарядка] Прервана!")
	is_reloading = false
	reload_timer = 0.0
	reload_slot = -1

# ==================== БИТА ====================

func _try_melee() -> void:
	# Удар битой прерывает перезарядку
	if is_reloading:
		_cancel_reload()
	$BatHitbox.start_swing()

# ==================== ГРАНАТА ====================

func _try_throw_grenade() -> void:
	if grenade_cooldown > 0.0:
		print("[Граната] На кулдауне: ", "%.1f" % grenade_cooldown, " сек")
		return

	grenade_cooldown = GRENADE_COOLDOWN
	print("[Граната] Бросок! КД: ", GRENADE_COOLDOWN, " сек")
	# TODO: спавн гранаты

# ==================== ПЕРЕКАТ ====================

func _try_dash() -> void:
	if is_dashing:
		return
	if dash_cooldown > 0.0:
		print("[Перекат] На кулдауне: ", "%.1f" % dash_cooldown, " сек")
		return

	# Определяем направление переката — по вектору движения
	var move_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if move_dir == Vector2.ZERO:
		# Если нет движения — перекат в сторону прицела
		dash_direction = (get_global_mouse_position() - global_position).normalized()
	else:
		dash_direction = move_dir.normalized()

	is_dashing = true
	dash_timer = DASH_DURATION
	dash_cooldown = DASH_COOLDOWN

	# Уменьшаем хитбокс на 75%
	$CollisionShape2D.scale = Vector2(0.25, 0.25)
	print("[Перекат] Перекат!")

func _end_dash() -> void:
	is_dashing = false
	dash_timer = 0.0
	# Восстанавливаем хитбокс
	$CollisionShape2D.scale = Vector2(1, 1)

# ==================== ПЕРЕКЛЮЧЕНИЕ ОРУЖИЯ ====================

func _switch_weapon(slot: int) -> void:
	# Переключение прерывает перезарядку
	if is_reloading:
		_cancel_reload()

	# Сбрасываем очередь при переключении
	burst_shots_left = 0

	var had_weapon := inventory.switch_to(slot)
	if had_weapon:
		var weapon := inventory.get_active_weapon()
		fire_mode = 0  # Сброс на одиночный
		print("Выбран слот: ", slot, " | Оружие: ", weapon.weapon_name if weapon else "нет")
		_update_weapon_visual()
	else:
		print("Слот ", slot, " пуст, переключение невозможно")

func _cycle_weapon(direction: int) -> void:
	# Переключение прерывает перезарядку
	if is_reloading:
		_cancel_reload()

	var start := inventory.active_slot
	for _i in range(InventoryData.SLOT_COUNT):
		var next := (start + direction + InventoryData.SLOT_COUNT) % InventoryData.SLOT_COUNT
		if inventory.has_weapon_in_slot(next):
			inventory.switch_to(next)
			var weapon := inventory.get_active_weapon()
			print("Выбран слот: ", next, " | Оружие: ", weapon.weapon_name if weapon else "нет")
			_update_weapon_visual()
			return

func _update_weapon_visual() -> void:
	# TODO: обновить спрайт оружия (Phase 13)
	pass

# ==================== УТИЛИТЫ ====================

func get_active_weapon() -> WeaponData:
	return inventory.get_active_weapon()

func get_current_ammo() -> int:
	return weapons_current_ammo.get(inventory.active_slot, 0)

func add_ammo(caliber: String, amount: int) -> void:
	if caliber in ammo_reserves:
		var max_ammo: int = AMMO_LIMITS.get(caliber, 999)
		ammo_reserves[caliber] = mini(ammo_reserves[caliber] + amount, max_ammo)
		print("[Патроны] +", amount, " ", caliber, " | Запас: ", ammo_reserves[caliber], "/", max_ammo)

func pickup_weapon(weapon: WeaponData) -> bool:
	var slot := inventory.get_first_empty_slot()
	if slot == -1:
		return false
	inventory.set_weapon(slot, weapon)
	_init_magazine(slot, weapon)
	print("[Инвентарь] Подобрано: ", weapon.weapon_name, " в слот ", slot)
	return true

@rpc("any_peer", "call_local", "reliable")
func spawn_bullet(spawn_pos: Vector2, spawn_rot: float, weapon_name: String) -> void:
	if not multiplayer.is_server():
		return

	var weapon_data: WeaponData = _find_weapon_by_name(weapon_name)
	if weapon_data == null:
		return

	var pellet_count: int = weapon_data.pellets_per_shot
	var spread: float = deg_to_rad(weapon_data.spread_angle)

	if pellet_count <= 1:
		# Одиночная пуля — без спреда
		get_tree().current_scene.get_node("BulletSpawner").spawn({
			"pos": spawn_pos,
			"rot": spawn_rot,
			"damage": weapon_data.damage,
			"max_range": weapon_data.max_range,
			"speed": 1000.0,
		})
	else:
		# Дробовик — спавним N пеллетов со спредом
		for i in range(pellet_count):
			var offset_angle: float = randf_range(-spread / 2.0, spread / 2.0)
			get_tree().current_scene.get_node("BulletSpawner").spawn({
				"pos": spawn_pos,
				"rot": spawn_rot + offset_angle,
				"damage": weapon_data.damage,
				"max_range": weapon_data.max_range,
				"speed": 1000.0,
			})

func _find_weapon_by_name(weapon_name: String) -> WeaponData:
	for i in range(InventoryData.SLOT_COUNT):
		var w := inventory.get_weapon(i)
		if w != null and w.weapon_name == weapon_name:
			return w
	return null

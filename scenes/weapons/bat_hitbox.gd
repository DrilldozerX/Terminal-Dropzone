extends Area2D

const SWING_DURATION := 0.15
const MELEE_COOLDOWN := 0.8

var swing_timer := 0.0
var cooldown_timer := 0.0
var is_swinging := false

func _ready() -> void:
	# Хитбокс выключен по умолчанию
	$CollisionShape2D.set_deferred("disabled", true)
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	# Таймер анимации замаха
	if is_swinging:
		swing_timer -= delta
		if swing_timer <= 0.0:
			_end_swing()

	# Таймер кулдауна
	if cooldown_timer > 0.0:
		cooldown_timer = maxf(0.0, cooldown_timer - delta)

func can_swing() -> bool:
	return not is_swinging and cooldown_timer <= 0.0

func start_swing() -> void:
	if not can_swing():
		return
	is_swinging = true
	swing_timer = SWING_DURATION
	cooldown_timer = MELEE_COOLDOWN
	$CollisionShape2D.set_deferred("disabled", false)
	print("[Бита] Замах! КД: ", MELEE_COOLDOWN, " сек")

func _end_swing() -> void:
	is_swinging = false
	$CollisionShape2D.set_deferred("disabled", true)

func _on_area_entered(area: Area2D) -> void:
	# Пуля врагов — layer 4 (значение 8 в битовой маске)
	if area.collision_layer & 8:
		print("[Бита] Уничтожена вражеская пуля!")
		area.queue_free()

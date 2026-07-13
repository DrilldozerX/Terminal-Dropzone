extends CharacterBody2D

const SPEED = 300.0
# Загружаем сцену пули
const BULLET_SCENE = preload("res://scenes/weapons/Bullet.tscn")

func _physics_process(delta: float) -> void:
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	
	if direction:
		velocity = direction * SPEED
	else:
		velocity = Vector2.ZERO

	move_and_slide()
	look_at(get_global_mouse_position())
	
	# Проверка нажатия кнопки стрельбы
	if Input.is_action_just_pressed("shoot"):
		shoot()

func shoot():
	var bullet = BULLET_SCENE.instantiate()
	
	# Добавляем пулю не в игрока, а в родительскую сцену (TestLevel), 
	# иначе пуля будет летать вслед за вращением игрока
	get_parent().add_child(bullet)
	
	# Устанавливаем позицию пули в точку Muzzle
	bullet.global_position = $Muzzle.global_position
	# Устанавливаем поворот пули такой же, как у игрока
	bullet.global_rotation = global_rotation

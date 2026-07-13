extends CharacterBody2D

const SPEED = 300.0

func _physics_process(delta: float) -> void:
	# 1. Перемещение
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	
	if direction:
		velocity = direction * SPEED
	else:
		velocity = Vector2.ZERO

	move_and_slide()
	
	# 2. Прицеливание (поворот игрока за курсором)
	look_at(get_global_mouse_position())

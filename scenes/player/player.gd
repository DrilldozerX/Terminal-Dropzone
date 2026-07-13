extends CharacterBody2D

const SPEED = 300.0

func _physics_process(delta: float) -> void:
	# Input.get_vector автоматически нормализует вектор, 
	# поэтому игрок не будет бегать по диагонали быстрее.
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	
	if direction:
		velocity = direction * SPEED
	else:
		# Плавной остановки по ТЗ нет, поэтому останавливаемся мгновенно
		velocity = Vector2.ZERO

	move_and_slide()

extends Area2D

var speed = 1000.0
var max_range = 800.0 # Пока захардкодим, потом это будет браться из оружия
var distance_traveled = 0.0

func _physics_process(delta: float) -> void:
	var step = speed * delta
	position += transform.x * step
	distance_traveled += step
	
	if distance_traveled >= max_range:
		queue_free() # Уничтожаем пулю

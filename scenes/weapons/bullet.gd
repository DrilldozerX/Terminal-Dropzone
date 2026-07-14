extends Area2D

var speed := 1000.0
var max_range := 800.0
var damage := 10.0
var distance_traveled := 0.0

func setup(data: Dictionary) -> void:
	speed = data.get("speed", 1000.0)
	max_range = data.get("max_range", 800.0)
	damage = data.get("damage", 10.0)

func _physics_process(delta: float) -> void:
	var step := speed * delta
	position += transform.x * step
	distance_traveled += step

	if distance_traveled >= max_range:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	# Попадание по врагу (Layer 2)
	if area.is_in_group("enemies"):
		area.take_damage(damage)
		queue_free()
		return

	# Столкновение со стеной (Layer 5)
	if area.collision_layer & 16:  # Layer 5 = 16
		queue_free()

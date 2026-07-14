@tool
class_name GrenadeData extends WeaponData

@export var explosion_radius: float = 100.0
@export var fuse_time: float = 1.5
@export var cooldown: float = 3.0

func _init() -> void:
	weapon_name = "Граната"
	type = "Grenade"
	caliber = ""
	damage = 50.0
	fire_rate = 0.0
	magazine_size = 1
	reload_time = 0.0
	pellets_per_shot = 1
	spread_angle = 0.0
	infinite_ammo = false
	is_grenade = true

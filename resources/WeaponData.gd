@tool
class_name WeaponData extends Resource

const METERS_TO_PX := 50.0

const RANGES := {
	"Pistol": 30.0,
	"SMG": 30.0,
	"Shotgun": 15.0,
	"AR": 45.0,
	"MR": 45.0,
	"SR": 99999.0,
}

const CALIBERS := {
	"Pistol": ["9mm", ".45 ACP"],
	"SMG": ["9mm", ".45 ACP"],
	"Shotgun": ["12 gauge"],
	"AR": ["5.45", "7.62"],
	"MR": ["5.45", "7.62"],
	"SR": ["7.62"],
}

@export var weapon_name: String
@export_enum("9mm", ".45 ACP", "12 gauge", "5.45", "7.62") var caliber: String
@export_enum("Pistol","SMG","Shotgun","AR","MR","SR") var type: String:
	set(value):
		type = value
		if type in CALIBERS and not caliber in CALIBERS[type]:
			caliber = CALIBERS[type][0]
		notify_property_list_changed()

@export var damage: float
@export var fire_rate: float
@export var magazine_size: int
@export var reload_time: float
@export var pellets_per_shot: int = 1
@export var spread_angle: float = 0.0
@export var infinite_ammo: bool = false
@export var is_grenade: bool = false
@export var has_fire_modes: bool = false
@export var icon: Texture2D
@export var sound_fire: AudioStream

# --- Read-only свойства, добавляемые в инспектор вручную ---

func _get_property_list() -> Array:
	return [{
		"name": "max_range",
		"type": TYPE_FLOAT,
		"usage": PROPERTY_USAGE_DEFAULT | PROPERTY_USAGE_READ_ONLY,
		"hint": PROPERTY_HINT_RANGE,
		"hint_string": "0,99999,1"
	}]

func _get(property: StringName):
	if property == &"max_range":
		return RANGES.get(type, 0.0) * METERS_TO_PX
	return null

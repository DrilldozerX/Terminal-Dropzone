class_name InventoryData

const SLOT_COUNT := 3

# Индексы слотов
const SLOT_WEAPON_1 := 0
const SLOT_WEAPON_2 := 1
const SLOT_STARTER := 2

var slots: Array = []
var active_slot: int = SLOT_STARTER

func _init() -> void:
	slots.resize(SLOT_COUNT)
	slots.fill(null)

func get_weapon(slot: int) -> WeaponData:
	if slot < 0 or slot >= SLOT_COUNT:
		return null
	return slots[slot]

func set_weapon(slot: int, weapon: WeaponData) -> void:
	if slot < 0 or slot >= SLOT_COUNT:
		return
	slots[slot] = weapon

func clear_weapon(slot: int) -> void:
	set_weapon(slot, null)

func get_active_weapon() -> WeaponData:
	return get_weapon(active_slot)

func switch_to(slot: int) -> bool:
	if slot < 0 or slot >= SLOT_COUNT:
		return false
	if slots[slot] == null:
		return false
	active_slot = slot
	return true

func has_weapon_in_slot(slot: int) -> bool:
	return slots[slot] != null

func find_weapon(weapon_name: String) -> int:
	for i in range(SLOT_COUNT):
		if slots[i] != null and slots[i].weapon_name == weapon_name:
			return i
	return -1

func get_first_empty_slot() -> int:
	# Слоты 1-2 — основное оружие, только туда можно подбирать
	for i in range(2):
		if slots[i] == null:
			return i
	return -1

func count_weapons() -> int:
	var count := 0
	for slot in slots:
		if slot != null:
			count += 1
	return count

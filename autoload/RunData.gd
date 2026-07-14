extends Node

# Постоянное состояние инвентаря между уровнями
# peer_id -> InventoryData
var player_inventories: Dictionary = {}

# Постоянное состояние патронов между уровнями
# peer_id -> { caliber: amount }
var player_ammo: Dictionary = {}

# Текущий уровень (1-15)
var current_level: int = 1

# Текущий биом (0-4)
var current_biome: int = 0

func reset() -> void:
	player_inventories.clear()
	player_ammo.clear()
	current_level = 1
	current_biome = 0

func get_or_create_inventory(peer_id: int) -> InventoryData:
	if not player_inventories.has(peer_id):
		var inv := InventoryData.new()
		# Автоматически загружаем стартовый пистолет в Слот 3
		var pistol = load("res://resources/weapons/pistol_start.tres") as WeaponData
		if pistol:
			inv.set_weapon(InventoryData.SLOT_STARTER, pistol)
			inv.switch_to(InventoryData.SLOT_STARTER)
		player_inventories[peer_id] = inv
	return player_inventories[peer_id]

func save_player_state(peer_id: int, inventory: InventoryData, ammo: Dictionary) -> void:
	player_inventories[peer_id] = inventory
	player_ammo[peer_id] = ammo.duplicate()

func get_ammo(peer_id: int) -> Dictionary:
	if player_ammo.has(peer_id):
		return player_ammo[peer_id]
	return {}

func apply_death_penalty(peer_id: int) -> void:
	# Штраф за смерть: теряем 75% текущего запаса патронов
	if not player_ammo.has(peer_id):
		return
	var ammo: Dictionary = player_ammo[peer_id]
	for caliber in ammo:
		ammo[caliber] = int(ammo[caliber] * 0.25)

func get_current_biome_for_level() -> int:
	return (current_level - 1) / 3

func is_boss_level() -> bool:
	return current_level % 3 == 0

func advance_level() -> void:
	current_level += 1
	current_biome = get_current_biome_for_level()

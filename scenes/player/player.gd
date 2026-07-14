extends CharacterBody2D

const SPEED = 300.0

func _enter_tree() -> void:
	# Устанавливаем авторитет для самого персонажа
	set_multiplayer_authority(name.to_int())
	
	# ЖЕЛЕЗОБЕТОННО устанавливаем авторитет для Синхронизатора.
	# Это уберет эффект "перетягивания" и подергивания вращения!
	$MultiplayerSynchronizer.set_multiplayer_authority(name.to_int())

func _ready() -> void:
	$Camera2D.enabled = is_multiplayer_authority()

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return

	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	
	if direction:
		velocity = direction * SPEED
	else:
		velocity = Vector2.ZERO

	move_and_slide()
	look_at(get_global_mouse_position())
	
	if Input.is_action_just_pressed("shoot"):
		rpc_id(1, "spawn_bullet", $Muzzle.global_position, global_rotation)

@rpc("any_peer", "call_local", "reliable")
func spawn_bullet(spawn_pos: Vector2, spawn_rot: float) -> void:
	if not multiplayer.is_server():
		return
		
	# Передаём позицию и поворот через BulletSpawner.spawn(),
	# чтобы spawn_function создала пулю с правильными данными на всех пирах
	get_tree().current_scene.get_node("BulletSpawner").spawn({"pos": spawn_pos, "rot": spawn_rot})

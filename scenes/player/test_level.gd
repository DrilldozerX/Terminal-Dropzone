extends Node2D

const PLAYER_SCENE = preload("res://scenes/player/Player.tscn")
const BULLET_SCENE = preload("res://scenes/weapons/Bullet.tscn")
const PORT = 9999

func _ready() -> void:
	# Говорим Спавнеру использовать нашу собственную функцию для создания объектов
	$MultiplayerSpawner.spawn_function = _custom_spawn
	
	# Настраиваем BulletSpawner для передачи позиции/поворота при спавне
	$BulletSpawner.spawn_function = _bullet_spawn_func
	
	var peer = ENetMultiplayerPeer.new()
	var err = peer.create_server(PORT)
	
	if err == OK:
		print("[Хост] Сервер запущен. Мой ID: ", multiplayer.get_unique_id())
		multiplayer.multiplayer_peer = peer
		multiplayer.peer_connected.connect(_add_player)
		_add_player(1) 
	else:
		print("[Клиент] Подключаюсь к серверу...")
		peer.create_client("127.0.0.1", PORT)
		multiplayer.multiplayer_peer = peer

func _add_player(id: int) -> void:
	print("[Хост] Даю команду Спавнеру создать игрока: ", id)
	# ВАЖНО: Теперь мы НЕ делаем add_child сами. Мы отдаем приказ Спавнеру!
	$MultiplayerSpawner.spawn(id)

# Эта функция автоматически сработает и у Хоста, и у Клиента
func _custom_spawn(data) -> Node:
	var id = data as int
	print("[Спавнер] Материализую игрока с ID: ", id)
	
	var player = PLAYER_SCENE.instantiate()
	player.name = str(id)
	
	# Мы просто возвращаем готовую ноду, а Спавнер САМ поместит 
	# её в папку Entities и синхронизирует по сети!
	return player

# Функция спавна пули — передаёт позицию, поворот и данные оружия на все пиры
func _bullet_spawn_func(data: Dictionary) -> Node:
	var bullet = BULLET_SCENE.instantiate()
	bullet.global_position = data["pos"]
	bullet.global_rotation = data["rot"]
	bullet.setup(data)
	return bullet

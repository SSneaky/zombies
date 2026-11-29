extends MultiplayerSpawner

func _ready() -> void:
	spawn_function = _make_pickup

func spawn_pickup(scene_path: String, pos: Vector3) -> void:
	if multiplayer.is_server():
		spawn({"path": scene_path, "pos": pos})

func _make_pickup(data: Dictionary) -> Node:
	var pickup: Node3D = (load(data.path) as PackedScene).instantiate()
	pickup.position = data.pos
	return pickup

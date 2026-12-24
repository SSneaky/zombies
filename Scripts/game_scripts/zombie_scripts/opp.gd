extends CharacterBody3D

@export var damage: int = 10
@export var attack_cooldown: float = 1.0
@export var speed: float = 3.0
@export var drops: Array[PackedScene] = []
@export var drop_chance: float = 0.25

@onready var attack_area: Area3D = $AttackArea
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var player: Node3D = null
@onready var health: Health = $Health
@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var idle_sound: AudioStreamPlayer3D = $IdleSound
@onready var hurt_sound: AudioStreamPlayer3D = $HurtSound
@onready var death_sound: AudioStreamPlayer3D = $DeathSound
@onready var attack_sound: AudioStreamPlayer3D = $AttackSound
@onready var idle_timer: Timer = $IdleTimer


var player_in_range: Node3D = null
var cooldown_left: float = 0.0
var hurt_material := StandardMaterial3D.new()
var last_attacker := 1


func _ready() -> void:
	health.died.connect(_on_died)
	attack_area.body_entered.connect(_on_body_entered)
	attack_area.body_exited.connect(_on_body_excited)
	hurt_material.albedo_color = Color.WHITE
	health.health_changed.connect(_on_hurt)
	idle_timer.timeout.connect(_on_idle_timer)
	idle_timer.start(randf_range(2.0, 6.0))


#attack logic
func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = body
		#print("entered: ", body.name, " in player group: ", body.is_in_group("player"))
func _on_body_excited(body: Node3D) -> void:
	if body == player_in_range:
		player_in_range = null

func _nearest_player() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for p in get_tree().get_nodes_in_group("player"):
		if not p is CharacterBody3D or p.health.current_health <= 0:
			continue
		var d := global_position.distance_squared_to(p.global_position)
		if d < best_d:
			best_d = d
			best = p
	return best

@rpc("any_peer", "call_local", "reliable")
func hit(amount: int, attacker_id: int) -> void:
	if not multiplayer.is_server():
		return
	var points = amount
	if health.current_health - amount == 0:
		points = points * 2
	last_attacker = attacker_id
	var attacker := get_tree().current_scene.get_node_or_null("SpawnPoint/%d" % last_attacker)
	if attacker:
		attacker.count_point(points)
	health.take_damage(amount)


@rpc("authority", "call_local", "unreliable")
func _fx_attack() -> void:
	attack_sound.pitch_scale = randf_range(0.5, 1.9)
	attack_sound.play()

func _on_hurt(_current: int, _maximum: int) -> void:
	if health.current_health <= 0:
		return
	_fx_hurt.rpc()
	#hurt_sound.pitch_scale = randf_range(0.5, 1.9)
	#hurt_sound.play()
	#mesh.material_overlay = hurt_material
	#await get_tree().create_timer(0.1).timeout
	#mesh.material_overlay = null

@rpc("authority", "call_local", "unreliable")
func _fx_hurt() -> void:
	hurt_sound.pitch_scale = randf_range(0.5, 1.9)
	hurt_sound.play()
	mesh.material_overlay = hurt_material
	await get_tree().create_timer(0.05).timeout
	mesh.material_overlay = null

func _on_died() -> void:
	var killer := get_tree().current_scene.get_node_or_null("SpawnPoint/%d" % last_attacker)
	if killer:
		killer.add_kill.rpc_id(last_attacker)
	if not drops.is_empty() and randf() < drop_chance:
		var ps := get_tree().get_first_node_in_group(&"pickup_spawner")
		if ps:
			ps.spawn_pickup(drops.pick_random().resource_path, global_position + Vector3.UP * 0.5)
	
	_fx_died.rpc()

@rpc("authority", "call_local", "unreliable")
func _fx_died() -> void:
	remove_from_group('opps')
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	attack_area.monitoring = false
	player_in_range = null
	idle_timer.stop()
	mesh.hide()
	death_sound.play()
	if death_sound.stream:
		await death_sound.finished
	queue_free()

func _on_idle_timer() -> void:
	idle_sound.pitch_scale = randf_range(0.5, 1.9)
	idle_sound.play()
	idle_timer.start(randf_range(4.0, 10.0))
	

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	cooldown_left -= delta
	
	var retarget_left := 0.0
	retarget_left -= delta
	if retarget_left <= 0.0 or not is_instance_valid(player):
		player = _nearest_player()
		retarget_left = 0.5
	
	if player_in_range and cooldown_left <= 0.0:
		player_in_range.take_hit.rpc_id(player_in_range.get_multiplayer_authority(), damage) 
		#attack_sound.pitch_scale = randf_range(0.5, 1.9)
		#attack_sound.play()
		_fx_attack.rpc()
		cooldown_left = attack_cooldown
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	nav_agent.target_position = player.global_position
	var next_pos := nav_agent.get_next_path_position()
	var dir := next_pos - global_position
	dir.y = 0
	dir = dir.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed

	
	look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z))
	
	move_and_slide()

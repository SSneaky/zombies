extends Node3D

class Slot:
	var data: WeaponData
	var mag: int
	func _init(d: WeaponData) -> void:
		data = d
		mag = d.mag_size

@export var starting_weapons: Array[WeaponData] = []
@export var max_weapons: int = 3

var loadout: Array[Slot] = []
var current_index: int = 0
var current: WeaponData
var reserve: Dictionary = {}
var reloading: bool = false
var fire_cooldown_left: float = 0.0

@onready var model_slot : Node3D = $ModelSlot
@onready var ray: RayCast3D = $"../RayCast3D"
@onready var muzzle_light: OmniLight3D = $MuzzleFlash
@onready var gun_rest_pos: Vector3 = position
@onready var shot_sound: AudioStreamPlayer3D = $"../../ShotSound"
@onready var empty_sound: AudioStreamPlayer3D = $"../../EmptySound"
@onready var reload_sound: AudioStreamPlayer3D = $"../../ReloadSound"
@onready var pickup_sound: AudioStreamPlayer3D = $"../../PickupSound"
@onready var ammo_label: Label = UIGuy.get_node("CanvasLayer/PlayerHud/AmmoLabel")
@onready var pickup_label: Label = UIGuy.get_node("CanvasLayer/PlayerHud/PickupLabel")
@onready var crosshair: Control = UIGuy.get_node("CanvasLayer/PlayerHud/Crosshair")
@onready var pstate: PlayerState = $"../../PlayerState"


func _ready() -> void:
	for w in starting_weapons:
		_add_to_loadout(w)
	if not loadout.is_empty():
		_set_weapon(0)


func _process(delta: float) -> void:
	if not is_multiplayer_authority() or current == null:
		return
	fire_cooldown_left -= delta
	var wants_fire: bool = Input.is_action_pressed("fire") if current.automatic else Input.is_action_just_pressed("fire")
	if wants_fire and not reloading and fire_cooldown_left <= 0.0:
		if current.type == WeaponData.WeaponType.MELEE:
			_melee()
		elif loadout[current_index].mag > 0:
			_shoot()
		else:
			empty_sound.play()

#Loadout logic
func owns(data: WeaponData) -> bool:
	for s in loadout:
		if s.data.id == data.id:
			return true
	return false

func has_free_slot() -> bool:
	return loadout.size() < max_weapons

func _add_to_loadout(data: WeaponData) -> void:
	loadout.append(Slot.new(data))
	_ensure_reserve(data)

func _ensure_reserve(data: WeaponData) -> void:
	if not reserve.has(data.ammo_type):
		reserve[data.ammo_type] = data.starting_reserve

func give_weapon(data: WeaponData) -> bool:
	if owns(data):
		return false
	if has_free_slot():
		_add_to_loadout(data)
		_activate(loadout.size() - 1)
	else:
		loadout[current_index] = Slot.new(data)
		_ensure_reserve(data)
		_activate(current_index)
	pickup_sound.play()
	return true

func remove_weapon(index: int) -> void:
	if loadout.size() <= 1 or index < 0 or index >= loadout.size():
		return
	loadout.remove_at(index)
	if index == current_index:
		_activate(clampi(index, 0, loadout.size() - 1))
	elif index < current_index:
		current_index -= 1


func equip(index: int) -> void:
	if loadout.is_empty() or reloading:
		return
	index = wrapi(index, 0, loadout.size())
	if index != current_index:
		_activate(index)

func equip_next() -> void:
	equip(current_index + 1)

func equip_prev() -> void:
	equip(current_index - 1)

#local + net + HUD (authority only)
func _activate(index: int) -> void:
	_set_weapon(index)
	_equip_remote.rpc(current.id)
	_refresh_hud()

func _set_weapon(index: int) -> void:
	current_index = index
	_apply_weapon(loadout[index].data)

func _apply_weapon(data: WeaponData) -> void:
	current = data
	for child in model_slot.get_children():
		child.queue_free()
	if data.model_scene:
		var model := data.model_scene.instantiate()
		model_slot.add_child(model)
		if model.has_method("set_spread"):
			model.set_spread(data.spread_degrees)
	shot_sound.stream = data.shot_sound
	reload_sound.stream = data.reload_sound
	empty_sound.stream = data.empty_sound
	ray.target_position = Vector3(0, 0, -data.max_range)

@rpc("authority", "call_remote", "reliable")
func _equip_remote(id: StringName) -> void:
	var data := WeaponDB.by_id(id)
	if data:
		_apply_weapon(data)
	else:
		push_warning("I aint see no weapon called '%s'"%id)

func _refresh_hud() -> void:
	crosshair.gap = 5.0 + current.spread_degrees * 4.0
	_update_ammo_label()

#fightinh ts

func _shoot() -> void:
	pstate.enter_combat()
	loadout[current_index].mag -= 1
	fire_cooldown_left = current.fire_cooldown
	_update_ammo_label()
	_shot_feedback()
	_shot_feedback_remote.rpc()
	for i in current.pellets:
		_fire_pellet()

# Melee reuses the hit ray: set max_range to the reach (~2.0), pellets/spread default, said claude..
func _melee() -> void:
	pstate.enter_combat()
	fire_cooldown_left = current.fire_cooldown
	_shot_feedback()
	_shot_feedback_remote.rpc()
	_fire_pellet()

@rpc("authority", "call_remote", "unreliable")
func _shot_feedback_remote() -> void:
	_shot_feedback()

func _shot_feedback() -> void:
	shot_sound.pitch_scale = randf_range(0.9, 1.1)
	shot_sound.play()
	var tween := create_tween()
	tween.tween_property(self, "position", gun_rest_pos + Vector3(0, current.recoil_kick * 0.5,current.recoil_kick), 0.04)
	tween.tween_property(self, "position", gun_rest_pos, 0.12)
	if current.type != WeaponData.WeaponType.RANGED:
		return
	muzzle_light.visible = true
	await get_tree().create_timer(0.05).timeout
	muzzle_light.visible = false


func _fire_pellet() -> void:
	var spread := deg_to_rad(current.spread_degrees)
	ray.rotation = Vector3(randf_range(-spread, spread), randf_range(-spread, spread), 0)
	ray.force_raycast_update()
	if ray.is_colliding():
		var target = ray.get_collider()
		if target.is_in_group('opps'):
			target.hit.rpc_id(1, current.damage, multiplayer.get_unique_id())
	ray.rotation = Vector3.ZERO
	
func _reload() -> void:
	if current.type != WeaponData.WeaponType.RANGED:
		return
	var slot := loadout[current_index]
	var data := slot.data
	if reloading or slot.mag == data.mag_size or reserve.get(data.ammo_type, 0) <= 0:
		return
	reloading = true
	ammo_label.text = "Reloading..."
	reload_sound.play()
	await get_tree().create_timer(data.reload_time).timeout
	var taken := mini(data.mag_size - slot.mag, reserve[data.ammo_type])
	slot.mag += taken
	reserve[data.ammo_type] -= taken
	reloading = false
	_update_ammo_label()
	
func add_ammo(ammo_type: String, amount: int) -> bool:
	var cap:= _max_reserve_for(ammo_type)
	var have: int = reserve.get(ammo_type, 0)
	if have >= cap:
		return false
	reserve[ammo_type] = mini(have + amount, cap)
	pickup_sound.play()
	_update_ammo_label()
	return true

func ammo_full(ammo_type: String) -> bool:
	return reserve.get(ammo_type, 0) >= _max_reserve_for(ammo_type)

func _max_reserve_for(ammo_type: String) -> int:
	var most := 0
	for s in loadout:
		if s.data.ammo_type == ammo_type:
			most = maxi(most, s.data.max_reserve)
	return most

func _update_ammo_label() -> void:
	if current == null:
		return
	if current.type == WeaponData.WeaponType.MELEE:
		ammo_label.text = current.weapon_name
	else:
		ammo_label.text = "%s %d / %d" % [current.weapon_name, loadout[current_index].mag, reserve.get(current.ammo_type, 0)]

func show_pickup_message(text: String) -> void:
	pickup_label.text = text
	pickup_label.modulate.a = 1.0
	create_tween().tween_property(pickup_label, "modulate:a", 0.0, 1.5).set_delay(0.5)

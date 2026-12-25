class_name WeaponData
extends Resource

enum WeaponType { RANGED, MELEE }

@export var type: WeaponType = WeaponType.RANGED
@export var weapon_name: String = 'Blick'
@export var price: int = 500
@export var damage: int = 25
@export var fire_cooldown: float = 0.25
@export var automatic: bool = false
@export var pellets: int = 1
@export var spread_degrees: float = 0.0
@export var max_range: float = 100.0
@export var mag_size: int = 12
@export var starting_reserve: int = 24
@export var max_reserve: int = 120
@export var ammo_type: String = "9mm"
@export var reload_time: float = 1.5
@export var recoil_kick: float = 0.06
@export var model_scene: PackedScene
@export var shot_sound: AudioStream
@export var reload_sound: AudioStream
@export var empty_sound: AudioStream 

var id: StringName:
	get: return StringName(resource_path.get_file().get_basename())

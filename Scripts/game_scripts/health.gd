extends Node
class_name Health

signal health_changed(current: int, maximum: int)
signal died

@export var max_health: int = 100
@export var _heal_buffer: float = 0.0
@export var heal_per_second: float = 5.0

var current_health: int

func _ready() -> void:
	current_health = max_health
	
	#current_health = max_health
	#print(get_parent().name, " health: ", current_health, "/", max_health)

func take_damage(amount: int) -> void:
	if current_health <= 0:
		return
	current_health = maxi(current_health - amount, 0)
	health_changed.emit(current_health, max_health)
	if current_health == 0:
		died.emit()

func heal(amount: int) -> void:
	if current_health <= 0 or current_health >= max_health:
		return
	current_health = mini(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)

func _regen(delta: float) -> void:
	if current_health <= 0 or current_health >= max_health:
		return
	_heal_buffer += heal_per_second * delta
	var whole := int(_heal_buffer)   # Health is int, so accumulate fractions
	if whole > 0:
		_heal_buffer -= whole
		heal(whole)

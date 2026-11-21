extends Node
class_name Counter

signal kill_counted(current_kills)
signal bag_earned

var kills: int = 0
var points: int = 0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func _count_kill() -> void:
	kills =+ 1
	kill_counted.emit(kills)

func _get_kills() -> int:
	return kills


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

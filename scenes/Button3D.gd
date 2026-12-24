extends StaticBody3D
class_name InteractiveThang

signal interacted
signal purchased(player: Player)

@export var message: String = "Press me"
@export var action_needed = "interact"
@export var key: String = "E"
@export var uses: int   #how many uses before it kills itself, set 0 for toggle mode
@export var cost: int = 0
@export var is_toggled: bool
@export var is_disabled: bool


func get_prompt() -> String:
	if is_disabled:
		message = ""
	var p := message + " - [" + key + "]"
	if cost > 0:
		p += " (%d)" % cost
	return p

func can_use(_player: Player) -> bool:
	return true

func on_purchased(_player: Player) -> void:
	pass

func interact(player: Player) -> void:
	if is_disabled or not can_use(player):
		return
	if cost > 0 and not player.pcounter.spend(cost):
		player.show_pickup_message("brokie")
		return
	if uses == 0:
		is_toggled = not is_toggled
	elif uses == 1:
		is_disabled = true
	else:
		uses -= 1
	on_purchased(player)
	interacted.emit()
	purchased.emit(player)

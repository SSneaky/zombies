extends InteractiveThang
class_name AmmoBox

@export var ammo_type: String = ""
@export var amount: int

func _type_for(player: Player):
	return ammo_type if ammo_type != "" else player.gun.current.ammo_type

func can_use(player: Player) -> bool:
	if player.gun.ammo_full(_type_for(player)):
		player.show_pickup_message("ammo full, greedy bitch")
		return false
	return true

func on_purchased(player: Player) -> void:
	player.add_ammo(_type_for(player), amount)

extends InteractiveThang
class_name WeaponVendor

@export var weapon: WeaponData

func _ready() -> void:
	if weapon == null:
		return
	if cost == 0:
		cost == weapon.price
	if message == "Press me":
		message = "Buy " + weapon.weapon_name

func can_use(player: Player) -> bool:
	if player.gun.owns(weapon):
		player.show_pickup_message("U got this alr bich")
		return false
	return true

func on_purchased(player: Player) -> void:
	player.gun.give_weapon(weapon)

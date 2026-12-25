class_name WeaponDB

#loads the resource file for ALL weapons
const ALL = [
	preload("res://assets/weapon_assets/gun_resources/blick.tres"),
	preload("res://assets/weapon_assets/gun_resources/choppa.tres"),
	preload("res://assets/weapon_assets/gun_resources/shotty.tres")
]

static func by_id(id: StringName) -> WeaponData:
	for w: WeaponData in ALL:
		if w.id == id:
			return w
	return null

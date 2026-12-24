extends Node
class_name Counter

signal kill_counted(current_kills)
signal points_earned(total_points, new_points)

var kills: int = 0
var points: int = 0
var total_damage: int = 0



func _count_kill() -> void:
	kills += 1
	kill_counted.emit(kills)

func _count_points(new_points) -> void:
	points = points + new_points
	points_earned.emit(points, new_points)
	print("+%s, total: "% new_points, points)

func can_afford(cost: int) -> bool:
	return points >= cost

func spend(cost: int) -> bool:
	if points < cost:
		return false
	_count_points(-cost)
	return true

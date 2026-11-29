extends Node
class_name PlayerState

signal state_changed(old_state: State, new_state: State)

enum State { COMBAT, MOVING, IDLE, HEALING }

@export var combat_cooldown: float = 5.0   # seconds after damage/shooting
@export var idle_delay: float = 2.0        # seconds standing still before regen
@export var moving_regen: float = 0.5 # scale for regen while moving

var state: State = State.IDLE
var _since_combat: float = 999.0
var _since_moved: float = 0.0

@onready var player: Player = get_parent()
@onready var health: Health = player.get_node("Health")
@onready var debug_label := UIGuy.get_node("CanvasLayer/DebugMenu/ColorRect/PlayerStateLabel")

func _ready() -> void:
	set_physics_process(is_multiplayer_authority())
	state_changed.connect(_on_state_changed)

func enter_combat() -> void:
	_since_combat = 0.0

func _physics_process(delta: float) -> void:
	_since_combat += delta
	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.1 \
			or not player.is_on_floor()
	_since_moved = 0.0 if moving else _since_moved + delta

	var next: State
	if _since_combat < combat_cooldown:
		next = State.COMBAT
	elif moving:
		next = State.MOVING
	elif _since_moved < idle_delay:
		next = State.IDLE
	else:
		next = State.HEALING

	if next != state:
		var old := state
		state = next
		state_changed.emit(old, state)

	if state != State.COMBAT:
		var scale := 1.0 if state == State.HEALING else moving_regen
		health._regen(delta * scale)

func _on_state_changed(old, state) -> void:
	debug_label.text = "Player State: %s"% state

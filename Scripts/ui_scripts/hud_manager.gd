extends Control

@onready var interactive_label: Label = $InteractiveLabel
@onready var wave_label: Label = $WaveLabel
@onready var kills_label: Label = $KillsLabel
@onready var pickup_label: Label = $PickupLabel
@onready var ammo_label: Label = $AmmoLabel
@onready var health_bar: ProgressBar = $HealthBar
@onready var pcounter: Counter = get_tree().get_first_node_in_group(&"maps").get_node("SpawnPoint/%d" % multiplayer.get_unique_id())

var wave_num: int = 0



func _ready() -> void:
	print("pcounter")
	var spawner := get_tree().get_first_node_in_group("spawner")
	if spawner:
		spawner.wave_started.connect(_on_wave_started)
		spawner.remaining_changed.connect(_on_remaining_changed)
		spawner.break_tick.connect(_on_break_tick)
	_clear_prompt()
	#counter.kill_counted.connect()


#interactables ui
func _push_prompt(prompt: String) -> void:
	interactive_label.visible = true
	interactive_label.text = prompt

func _clear_prompt() -> void:
	interactive_label.text = ""


#wave ui 
func _on_wave_started(wave: int) -> void:
	wave_num = wave
	wave_label.text = "Wave %d" % wave

func _on_remaining_changed(remaining: int) -> void:
	wave_label.text = "Wave %d - %d left" % [wave_num, remaining]

func _on_break_tick(seconds: int) -> void:
	wave_label.text = "Wave %d in %d" % [wave_num + 1, seconds]

#health ui
func _set_healthbar(ahora: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = ahora

#kill count ui
#func update_kill_counter() -> void:
	#kills_label.text = "Kills: %d" % counter._get_kills()

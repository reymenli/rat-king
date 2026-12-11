class_name SweepButton
extends Interactable
# Starts a sweep on a SpikeHallway. The label counts down until the safe window starts moving.
# Pressing again, even mid-sweep, starts the countdown over.

signal pressed

@export_group("Nodes")
@export var animation_player: AnimationPlayer
@export var label: Label3D  # shows the seconds left

@export_group("Sweep")
@export var hallway: SpikeHallway
## 1 sends the window away from the start of the path, -1 sends it back along the path.
@export var direction := 1


func _ready() -> void:
	super()
	prompt_text = "Press button"
	label.text = ""


func interact(_player: CharacterBody3D) -> void:
	if hallway == null:
		push_warning("SweepButton '%s' has no hallway." % name)
		return
	hallway.start_sweep(direction)
	animation_player.play("Press")
	pressed.emit()
	await get_tree().create_timer(0.3).timeout
	if is_inside_tree():
		animation_player.play("Release")


func _process(_delta: float) -> void:
	if hallway == null:
		return
	var left := hallway.countdown_left()
	label.text = str(ceili(left)) if left > 0.0 else ""

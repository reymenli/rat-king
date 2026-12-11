class_name Hazard
extends Area3D
# Spikes, electric floor, lasers. Rats that touch it faint. The player is put back on safe ground.

@export var animation_player: AnimationPlayer  # optional
@export var start_animation: StringName = &"Extend"
@export var stop_animation: StringName = &"Retract"
## The Rat Car rolls over this hazard unharmed. Electric floors do, spikes do not.
@export var vehicle_immune := true

@export_group("Timer")
## Off: always active, exactly as before. On: cycles between active and inactive.
@export var timed := false
@export var active_time := 2.0
@export var inactive_time := 2.0
@export var start_active := true
## Seconds to wait in the starting state before the cycle begins, to put neighbouring hazards out of phase.
@export var start_offset := 0.0

## Only an active hazard hurts anything.
var active := true


func _ready() -> void:
	add_to_group("hazards")  # the player never saves a safe spot inside one, active or not
	if not timed:
		_play(start_animation)
		return
	active = start_active
	if active:
		_play(start_animation)
	else:
		_play(stop_animation, true)
	if start_offset > 0.0:
		await get_tree().create_timer(start_offset).timeout
	_cycle()


func _cycle() -> void:
	while is_inside_tree():
		await get_tree().create_timer(maxf(active_time if active else inactive_time, 0.05)).timeout
		if not is_inside_tree():
			return
		active = not active
		_play(start_animation if active else stop_animation)


func _play(anim: StringName, jump_to_end := false) -> void:
	if animation_player == null or not animation_player.has_animation(anim):
		return
	animation_player.play(anim)
	if jump_to_end:
		animation_player.seek(animation_player.get_animation(anim).length, true)


func _physics_process(_delta: float) -> void:
	if not active:
		return
	# Polled instead of using body_entered so nothing can stand inside it unharmed.
	for body in get_overlapping_bodies():
		if body is Rat:
			body.faint()
		elif body.is_in_group("player"):
			body.hurt(vehicle_immune)

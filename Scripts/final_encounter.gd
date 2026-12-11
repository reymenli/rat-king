extends Area3D
# The final zone's story beats. The last rat is locked in a cage at the start of the hallway
# and the key is at the end of the hallway's side path. Opening the cage makes 100 rats and
# unlocks Ratazord. Walking up to the scientist then plays a different exchange depending on
# whether the rat is already free.
# Also restores the room on a return visit (rat already freed, scientist already gone).

@export var last_rat: Rat

var _started := false


func _ready() -> void:
	var manager := _manager()
	if manager and manager.last_rat_joined and is_instance_valid(last_rat):
		var cage := last_rat.get_parent()
		last_rat.queue_free()
		if cage is Cage:
			cage.queue_free()
	elif manager and is_instance_valid(last_rat):
		manager.rat_manager.count_changed.connect(_on_count_changed)
	if manager and manager.scientist_gone:
		for scientist in get_tree().get_nodes_in_group("scientist"):
			scientist.queue_free()
	body_entered.connect(_on_body_entered)


func _manager() -> Level_Manager:
	return get_tree().get_first_node_in_group("level_manager") as Level_Manager


func _on_body_entered(body: Node3D) -> void:
	var manager := _manager()
	if _started or not body.is_in_group("player") or manager == null or manager.scientist_gone:
		return
	_started = true
	if manager.last_rat_joined:
		# no voice clips for these two lines yet
		manager.hud.say("Scientist", [
			"a HUNDRED?! that's... that's not possible! STAY BACK, K-1! nobody touches the cheese!"], true, "", "")
		manager.hud.say("Rat King", [
			"all hundred of us, four-eyes. you're in the way. [Q, Ratazord]"], false, "", "")
		return
	manager.hud.say("Scientist", [
		"STOP right there, K-1! nobody gets past ME. nobody touches the cheese!"], true, "", "Final_Encounter_1")
	manager.hud.say("Rat King", [
		"we're still one guy short. he's locked in that cage back at the start of the hall. the key's gotta be on that side path."], false, "", "")


# Rat_Manager.recruit takes the rat out of the cage (or frees it when the line is full).
func _on_count_changed(_total: int) -> void:
	if is_instance_valid(last_rat) and not last_rat.is_queued_for_deletion() and last_rat.get_parent() is Cage:
		return
	var manager := _manager()
	manager.rat_manager.count_changed.disconnect(_on_count_changed)
	manager.last_rat_joined = true
	manager.hud.say("Rat King", [
		"that makes a hundred. ok four-eyes, time for somethin BIG. [Q, Ratazord]"], false, "", "Final_Encounter_3")

extends Area3D
# The final zone cutscene. Walking up to the scientist: he gloats, then the last rat runs out
# from behind him and waits. The player has to use Follow to bring it over, which makes 100
# and unlocks Ratazord.
# Also restores the room on a return visit (rat already joined, scientist already gone).

const PEEK_SPOT := Vector3(4.4, 0.1, -15.8)  # beside the scientist, in view of the player

@export var last_rat: Rat

var _started := false


func _ready() -> void:
	var manager := _manager()
	if manager and manager.last_rat_joined and is_instance_valid(last_rat):
		last_rat.queue_free()
	if manager and manager.scientist_gone:
		for scientist in get_tree().get_nodes_in_group("scientist"):
			scientist.queue_free()
	body_entered.connect(_on_body_entered)


func _manager() -> Level_Manager:
	return get_tree().get_first_node_in_group("level_manager") as Level_Manager


func _on_body_entered(body: Node3D) -> void:
	var manager := _manager()
	if _started or not body.is_in_group("player") or manager == null or manager.last_rat_joined or manager.scientist_gone:
		return
	_started = true
	manager.hud.say("Scientist", [
		"STOP right there, K-1! nobody gets past ME. nobody touches the cheese!"], true, "", "Final_Encounter_1")
	if not is_instance_valid(last_rat):
		return
	last_rat.process_mode = Node.PROCESS_MODE_INHERIT
	await get_tree().create_timer(1.5).timeout
	if not is_instance_valid(last_rat):
		return
	last_rat.move_to(PEEK_SPOT)  # scurries out from behind his legs and waits there
	last_rat.make_wild()  # glows, and E or Follow recruits it like any free rat
	manager.rat_manager.count_changed.connect(_on_count_changed)
	manager.hud.say("Rat King", [
		"huh? one of my guys was hidin back there the whole time. c'mere, kid. [E]"], false, "", "Final_Encounter_2")


# Rat_Manager.recruit takes the rat out of "wild_rats" (or frees it when the line is full).
func _on_count_changed(_total: int) -> void:
	if is_instance_valid(last_rat) and last_rat.is_in_group("wild_rats"):
		return
	var manager := _manager()
	manager.rat_manager.count_changed.disconnect(_on_count_changed)
	manager.last_rat_joined = true
	manager.hud.say("Rat King", [
		"that makes a hundred. ok four-eyes, time for somethin BIG. [Q, Ratazord]"], false, "", "Final_Encounter_3")

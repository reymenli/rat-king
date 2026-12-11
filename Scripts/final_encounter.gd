extends Area3D
# The final zone's story beats. The two big cages (one at the start of the spike hallway, one at
# the end of the pit hall) hold the rats the wings did not. Once both are open the last rat is
# hiding behind the scientist: he gloats, the rat scurries out, and recruiting it makes 100 and
# unlocks Ratazord.
# Also restores the room on a return visit (rat already joined, scientist already gone).

@export var last_rat: Rat
## The last rat is Ratazord, so he is much bigger than the others until he joins.
@export var giant_scale := 3.0
## Where the last rat waits once it comes out from behind the scientist.
@export var peek_spot: Marker3D

var _gloated := false
var _rat_out := false


func _ready() -> void:
	var manager := _manager()
	if is_instance_valid(last_rat):
		last_rat.set_giant(giant_scale)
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
	if not body.is_in_group("player") or manager == null or manager.scientist_gone or _rat_out:
		return
	if manager.last_rat_joined:
		if not _gloated:
			_gloated = true
			manager.hud.say("Scientist", [
				"where did you get ALL those?! STAY BACK, K-1! i'll call security! i'll call EVERYONE!"], true, "", "Final_Encounter_Return")
		return
	var ready_to_go := manager.final_cages_open() and is_instance_valid(last_rat)
	if not _gloated:
		_gloated = true
		manager.hud.say("Scientist", [
			"STOP, K-1! that cheese MADE you! you want MORE?!"], true, "", "Final_Encounter_1")
	if ready_to_go:
		_bring_out_last_rat(manager)


# The rat scurries out from behind his legs and waits beside the player's side of the room.
func _bring_out_last_rat(manager: Level_Manager) -> void:
	_rat_out = true
	last_rat.process_mode = Node.PROCESS_MODE_INHERIT
	await get_tree().create_timer(1.5).timeout
	if not is_instance_valid(last_rat):
		return
	if peek_spot:
		last_rat.move_to(peek_spot.global_position)
	last_rat.make_wild()  # glows, and E or Follow recruits it like any free rat
	manager.rat_manager.count_changed.connect(_on_count_changed)
	manager.hud.say("Rat King", [
		"huh? one of my guys was hidin back there the whole time. c'mere, kid. [E]"], false, "", "Final_Encounter_2")
	manager.hud.say("Scientist", ["wh-- how long has THAT been back there?!"], false, "", "Final_Encounter_GiantRat")


# Rat_Manager.recruit takes the rat out of "wild_rats" (or frees it when the line is full).
func _on_count_changed(_total: int) -> void:
	if is_instance_valid(last_rat) and last_rat.is_in_group("wild_rats"):
		return
	var manager := _manager()
	manager.rat_manager.count_changed.disconnect(_on_count_changed)
	manager.last_rat_joined = true
	if is_instance_valid(last_rat) and not last_rat.is_queued_for_deletion():
		last_rat.set_giant(1.0)  # he joins the line at the size of everyone else
	var short := Rat_Manager.RATAZORD_RATS - manager.rat_manager.rat_total
	if short > 0:
		manager.rat_manager.add_to_bank(short)  # a wing rat was missed: the last one makes up the difference
	manager.hud.say("Rat King", [
		"that makes a hundred. ok four-eyes, time for somethin BIG. [Q, Ratazord]"], false, "", "Final_Encounter_3")

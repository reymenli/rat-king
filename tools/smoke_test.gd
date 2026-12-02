extends SceneTree
# Plays through the tutorial by script and checks each mechanic still works.
#
# NOTE: this depends on the current level layouts (hardcoded positions and node names). It will
# break once the levels are changed. Update or remove it then.
#
#   <godot> --headless --path . --script tools/smoke_test.gd
#
# Prints PASS / FAIL per step and exits with the number of failures.

var failures := 0
var manager: Level_Manager
var player: CharacterBody3D
var rat_manager: Rat_Manager


func _initialize() -> void:
	Engine.time_scale = 4.0  # run 4x faster...
	Engine.physics_ticks_per_second = 240  # ...with the same physics step as the real game
	manager = (load("res://Scenes/level_manager.tscn") as PackedScene).instantiate()
	root.add_child(manager)
	player = manager.player
	rat_manager = manager.rat_manager
	var hurts := [0]
	player.got_hurt.connect(func() -> void: hurts[0] += 1)
	await wait(1.0)
	var things := manager._level.get_node("Interactables")
	check(manager._level.name == "Tutorial", "tutorial is the first area")
	check(doors_closed(), "tutorial doors and gates start closed")
	var hud := manager.hud as HUD
	hud.say("Scientist", ["subject K-1 is OUT"], true, "cages")
	hud.say("Rat King", ["they caged my guys??"], true, "cages")
	check(hud.speaker_label.text == "Scientist" and hud._queue.size() == 1, "a trigger in the same room waits for the lines already playing")
	hud.say("Rat King", ["spikes"], true, "bridge")
	check(hud.line_label.get_parsed_text() == "spikes" and hud._queue.is_empty(), "a trigger in another room cuts in")
	hud._queue.clear()
	hud.dialogue.hide()
	check(player.is_on_floor(), "player lands on the floor")
	check(rat_manager.rat_total == 0, "player starts with no rats")

	# Esc pause menu: opens and pauses, Esc in Settings goes back, Esc again resumes
	var pause := manager.get_node("PauseLayer/PauseMenu") as Control
	await press_esc()
	check(pause.visible and paused, "Esc opens the pause menu and pauses")
	var f11 := InputEventKey.new()
	f11.keycode = KEY_F11
	f11.pressed = true
	Input.parse_input_event(f11)
	await process_frame
	await process_frame
	# only checks the key reached the menu, a headless run cannot show the window really changed
	check(pause.fullscreen.button_pressed, "F11 turns fullscreen on and ticks the checkbox")
	pause._show_settings(true)
	await press_esc()
	check(pause.visible and not pause.settings.visible, "Esc in Settings goes back to the pause buttons")
	await press_esc()
	check(not pause.visible and not paused, "Esc again resumes the game")

	# recruit the two free rats
	move_player(Vector3(4.5, 1, 3))
	await wait(0.3)
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	check(rat_manager.rat_total == 2, "Follow recruits the nearby free rats")

	# lever opens the first door
	var door1 := things.get_node("SlidingDoor")
	var lever := things.get_node("Lever") as Lever
	move_player(lever.global_position + Vector3(0, 0, 1.0))
	await wait(0.3)
	check(player.hovered == lever, "standing in the lever's trigger area offers the lever")
	move_player(lever.global_position + Vector3(0, 0, 3.0))
	await wait(0.3)
	check(player.hovered != lever, "outside the trigger area the lever is not offered")
	lever.interact(player)
	check(door1.is_open, "lever opens the door")

	# Go To puts two rats on the plate, which opens the second door
	move_player(Vector3(8, 1, 3))
	await wait(3.0)  # let the rats come through the opening door
	var plate := things.get_node("PressurePlate") as PressurePlate
	player.aim_point = plate.global_position
	rat_manager.command(Rat_Manager.COMMAND.MOVE_TO)
	await wait(6.0)
	check(plate.is_pressed(), "two rats sent with Go To press the plate")
	check(things.get_node("SlidingDoor2").is_open, "plate opens the door")

	# key, then cage
	move_player(Vector3(17, 1, 5))
	await wait(0.3)
	check(player.keys == 1, "walking over the key picks it up")
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	await wait(3.0)  # rats behind the closed door get pulled to the player
	check(not plate.is_pressed(), "plate releases when the rats leave")
	things.get_node("Cage").interact(player)
	await wait(3.0)
	check(player.keys == 0 and rat_manager.rat_total == 6, "cage uses the key and frees four rats")
	check(rat_manager.rats_out.size() == 5, "only five rats are out at once")
	check(rat_manager.rats_out.all(func(r: Rat) -> bool: return r.can_process()), "caged rats wake up when freed")

	# stack lifts the player
	move_player(Vector3(25, 1, 3))
	await wait(0.5)
	var before := player.global_position.y
	rat_manager.command(Rat_Manager.COMMAND.STACK)
	await wait(0.5)
	check(player.global_position.y > before + 0.8, "Stack lifts the player about 1 m")
	var top := player.global_position.y
	rat_manager.rat_total += 4  # enough rats for a second stack, so only the "on top of rats" rule can stop it
	rat_manager.rat_available += 4
	rat_manager.command(Rat_Manager.COMMAND.STACK)
	await wait(0.5)
	check(rat_manager.structures.size() == 1 and player.global_position.y < top + 0.3, "no stacking on top of a stack")
	rat_manager.rat_total -= 4
	rat_manager.rat_available -= 4
	move_player(Vector3(27.5, 3.2, 3))
	await wait(0.5)
	check(absf(player.global_position.y - 2.35) < 0.2, "the ledge holds the player")
	var button := things.get_node("Button") as TimedButton
	button.interact(player)
	check(things.get_node("SlidingDoor3").is_open, "button opens the timed door")
	await wait(13.0)
	check(not things.get_node("SlidingDoor3").is_open, "timed door closes again")

	# bridge carries the player over the spike pit
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	move_player(Vector3(24, 1, 9.5))
	player.camera_pivot.rotation.y = PI  # look +Z, towards the pit (structures follow the camera)
	await wait(0.5)
	var stayer: Rat = rat_manager.rats_out[-1]
	stayer.stay()
	var wheel := player.command_wheel as Command_Wheel
	rat_manager.command(Rat_Manager.COMMAND.BRIDGE)
	check(not wheel._is_enabled(2) and rat_manager.structures.is_empty() and is_instance_valid(stayer), "a rat on Stay is not used for a Bridge, and the wheel greys it out")
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	await wait(0.2)
	check(wheel._is_enabled(2), "Follow frees the rat and Bridge is available again")
	rat_manager.command(Rat_Manager.COMMAND.BRIDGE)
	check(rat_manager.structures.size() == 1, "Bridge builds with six rats")
	move_player(Vector3(24, 1, 12), false)
	await wait(0.5)
	check(absf(player.global_position.y - 0.85) < 0.15 and hurts[0] == 0, "player can stand on the bridge over the pit")
	move_player(Vector3(23, 1, 17.5))  # past the 6 m pit (z 10 to 16)
	await wait(0.5)
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	await wait(0.5)
	check(rat_manager.rats_out.size() == 5, "Follow releases the bridge and brings the rats back")

	# hazards
	var rat: Rat = rat_manager.rats_out[0]
	rat.global_position = Vector3(23, -0.7, 11)
	await wait(1.0)
	check(rat.state == Rat.State.FAINTED, "a rat faints on spikes")
	check(rat_manager.rat_total == 6, "the rat count does not drop while a rat is fainted")
	await wait(12.0)
	check(rat.state == Rat.State.FOLLOW and rat.global_position.distance_to(player.global_position) < 4.0, "the fainted rat rejoins the player")
	var safe := player.global_position
	move_player(Vector3(24, 0, 12), false)
	await wait(1.5)
	check(hurts[0] > 0 and player.global_position.distance_to(safe) < 1.0, "spikes send the player back to safe ground")

	# two-lock gate
	var plate2 := things.get_node("PressurePlate2") as PressurePlate
	player.aim_point = plate2.global_position
	rat_manager.command(Rat_Manager.COMMAND.MOVE_TO)
	await wait(5.0)
	var gate := things.get_node("Gate")
	if not plate2.is_pressed():
		for r in rat_manager.rats_out: print("  rat ", r.state, " ", r.global_position.snapped(Vector3.ONE * 0.1), " target ", plate2.global_position)
	check(plate2.is_pressed() and not gate.is_open, "plate alone does not open the gate")
	things.get_node("Lever2").interact(player)
	check(gate.is_open, "plate and lever together open the gate")

	# pipe to the hideout
	move_player(Vector3(24, 1, 24.5))
	await wait(0.5)
	check(manager._level.name == "Tutorial" and player.hovered is UseSpot, "standing in a tube offers it instead of taking you through")
	await use()
	await wait(1.0)
	check(manager._level.name == "Hideout", "pressing E in the tube leads to the hideout")
	check(rat_manager.rats_out[0].global_position.distance_to(player.global_position) < 3.0, "rats travel with the player")
	move_player(Vector3(7, 1, 1.5))
	await use()
	await wait(1.0)
	check(manager._level.name == "Hideout", "the final pipe is sealed")

	# zones: each exit pipe marks its zone done, both together unseal the final pipe
	for zone: Array in [["left_zone", Vector3(10.5, 1, -19), "left"], ["right_zone", Vector3(10.5, 1, -15), "right"]]:
		manager.go_to("res://Scenes/levels/%s.tscn" % zone[0])
		await wait(1.0)
		check(player.is_on_floor(), "%s loads and the player stands in it" % zone[0])
		check(doors_closed(), "%s doors start closed" % zone[0])
		var zone_lever := manager._level.get_node("Interactables/Lever") as Lever
		var front := zone_lever.global_position + zone_lever.global_basis.z
		move_player(Vector3(front.x, 2.4 if zone[2] == "left" else 0.9, front.z))
		await wait(0.5)
		check(player.hovered == zone_lever, "%s lever is usable from in front of it" % zone[0])
		move_player(zone[1])
		await use()
		await wait(1.0)
		check(manager._level.name == "Hideout" and manager.zones_done.has(zone[2]), "%s exit pipe returns to the hideout and marks the zone done" % zone[0])
		check((manager.hud as HUD).prompt.text == "", "%s tube's [E] prompt is gone after going through" % zone[0])
	move_player(Vector3(7, 1, 1.5))
	await use()
	await wait(1.0)
	check(manager._level.name == "FinalZone" and player.is_on_floor(), "the final pipe opens once both zones are done")

	# dialogue plays once per run, even after coming back to an area
	manager.go_to("res://Scenes/levels/hideout.tscn", "FromTutorial")
	await wait(0.2)
	check(manager.dialogue_seen.has("Hideout/SayHome") and manager._level.get_node_or_null("Triggers/SayHome") == null, "hideout lines do not replay on a second visit")

	# Settings skip button: 99 rats and straight to the final zone
	manager.skip_to_final()
	await wait(0.5)
	check(manager._level.name == "FinalZone" and rat_manager.rat_total >= 99, "skip to the cheese gives 99 rats and loads the final zone")

	# Vehicle: faster, can't be hurt by floor hazards, Follow gets off
	rat_manager.command(Rat_Manager.COMMAND.VEHICLE)
	var before_hurt := player.global_position
	player.hurt()
	check(player.in_vehicle and player.global_position == before_hurt, "Vehicle carries the player and floor hazards don't hurt")
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	check(not player.in_vehicle, "Follow gets off the Vehicle")

	# Giant Fist plays even with nothing to break
	var children_before := rat_manager.get_child_count()
	player.aim_collider = null
	player.aim_point = player.global_position + Vector3(0, 1, -30)
	rat_manager._fist()
	await wait(0.1)
	check(rat_manager.get_child_count() > children_before, "Giant Fist plays with no wall in front")
	await wait(1.0)

	# Giant Fist breaks the cracked wall into the hall
	var cracked := get_nodes_in_group("breakable").filter(func(n: Node) -> bool: return n.name != "GlassCase")
	check(cracked.size() == 2, "the final zone has two cracked walls")
	move_player(Vector3(3, 1, 2.5))
	await punch(cracked[0])
	check(not is_instance_valid(cracked[0]), "Giant Fist breaks the cracked wall")

	# the live floor hall: hurts on foot, not on the Vehicle
	var hurt_count: int = hurts[0]
	move_player(Vector3(3, 1, -5), false)
	await wait(0.5)
	check(hurts[0] > hurt_count, "the live floor hall hurts on foot")
	rat_manager.command(Rat_Manager.COMMAND.VEHICLE)
	hurt_count = hurts[0]
	move_player(Vector3(3, 1, -5), false)
	await wait(0.5)
	check(hurts[0] == hurt_count, "the Vehicle crosses the live floor")
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)  # get off in the middle of the live floor
	await wait(1.0)
	check(hurts[0] - hurt_count <= 2 and player.global_position.z > -2.0, "getting off on live floor sends the player back off it, not into a loop")
	rat_manager.command(Rat_Manager.COMMAND.VEHICLE)
	move_player(Vector3(3, 1, -10.5))
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	await punch(cracked[1])
	check(not is_instance_valid(cracked[1]), "Giant Fist breaks the second wall")

	# the scientist blocks the way, the last rat comes out from behind him and waits for Follow
	move_player(Vector3(3, 1, -13))
	await wait(5.0)
	check(rat_manager.rat_total == 99 and not manager.last_rat_joined, "the last rat waits beside the scientist until Follow")
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	await wait(0.5)
	check(rat_manager.rat_total == 100 and manager.last_rat_joined, "Follow brings the last rat over: 100 rats")
	move_player(Vector3(3, 1, -15), false)
	await wait(0.5)
	check(player.global_position.z > -16.5, "the scientist blocks the way to the cheese")

	# Ratazord smacks him out of the way
	rat_manager.command(Rat_Manager.COMMAND.RATAZORD)
	await wait(4.0)
	check(get_nodes_in_group("scientist").is_empty() and manager.scientist_gone, "Ratazord smacks the scientist out of the way")
	rat_manager.command(Rat_Manager.COMMAND.RATAZORD)
	await wait(0.5)
	check(rat_manager.get_children().any(func(n: Node) -> bool: return n is Node3D and n.top_level and n.scale.x > 1.0), "Ratazord can still be summoned after the scientist is gone")
	await wait(2.0)

	# take the cheese, bring it home, win (every time it's touched)
	move_player(Vector3(3, 1, -17.9))  # next to the glass case, inside the pickup area
	await wait(0.3)
	check(not manager.has_cheese, "the glass case keeps the cheese out of reach")
	var glass := manager._level.get_node("Geometry/CheeseCase/GlassCase") as Node3D
	await use()
	check(not manager.has_cheese, "E can't take the cheese through the glass")
	await punch(glass)
	check(not is_instance_valid(glass) and not manager.has_cheese, "Giant Fist shatters the glass case")
	await use()
	check(manager.has_cheese, "E takes the cheese once the glass is gone")
	manager.go_to("res://Scenes/levels/hideout.tscn", "FromTutorial")
	await wait(0.3)
	move_player(Vector3(7, 1, 8.1))  # inside the trophy trigger, just off the table
	await wait(0.3)
	check(not manager.won, "walking up to the cheese doesn't win by itself")
	(manager.hud as HUD).say("Rat King", ["a line in the way"], true)
	await use(false)
	check(not manager.won and not manager.hud.dialogue.visible, "E skips a dialogue line before it uses anything")
	await use()
	check(manager.won and paused, "the cheese on the hideout table shows the win screen")
	paused = false
	for node in manager.get_children():
		if node is CanvasLayer and node.get_script() == preload("res://Scripts/win_screen.gd"):
			node.queue_free()
	move_player(Vector3(7, 1, 11))
	await wait(0.3)
	move_player(Vector3(7, 1, 8.1))
	await use()
	check(paused, "touching the cheese again shows the win screen again")
	paused = false

	print("smoke test: %d failure(s)" % failures)
	quit(failures)


# Presses E. The dialogue box gets it first, as in the game (HUD._input runs before the
# player's input). Headless runs can't capture the mouse, which the player's own input needs,
# so the rest calls the hovered thing directly. With `clear_dialogue`, any line still showing
# is closed first.
func use(clear_dialogue := true) -> void:
	var hud := manager.hud as HUD
	if clear_dialogue:
		hud._queue.clear()
		hud.dialogue.hide()
	await wait(0.3)  # trigger areas need a few physics steps to see the player
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	var skipped := hud.dialogue.visible
	hud._input(e)
	if not skipped and is_instance_valid(player.hovered):
		player.hovered.interact(player)
	await wait(0.2)


func move_player(pos: Vector3, mark_safe := true) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	if mark_safe:
		player.reset_safe_spot()


func punch(wall: Node3D) -> void:
	player.aim_collider = wall.get_child(0)
	player.aim_point = wall.global_position + Vector3.UP
	rat_manager._fist()
	await wait(1.0)


func press_esc() -> void:
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	await process_frame


func wait(seconds: float) -> void:
	await create_timer(seconds, true, true).timeout


# Every door in the current level is shut: closed in code and its leaves really in the closed spot.
func doors_closed() -> bool:
	for door in manager._level.find_children("*", "Node3D", true, false):
		if not door.has_method("_all_satisfied"):
			continue
		if door.is_open:
			return false
		var left := door.find_child("Door_Leaf_L", true, false) as Node3D
		if left and absf(left.position.x + 0.3) > 0.01:
			return false
		var leaf := door.find_child("Gate_Leaf", true, false) as Node3D
		if leaf and leaf.position.y > 0.01:
			return false
	return true


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		failures += 1

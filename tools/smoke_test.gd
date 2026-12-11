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

	# Settings skip button: the 36 rats the wings give, straight to the final zone
	manager.skip_to_final()
	await wait(0.5)
	check(manager._level.name == "FinalZone" and rat_manager.rat_total >= 36, "skip to the cheese gives the wings' 36 rats and loads the final zone")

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
	cracked = cracked.filter(func(n: Node) -> bool: return n.name != "CrackedWall" and not n.name.begins_with("PitCrackedWall"))  # the chamber and the pit hall have their own, tested later
	check(cracked.size() == 1, "the final zone has one cracked wall at the hallway entrance")
	move_player(Vector3(3, 1, 2.5))
	await punch(cracked[0])
	check(not is_instance_valid(cracked[0]), "Giant Fist breaks the cracked wall")
	await wait(0.2)
	check(manager._level.get_node_or_null("Triggers/SayCrack") == null, "the cracked wall line does not wait to play about a wall that is already broken")

	# the spike hallway: spikes that stay up hurt on foot and on the Vehicle
	var hall := manager._level.get_node("Geometry/SpikeHallway") as SpikeHallway
	var hurt_count: int = hurts[0]
	move_player(Vector3(3, 1, -1))  # the near landing
	move_player(Vector3(9, 1, -13), false)  # col 7, row 6: a spike that stays up
	await wait(0.5)
	check(hurts[0] > hurt_count and player.global_position.z > -2.5, "the spike field hurts on foot and sends the player back to the landing")
	rat_manager.command(Rat_Manager.COMMAND.VEHICLE)
	check(rat_manager.rats_out.all(func(r: Rat) -> bool: return not r.visible), "the following rats hide while the Vehicle is out")
	hurt_count = hurts[0]
	move_player(Vector3(3, 1, -1))
	move_player(Vector3(9, 1, -13), false)
	await wait(0.5)
	check(hurts[0] > hurt_count and player.global_position.z > -2.5, "the spike field hurts on the Vehicle too")
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	check(rat_manager.rats_out.all(func(r: Rat) -> bool: return r.visible or r.state == Rat.State.FAINTED), "the rats come back when the player gets off")

	# the side path stays up until lever A, and lever B opens the door to the cheese
	var door := manager._level.get_node("Interactables/HallDoor") as Node
	var lever_a := manager._level.get_node("Interactables/LeverA") as Lever
	var lever_b := manager._level.get_node("Interactables/LeverB") as Lever
	hurt_count = hurts[0]
	move_player(Vector3(5, 1, -1))
	move_player(Vector3(9, 1, -23), false)  # a side path tile (col 7, row 11)
	await wait(0.5)
	check(hurts[0] > hurt_count, "the side path hurts until lever A is pulled")
	lever_a.interact(player)
	await wait(1.0)
	hurt_count = hurts[0]
	move_player(Vector3(9, 1, -23))
	await wait(0.5)
	check(hurts[0] == hurt_count, "lever A takes the side path down")
	check(not door.is_open, "the door is shut until lever B")
	lever_b.interact(player)
	await wait(0.5)
	check(door.is_open, "lever B opens the door")
	var cage := manager._level.get_node("Interactables/HallCage") as Cage
	var rats_before := rat_manager.rat_total
	cage.interact(player)  # no key yet
	check(player.keys == 0 and rat_manager.rat_total == rats_before, "the hallway cage needs a key")
	move_player(Vector3(10.7, 1, -23.6))  # the key, at the end of the side path
	await wait(0.3)
	check(player.keys == 1, "the key at the end of the side path is picked up")
	await cage.interact(player)
	await wait(1.5)
	check(rat_manager.rat_total == rats_before + 31 and player.keys == 0 and manager.opened_cages.has("hall"), "the key opens the hallway cage: its 31 rats join")

	await wait(11.0)  # rats that fainted following the player into the spikes rejoin

	# the near button starts a countdown, then the window sweeps. Pressing again starts over.
	var button_near := manager._level.get_node("Interactables/SweepButtonNear") as SweepButton
	var button_far := manager._level.get_node("Interactables/SweepButtonFar") as SweepButton
	check(hall.is_idle() and hall._ext[4 * 9 + 4] > 0.99, "the hallway rests with the path up until a button is pressed")
	button_near.interact(player)
	check(hall.countdown_left() > 2.0 and hall.window_state()[0] == 0, "pressing the near button starts a countdown")
	await wait(hall.countdown + 0.5)  # the window has just reached the first path tile (col 4, row 4)
	check(hall.window_state()[0] == 1 and hall._ext[4 * 9 + 4] < 0.5 and hall._ext[9 * 9 + 6] > 0.9, "after the countdown the window starts at the near end and the far path is still up")
	button_near.interact(player)
	check(hall.countdown_left() > 2.0 and hall.window_state()[0] == 0, "pressing again restarts the countdown")
	await wait(hall.countdown + 0.5)
	button_far.interact(player)
	await wait(hall.countdown + 0.5)
	check(hall.window_state()[0] == -1 and hall._ext[18 * 9 + 4] < 0.5, "the far button sends the window back from the far end of the path")
	var button_side := manager._level.get_node("Interactables/SweepButtonSide") as SweepButton
	button_side.interact(player)  # the way out of the side path pocket: a forward sweep from the side path's end
	check(hall.countdown_left() > 2.0 and button_side.direction == 1, "the button at the end of the side path starts a forward sweep")
	hall.start_sweep(1)  # leave it counting down, not sweeping, for the rest of the test
	await wait(0.1)

	# the chamber after the hallway: electric floor, a cracked wall hiding a plate, a door held open by rats
	var chamber_door := manager._level.get_node("Interactables/ChamberDoor") as Node
	var chamber_plate := manager._level.get_node("Interactables/ChamberPlate") as PressurePlate
	var cracked_wall := manager._level.get_node("Geometry/CrackedWall") as Node3D
	var chamber_top: Node3D = null
	for n in manager._level.get_node("Geometry").get_children():
		if n.get("break_with") != null and n.break_with == cracked_wall:
			chamber_top = n
	check(chamber_top != null, "a wall piece sits above the cracked wall to break with it")
	check(not chamber_door.is_open, "the chamber door is shut")
	hurt_count = hurts[0]
	move_player(Vector3(3, 1, -45))  # the hallway's last landing
	move_player(Vector3(3, 1, -50), false)
	await wait(0.5)
	check(hurts[0] > hurt_count, "the electric floor hurts on foot")
	rat_manager.command(Rat_Manager.COMMAND.VEHICLE)
	hurt_count = hurts[0]
	move_player(Vector3(3, 1, -50))
	await wait(0.5)
	check(hurts[0] == hurt_count and player.in_vehicle, "the Vehicle rolls over the electric floor")
	move_player(Vector3(3, 1, -56))  # across, in front of the cracked wall
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	await wait(1.0)
	await punch(cracked_wall)
	check(not is_instance_valid(cracked_wall), "Giant Fist breaks the cracked wall in front of the plate")
	check(manager._level.get_node_or_null("Triggers/SayAlcove") == null, "the plate hint does not play once the wall in front of it is broken")
	await wait(0.2)
	check(chamber_top == null or not is_instance_valid(chamber_top), "the wall piece above the cracked wall goes with it")
	await wait(2.0)  # the navmesh is rebaked without the wall
	player.aim_point = chamber_plate.global_position
	rat_manager.command(Rat_Manager.COMMAND.MOVE_TO)
	await wait(7.0)
	check(chamber_plate.is_pressed() and chamber_door.is_open, "rats sent onto the plate hold the chamber door open")
	hurt_count = hurts[0]
	# past the plate door: electric floor on the way west
	hurt_count = hurts[0]
	move_player(Vector3(-3, 1, -55))  # the plate alcove
	move_player(Vector3(-8, 1, -55), false)  # the electric corridor beyond the door
	await wait(0.5)
	check(hurts[0] > hurt_count, "the electric corridor past the plate door hurts on foot")
	rat_manager.command(Rat_Manager.COMMAND.VEHICLE)
	hurt_count = hurts[0]
	move_player(Vector3(-8, 1, -55))
	await wait(0.5)
	check(hurts[0] == hurt_count and player.in_vehicle, "the Vehicle rolls over the electric corridor")
	move_player(Vector3(-14, 1, -48))  # off the electric floor
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	await wait(1.0)

	# the west corridor: a cracked wall hides the key room, a Stack reaches the key
	var pit_wall := manager._level.get_node("Geometry/PitCrackedWall") as Node3D
	var pit_cage := manager._level.get_node("Interactables/PitCage") as Cage
	check(rat_manager.rat_total >= 67, "the wings and the hallway cage give at least 67 rats before the climb")
	pit_cage.interact(player)
	check(rat_manager.rat_total < 99 and not manager.opened_cages.has("pit"), "the second cage needs a key")
	move_player(Vector3(-14, 1, -47))
	await punch(pit_wall)
	check(not is_instance_valid(pit_wall), "Giant Fist breaks the cracked wall into the key room")
	await wait(2.0)  # the navmesh is rebaked without the wall
	var down := PhysicsRayQueryParameters3D.create(Vector3(-19, 4, -44.8), Vector3(-19, -0.5, -44.8), 1)
	var ledge_hit := player.get_world_3d().direct_space_state.intersect_ray(down)
	check(not ledge_hit.is_empty() and absf(ledge_hit.position.y - 1.5) < 0.3, "the key sits on a ledge about 1.5 m up")
	move_player(Vector3(-17.2, 1, -46))
	await wait(0.3)
	rat_manager.command(Rat_Manager.COMMAND.STACK)
	await wait(1.0)
	check(player.global_position.y > 1.5 and rat_manager.structures.size() == 1, "a Stack lifts the Rat King to ledge height")
	move_player((manager._level.get_node("Interactables/PitKey") as Node3D).global_position)
	await wait(0.3)
	check(player.keys == 1, "the key on the ledge is picked up")
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	await wait(1.0)

	# the staircase: two steps, each one reached with a Stack
	player.camera_pivot.rotation = Vector3(0, PI, 0)  # facing south, up the corridor
	var steps := [[-44.6, 1.5], [-38.6, 3.0]]  # where to stack, and how high the step is
	var base := 0.0
	for st in steps:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(-14, 5.5, st[0] + 1.2), Vector3(-14, -2, st[0] + 1.2), 1)
		var step_hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
		check(not step_hit.is_empty() and absf(step_hit.position.y - st[1]) < 0.1, "the step beyond z=%s is %s m up" % [st[0], st[1]])
		move_player(Vector3(-14, base + 0.9, st[0]))
		await wait(0.4)
		rat_manager.command(Rat_Manager.COMMAND.STACK)
		await wait(1.0)
		check(rat_manager.structures.size() == 1 and player.global_position.y - 0.85 > base + 0.9, "a Stack gets the Rat King up to the %s m step" % st[1])
		rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
		await wait(0.8)
		base = st[1]
	move_player(Vector3(-14, 3.0 + 0.9, -28))
	await wait(0.4)
	await pit_cage.interact(player)
	await wait(1.5)
	check(manager.opened_cages.has("pit") and manager.final_cages_open() and player.keys == 0, "the key opens the second cage at the top of the stairs")
	check(rat_manager.rat_total >= 99, "both cages together give 99 rats")

	# four Bridges in a row cross the gap and the spike hallway
	player.camera_pivot.rotation = Vector3(0, -PI / 2.0, 0)  # facing east
	move_player(Vector3(-12.4, 3.0 + 0.9, -19))
	await wait(0.4)
	hurt_count = hurts[0]
	for g in 4:
		var at_x := -12.4 + 6.8 * g
		if g > 0:
			move_player(Vector3(at_x, 3.0 + 0.9, -19), false)  # the far end of the last Bridge
			await wait(0.4)
		rat_manager.command(Rat_Manager.COMMAND.BRIDGE)
		await wait(1.2)
		check(rat_manager.structures.size() == g + 1, "Bridge %d of 4 is built" % (g + 1))
		move_player(Vector3(at_x + 3.5, 3.0 + 0.9, -19), false)  # mid bridge
		await wait(0.6)
		check(hurts[0] == hurt_count and player.global_position.y > 2.9, "Bridge %d holds the Rat King over the spikes" % (g + 1))
	move_player(Vector3(-12.4 + 6.8 * 4 - 0.3, 3.0 + 0.9, -19), false)
	await wait(0.5)
	check(player.global_position.x > 13.5 and player.is_on_floor(), "four Bridges reach the east platform")

	# the scientist blocks the way, the last rat comes out from behind him and waits for Follow
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	move_player(Vector3(17, 3.0 + 0.9, -19))
	await wait(5.0)
	var last_rat := manager._level.get_node("Rats/LastRat") as Rat
	check(last_rat.is_in_group("wild_rats") and not manager.last_rat_joined, "the last rat comes out from behind the scientist and waits")
	check(last_rat.visuals.scale.x > 2.0, "the last rat is Ratazord, so he is big")
	rat_manager.command(Rat_Manager.COMMAND.FOLLOW)
	await wait(0.5)
	check(rat_manager.rat_total >= 100 and manager.last_rat_joined, "Follow brings the last rat over: 100 rats")
	move_player(Vector3(18.4, 3.0 + 0.9, -19), false)
	await wait(0.5)
	check(player.global_position.x < 19.2, "the scientist blocks the way to the cheese")

	# Ratazord smacks him out of the way
	rat_manager.command(Rat_Manager.COMMAND.RATAZORD)
	await wait(4.0)
	check(get_nodes_in_group("scientist").is_empty() and manager.scientist_gone, "Ratazord smacks the scientist out of the way")
	rat_manager.command(Rat_Manager.COMMAND.RATAZORD)
	await wait(0.5)
	check(rat_manager.get_children().any(func(n: Node) -> bool: return n is Node3D and n.top_level and n.scale.x > 1.0), "Ratazord can still be summoned after the scientist is gone")
	await wait(2.0)

	# take the cheese, bring it home, win (every time it's touched)
	move_player(Vector3(22.1, 3.0 + 0.9, -19))  # next to the glass case, inside the pickup area
	await wait(0.3)
	check(not manager.has_cheese, "the glass case keeps the cheese out of reach")
	var glass := manager._level.get_node("Geometry/CheeseCase/GlassCase") as Node3D
	await use()
	check(not manager.has_cheese, "E can't take the cheese through the glass")
	await punch(glass)
	check(not is_instance_valid(glass) and not manager.has_cheese, "Giant Fist shatters the glass case")
	await use()
	check(manager.has_cheese, "E takes the cheese once the glass is gone")
	await wait(3.5)
	check(manager._level.name == "Hideout", "taking the cheese sends the player back to the hideout")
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
	rat_manager._trail.clear()  # a teleport leaves no walkable trail behind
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

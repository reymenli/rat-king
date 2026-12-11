extends Area3D
# The cheese in the final zone. Pressing E next to it takes it (Level_Manager.has_cheese) and it
# shows up on the hideout table (trophy_cheese.gd). It can't be taken while the glass case
# over it is still there (the Giant Fist breaks it).

const HOME_DELAY := 3.0  # seconds to read Rat King's line before heading home

@export var cheese: Node3D
@export var glass_case: Node3D

var _spot: UseSpot


func _ready() -> void:
	var manager := _manager()
	if manager and manager.has_cheese and cheese:
		cheese.hide()
	_spot = UseSpot.attach(self, "Take the cheese", _take)
	_spot.can_interact = manager != null and not manager.has_cheese and not is_instance_valid(glass_case)
	if glass_case:
		glass_case.connect("broken", func() -> void: _spot.can_interact = not _manager().has_cheese)


func _manager() -> Level_Manager:
	return get_tree().get_first_node_in_group("level_manager") as Level_Manager


func _take() -> void:
	var manager := _manager()
	manager.has_cheese = true
	_spot.can_interact = false
	if cheese:
		cheese.hide()
	manager.hud.say("Rat King", ["got it. GOT IT. back to the hideout, boys."], false, "", "Final_Cheese")
	await manager.get_tree().create_timer(HOME_DELAY).timeout
	if is_instance_valid(manager) and manager._level and manager._level.name == "FinalZone":
		manager.go_to.call_deferred("res://Scenes/levels/hideout.tscn", "FromFinal")  # deferred: the level is freed on the way out

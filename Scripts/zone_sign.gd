extends Label3D
# A tube sign in the hideout. Turns green with a "CLEARED" line once that area is done.

@export var zone := ""  # a Level_Manager.zones_done key, or "tutorial" / "cheese"


func _ready() -> void:
	var manager := get_tree().get_first_node_in_group("level_manager") as Level_Manager
	if manager == null:
		return
	var done := zone == "tutorial" or manager.zones_done.has(zone) or (zone == "cheese" and manager.has_cheese)
	if done:
		text += "\nCLEARED"
		modulate = Color(0.45, 1.0, 0.45)

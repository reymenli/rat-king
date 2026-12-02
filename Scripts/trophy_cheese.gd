extends Area3D
# The cheese on the hideout table. It appears once the player has taken it in the final zone.
# Pressing E at it shows the win screen, every time, so the player can keep playing or leave.

@export var cheese: Node3D


func _ready() -> void:
	var manager := get_tree().get_first_node_in_group("level_manager") as Level_Manager
	var home := manager != null and manager.has_cheese
	if cheese:
		cheese.visible = home
	UseSpot.attach(self, "Admire the cheese", _win).can_interact = home


func _win() -> void:
	var manager := get_tree().get_first_node_in_group("level_manager") as Level_Manager
	manager.won = true
	manager.show_win()

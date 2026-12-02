class_name UseSpot
extends Interactable
# An "[E]" prompt for an Area3D that does something when used: a tube, the cheese.
# The area adds one as a child with attach(); the player has to stand inside the area to use it.

var on_use: Callable


static func attach(area: Area3D, prompt: String, action: Callable) -> UseSpot:
	var spot := UseSpot.new()
	spot.prompt_text = prompt
	spot.trigger = area
	spot.on_use = action
	area.add_child(spot)
	return spot


func interact(_player: CharacterBody3D) -> void:
	on_use.call()

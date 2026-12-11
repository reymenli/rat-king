extends Area3D
# Plays its lines in the dialogue box the first time the player walks through it.
# Walking into a new one cuts off lines still playing from another room.
# Played triggers are remembered on the Level_Manager, so coming back to an area doesn't replay them.

@export var speaker := "Rat King"
@export var lines: PackedStringArray
## Triggers with the same room name don't cut each other off. Leave empty for a trigger
## that should cut in on anything still playing.
@export var room := ""
## Optional. The line is about this node (a wall to break, say). Once it is gone the trigger goes
## with it, so the line never plays about something that is already done.
@export var unless_broken: Node
## Optional. Plays this recording (name in assets/sfx/VoiceOvers, no _1 or .ogg) instead of the
## one named after the trigger, so a line can reuse a clip recorded for another room.
@export var voice := ""


func _ready() -> void:
	if _key() in _seen():
		queue_free()
		return
	if unless_broken:
		unless_broken.tree_exited.connect(queue_free)
	body_entered.connect(_on_body_entered)


func _key() -> String:
	return "%s/%s" % [owner.name if owner else "", name]


func _seen() -> Dictionary:
	var manager := get_tree().get_first_node_in_group("level_manager")
	return manager.dialogue_seen if manager else {}


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_seen()[_key()] = true
		(get_tree().get_first_node_in_group("hud") as HUD).say(speaker, lines, true, room, voice if voice != "" else "%s_%s" % [owner.name if owner else "", name])
		queue_free()

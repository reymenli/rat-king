extends Area3D
# A sewage pipe mouth. Standing in it and pressing E takes the player (and the rats) to another area.

@export_file("*.tscn") var target_level: String
@export var target_spawn := "PlayerSpawn"  # name of a Marker3D in the target level
## Zone that counts as finished once the player leaves through this pipe.
@export var completes_zone := ""
## Zones that must be finished before this pipe opens.
@export var requires_zones: PackedStringArray
@export var sealed_line := "locked up tight. gotta clear the left and right wings first."


func _ready() -> void:
	UseSpot.attach(self, "Go through the tube", _travel)


func _travel() -> void:
	var manager := get_tree().get_first_node_in_group("level_manager") as Level_Manager
	for zone in requires_zones:
		if not manager.zones_done.has(zone):
			manager.hud.say("Rat King", [sealed_line], false, "", "Hideout_SealedPipe")
			return
	if completes_zone != "":
		manager.zones_done[completes_zone] = true
	manager.pipe_sfx.play()
	manager.go_to.call_deferred(target_level, target_spawn)  # deferred: the level is freed on the way out

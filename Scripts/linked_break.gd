extends Node3D
# Disappears together with another node. For a wall piece stacked above a breakable wall: without
# it, the upper piece's dark bottom trim hangs in the opening once the lower piece is broken.

@export var break_with: Node


func _ready() -> void:
	if break_with:
		break_with.tree_exiting.connect(queue_free)

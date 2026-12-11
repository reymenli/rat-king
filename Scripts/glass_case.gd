extends Node3D
# The glass case over the cheese in the final zone. It's "breakable": the Giant Fist shatters it.
# Gone for good once the cheese has been taken.

signal broken

const SIZE := Vector3(1.3, 0.75, 1.3)
const SHATTER_SFX := preload("res://assets/sfx/InteractableSFX/GlassBreakSFX.ogg")


func _ready() -> void:
	var manager := get_tree().get_first_node_in_group("level_manager") as Level_Manager
	if manager and manager.has_cheese:
		queue_free()


# Called by the Giant Fist. Throws a few glass shards outward, then removes the case.
func shatter() -> void:
	var material := ($Glass as MeshInstance3D).mesh.surface_get_material(0)
	for i in 16:
		var shard := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(randf_range(0.12, 0.3), randf_range(0.12, 0.3))
		quad.material = material
		shard.mesh = quad
		shard.top_level = true
		add_sibling(shard)
		var local := Vector3(randf_range(-0.5, 0.5) * SIZE.x, randf_range(0.0, SIZE.y), randf_range(-0.5, 0.5) * SIZE.z)
		shard.global_position = global_position + local
		shard.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var out := Vector3(local.x, 0.0, local.z).normalized() * randf_range(1.0, 2.2) + Vector3.UP * randf_range(-0.2, 0.6)
		var tween := shard.create_tween().set_parallel()
		tween.tween_property(shard, "global_position", shard.global_position + out - Vector3.UP * 0.6, 0.6).set_ease(Tween.EASE_OUT)
		tween.tween_property(shard, "rotation", shard.rotation + Vector3(4, 3, 2), 0.6)
		tween.tween_property(shard, "scale", Vector3.ZERO, 0.6).set_ease(Tween.EASE_IN)
		tween.chain().tween_callback(shard.queue_free)
	# the case frees itself right away, so the sound lives on its own player
	var sfx := AudioStreamPlayer.new()
	sfx.stream = SHATTER_SFX
	sfx.bus = &"SFX"
	sfx.finished.connect(sfx.queue_free)
	add_sibling(sfx)
	sfx.play()
	queue_free()
	broken.emit()

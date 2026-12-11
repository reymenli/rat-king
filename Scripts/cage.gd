class_name Cage
extends Interactable
# Holds rats until the player opens it with a key. Rat children of this node are the prisoners.
# A big cage can also hold a whole crowd: `crowd_rats` is only for show, `bank_rats` is how many
# rats join the player's count when it opens.
signal opened

@onready var cage_open_sfx: AudioStreamPlayer3D = $CageOpenSFX
#https://pixabay.com/sound-effects/opening-metal-door-199581/

@export_group("Nodes")
@export var animation_player: AnimationPlayer

@export_group("Crowd")
## Rats added to the count when the cage opens, on top of any Rat children.
@export var bank_rats := 0
## Rat models packed into the cage for show. They scatter when it opens.
@export var crowd_rats := 0
## Remembered on the Level_Manager, so the cage stays open (and gone) when the area is revisited.
## Leave empty for a cage that resets.
@export var cage_id := &""

var _crowd: Node3D


func _ready() -> void:
	super()
	prompt_text = "Open cage"
	var manager := get_tree().get_first_node_in_group("level_manager") as Level_Manager
	if cage_id != &"" and manager and manager.opened_cages.has(cage_id):
		queue_free()
		return
	_fill_crowd()


func get_prompt(player: CharacterBody3D) -> String:
	return prompt_text if player.keys > 0 else "Needs a key"


func interact(player: CharacterBody3D) -> void:
	if player.keys < 1:
		return
	player.keys -= 1
	can_interact = false
	cage_open_sfx.play()
	animation_player.play("Unlock")
	animation_player.queue("Open")
	await animation_player.animation_finished  # the lock drops first, then the rats are let out
	var manager := get_tree().get_first_node_in_group("rat_manager") as Rat_Manager
	for child in get_children():
		if child is Rat:
			child.global_position = global_position + global_basis.z * 1.3  # just outside the door
			manager.recruit(child)
	if bank_rats > 0:
		manager.add_to_bank(bank_rats)
	_scatter_crowd()
	var level_manager := get_tree().get_first_node_in_group("level_manager") as Level_Manager
	if cage_id != &"" and level_manager:
		level_manager.opened_cages[cage_id] = true
	opened.emit()


# The crowd is a child at the cage's own scale (undone per axis), so a tall or wide cage does not stretch
# its rats. Rats are scattered through the whole inside, floor to roof, in random poses, so a tall cage
# reads as packed full. They are frozen in an idle pose and cast no shadows. Every rat is a skinned model,
# so keep `crowd_rats` modest: a few dozen per cage.
func _fill_crowd() -> void:
	if crowd_rats <= 0:
		return
	_crowd = Node3D.new()
	_crowd.scale = Vector3.ONE / scale
	add_child(_crowd)
	var low := 0.06 * scale.y
	var high := maxf(0.88 * scale.y - 0.2, low)  # the roof is 0.9 up before scaling, a rat is about 0.2 tall
	var layers: Array[int] = []
	for i in crowd_rats:
		layers.append(i)
	layers.shuffle()  # so the height of a rat has nothing to do with where it sits on the floor
	for i in crowd_rats:
		var rat := Rat_Structure.RAT_MODELS[i % Rat_Structure.RAT_MODELS.size()].instantiate() as Node3D
		_crowd.add_child(rat)
		var t: float = (layers[i] + randf()) / crowd_rats
		rat.position = Vector3(
			randf_range(-0.5, 0.5) * scale.x,
			lerpf(low, high, t),
			randf_range(-0.5, 0.5) * scale.z)
		rat.rotation = Vector3(randf_range(-0.35, 0.35), randf() * TAU, randf_range(-0.35, 0.35))
		var anim := rat.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if anim and anim.has_animation("Idle"):
			anim.play("Idle")
			anim.seek(randf() * anim.get_animation("Idle").length, true)
			anim.pause()
		for mesh in rat.find_children("*", "GeometryInstance3D", true, false):
			(mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # shadows are the costly part


func _scatter_crowd() -> void:
	if _crowd == null:
		return
	for rat: Node3D in _crowd.get_children():
		var tween := create_tween()
		tween.tween_interval(randf() * 0.6)
		tween.tween_property(rat, "scale", Vector3.ZERO, 0.35)
	await get_tree().create_timer(1.2).timeout
	if is_instance_valid(_crowd):
		_crowd.queue_free()

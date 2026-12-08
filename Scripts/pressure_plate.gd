class_name PressurePlate
extends Node3D

signal pressed
signal released

@export_group("Nodes")
@export var pressed_sound: AudioStreamPlayer3D
@export var unpressed_sound: AudioStreamPlayer3D
@export var animation_player: AnimationPlayer
@export var area: Area3D

@export_group("Plate Settings")
@export var rats_needed: int = 1

# The model has up to five dots on its rim (Dot_1 to Dot_5). One shows per rat needed, and one lights per rat on the plate.
const DOT_SPACING := 0.085
const DOT_OFF := Color(0.02, 0.2, 0.28)
const DOT_ON := Color(1.0, 0.75, 0.2)
const DOT_DONE := Color(0.25, 1.0, 0.5)

var bodies_on_plate := 0
var _dots: Array[MeshInstance3D] = []
var _dot_materials := {}  # Color -> material, so lighting a dot does not make a new one each time

func _ready() -> void:
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	for node in find_children("Dot_*", "MeshInstance3D", true, false):
		_dots.append(node as MeshInstance3D)
	_dots.sort_custom(func(a: Node, b: Node) -> bool: return a.name < b.name)
	var shown := mini(rats_needed, _dots.size())
	for i in _dots.size():
		_dots[i].visible = i < shown
		_dots[i].position.x = (i - (shown - 1) / 2.0) * DOT_SPACING  # keep the shown dots centered
	animation_player.play("Release")
	_update_dots()

func is_pressed() -> bool:
	return bodies_on_plate >= rats_needed

func _is_valid(body: Node3D) -> bool:
	return body.is_in_group("rats")

func _update_dots() -> void:
	for i in _dots.size():
		var color := DOT_OFF
		if i < bodies_on_plate:
			color = DOT_DONE if is_pressed() else DOT_ON
		if not _dot_materials.has(color):
			var material := StandardMaterial3D.new()
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.albedo_color = color
			_dot_materials[color] = material
		_dots[i].material_override = _dot_materials[color]

func _on_body_entered(body: Node3D) -> void:
	if not _is_valid(body):
		return

	bodies_on_plate += 1
	_update_dots()
	if bodies_on_plate == rats_needed:
		animation_player.play("Press")
		pressed_sound.play()
		pressed.emit()


func _on_body_exited(body: Node3D) -> void:
	if not _is_valid(body):
		return

	bodies_on_plate -= 1
	_update_dots()
	if bodies_on_plate == rats_needed - 1:
		animation_player.play("Release")
		unpressed_sound.play()
		released.emit()

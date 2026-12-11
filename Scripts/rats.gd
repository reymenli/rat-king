class_name Rat
extends CharacterBody3D

signal state_changed(new_state: int)

@onready var navigation_agent_3d: NavigationAgent3D = $NavigationAgent3D
@onready var visuals: Node3D = $Visuals
@onready var collision_shape_3d: CollisionShape3D = $CollisionShape3D
@onready var animation_player: AnimationPlayer = $Visuals/SK_Rat_E/AnimationPlayer

var _follow_player: Node3D

var speed = 5.5  # a little faster than the player, so the line can keep up
var turn_speed = 10.0
const FOLLOW_DISTANCE := 1.0
var follow_distance := FOLLOW_DISTANCE  # how close to its target a following rat stops
const ARRIVE_DISTANCE := 0.3  # how close counts as "there" for Go To
const STUCK_TIME := 1.0  # seconds of getting nowhere before the rat gives up
const REJOIN_DELAY := 10.0  # seconds a fainted rat is gone for
const WILD_LOOK_RANGE := 6.0  # a wild rat turns to face the player within this many metres
const IDLE_DELAY := 0.15  # a rat keeps running through stops shorter than this, so stop and go does not restart the clip

enum State {
	FOLLOW,
	STAY,
	MOVE_TO,
	FAINTED
}

var state: State = State.STAY

var _marker: Label3D  # yellow arrow over the head while the rat is tagged
var line_heading := Vector3.ZERO  # which way the line runs at this rat's spot, set by Rat_Manager
var recruit_spot: UseSpot
var _hulls: Array[MeshInstance3D] = []  # outline copies of the rat's meshes, only while it is wild
static var _smooth_meshes := {}  # source mesh -> copy with smoothed normals, shared by every rat  # the "[E] Recruit" prompt, only while the rat is wild

var _giant := 1.0  # see set_giant

var riding := false  # the player is on the Rat Car, so this rat is part of it and hidden

var _steering := false  # true on frames where the rat is trying to get somewhere
var _stuck_time := 0.0
var _still_time := IDLE_DELAY  # how long the rat has been standing still


func _ready() -> void:
	if is_in_group("wild_rats"):  # placed free in a level
		make_wild()


# Scales the whole rat: the model, the body that blocks the way and the Recruit prompt. Used for the rat
# that turns out to be Ratazord. A scaled CharacterBody3D is unreliable, so only its parts are scaled.
func set_giant(factor: float) -> void:
	var ratio := factor / _giant
	_giant = factor
	visuals.scale = Vector3.ONE * factor
	var body := $CollisionShape3D as CollisionShape3D
	body.scale *= ratio
	body.position *= ratio
	if recruit_spot:
		recruit_spot.scale = Vector3.ONE * factor


# A wild rat gets a green cartoon outline and can be recruited with E. recruit() makes it tame again.
func make_wild() -> void:
	add_to_group("wild_rats")
	var outline := StandardMaterial3D.new()
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.cull_mode = BaseMaterial3D.CULL_FRONT  # only the swollen back of the rat shows, as a rim
	outline.grow = true
	outline.grow_amount = 0.025
	outline.albedo_color = Color(0.25, 1.0, 0.5)
	for mesh in visuals.find_children("*", "MeshInstance3D", true, false):
		var source := mesh as MeshInstance3D
		var hull := MeshInstance3D.new()
		hull.mesh = _smoothed(source.mesh)
		hull.material_override = outline
		hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		source.get_parent().add_child(hull)  # a sibling, so the skeleton path is the same
		hull.skin = source.skin
		hull.skeleton = source.skeleton
		_hulls.append(hull)
	recruit_spot = UseSpot.new()
	recruit_spot.prompt_text = "Recruit"
	recruit_spot.highlight_enabled = false  # the rat already has an outline, and hover would clear it
	recruit_spot.on_use = func() -> void:
		(get_tree().get_first_node_in_group("rat_manager") as Rat_Manager).recruit(self)
	recruit_spot.scale = Vector3.ONE * _giant
	add_child(recruit_spot)


func make_tame() -> void:
	remove_from_group("wild_rats")
	for hull in _hulls:
		hull.queue_free()
	_hulls.clear()
	if recruit_spot:
		recruit_spot.queue_free()
		recruit_spot = null


# The rat's faces have separate normals, so growing along them tears the outline into shards.
# A copy where every vertex at the same spot shares one averaged normal grows as one piece.
static func _smoothed(source: Mesh) -> ArrayMesh:
	if _smooth_meshes.has(source):
		return _smooth_meshes[source]
	var smooth := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var summed := {}
		for i in points.size():
			var key := points[i].snapped(Vector3.ONE * 0.0001)
			summed[key] = summed.get(key, Vector3.ZERO) + normals[i]
		for i in points.size():
			normals[i] = (summed[points[i].snapped(Vector3.ONE * 0.0001)] as Vector3).normalized()
		arrays[Mesh.ARRAY_NORMAL] = normals
		smooth.add_surface_from_arrays(source.surface_get_primitive_type(surface), arrays, [], {}, source.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	_smooth_meshes[source] = smooth
	return smooth


func set_selected(value: bool) -> void:
	if _marker == null:
		_marker = Label3D.new()
		_marker.text = "▼"
		_marker.font_size = 64
		_marker.outline_size = 12
		_marker.modulate = Color(1.0, 0.82, 0.25)
		_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_marker.no_depth_test = true
		_marker.position.y = 0.55
		add_child(_marker)
	_marker.visible = value

func _physics_process(delta: float) -> void:
	if state == State.FAINTED or riding:
		return
	if not is_on_floor():
		velocity += get_gravity() * delta

	if state == State.MOVE_TO:
		_process_move_to()
	elif state == State.FOLLOW:
		_process_follow()
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	var moving := Vector2(velocity.x, velocity.z).length() > 0.1
	_still_time = 0.0 if moving else _still_time + delta
	animation_player.play("Run" if _still_time < IDLE_DELAY else "Idle")
	var before := global_position
	move_and_slide()
	_face_velocity(delta)
	_check_stuck(global_position.distance_to(before) / delta, delta)

# A rat that wants to move but cannot (closed door, ledge, pit, another rat in the way)
# stops if it was sent somewhere, or pops up next to the player if it was following.
func _check_stuck(real_speed: float, delta: float) -> void:
	_stuck_time = _stuck_time + delta if (_steering and real_speed < speed * 0.3) else 0.0
	_steering = false
	if _stuck_time < STUCK_TIME:
		return
	_stuck_time = 0.0
	if state == State.MOVE_TO:
		_set_state(State.STAY)
	elif state == State.FOLLOW:
		global_position = _beside_player()

# Next to the player themselves. Not next to the rat's spot in the line: that spot can be on the
# trail the player left over spikes or an electric floor.
func _beside_player() -> Vector3:
	var manager := get_tree().get_first_node_in_group("rat_manager") as Rat_Manager
	if manager:
		return manager._beside_player()
	return _follow_player.global_position + Vector3(randf_range(-0.6, 0.6), 0.2, randf_range(-0.6, 0.6))

func move_to(position: Vector3) -> void:
	if state == State.FAINTED:
		return
	navigation_agent_3d.target_position = position
	_set_state(State.MOVE_TO)

func stay() -> void:
	if state == State.FAINTED:
		return
	_set_state(State.STAY)

func follow(target: Node3D, distance := FOLLOW_DISTANCE) -> void:
	_follow_player = target # The player, or the rat's spot in the line behind the player.
	follow_distance = distance
	if state == State.FAINTED:
		return
	_set_state(State.FOLLOW)

# While the player rides the Rat Car, following rats are part of it: hidden and out of the world.
# Getting off puts them back next to the player.
func set_riding(value: bool) -> void:
	if riding == value:
		return
	riding = value
	if state == State.FAINTED:
		return  # the rejoin code reads `riding` when the rat comes back
	collision_shape_3d.disabled = value
	visible = not value
	velocity = Vector3.ZERO
	if not value and is_instance_valid(_follow_player):
		global_position = _beside_player()


# Called by hazards. The rat faints, poofs away, and comes back next to the player later.
func faint() -> void:
	if state == State.FAINTED:
		return
	_set_state(State.FAINTED)
	velocity = Vector3.ZERO
	animation_player.play("Faint")
	await animation_player.animation_finished
	hide()
	collision_shape_3d.disabled = true  # also takes the rat off any pressure plate
	await get_tree().create_timer(REJOIN_DELAY, false).timeout
	if is_instance_valid(_follow_player):
		global_position = _beside_player()
	# Let physics see the new position first, or the hazard catches the rat again at the old one.
	await get_tree().physics_frame
	await get_tree().physics_frame
	collision_shape_3d.disabled = riding
	visible = not riding
	_set_state(State.FOLLOW if is_instance_valid(_follow_player) else State.STAY)

func _process_move_to() -> void:
	var to_target := navigation_agent_3d.target_position - global_position
	to_target.y = 0.0
	if to_target.length() < ARRIVE_DISTANCE:
		velocity.x = 0.0
		velocity.z = 0.0
		_set_state(State.STAY)
	elif navigation_agent_3d.is_navigation_finished():
		_steer(to_target)  # the path ends a little short, so walk the last bit in a straight line
	else:
		_steer_along_path()

func _process_follow() -> void:
	if not is_instance_valid(_follow_player):
		_set_state(State.STAY)
		return

	navigation_agent_3d.target_position = _follow_player.global_position

	var to_target := _follow_player.global_position - global_position
	to_target.y = 0.0
	# So rats keep a distance away when following player
	if to_target.length() < follow_distance or navigation_agent_3d.is_navigation_finished():
		velocity.x = 0.0
		velocity.z = 0.0
		_steering = to_target.length() > maxf(follow_distance, FOLLOW_DISTANCE) * 3.0  # the path ended but the target is still far away
		return

	_steer_along_path()

func _steer_along_path() -> void:
	var next_path = navigation_agent_3d.get_next_path_position()
	_steer(next_path - global_position) # Where we want to go Minus where we are right now in a 3d vector.

func _steer(direction: Vector3) -> void:
	direction.y = 0.0
	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	_steering = true

func _face_velocity(delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() < 0.1: # Not moving a lot
		if state == State.FOLLOW:
			_face_line(delta)  # a waiting follower faces the way the line runs, not a sideways heading
		elif recruit_spot:
			_face_player(delta, WILD_LOOK_RANGE)  # a wild rat notices the player
		return
	_turn_to(atan2(flat.x, flat.z), delta)


func _face_line(delta: float) -> void:
	if Vector2(line_heading.x, line_heading.z).length() > 0.05:
		_turn_to(atan2(line_heading.x, line_heading.z), delta)
	else:
		_face_player(delta)  # the trail is too short to have a direction yet


func _face_player(delta: float, max_distance := INF) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var to_player := player.global_position - global_position
	var flat := Vector2(to_player.x, to_player.z).length()
	if flat > 0.1 and flat <= max_distance:
		_turn_to(atan2(to_player.x, to_player.z), delta)


func _turn_to(angle: float, delta: float) -> void:
	angle -= global_rotation.y  # placed rats can be rotated in the level, the angle is in world space
	visuals.rotation.y = lerp_angle(visuals.rotation.y, angle, turn_speed * delta)
	collision_shape_3d.rotation.y = lerp_angle(collision_shape_3d.rotation.y, angle, turn_speed * delta)

func _set_state(new_state: State) -> void:
	if state == new_state:
		return

	state = new_state
	state_changed.emit(state)

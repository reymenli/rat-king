@tool
class_name SpikeHallway
extends Node3D
# A long hallway of spikes built from a text grid, with one timed path through it.
#
#   '.'  plain floor, no spikes (the landings at each end, a lever's tile)
#   '#'  spikes that stay up
#   'M'  the main path. Up until a button starts a sweep: a safe window then travels down the
#        path (or back along it) and spikes rise again behind it
#   'S'  the side path. Up until the side lever is pulled, then down for good
#
# Row 0 is the near end, rows run away from the player (local -Z). Column 0 is local +X = 0.
# The node's origin is the near-left corner of the grid.
#
# The spikes are two MultiMeshes and the damage is one pass per physics frame, so 400 tiles cost
# about the same as a handful of Hazard nodes. The model is the same one spikes.tscn uses.

signal built
## The countdown ran out and the window starts moving. direction is 1 away from the start, -1 back.
signal sweep_started(direction: int)

const TILE := 2.0
const SPIKE_MODEL := preload("res://assets/models/environment/lab/hazards/SM_Spikes_Anim.glb")
const FLOOR_MODEL := preload("res://assets/models/environment/lab/architecture/floors/SM_Floor_2x2.glb")
const WALL_MODEL := preload("res://assets/models/environment/lab/architecture/walls/SM_Wall_2x3.glb")
const CEILING_MODEL := preload("res://assets/models/environment/lab/architecture/ceilings/SM_Ceiling_2x2.glb")
const LIGHT_MODEL := preload("res://assets/models/environment/lab/lighting/SM_Light_Fluorescent_1.2m.glb")
const WALL_HEIGHT := 3.0
const CONE_DROP := 0.34  # how far the cones sink into the base when retracted
const TILE_HALF := 0.95  # spikes.tscn hurts inside a 1.9 square on a 2 m tile
const BODY_RADIUS := 0.25
const SAFE_RADIUS := 0.6  # the player never saves a safe spot this close to a spike tile
const HURT_HEIGHT := 0.5  # feet above this are over the spikes (a jump)

enum Kind { PLAIN, FIELD, PATH, SIDE }
enum Mode { IDLE, COUNTDOWN, SWEEP }

@export_multiline var layout: PackedStringArray = []:
	set(value):
		layout = value
		_refresh_preview()

@export_group("Sweep")
## How fast the safe window moves down the path, in m/s. Keep it between the player's walking
## speed and the Rat Car's, so riding keeps up and walking falls out of the window.
@export var sweep_speed := 7.5
## How long the safe window is, in tiles.
@export var window_tiles := 3.0
## Seconds between a button press and the window starting to move.
@export var countdown := 3.0
## A tile finishes rising this long after the window's tail leaves it.
@export var rise_time := 0.33
## A tile finishes dropping this long before the window's head reaches it.
@export var drop_time := 0.25
## Spikes only hurt once they have risen this far (0 to 1). A short warning on the way up.
@export_range(0.0, 1.0) var hurt_height := 0.5

@export_group("Switches")
## Pulling it takes the side path down. Pulling it back puts the side path back up.
@export var side_lever: Lever

@export_group("Room")
@export var build_shell := true:
	set(value):
		build_shell = value
		_refresh_preview()
## Turn off to look into the hallway from above. Hides the ceiling and the light fixtures, the lights still work.
@export var show_ceiling := true:
	set(value):
		show_ceiling = value
		_refresh_preview()
@export var wall_layers := 3:
	set(value):
		wall_layers = value
		_refresh_preview()
## Rows with a doorway through both side walls, and which wall layers are left out there
## (0 is the lowest). The level builds the floor that leads to it.
@export var opening_rows: PackedInt32Array = []:
	set(value):
		opening_rows = value
		_refresh_preview()
@export var opening_layers: PackedInt32Array = []:
	set(value):
		opening_layers = value
		_refresh_preview()
## Columns where the level supplies its own wall, so the shell leaves a gap.
@export var start_open_cols: PackedInt32Array = []:
	set(value):
		start_open_cols = value
		_refresh_preview()
@export var end_open_cols: PackedInt32Array = []:
	set(value):
		end_open_cols = value
		_refresh_preview()
@export var light_every := 6:  # rows between lights
	set(value):
		light_every = value
		_refresh_preview()
@export var rebake_navigation := true

var _w := 0
var _h := 0
var _kind := PackedInt32Array()
var _path_index := PackedInt32Array()  # position along the main path, -1 off it
var _ext := PackedFloat32Array()  # how far the spikes are up: 0 retracted, 1 fully up
var _slot := PackedInt32Array()  # which MultiMesh instance a spike tile is
var _dynamic := PackedInt32Array()  # tiles whose spikes move
var _path_len := 0
var _cones: MultiMesh
var _mode := Mode.IDLE
var _direction := 1
var _clock := 0.0  # seconds into the countdown, or into the sweep
var _side_on := true


# In the editor the hallway is only a preview: tiles, floor and walls, no sweep, damage or navmesh.
# The generated nodes have no owner, so they are never saved into the scene.
func _refresh_preview() -> void:
	if Engine.is_editor_hint() and is_inside_tree():
		_build_preview()


func _build_preview() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_reset()
	_parse()
	_build_spikes()
	if build_shell:
		_build_shell()
	for tile in _kind.size():
		if _kind[tile] != Kind.PLAIN:
			_ext[tile] = 1.0
	_update_spikes(0.0, true)


func _reset() -> void:
	_w = 0
	_h = 0
	_kind = PackedInt32Array()
	_path_index = PackedInt32Array()
	_ext = PackedFloat32Array()
	_slot = PackedInt32Array()
	_dynamic = PackedInt32Array()
	_path_len = 0


func _ready() -> void:
	if Engine.is_editor_hint():
		_build_preview()
		return
	_parse()
	_build_spikes()
	if build_shell:
		_build_shell()
	if side_lever:
		side_lever.turned_on.connect(func() -> void: _side_on = false)
		side_lever.turned_off.connect(func() -> void: _side_on = true)
		_side_on = not side_lever.is_on()
	add_to_group("hazards")
	for tile in _kind.size():
		if _kind[tile] != Kind.PLAIN:
			_ext[tile] = 1.0
	_update_spikes(0.0, true)
	built.emit()
	if rebake_navigation:
		_rebake_navigation()
		# A smashed wall opens the way, so rats need a navmesh without it.
		for wall in get_tree().get_nodes_in_group("breakable"):
			if wall.is_ancestor_of(self) or not get_parent().is_ancestor_of(wall):
				continue
			wall.tree_exited.connect(_rebake_navigation, CONNECT_ONE_SHOT)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_advance(delta)
	_update_spikes(delta, false)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and _hits(player, BODY_RADIUS, hurt_height, HURT_HEIGHT):
		player.hurt(false)  # the Rat Car does not protect from spikes
	var manager := get_tree().get_first_node_in_group("rat_manager") as Rat_Manager
	var rats: Array = get_tree().get_nodes_in_group("wild_rats")
	if manager:
		rats = rats + manager.rats_out
	for rat: Rat in rats:
		if is_instance_valid(rat) and rat.state != Rat.State.FAINTED and not rat.riding \
				and _hits(rat, BODY_RADIUS, hurt_height, HURT_HEIGHT):
			rat.faint()


# True while the body stands on or next to a spike tile, risen or not. The player uses this to
# keep "safe ground" off tiles that look harmless now and will not be later.
func overlaps_body(body: Node3D) -> bool:
	return _hits(body, SAFE_RADIUS, 0.0, 1.0)


# Start a sweep from a button. direction 1 runs away from the start, -1 comes back along the path.
# Pressing again, even mid-sweep, resets everything to up and counts down again.
func start_sweep(direction: int) -> void:
	_direction = 1 if direction >= 0 else -1
	_mode = Mode.COUNTDOWN
	_clock = 0.0


# Seconds until the window starts moving, 0 when there is no countdown running.
func countdown_left() -> float:
	return maxf(countdown - _clock, 0.0) if _mode == Mode.COUNTDOWN else 0.0


func is_idle() -> bool:
	return _mode == Mode.IDLE


# Where the safe window is right now: [direction, head position in metres along the path].
# Direction is 1 going away from the start, -1 coming back, 0 when there is no window.
func window_state() -> Array:
	if _mode != Mode.SWEEP:
		return [0, 0.0]
	return [_direction, -sweep_speed * drop_time + sweep_speed * _clock]


func _sweep_duration() -> float:
	return (_path_len * TILE + window_tiles * TILE) / sweep_speed + rise_time + drop_time


func _advance(delta: float) -> void:
	if _mode == Mode.IDLE:
		return
	_clock += delta
	if _mode == Mode.COUNTDOWN and _clock >= countdown:
		_mode = Mode.SWEEP
		_clock = 0.0
		sweep_started.emit(_direction)
	elif _mode == Mode.SWEEP and _clock >= _sweep_duration():
		_mode = Mode.IDLE


func _parse() -> void:
	_h = layout.size()
	for row in layout:
		_w = maxi(_w, row.length())
	var count := _w * _h
	_kind.resize(count)
	_path_index.resize(count)
	_ext.resize(count)
	_slot.resize(count)
	_path_index.fill(-1)
	_slot.fill(-1)
	var start := -1
	for r in _h:
		for c in _w:
			var ch := layout[r][c] if c < layout[r].length() else "."
			var kind: int = {"#": Kind.FIELD, "M": Kind.PATH, "S": Kind.SIDE}.get(ch, Kind.PLAIN)
			_kind[r * _w + c] = kind
			if kind == Kind.PATH and start < 0:
				start = r * _w + c
			if kind == Kind.PATH or kind == Kind.SIDE:
				_dynamic.append(r * _w + c)
	# Number the path tiles by walking outwards from the first one.
	if start >= 0:
		var queue := [start]
		_path_index[start] = 0
		while not queue.is_empty():
			var tile: int = queue.pop_front()
			var c := tile % _w
			var r := tile / _w
			for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nc: int = c + step.x
				var nr: int = r + step.y
				if nc < 0 or nr < 0 or nc >= _w or nr >= _h:
					continue
				var next := nr * _w + nc
				if _kind[next] == Kind.PATH and _path_index[next] < 0:
					_path_index[next] = _path_index[tile] + 1
					queue.append(next)
		for tile in _kind.size():
			if _kind[tile] == Kind.PATH:
				if _path_index[tile] < 0:
					push_warning("SpikeHallway: path tile at column %d, row %d is not connected to the start of the path." % [tile % _w, tile / _w])
				else:
					_path_len = maxi(_path_len, _path_index[tile] + 1)


func _centre(tile: int) -> Vector3:
	return Vector3((tile % _w) * TILE + TILE * 0.5, 0.0, -((tile / _w) * TILE + TILE * 0.5))


func _build_spikes() -> void:
	var model := SPIKE_MODEL.instantiate()
	var base_mesh := (model.find_child("Spikes_Base", true, false) as MeshInstance3D).mesh
	var cone_mesh := (model.find_child("Spikes_Cones", true, false) as MeshInstance3D).mesh
	model.free()
	var tiles: Array[int] = []
	for tile in _kind.size():
		if _kind[tile] == Kind.PLAIN:
			add_child(_place(FLOOR_MODEL, _centre(tile)))
		else:
			_slot[tile] = tiles.size()
			tiles.append(tile)
	var bases := _make_multimesh(base_mesh, tiles.size())
	_cones = _make_multimesh(cone_mesh, tiles.size())
	for i in tiles.size():
		bases.set_instance_transform(i, Transform3D(Basis.IDENTITY, _centre(tiles[i])))
		_cones.set_instance_transform(i, Transform3D(Basis.IDENTITY, _centre(tiles[i])))  # up
	# One solid floor under every spike tile, top at y = 0 like the other floors.
	var floor_body := StaticBody3D.new()
	floor_body.name = "SpikeFloor"
	add_child(floor_body)
	var shape := BoxShape3D.new()
	shape.size = Vector3(TILE, 0.22, TILE)
	for tile in tiles:
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = _centre(tile) + Vector3(0.0, -0.11, 0.0)
		floor_body.add_child(collider)
	if not Engine.is_editor_hint():
		_add_nav_obstacles(tiles)


# Spike tiles are solid floor to the navigation bake, so rats would path straight over them.
# One obstacle per run of tiles in a row cuts them out of the navmesh.
func _add_nav_obstacles(tiles: Array) -> void:
	var by_row := {}
	for tile in tiles:
		var row: int = tile / _w
		if not by_row.has(row):
			by_row[row] = []
		by_row[row].append(tile % _w)
	for row in by_row:
		var columns: Array = by_row[row]
		columns.sort()
		var start: int = columns[0]
		for i in columns.size():
			var last_in_run: bool = i == columns.size() - 1 or columns[i + 1] != columns[i] + 1
			if not last_in_run:
				continue
			var obstacle := NavigationObstacle3D.new()
			obstacle.affect_navigation_mesh = true
			obstacle.carve_navigation_mesh = true
			obstacle.avoidance_enabled = false
			obstacle.height = 2.0
			obstacle.position = _centre(row * _w + start) - Vector3(TILE * 0.5, 0.0, -TILE * 0.5)
			var width: float = TILE * (columns[i] - start + 1)
			var depth: float = TILE
			obstacle.vertices = PackedVector3Array([
				Vector3(0.0, 0.0, 0.0), Vector3(width, 0.0, 0.0),
				Vector3(width, 0.0, -depth), Vector3(0.0, 0.0, -depth)])
			add_child(obstacle)
			if i + 1 < columns.size():
				start = columns[i + 1]


func _make_multimesh(mesh: Mesh, count: int) -> MultiMesh:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = count
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	add_child(instance)
	return multimesh


func _place(model: PackedScene, position: Vector3, yaw := 0.0) -> Node3D:
	var node := model.instantiate() as Node3D
	node.transform = Transform3D(Basis(Vector3.UP, yaw), position)
	return node


func _build_shell() -> void:
	var shell := Node3D.new()
	shell.name = "Shell"
	add_child(shell)
	var ceiling_y := wall_layers * WALL_HEIGHT
	for r in _h:
		var z := -(r * TILE + TILE * 0.5)
		for layer in wall_layers:
			if r in opening_rows and layer in opening_layers:
				continue
			var y := layer * WALL_HEIGHT
			shell.add_child(_place(WALL_MODEL, Vector3(0.0, y, z), PI * 0.5))
			shell.add_child(_place(WALL_MODEL, Vector3(_w * TILE, y, z), PI * 0.5))
		for c in _w if show_ceiling else 0:
			shell.add_child(_place(CEILING_MODEL, Vector3(c * TILE + TILE * 0.5, ceiling_y, z)))
	for c in _w:
		var x := c * TILE + TILE * 0.5
		for layer in wall_layers:
			if c not in start_open_cols:
				shell.add_child(_place(WALL_MODEL, Vector3(x, layer * WALL_HEIGHT, 0.0)))
			if c not in end_open_cols:
				shell.add_child(_place(WALL_MODEL, Vector3(x, layer * WALL_HEIGHT, -_h * TILE)))
	for r in range(light_every / 2, _h, light_every):
		var z := -(r * TILE + TILE * 0.5)
		for fraction in [1.0 / 6.0, 0.5, 5.0 / 6.0]:
			var x: float = _w * TILE * fraction
			if show_ceiling:
				shell.add_child(_place(LIGHT_MODEL, Vector3(x, ceiling_y, z)))
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(x, ceiling_y - 2.5, z)
			lamp.light_color = Color(0.9, 0.96, 1.0)
			lamp.light_energy = 2.5
			lamp.omni_range = 16.0
			shell.add_child(lamp)


# How far up each moving tile's spikes are, and the damage that follows from it.
func _update_spikes(delta: float, force: bool) -> void:
	var window := window_state()
	var direction: int = window[0]
	var head: float = window[1]
	var length := window_tiles * TILE
	for tile in _dynamic:
		var target := 1.0
		if _kind[tile] == Kind.SIDE:
			target = 1.0 if _side_on else 0.0
			target = move_toward(_ext[tile], target, delta / rise_time)
		elif direction != 0:
			var index: int = _path_index[tile]
			if direction < 0:
				index = _path_len - 1 - index
			var near := index * TILE
			var ahead := clampf((near - head) / (sweep_speed * drop_time), 0.0, 1.0)
			var behind := clampf((head - length - (near + TILE)) / (sweep_speed * rise_time), 0.0, 1.0)
			target = maxf(ahead, behind)
		else:
			target = move_toward(_ext[tile], 1.0, delta / rise_time)  # no window: everything comes up
		if force or absf(target - _ext[tile]) > 0.0001:
			_ext[tile] = target
			_cones.set_instance_transform(_slot[tile], Transform3D(Basis.IDENTITY, _centre(tile) + Vector3(0.0, (target - 1.0) * CONE_DROP, 0.0)))


# Is the body over a spike tile whose spikes are risen at least `min_up`?
func _hits(body: Node3D, radius: float, min_up: float, max_height: float) -> bool:
	var p := to_local(body.global_position)
	var feet := p.y + _feet_offset(body)
	if feet > max_height or feet < -2.0:
		return false
	var first_col := maxi(floori((p.x - radius) / TILE), 0)
	var last_col := mini(floori((p.x + radius) / TILE), _w - 1)
	var first_row := maxi(floori((-p.z - radius) / TILE), 0)
	var last_row := mini(floori((-p.z + radius) / TILE), _h - 1)
	for r in range(first_row, last_row + 1):
		for c in range(first_col, last_col + 1):
			var tile := r * _w + c
			if _kind[tile] == Kind.PLAIN or _ext[tile] < min_up:
				continue
			var centre := _centre(tile)
			if absf(p.x - centre.x) < TILE_HALF + radius and absf(-p.z + centre.z) < TILE_HALF + radius:
				return true
	return false


# How far the body's lowest point is from its origin (negative). The player's origin is the
# middle of its capsule, a rat's is near the floor.
func _feet_offset(body: Node3D) -> float:
	var node := body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if node == null or node.shape == null:
		return 0.0
	var half := 0.0
	if node.shape is CapsuleShape3D:
		half = (node.shape as CapsuleShape3D).height * 0.5
	elif node.shape is BoxShape3D:
		half = (node.shape as BoxShape3D).size.y * 0.5
	elif node.shape is SphereShape3D:
		half = (node.shape as SphereShape3D).radius
	return node.position.y - half


func _rebake_navigation() -> void:
	if not is_inside_tree():
		return  # the level is being unloaded
	# Wait for the level's physics bodies to register, or the bake can miss geometry and the
	# navigation server can keep the scene's old mesh.
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var region: Node = get_parent()
	while region and not region is NavigationRegion3D:
		region = region.get_parent()
	if region:
		var nav := region as NavigationRegion3D
		# Bake into a copy: the scene's own mesh resource is shared by every instance of the level.
		if nav.navigation_mesh:
			nav.navigation_mesh = nav.navigation_mesh.duplicate() as NavigationMesh
		nav.bake_navigation_mesh(false)

extends Control
# Title screen: Play, Settings (volume and the controls list) and Exit.
# With pause_menu on, the same menu is the in-game pause menu: Esc opens and closes it over the
# frozen game, and it adds Resume and Main Menu.

const GAME := "res://Scenes/level_manager.tscn"
const TITLE := "res://Scenes/main_menu.tscn"
const CONTROLS := """WASD  move        Space  jump
Mouse  look        Right click (hold)  aim        Scroll  zoom
E  interact        V  first person
Hold Q  command wheel: move onto a slice and let go to pick it.
Let go in the middle, or right click, to cancel.
Aim at one rat to command only that rat, or left click rats to tag a group.
Esc  pause menu        F11  fullscreen"""

@export var pause_menu := false

@onready var main_buttons: Control = $Center/Rows/Main
@onready var settings: Control = $Center/Rows/Settings
@onready var volume: HSlider = $Center/Rows/Settings/Volume
@onready var play: Button = $Center/Rows/Main/Play
@onready var to_title: Button = $Center/Rows/Main/MainMenu
@onready var fullscreen: CheckBox = $Center/Rows/Settings/Fullscreen


func _ready() -> void:
	$Center/Rows/Settings/Controls.text = CONTROLS
	volume.value = db_to_linear(AudioServer.get_bus_volume_db(0)) * 100.0
	volume.value_changed.connect(func(v: float) -> void: AudioServer.set_bus_volume_db(0, linear_to_db(v / 100.0)))
	fullscreen.toggled.connect(_set_fullscreen)
	$Center/Rows/Main/Settings.pressed.connect(_show_settings.bind(true))
	$Center/Rows/Main/Exit.pressed.connect(get_tree().quit)
	$Center/Rows/Settings/Back.pressed.connect(_show_settings.bind(false))
	to_title.visible = pause_menu
	$Center/Rows/Settings/SkipToFinal.visible = pause_menu  # only makes sense in a running game
	$Center/Rows/Settings/SkipToFinal.pressed.connect(_skip_to_final)
	if pause_menu:
		process_mode = Node.PROCESS_MODE_ALWAYS  # keeps working while the game is paused
		$Background.color.a = 0.6  # dim the game instead of hiding it
		play.text = "Resume"
		$Center/Rows/Main/Exit.text = "Quit Game"
		play.pressed.connect(_set_paused.bind(false))
		to_title.pressed.connect(_go_to_title)
		hide()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		play.pressed.connect(func() -> void: get_tree().change_scene_to_file(GAME))
		_show_settings(false)


# F11 works on the title screen and, through the pause menu instance, anywhere in the game.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		get_viewport().set_input_as_handled()
		_set_fullscreen(not _is_fullscreen())


func _is_fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


func _set_fullscreen(value: bool) -> void:
	if value != _is_fullscreen():
		get_window().mode = Window.MODE_FULLSCREEN if value else Window.MODE_WINDOWED
	fullscreen.set_pressed_no_signal(value)


func _unhandled_input(event: InputEvent) -> void:
	if not pause_menu or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if visible and settings.visible:
		_show_settings(false)  # Esc in Settings goes back a page first
	elif visible:
		_set_paused(false)
	elif not get_tree().paused:  # the command wheel also pauses, leave that alone
		_set_paused(true)


func _set_paused(value: bool) -> void:
	visible = value
	get_tree().paused = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	if value:
		_show_settings(false)


func _skip_to_final() -> void:
	_set_paused(false)
	(get_tree().get_first_node_in_group("level_manager") as Level_Manager).skip_to_final()


func _go_to_title() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE)


func _show_settings(value: bool) -> void:
	fullscreen.set_pressed_no_signal(_is_fullscreen())  # may have changed from another menu
	settings.visible = value
	main_buttons.visible = not value
	$Center/Rows/Title.visible = not value  # the controls list needs the room
	(volume if value else play).grab_focus()

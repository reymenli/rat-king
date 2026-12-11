class_name HUD
extends CanvasLayer
# Crosshair, rat and key counters, the "E" prompt and the dialogue box.

const SPEAKER_COLORS := {"Rat King": Color(1.0, 0.82, 0.25), "Scientist": Color(0.45, 0.85, 1.0)}
const PORTRAITS := {
	"Rat King": preload("res://assets/ui/portraits/rat_king.png"),
	"Scientist": preload("res://assets/ui/portraits/scientist.png"),
}

@onready var crosshair: ColorRect = $Crosshair
@onready var rat_count: Label = $RatCount
@onready var key_count: Label = $KeyCount
@onready var prompt: Label = $Prompt
@onready var flash: ColorRect = $Flash
@onready var dialogue: Control = $Dialogue
@onready var speaker_label: Label = $Dialogue/Margin/Cols/Rows/Speaker
@onready var line_label: RichTextLabel = $Dialogue/Margin/Cols/Rows/Line
@onready var portrait: TextureRect = $Dialogue/Margin/Cols/Portrait

var _player: CharacterBody3D
var _hint := RegEx.create_from_string("\\[([^\\]]+)\\]")  # a control hint like [Q, Follow]
const HINT_COLOR := Color(0.62, 0.95, 0.75)
var _queue: Array = []  # [speaker, text] pairs waiting to be shown
var _room := ""  # room of the trigger whose lines are playing
var _voice_player := AudioStreamPlayer.new()
const VOICE_DIR := "res://assets/sfx/VoiceOvers/"


func _ready() -> void:
	add_to_group("hud")
	_voice_player.bus = &"Voice"
	add_child(_voice_player)
	dialogue.hide()
	_player = get_tree().get_first_node_in_group("player")
	var rats := get_tree().get_first_node_in_group("rat_manager") as Rat_Manager
	rats.count_changed.connect(func(_total: int) -> void: _show_rats(rats.rat_available, rats.rat_total))
	rats.selection_changed.connect(func(n: int) -> void:
		_selected = n
		_show_rats(rats.rat_available, rats.rat_total))
	_show_rats(rats.rat_available, rats.rat_total)
	_player.keys_changed.connect(_show_keys)
	_show_keys(_player.keys)
	_player.hover_changed.connect(_show_prompt)
	_show_prompt(null)
	_player.got_hurt.connect(_flash_red)


var _selected := 0

func _show_rats(available: int, total: int) -> void:
	rat_count.text = "%d" % available +  " / %d" % total + ("  (%d tagged)" % _selected if _selected > 0 else "")


func _show_keys(count: int) -> void:
	key_count.text = "x%d" % count


func _show_prompt(target: Interactable) -> void:
	prompt.text = ("[E]  " + target.get_prompt(_player)) if target else ""


func _flash_red() -> void:
	flash.color.a = 0.45
	create_tween().tween_property(flash, "color:a", 0.0, 0.5)


# Shows lines in the dialogue box. The game keeps running while they show.
# `interrupt` (used by location triggers) drops whatever is still playing, so the lines
# always match where the player is, unless what's playing came from the same `room`:
# lines from one room always finish. Otherwise new lines queue after the current ones.
# `voice` names the recordings in assets/audio/voice/: line 2 plays "<voice>_2.ogg", or
# "<voice>.ogg" if there is no numbered file. A line with no recording shows silently.
func say(speaker: String, lines: PackedStringArray, interrupt := false, room := "", voice := "") -> void:
	var same_room := room != "" and room == _room and dialogue.visible
	var cut := interrupt and not same_room
	if cut:
		_queue.clear()
	_room = room
	for i in lines.size():
		_queue.append([speaker, lines[i], [] if voice == "" else ["%s_%d" % [voice, i + 1], voice]])
	if cut or not dialogue.visible:
		_next_line()


# E (the interact key) or Enter skips to the next line (later it will also cut the voice
# line). This runs before the player's input, so while a line is showing E skips it instead
# of using whatever is in front of the player.
func _input(event: InputEvent) -> void:
	if not dialogue.visible or event.is_echo() or not event.is_pressed():
		return
	var key := event as InputEventKey
	var enter := key != null and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER)
	if not enter and not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	_next_line()


func _next_line() -> void:
	_voice_player.stop()  # skipping or cutting in also cuts the voice
	if _queue.is_empty():
		dialogue.hide()
		return
	var entry: Array = _queue.pop_front()
	speaker_label.text = entry[0]
	var color: Color = SPEAKER_COLORS.get(entry[0], Color.WHITE)
	speaker_label.modulate = color
	portrait.texture = PORTRAITS.get(entry[0])
	line_label.text = _format_line(entry[1])  # the whole line at once, no typing effect
	dialogue.show()
	for voice_name: String in entry[2]:
		var path := VOICE_DIR + voice_name + ".ogg"
		if ResourceLoader.exists(path):
			_voice_player.stream = load(path)
			_voice_player.play(0.6)
			break


# Control hints written in [brackets] go on their own row below the spoken words, smaller,
# italic and in a different colour, so they don't read as dialogue (voice lines leave them out).
func _format_line(text: String) -> String:
	var hints := PackedStringArray()
	for found in _hint.search_all(text):
		hints.append(found.get_string(1))
	var spoken := _hint.sub(text, "", true).strip_edges().replace("[", "[lb]")
	if hints.is_empty():
		return spoken
	return "%s\n[font_size=17][i][color=#%s][lb]%s[rb][/color][/i][/font_size]" % [spoken, HINT_COLOR.to_html(false), "[rb]   [lb]".join(hints)]


func _process(_delta: float) -> void:
	var on_target: bool = _player.aimed_rat() != null or is_instance_valid(_player.hovered)
	crosshair.color = Color(1.0, 0.82, 0.25) if on_target else Color.WHITE

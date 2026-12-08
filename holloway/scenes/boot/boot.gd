extends Control
## Boot: what runs before the title.
##   1. The content card on black, 4 s (any key or click skips).
##   2. First launch only: the brightness screen (BrightnessScreen).
##   3. The title.

const CARD_TEXT := "contains blood, violence, death, a child in danger and loud sounds.\nplay with headphones, in the dark."
const CARD_TIME := 4.0
const TITLE_SCENE := "res://scenes/title/title.tscn"

var stage := "card"           # card -> brightness -> title (tests read this)
var _card: Label
var _card_t := 0.0
var _skip := false
var _brightness: BrightnessScreen


func _ready() -> void:
	# The window says the game's name from data/names.json (project.godot's
	# config/name matches it, for the editor and exports).
	DisplayServer.window_set_title(Names.of("game"))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_card = Label.new()
	_card.text = CARD_TEXT
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# VT323 at 20 (art pass 2): a narrow column, so the long first line wraps
	# after "sounds," instead of running edge to edge.
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.offset_left = 140.0
	_card.offset_right = -140.0
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	GameFonts.use_text(_card, GameFonts.TEXT_SIZE)
	_card.add_theme_constant_override("line_spacing", 2)
	_card.add_theme_color_override("font_color", Color(0.72, 0.71, 0.68))
	_card.modulate.a = 0.0
	add_child(_card)


func _process(delta: float) -> void:
	if stage != "card":
		return
	_card_t += delta
	# In over 0.4 s, out over the last 0.4 s.
	_card.modulate.a = clampf(minf(_card_t / 0.4, (CARD_TIME - _card_t) / 0.4), 0.0, 1.0)
	if _card_t >= CARD_TIME or _skip:
		_after_card()


func _input(event: InputEvent) -> void:
	if stage != "card":
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
			or (event is InputEventMouseButton and event.pressed) \
			or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		_skip = true
		get_viewport().set_input_as_handled()


func _after_card() -> void:
	_card.visible = false
	if Settings.brightness_set:
		_go_title()
		return
	stage = "brightness"
	_brightness = BrightnessScreen.new()
	add_child(_brightness)
	_brightness.done.connect(_go_title)
	_brightness.open()


func _go_title() -> void:
	stage = "title"
	get_tree().change_scene_to_file.call_deferred(TITLE_SCENE if ResourceLoader.exists(TITLE_SCENE) else "res://scenes/main.tscn")

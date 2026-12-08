class_name CaptionDisplay
extends Control
## Film subtitles: bottom-centre, PixelifySans 11 (22 with large text),
## lowercase, the speaker's name tinted: "you: turn that off."
## CaptionManager decides what and when; this fades each line in and out.

const FADE_IN := 0.2
const FADE_OUT := 0.3
const WIDTH := 460.0
const BOTTOM := 30.0
const TEXT_COL := Color(0.86, 0.84, 0.80)

var _label: RichTextLabel
var _alpha := 0.0
var _target := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.fit_content = true
	_label.scroll_active = false
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_constant_override("outline_size", 2)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_color_override("default_color", TEXT_COL)
	add_child(_label)
	_apply_size()
	Settings.changed.connect(func(k: String): if k == "text_size": _apply_size())
	CaptionManager.line_shown.connect(_on_line)
	CaptionManager.line_hidden.connect(func(): _target = 0.0)
	modulate.a = 0.0


func _apply_size() -> void:
	var fs := GameFonts.DISPLAY_BIG if Settings.text_size == "large" else GameFonts.DISPLAY_SIZE
	GameFonts.use_display(_label, fs)
	_layout()


func _layout() -> void:
	_label.size = Vector2(WIDTH, 0)
	_label.position = Vector2((640.0 - WIDTH) * 0.5, 360.0 - BOTTOM - _label.get_content_height())


func _on_line(_id: String, speaker: String, color: Color, text: String, _duration: float) -> void:
	var line := text
	if speaker != "":
		line = "[color=#%s]%s:[/color] %s" % [color.to_html(false), speaker, text]
	_label.text = "[center]%s[/center]" % line
	_layout.call_deferred()
	_target = 1.0


func _process(delta: float) -> void:
	var rate := 1.0 / (FADE_IN if _target > _alpha else FADE_OUT)
	_alpha = move_toward(_alpha, _target, rate * delta)
	modulate.a = _alpha


## For tests / screenshots.
func current_text() -> String:
	return _label.get_parsed_text() if _alpha > 0.0 else ""

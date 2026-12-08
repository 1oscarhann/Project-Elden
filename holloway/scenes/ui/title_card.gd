class_name TitleCard
extends Control
## A chapter title card: black screen, white pixel text.
##     chapter one
##     jamie
## covered: the screen is fully black (Main loads the area behind it).
## finished: the card has faded off and play can begin.

signal covered
signal finished

const TEXT_IN := 0.9
const HOLD := 2.4
const TEXT_OUT := 0.7
const BLACK_OUT := 1.3

var _bg: ColorRect
var _heading: Label
var _title: Label
var showing := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_bg = ColorRect.new()
	_bg.color = Color.BLACK
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_heading = _make(GameFonts.DISPLAY_SIZE, Color(0.62, 0.61, 0.58), 158.0)
	_title = _make(GameFonts.DISPLAY_BIG, Color(0.95, 0.94, 0.91), 172.0)


func _make(fs: int, col: Color, y: float) -> Label:
	var l := Label.new()
	GameFonts.use_display(l, fs)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(640, 30)
	l.modulate.a = 0.0
	add_child(l)
	return l


## Black now; the text fades up, holds, goes; then the black lifts (unless
## `lift` is false: the end of the prologue stays black).
func play(heading: String, title: String, lift := true, hold := HOLD) -> void:
	showing = true
	visible = true
	_bg.modulate.a = 1.0
	_heading.text = Names.fill(heading)
	_title.text = Names.fill(title)
	_heading.modulate.a = 0.0
	_title.modulate.a = 0.0
	covered.emit.call_deferred()
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(_heading, "modulate:a", 1.0, TEXT_IN)
	tw.parallel().tween_property(_title, "modulate:a", 1.0, TEXT_IN).set_delay(0.35)
	tw.tween_interval(hold)
	tw.tween_property(_heading, "modulate:a", 0.0, TEXT_OUT)
	tw.parallel().tween_property(_title, "modulate:a", 0.0, TEXT_OUT)
	if lift:
		tw.tween_property(_bg, "modulate:a", 0.0, BLACK_OUT)
	tw.tween_callback(func():
		visible = false
		showing = false
		finished.emit())

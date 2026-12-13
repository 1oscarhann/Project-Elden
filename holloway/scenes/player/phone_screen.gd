class_name PhoneScreen
extends Node2D
## Your phone, held up: a small pixel handset in the bottom-right corner
## (screen space, under the post FX so it gets the grain). There's no HUD;
## this is the only thing that shows, and only while the phone is up.
##
## States: "off" (slid away), "ready" (mum, and the call button: offered,
## waiting for you), "calling" (mum, dots), "connected" (mum, the call
## timer), "ended", "dead" (a black screen and a faint reflection).
## The battery is a little icon and a percentage. It's red from the start
## (it's under 20%): one of the few red things in the game, on purpose.
## The end-call button is red too.

const SIZE := Vector2(62, 104)
const MARGIN := Vector2(20, 16)
const SLIDE_TIME := 0.22
const BODY := Color(0.07, 0.07, 0.08)
const BEZEL := Color(0.16, 0.16, 0.18)
const SCREEN := Color(0.11, 0.13, 0.16)
const TEXT := Color(0.78, 0.8, 0.82)
const DIM := Color(0.46, 0.49, 0.52)
const RED := Color(0.72, 0.1, 0.08)
const GLINT := Color(0.2, 0.21, 0.24)

var state := "off"
var battery := 0.0
var _t := 0.0           # time in this state (dots, timer)
var _slide := 0.0       # 0 hidden .. 1 up
var _font: Font


func _ready() -> void:
	_font = GameFonts.display()
	visible = false


func show_state(s: String, bat: float) -> void:
	if s != state:
		_t = 0.0
	state = s
	battery = bat
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var target := 0.0 if state == "off" else 1.0
	_slide = move_toward(_slide, target, delta / SLIDE_TIME)
	visible = _slide > 0.0
	if visible:
		var vp := get_viewport_rect().size
		var up_y := vp.y - MARGIN.y - SIZE.y
		position = Vector2(vp.x - MARGIN.x - SIZE.x, roundf(lerpf(vp.y + 2.0, up_y, _ease(_slide))))
		queue_redraw()


func _ease(x: float) -> float:
	return 1.0 - (1.0 - x) * (1.0 - x)


func _draw() -> void:
	# The body: a dark slab, its corners cut, a lighter bezel line.
	draw_rect(Rect2(1, 0, SIZE.x - 2, SIZE.y), BODY)
	draw_rect(Rect2(0, 1, SIZE.x, SIZE.y - 2), BODY)
	draw_rect(Rect2(1, 1, SIZE.x - 2, 1), BEZEL)
	draw_rect(Rect2(1, 1, 1, SIZE.y - 2), BEZEL)
	var scr := Rect2(4, 9, SIZE.x - 8, SIZE.y - 21)
	draw_rect(Rect2(SIZE.x * 0.5 - 4, 4, 8, 1), BEZEL)        # the earpiece
	if state == "dead" or state == "off" and battery <= 0.0:
		draw_rect(scr, Color(0.02, 0.02, 0.025))
		# A faint reflection across the black glass.
		for i in 10:
			draw_rect(Rect2(scr.position.x + 6 + i, scr.position.y + 22 - i, 1, 1), GLINT)
		return
	draw_rect(scr, SCREEN)
	_battery(Vector2(scr.end.x - 2, scr.position.y + 2))
	var cx := scr.position.x
	var w := scr.size.x
	_text("mum", Vector2(cx, scr.position.y + 22), w, TEXT)
	match state:
		"calling":
			var dots := ".".repeat(1 + int(_t * 2.0) % 3)
			_text("calling" + dots, Vector2(cx, scr.position.y + 34), w, DIM)
		"connected":
			var s := int(_t)
			_text("%d:%02d" % [s / 60, s % 60], Vector2(cx, scr.position.y + 34), w, DIM)
		"ended":
			_text("ended", Vector2(cx, scr.position.y + 34), w, DIM)
	if state == "ready":
		# The call button: pale, not green (red's the only colour). A little
		# handset on it.
		var c := Vector2(SIZE.x * 0.5, scr.end.y - 9)
		draw_circle(c, 5.0, DIM)
		draw_rect(Rect2(c.x - 3, c.y - 1, 6, 2), SCREEN)
		draw_rect(Rect2(c.x - 3, c.y - 2, 1, 2), SCREEN)
		draw_rect(Rect2(c.x + 2, c.y - 2, 1, 2), SCREEN)
	if state in ["calling", "connected"]:
		# The red end-call button.
		var c := Vector2(SIZE.x * 0.5, scr.end.y - 9)
		draw_circle(c, 5.0, RED)
		draw_rect(Rect2(c.x - 3, c.y - 1, 6, 2), Color(0.86, 0.82, 0.8))


## The battery: the percentage, then the icon, right-aligned at `right`.
func _battery(right: Vector2) -> void:
	var pct := int(ceil(battery))
	var col := RED if pct <= 20 else TEXT
	var icon := Rect2(right.x - 10, right.y, 9, 5)
	draw_rect(icon, col, false, 1.0)
	draw_rect(Rect2(icon.end.x, icon.position.y + 1, 1, 3), col)
	var fill := clampf(battery / 100.0, 0.0, 1.0) * 7.0
	if fill > 0.0:
		draw_rect(Rect2(icon.position.x + 1, icon.position.y + 1, maxf(1.0, roundf(fill)), 3), col)
	var label := "%d%%" % pct
	var tw := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, GameFonts.DISPLAY_SIZE).x
	draw_string(_font, Vector2(icon.position.x - 2 - tw, right.y + 6), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, GameFonts.DISPLAY_SIZE, col)


func _text(s: String, at: Vector2, width: float, col: Color) -> void:
	draw_string(_font, at, s, HORIZONTAL_ALIGNMENT_CENTER, width, GameFonts.DISPLAY_SIZE, col)

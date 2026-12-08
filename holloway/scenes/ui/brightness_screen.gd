class_name BrightnessScreen
extends Control
## The brightness screen: first launch (from Boot), and again from settings.
## Two symbols on black, one dark and one darker. You turn it down until the
## left one is barely visible (the right one then isn't). The slider is the
## gamma on the final image (Settings.set_brightness), live as you move it.
##   left / right (A / D, arrows) or drag the slider; enter / space / E / esc: done.

signal done

## The symbols' grey levels (0..1): just above black, and closer still.
const LEFT_LEVEL := 0.07
const RIGHT_LEVEL := 0.03
const STEP := 0.03
const SLIDER_X0 := 220.0
const SLIDER_X1 := 420.0
const SLIDER_Y := 268.0

const COL_TEXT := Color(0.66, 0.65, 0.62)
const COL_DIM := Color(0.40, 0.39, 0.37)
const COL_WARM := Color(1.0, 0.72, 0.42)

var _dragging := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL


func open() -> void:
	visible = true
	grab_focus()
	queue_redraw()


func value() -> float:
	return Settings.brightness


## 0..1 along the slider.
func _frac() -> float:
	return inverse_lerp(Settings.BRIGHTNESS_MIN, Settings.BRIGHTNESS_MAX, Settings.brightness)


func _set_frac(f: float) -> void:
	Settings.set_brightness(lerpf(Settings.BRIGHTNESS_MIN, Settings.BRIGHTNESS_MAX, clampf(f, 0.0, 1.0)), false)
	queue_redraw()


func nudge(dir: int) -> void:
	_set_frac(_frac() + float(dir) * STEP / (Settings.BRIGHTNESS_MAX - Settings.BRIGHTNESS_MIN) * 1.5)


func finish() -> void:
	Settings.set_brightness(Settings.brightness, true)
	Settings.mark_brightness_set()
	visible = false
	done.emit()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed and absf(mb.position.y - SLIDER_Y) < 12.0 and mb.position.x > SLIDER_X0 - 12.0 and mb.position.x < SLIDER_X1 + 12.0:
			_dragging = true
			_set_frac(inverse_lerp(SLIDER_X0, SLIDER_X1, mb.position.x))
		elif mb.pressed and _done_rect().has_point(mb.position):
			finish()
		elif not mb.pressed:
			_dragging = false
		accept_event()
		return
	var mm := event as InputEventMouseMotion
	if mm != null:
		if _dragging:
			_set_frac(inverse_lerp(SLIDER_X0, SLIDER_X1, mm.position.x))
		queue_redraw()                       # (hover on "done")
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if event.is_action_pressed("move_left", true) or key.keycode == KEY_LEFT:
		nudge(-1)
	elif event.is_action_pressed("move_right", true) or key.keycode == KEY_RIGHT:
		nudge(1)
	elif not key.echo and (key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE] or event.is_action_pressed("interact")):
		finish()
	else:
		return
	get_viewport().set_input_as_handled()


func _done_rect() -> Rect2:
	return Rect2(294, 296, 52, 22)


func _draw() -> void:
	var w := 640.0                  # (the game's screen width; drawn in its own space)
	draw_rect(Rect2(0, 0, 640, 360), Color.BLACK)
	_draw_symbol(Vector2(250, 150), Color(LEFT_LEVEL, LEFT_LEVEL, LEFT_LEVEL))
	_draw_symbol(Vector2(390, 150), Color(RIGHT_LEVEL, RIGHT_LEVEL, RIGHT_LEVEL))
	var font := GameFonts.text()            # VT323 (art pass 2)
	var fs := GameFonts.TEXT_SIZE
	draw_string(font, Vector2(0, 238), "turn it down until the left one is barely visible.",
			HORIZONTAL_ALIGNMENT_CENTER, w, fs, COL_TEXT)
	# The slider: a thin line and a small block.
	draw_line(Vector2(SLIDER_X0, SLIDER_Y), Vector2(SLIDER_X1, SLIDER_Y), COL_DIM, 1.0)
	var hx := lerpf(SLIDER_X0, SLIDER_X1, _frac())
	draw_rect(Rect2(roundf(hx) - 2.0, SLIDER_Y - 5.0, 4.0, 10.0), COL_TEXT)
	draw_string(font, Vector2(SLIDER_X0 - 22, SLIDER_Y + 6), "-", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, COL_DIM)
	draw_string(font, Vector2(SLIDER_X1 + 16, SLIDER_Y + 6), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, COL_DIM)
	var hover := _done_rect().has_point(get_local_mouse_position())
	draw_string(font, Vector2(0, 313), "done", HORIZONTAL_ALIGNMENT_CENTER, w, fs, COL_WARM if hover else COL_TEXT)
	draw_string(font, Vector2(0, 340), "[%s / %s] or drag      [enter] done" % [Controls.keys_text(["move_left"]).get_slice(" / ", 0),
			Controls.keys_text(["move_right"]).get_slice(" / ", 0)], HORIZONTAL_ALIGNMENT_CENTER, w, fs, COL_DIM)


## The symbol: the crack from the title, a jagged split in the rock.
func _draw_symbol(c: Vector2, col: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(-3, -34), c + Vector2(4, -34), c + Vector2(1, -20), c + Vector2(9, -8),
		c + Vector2(2, 4), c + Vector2(8, 18), c + Vector2(1, 34), c + Vector2(-2, 34),
		c + Vector2(1, 18), c + Vector2(-7, 6), c + Vector2(-1, -8), c + Vector2(-8, -20),
	])
	draw_colored_polygon(pts, col)

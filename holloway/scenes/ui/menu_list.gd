class_name MenuList
extends Control
## The menus' one look: plain lowercase text, no boxes. The selected item warms
## (grey to ember orange) and a quiet tick plays when the selection moves.
## Used by the title, the pause menu, the settings and the yes / no question.
##
## Items: {id, text, value ("" = none), note ("" = none), enabled}. Items
## with a value (the settings) change with left / right or a click on the
## arrows. A note is only words in the same column ("sure? it starts over",
## "saved"): the item still activates like any other.
## Keys: up / down (W / S, arrows), enter / space / E, left / right (A / D).

signal activated(id: String)
signal adjusted(id: String, dir: int)

const COL := Color(0.56, 0.55, 0.53)
const COL_WARM := Color(1.0, 0.68, 0.38)
const COL_OFF := Color(0.26, 0.25, 0.24)

var items: Array = []
var selected := -1
var font_size := 11
var spacing := 15.0
## Where a value column starts (settings rows), in px from the left.
var value_x := 150.0
## False: ignores the keyboard (another menu is on top of it).
var active := true
var _warm: Array = []
var _hover_mouse := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_items(list: Array) -> void:
	items = []
	for it in list:
		var d: Dictionary = {"id": str(it.get("id", "")), "text": str(it.get("text", "")),
				"value": str(it.get("value", "")), "note": str(it.get("note", "")),
				"enabled": bool(it.get("enabled", true))}
		items.append(d)
	_warm.resize(items.size())
	for i in _warm.size():
		if _warm[i] == null:
			_warm[i] = 0.0
	custom_minimum_size = Vector2(maxf(size.x, 200.0), spacing * items.size() + 4.0)
	size = custom_minimum_size
	if selected < 0 or selected >= items.size() or not items[selected].enabled:
		selected = _first_enabled()
	queue_redraw()


func set_value(id: String, v: String) -> void:
	for it in items:
		if it.id == id:
			it.value = v
	queue_redraw()


## Words beside an item that don't make it a setting (see the header).
func set_note(id: String, n: String) -> void:
	for it in items:
		if it.id == id:
			it.note = n
	queue_redraw()


func set_enabled(id: String, on: bool) -> void:
	for it in items:
		if it.id == id:
			it.enabled = on
	queue_redraw()


func selected_id() -> String:
	return items[selected].id if selected >= 0 and selected < items.size() else ""


func select_id(id: String, sound := false) -> void:
	for i in items.size():
		if items[i].id == id:
			select(i, sound)


func select(i: int, sound := true) -> void:
	if i < 0 or i >= items.size() or not items[i].enabled:
		return
	if i != selected and sound:
		AudioDirector.play_ui("tick", -16.0)
	selected = i
	queue_redraw()


func _first_enabled() -> int:
	for i in items.size():
		if items[i].enabled:
			return i
	return -1


func move(step: int) -> void:
	if items.is_empty():
		return
	var i := selected
	for _n in items.size():
		i = clampi(i + step, 0, items.size() - 1)
		if items[i].enabled:
			select(i)
			return


func activate() -> void:
	if selected >= 0 and items[selected].enabled:
		activated.emit(items[selected].id)


func _process(delta: float) -> void:
	var redraw := false
	for i in _warm.size():
		var target := 1.0 if i == selected and items[i].enabled else 0.0
		var w := move_toward(float(_warm[i]), target, delta * 7.0)
		if w != _warm[i]:
			_warm[i] = w
			redraw = true
	if redraw:
		queue_redraw()


func _row_at(pos: Vector2) -> int:
	var i := int(floor(pos.y / spacing))
	return i if i >= 0 and i < items.size() else -1


func _gui_input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm != null:
		var i := _row_at(mm.position)
		if i >= 0 and items[i].enabled:
			select(i)
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var i := _row_at(mb.position)
		if i < 0 or not items[i].enabled:
			return
		select(i, false)
		if items[i].value != "":
			adjusted.emit(items[i].id, -1 if mb.position.x < value_x + 8.0 else 1)
		else:
			activated.emit(items[i].id)
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not active or not is_visible_in_tree():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	var kc := key.keycode
	if kc in [KEY_UP, KEY_W] or event.is_action_pressed("move_up", true):
		move(-1)
	elif kc in [KEY_DOWN, KEY_S] or event.is_action_pressed("move_down", true):
		move(1)
	elif kc in [KEY_LEFT, KEY_A] or event.is_action_pressed("move_left", true):
		if selected >= 0 and items[selected].value != "":
			adjusted.emit(items[selected].id, -1)
		else:
			return
	elif kc in [KEY_RIGHT, KEY_D] or event.is_action_pressed("move_right", true):
		if selected >= 0 and items[selected].value != "":
			adjusted.emit(items[selected].id, 1)
		else:
			return
	elif not key.echo and (kc in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] or event.is_action_pressed("interact")):
		if selected >= 0 and items[selected].value != "":
			adjusted.emit(items[selected].id, 1)
		else:
			activate()
	else:
		return
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var font := get_theme_default_font()
	for i in items.size():
		var it: Dictionary = items[i]
		var col := COL_OFF if not it.enabled else COL.lerp(COL_WARM, float(_warm[i]))
		var y := spacing * i + float(font_size)
		draw_string(font, Vector2(0, y), it.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
		if it.value != "":
			var sel := i == selected
			draw_string(font, Vector2(value_x, y), ("<  %s  >" % it.value) if sel else ("   %s" % it.value),
					HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
		elif it.note != "":
			draw_string(font, Vector2(value_x, y), "   " + it.note, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)

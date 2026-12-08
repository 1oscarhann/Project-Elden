class_name SettingsMenu
extends Control
## Settings, from the title and from the pause menu. The same plain text look
## (MenuList). Everything is saved to user://settings.cfg as it changes.
##   volume: master / effects / ambience / zombies    left / right, 10% steps
##   fullscreen, vsync                                on / off
##   brightness                                       the brightness screen again
##   text size (the bottom text)                      normal / large
##   screen shake                                     on / off
##   keys                                             rebinding (the InputMap)
## (No text speed setting, on purpose.) Esc goes back.

signal closed

const COL_HEAD := Color(0.86, 0.80, 0.70)
const COL_DIM := Color(0.40, 0.39, 0.37)

## A dark backdrop over the game (the pause menu); the title has its own.
var backdrop := false
var list: MenuList
var keys: MenuList
var _head: Label
var _hint: Label
var _bright: BrightnessScreen
var _dim: ColorRect
## The action waiting for a key ("" = none).
var capturing := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.86)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_head = _label(Vector2(26, 26), GameFonts.DISPLAY_BIG, COL_HEAD)
	_hint = _label(Vector2(26, 328), GameFonts.DISPLAY_SIZE, COL_DIM)
	list = MenuList.new()
	list.position = Vector2(26, 60)
	list.font_size = GameFonts.DISPLAY_SIZE
	list.spacing = 14.0
	list.value_x = 150.0
	add_child(list)
	list.activated.connect(_on_activated)
	list.adjusted.connect(_on_adjusted)
	keys = MenuList.new()
	keys.position = Vector2(26, 60)
	keys.font_size = GameFonts.DISPLAY_SIZE
	keys.spacing = 14.0
	keys.value_x = 190.0
	keys.visible = false
	add_child(keys)
	keys.activated.connect(_on_key_row)
	keys.adjusted.connect(func(id, _d): _on_key_row(id))
	Settings.changed.connect(func(_k): if visible: _refresh())


func _label(pos: Vector2, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	add_child(l)
	return l


func open() -> void:
	_dim.visible = backdrop
	visible = true
	_show_keys(false)
	_refresh()
	list.select(0, false)


func is_open() -> bool:
	return visible


func _pct(v: float) -> String:
	return "%d%%" % int(round(v * 100.0))


func _onoff(b: bool) -> String:
	return "on" if b else "off"


func _refresh() -> void:
	var sel := list.selected
	list.set_items([
		{"id": "master", "text": "master volume", "value": _pct(Settings.volume.master)},
		{"id": "effects", "text": "effects", "value": _pct(Settings.volume.effects)},
		{"id": "ambience", "text": "ambience", "value": _pct(Settings.volume.ambience)},
		{"id": "zombies", "text": "zombies", "value": _pct(Settings.volume.zombies)},
		{"id": "fullscreen", "text": "fullscreen", "value": _onoff(Settings.fullscreen)},
		{"id": "vsync", "text": "vsync", "value": _onoff(Settings.vsync)},
		{"id": "brightness", "text": "brightness"},
		{"id": "text_size", "text": "text size", "value": Settings.text_size},
		{"id": "screen_shake", "text": "screen shake", "value": _onoff(Settings.screen_shake)},
		{"id": "keys", "text": "keys"},
		{"id": "back", "text": "back"},
	])
	if sel >= 0:
		list.selected = sel
	var rows := []
	for a: String in Settings.REBINDABLE:
		var k := "[press a key]" if capturing == a else Controls.keys_text([a])
		rows.append({"id": a, "text": Settings.action_name(a), "value": k})
	rows.append({"id": "reset", "text": "reset to defaults"})
	rows.append({"id": "back", "text": "back"})
	var ksel := keys.selected
	keys.set_items(rows)
	if ksel >= 0:
		keys.selected = ksel
	if keys.visible:
		_head.text = "keys"
		_hint.text = ("press the new key for %s   [esc] cancel" % Settings.action_name(capturing)) if capturing != "" \
				else "[enter] change a key (the second key, like the arrows, stays)   [esc] back"
	else:
		_head.text = "settings"
		_hint.text = "[left / right] change   [enter] open   [esc] back"


func _show_keys(on: bool) -> void:
	keys.visible = on
	keys.active = on
	list.visible = not on
	list.active = not on
	capturing = ""
	_refresh()


func _on_adjusted(id: String, dir: int) -> void:
	match id:
		"master", "effects", "ambience", "zombies":
			Settings.set_volume(id, snappedf(float(Settings.volume[id]) + 0.1 * dir, 0.1))
			AudioDirector.play_ui("tick", -10.0)
		"fullscreen":
			Settings.set_fullscreen(not Settings.fullscreen)
		"vsync":
			Settings.set_vsync(not Settings.vsync)
		"text_size":
			Settings.set_text_size("large" if Settings.text_size == "normal" else "normal")
		"screen_shake":
			Settings.set_screen_shake(not Settings.screen_shake)
	_refresh()


func _on_activated(id: String) -> void:
	match id:
		"brightness":
			open_brightness()
		"keys":
			_show_keys(true)
			keys.select(0, false)
		"back":
			close()


func open_brightness() -> void:
	list.active = false
	_bright = BrightnessScreen.new()
	add_child(_bright)
	_bright.done.connect(func():
		_bright.queue_free()
		_bright = null
		list.active = true
		list.select_id("brightness"))
	_bright.open()


func _on_key_row(id: String) -> void:
	match id:
		"reset":
			Settings.reset_keys()
		"back":
			_show_keys(false)
			list.select_id("keys")
		_:
			capturing = id
			keys.active = false
	_refresh()


func close() -> void:
	visible = false
	capturing = ""
	closed.emit()


## Waiting for a key: the next key or mouse button is it (esc cancels).
func _input(event: InputEvent) -> void:
	if not visible or capturing == "":
		return
	var ev: InputEvent = null
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE and capturing != "pause":
			_end_capture()
			get_viewport().set_input_as_handled()
			return
		var k := InputEventKey.new()
		k.physical_keycode = (event as InputEventKey).physical_keycode if (event as InputEventKey).physical_keycode != 0 else (event as InputEventKey).keycode
		ev = k
	elif event is InputEventMouseButton and event.pressed:
		var m := InputEventMouseButton.new()
		m.button_index = (event as InputEventMouseButton).button_index
		ev = m
	if ev == null:
		return
	Settings.rebind(capturing, ev)
	_end_capture()
	get_viewport().set_input_as_handled()


func _end_capture() -> void:
	capturing = ""
	keys.active = true
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or capturing != "" or _bright != null:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if keys.visible:
			_show_keys(false)
			list.select_id("keys")
		else:
			close()
		get_viewport().set_input_as_handled()

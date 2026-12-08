extends Control
## Esc: the pause menu (kept from Night Shift). Everything stops (the tree is
## paused: zombies, captions, timers).
##   resume          (or Esc again)
##   save            only at a safe spot (SaveManager.can_manual_save)
##   load last save  the newest of the auto and manual slots
##   controls        the keys (from the real InputMap: Controls)
##   settings        the same settings as the title (SettingsMenu)
##   quit to title
## The same plain text look as the title (MenuList).

signal save_requested
signal load_requested
signal quit_requested

const COL_HEAD := Color(0.86, 0.80, 0.70)

var menu: MenuList
var settings_menu: SettingsMenu
var _controls: Label
var _box: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_box = Control.new()
	_box.position = Vector2(26, 120)
	_box.size = Vector2(240, 140)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var title := Label.new()
	title.text = "paused"
	title.add_theme_font_size_override("font_size", GameFonts.DISPLAY_BIG)
	title.add_theme_color_override("font_color", COL_HEAD)
	_box.add_child(title)
	menu = MenuList.new()
	menu.position = Vector2(0, 26)
	menu.font_size = GameFonts.DISPLAY_SIZE
	menu.spacing = 14.0
	_box.add_child(menu)
	menu.set_items([
		{"id": "resume", "text": "resume"},
		{"id": "save", "text": "save"},
		{"id": "load", "text": "load last save"},
		{"id": "controls", "text": "controls"},
		{"id": "settings", "text": "settings"},
		{"id": "quit", "text": "quit to title"},
	])
	menu.activated.connect(_on_menu)
	_controls = Label.new()
	_controls.position = Vector2(26, 40)
	_controls.add_theme_font_size_override("font_size", GameFonts.DISPLAY_SIZE)
	_controls.add_theme_constant_override("line_spacing", 2)
	_controls.add_theme_color_override("font_color", Color(0.80, 0.78, 0.74))
	_controls.visible = false
	add_child(_controls)
	settings_menu = SettingsMenu.new()
	settings_menu.backdrop = false
	settings_menu.visible = false
	settings_menu.closed.connect(func():
		_box.visible = true
		menu.active = true
		menu.select_id("settings"))
	add_child(settings_menu)
	# The version in a corner, so bug reports say which build.
	var ver := Label.new()
	ver.text = "v" + str(ProjectSettings.get_setting("application/config/version", "0"))
	ver.position = Vector2(8, 360 - 18)
	ver.add_theme_font_size_override("font_size", GameFonts.DISPLAY_SIZE)
	ver.add_theme_color_override("font_color", Color(0.6, 0.6, 0.56, 0.7))
	add_child(ver)


func _on_menu(id: String) -> void:
	match id:
		"resume":
			close()
		"save":
			save_requested.emit()
			menu.set_value("save", "saved")
			menu.set_enabled("save", false)
		"load":
			close()
			load_requested.emit()
		"controls":
			_show_controls()
		"settings":
			_box.visible = false
			menu.active = false
			settings_menu.open()
		"quit":
			visible = false
			quit_requested.emit()


func _show_controls() -> void:
	_controls.text = "controls\n\n" + "\n".join(Controls.lines()) + "\n\n[%s] back" % Controls.keys_text(["pause"])
	_controls.visible = true
	_box.visible = false
	menu.active = false


func controls_open() -> bool:
	return _controls != null and _controls.visible


func settings_open() -> bool:
	return settings_menu != null and settings_menu.visible


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true
	_box.visible = true
	_controls.visible = false
	settings_menu.visible = false
	menu.active = true
	menu.select(0, false)
	menu.set_value("save", "" if SaveManager.can_manual_save() else "only at a safe spot")
	menu.set_enabled("save", SaveManager.can_manual_save())
	menu.set_enabled("load", SaveManager.has_save())
	get_tree().paused = true


func close() -> void:
	if settings_open():
		return                              # (the settings handle their own Esc)
	if controls_open():
		_controls.visible = false          # back to the menu first
		_box.visible = true
		menu.active = true
		menu.select_id("controls")
		return
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or settings_open():
		return
	if event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()

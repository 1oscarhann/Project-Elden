extends Control
## The title: the game's name (data/names.json "game", always lowercase) and
## its tagline over a dead street, a sodium glow, and the menu.
##   continue    the newest save (auto or manual), if there is one
##   new game    from chapter one (asks first if it would bury a save)
##   settings    (SettingsMenu, kept from Night Shift)
##   quit
## Debug builds: F2 starts the sandbox (Phase 1's test area, the hidden
## chapter the smoke test plays), F4 starts chapter two.

const COL_TITLE := Color(0.9, 0.88, 0.84)
## The tagline is a dull red: the one colour the game lets be loud.
const COL_TAGLINE := Color(0.58, 0.16, 0.13)

var menu: MenuList
var settings_menu: SettingsMenu
var _confirm := false


func _ready() -> void:
	get_tree().paused = false
	AudioDirector.set_world_silent(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = load("res://art/street/sky.png")
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.7, 0.7, 0.75)
	add_child(bg)
	var skyline := TextureRect.new()
	skyline.texture = load("res://art/street/skyline.png")
	skyline.position = Vector2(0, 360 - 150)
	skyline.size = Vector2(640, 120)
	add_child(skyline)
	var ground := ColorRect.new()
	ground.color = Color(0.02, 0.02, 0.03)
	ground.position = Vector2(0, 330)
	ground.size = Vector2(640, 30)
	add_child(ground)
	var lamp := TextureRect.new()
	lamp.texture = load("res://art/street/streetlight.png")
	lamp.position = Vector2(470, 360 - 168)
	add_child(lamp)
	var glow := TextureRect.new()
	glow.texture = LightTextures.radial(128)
	glow.modulate = Color(1.0, 0.66, 0.34, 0.35)
	glow.position = Vector2(492 - 64 + 0, 360 - 150 - 64)
	glow.size = Vector2(128, 128)
	add_child(glow)
	var title := Label.new()
	title.text = Names.of("game").to_lower()
	GameFonts.use_display(title, GameFonts.DISPLAY_HUGE)
	title.add_theme_color_override("font_color", COL_TITLE)
	title.position = Vector2(26, 62)
	add_child(title)
	var tagline := Label.new()
	tagline.text = Names.of("tagline").to_lower()
	GameFonts.use_display(tagline, GameFonts.DISPLAY_SIZE)
	tagline.add_theme_color_override("font_color", COL_TAGLINE)
	tagline.position = Vector2(30, 116)
	add_child(tagline)
	menu = MenuList.new()
	menu.position = Vector2(30, 160)
	menu.font_size = GameFonts.DISPLAY_SIZE
	menu.spacing = 15.0
	add_child(menu)
	_items()
	menu.activated.connect(_on_menu)
	settings_menu = SettingsMenu.new()
	settings_menu.visible = false
	settings_menu.closed.connect(func():
		menu.visible = true
		menu.active = true
		menu.select_id("settings"))
	add_child(settings_menu)
	var ver := Label.new()
	ver.text = "v" + str(ProjectSettings.get_setting("application/config/version", "0"))
	GameFonts.use_display(ver, GameFonts.DISPLAY_SIZE)
	ver.add_theme_color_override("font_color", Color(0.5, 0.5, 0.48, 0.6))
	ver.position = Vector2(8, 340)
	add_child(ver)


func _items() -> void:
	var has := SaveManager.has_save()
	menu.set_items([
		{"id": "continue", "text": "continue", "enabled": has},
		{"id": "new", "text": "new game", "note": "sure? it starts over" if _confirm else ""},
		{"id": "settings", "text": "settings"},
		{"id": "quit", "text": "quit"},
	])
	menu.select(0 if has else 1, false)


func _on_menu(id: String) -> void:
	match id:
		"continue":
			SaveManager.load_slot()
		"new":
			if SaveManager.has_save() and not _confirm:
				_confirm = true
				# A note, not a value: a value would make the row a setting,
				# and pressing it again would only "adjust" it (stuck).
				menu.set_note("new", "sure? it starts over")
				return
			SaveManager.new_game()
		"settings":
			menu.visible = false
			menu.active = false
			settings_menu.open()
		"quit":
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if not (OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo):
		return
	match (event as InputEventKey).keycode:
		KEY_F2:
			SaveManager.new_game("sandbox")
		KEY_F4:
			SaveManager.new_game("ch02")

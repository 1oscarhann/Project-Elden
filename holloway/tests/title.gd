extends Node
## The title screen's "new game" when there's a save to lose: the first press
## asks ("sure? it starts over"), the second starts chapter one. By keyboard
## and by mouse. (The question used to sit in the menu's value column, which
## made the row a setting: pressing it again only "adjusted" it, and you were
## stuck on the title.)
##     godot --headless --path . res://tests/title.tscn

var fails := 0
var checks := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# Stay on the root through the scene changes, not as the current scene.
	get_tree().current_scene = null
	await _by("keyboard")
	await _by("mouse")
	SaveManager.delete_all()
	print("---- title: %d checks, %d failed ----" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)


func _by(how: String) -> void:
	SaveManager.delete_all()
	var f := FileAccess.open("user://save_auto.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"chapter": {"chapter": "ch01", "flags": {}}, "world": {}}))
	f.close()
	get_tree().change_scene_to_file("res://scenes/title/title.tscn")
	await _frames(10)
	var title := get_tree().current_scene
	var menu: MenuList = title.menu
	menu.select_id("new")
	await _press(menu, how)
	var noted: String = menu.items[menu.selected].get("note", "")
	_check(get_tree().current_scene == title and noted == "sure? it starts over" and menu.items[menu.selected].value == "",
			"%s: the first press asks, as a note (%s)" % [how, noted])
	await _press(menu, how)
	await _frames(20)
	var cs := get_tree().current_scene
	_check(cs != null and cs.scene_file_path == "res://scenes/main/main.tscn" and ChapterManager.current_id == "ch01",
			"%s: the second starts chapter one (%s)" % [how, cs.scene_file_path if cs else "none"])


func _press(menu: MenuList, how: String) -> void:
	if how == "keyboard":
		for down in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_ENTER
			e.pressed = down
			get_viewport().push_input(e)
	else:
		var at := menu.get_global_transform_with_canvas() * Vector2(20, menu.spacing * menu.selected + 6)
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			e.position = at
			e.global_position = at
			get_viewport().push_input(e)
	await _frames(5)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("PASS  " if ok else "FAIL  ") + what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

extends Node
## SaveManager (autoload): JSON saves in user:// (Night Shift's SaveStates,
## reworked for chapters + slots).
##
##   auto     written at the start of every chapter (after the title card)
##   manual   only at a safe spot (SafeSpot), and only when nothing is hunting you
##
## What's in a save:
##   chapter   ChapterManager state (chapter id + story flags)
##   captions  CaptionManager state (who has been renamed)
##   world     whatever Main.collect_save() returns: the area, the player, and
##             every node in the "persist" group (keyed by its persist_key())
##
## Loading never patches a live scene: it reloads Main, which reads the pending
## save in _ready. Debug builds: F5 saves to manual anywhere, F9 loads the newest.

signal saved(slot: String)

const VERSION := 1
const MAIN_SCENE := "res://scenes/main/main.tscn"
const TITLE_SCENE := "res://scenes/title/title.tscn"
const SLOTS := ["auto", "manual"]

## Main registers itself here (collect_save / apply_save).
var world: Node = null
## SafeSpots the player is standing in right now.
var safe_spots_inside := 0
## Set before Main loads: {} = nothing pending. {"new": true} = a new game.
var _pending: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func path(slot: String) -> String:
	return "user://save_%s.json" % slot


# ----------------------------------------------------------------- queries

func has_save(slot := "") -> bool:
	if slot != "":
		return FileAccess.file_exists(path(slot))
	for s: String in SLOTS:
		if FileAccess.file_exists(path(s)):
			return true
	return false


## The most recent slot with a save in it ("" if none).
func newest_slot() -> String:
	var best := ""
	var best_t := -1.0
	for s: String in SLOTS:
		var d := read(s)
		if not d.is_empty() and float(d.get("time", 0.0)) > best_t:
			best_t = float(d.get("time", 0.0))
			best = s
	return best


func read(slot: String) -> Dictionary:
	if not FileAccess.file_exists(path(slot)):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(path(slot)))
	if not (d is Dictionary) or int(d.get("version", 0)) != VERSION:
		return {}
	return d


func in_danger() -> bool:
	for z in get_tree().get_nodes_in_group("zombies"):
		if z.has_method("is_hunting") and z.is_hunting():
			return true
	return false


func can_manual_save() -> bool:
	return world != null and safe_spots_inside > 0 and not in_danger()


# ----------------------------------------------------------------- writing

## Nothing saves while a sequence plays (SequencePlayer holds this up).
var blocked := 0


func save(slot: String) -> bool:
	if world == null or not world.has_method("collect_save") or blocked > 0:
		return false
	var data := {
		"version": VERSION,
		"slot": slot,
		"time": Time.get_unix_time_from_system(),
		"chapter": ChapterManager.get_state(),
		"captions": CaptionManager.get_state(),
		"world": world.collect_save(),
	}
	var f := FileAccess.open(path(slot), FileAccess.WRITE)
	if f == null:
		push_warning("SaveManager: can't write %s" % path(slot))
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	saved.emit(slot)
	return true


func autosave() -> bool:
	return save("auto")


func delete_all() -> void:
	for s: String in SLOTS:
		if FileAccess.file_exists(path(s)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path(s)))


# ----------------------------------------------------------------- loading

func new_game() -> void:
	ChapterManager.set_state({})
	CaptionManager.set_state({})
	_pending = {"new": true}
	_go_main()


## Load a slot ("" = the newest). False if there's nothing there.
func load_slot(slot := "") -> bool:
	if slot == "":
		slot = newest_slot()
	var d := read(slot)
	if d.is_empty():
		return false
	ChapterManager.set_state(d.get("chapter", {}))
	CaptionManager.set_state(d.get("captions", {}))
	_pending = d
	_go_main()
	return true


## Main calls this once in _ready.
func take_pending() -> Dictionary:
	var d := _pending
	_pending = {}
	return d


func _go_main() -> void:
	get_tree().paused = false
	safe_spots_inside = 0
	world = null
	get_tree().change_scene_to_file.call_deferred(MAIN_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).keycode:
		KEY_F5:
			if save("manual"):
				CaptionManager.say("system", "[debug] saved.", 1.2)
		KEY_F9:
			load_slot()


# ----------------------------------------------------------------- helpers

static func v2a(v: Vector2) -> Array:
	return [snappedf(v.x, 0.1), snappedf(v.y, 0.1)]


static func a2v(a: Variant, fallback := Vector2.ZERO) -> Vector2:
	if a is Array and (a as Array).size() >= 2:
		return Vector2(float(a[0]), float(a[1]))
	return fallback

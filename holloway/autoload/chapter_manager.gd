extends Node
## ChapterManager (autoload): where we are in the story.
##
##   data/chapters.json   the nine chapters, in order:
##       {"id", "number", "title", "area" (scene path, "" = not built yet),
##        "spawn" (a SpawnPoint name in the area), "dialogue", "intro" (the
##        caption sequence that plays after the title card), "cutscene"?}
##
## Titles say {role} and are filled from data/names.json (card_title).
## Holds the story flags too (met_jamie, saw_checkpoint...): anything a trigger,
## a caption line or a door wants to remember. Flags are saved.
## Main does the actual scene work; this only says what and emits.

signal chapter_started(chapter: Dictionary)
signal flag_changed(flag_name: String, value: Variant)

const PATH := "res://data/chapters.json"

var chapters: Array[Dictionary] = []
var current_id := ""
var flags := {}


func _ready() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
	if data is Array:
		for c in data:
			chapters.append(c as Dictionary)
	else:
		push_warning("ChapterManager: no chapters.json")


func get_chapter(id: String) -> Dictionary:
	for c in chapters:
		if str(c.id) == id:
			return c
	return {}


func current() -> Dictionary:
	return get_chapter(current_id)


## The first chapter of the story (hidden ones, like the sandbox, never count).
func first_id() -> String:
	for c in chapters:
		if not bool(c.get("hidden", false)):
			return str(c.id)
	return ""


## The story chapter after `id` ("" if it's the last).
func next_id(id: String) -> String:
	var found := false
	for c in chapters:
		if found and not bool(c.get("hidden", false)):
			return str(c.id)
		found = found or str(c.id) == id
	return ""


## Begin a chapter. Main listens: title card, load the area, auto-save.
func start(id: String) -> void:
	var c := get_chapter(id)
	if c.is_empty():
		push_warning("ChapterManager: no chapter '%s'" % id)
		return
	current_id = id
	# Flags a chapter starts with ("flags": ["phone"]): set before the card,
	# so the chapter-start autosave has them.
	for f in c.get("flags", []):
		set_flag(str(f), true)
	chapter_started.emit(c)


## The chapter's title with its names filled in ("{military}" -> "the line").
func card_title(c: Dictionary) -> String:
	return Names.fill(str(c.get("title", "")))


## "chapter one" style heading for the card.
func card_heading(c: Dictionary) -> String:
	const WORDS := ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
	var n := int(c.get("number", 0))
	return "chapter " + (WORDS[n] if n < WORDS.size() else str(n))


# ------------------------------------------------------------------ flags

func set_flag(flag_name: String, value: Variant = true) -> void:
	if flags.get(flag_name) == value:
		return
	flags[flag_name] = value
	flag_changed.emit(flag_name, value)


func get_flag(flag_name: String, default: Variant = false) -> Variant:
	return flags.get(flag_name, default)


func has_flag(flag_name: String) -> bool:
	return bool(flags.get(flag_name, false))


# ------------------------------------------------------------------ saving

func get_state() -> Dictionary:
	return {"chapter": current_id, "flags": flags.duplicate(true)}


func set_state(d: Dictionary) -> void:
	current_id = str(d.get("chapter", first_id()))
	flags = (d.get("flags", {}) as Dictionary).duplicate(true)

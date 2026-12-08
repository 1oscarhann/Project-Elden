class_name Names
extends RefCounted
## Every proper name in the game, read from data/names.json by role:
##     Names.of("villain")                       -> "marsh"
##     Names.fill("this is {military}.")         -> "this is the line."
## Captions, speakers, chapter titles, title cards and the title screen all go
## through here, so renaming someone is one line of JSON. An unknown {key} is
## left as it is (and warned about), so a typo shows up on screen.

const PATH := "res://data/names.json"

static var _names := {}
static var _re: RegEx = null


static func of(key: String) -> String:
	_load()
	if not _names.has(key):
		push_warning("Names: no name for '%s'" % key)
		return key
	return str(_names[key])


## Replace every {key} in `text` with its name.
static func fill(text: String) -> String:
	if not text.contains("{"):
		return text
	_load()
	var out := text
	for m in _re.search_all(text):
		var key := m.get_string(1)
		if _names.has(key):
			out = out.replace(m.get_string(), str(_names[key]))
		else:
			push_warning("Names: no name for '{%s}'" % key)
	return out


static func _load() -> void:
	if _re != null:
		return
	_re = RegEx.new()
	_re.compile("\\{([a-z_]+)\\}")
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
	if data is Dictionary:
		_names = data
	else:
		push_warning("Names: no names.json")

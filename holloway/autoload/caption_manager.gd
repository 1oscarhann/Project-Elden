extends Node
## CaptionManager (autoload): film-style captions, driven by JSON.
## (Night Shift's Narrator / BottomText, rebuilt around speakers.)
##
##   data/speakers.json          id -> {"name", "color"}. A name of "???" is a
##                               voice you can't place yet; rename() changes it
##                               later ("???" -> "{villain}") and the save keeps it.
##   Proper names are never written out: text and speaker names say {role}
##   and Names fills it in from data/names.json ("{military}" -> "the line").
##   data/dialogue/<id>.json     {"sequences": {key: [line, ...]}}
##       line: {"speaker", "text", "duration"?, "delay"?, "rename"?: {id: name},
##              "flag"?: name}
##
## Speech only: anything in [square brackets] is stripped (no sound tags,
## ever), and every line is lowercased. Lines queue; each one shows for a time
## set by its length (or its own "duration"). CaptionDisplay draws them and
## does the fades; this only decides what is said and when.

signal line_shown(speaker_id: String, speaker_name: String, color: Color, text: String, duration: float)
signal line_hidden
signal sequence_finished(dialogue_id: String, key: String)

const SPEAKERS_PATH := "res://data/speakers.json"
const DIALOGUE_DIR := "res://data/dialogue/"
## Reading time: a base, plus this much per character, clamped.
const BASE_TIME := 1.3
const PER_CHAR := 0.06
const MIN_TIME := 1.8
const MAX_TIME := 7.0
## The gap between two lines (the display fades out in it).
const GAP := 0.35

var _speakers := {}            # id -> {"name": String, "color": Color}
var _renamed := {}             # id -> name (saved)
var _dialogue_cache := {}      # dialogue id -> Dictionary
var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
var _timer := 0.0              # time left on the current line, or the delay before the next
var _waiting := false          # counting down a gap / delay, nothing on screen
var _tag_re := RegEx.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_tag_re.compile("\\[[^\\]]*\\]")
	_load_speakers()


func _load_speakers() -> void:
	var data = _read_json(SPEAKERS_PATH)
	if not (data is Dictionary):
		push_warning("CaptionManager: no speakers.json")
		return
	for id: String in data:
		var d: Dictionary = data[id]
		_speakers[id] = {"name": str(d.get("name", id)), "color": Color.from_string(str(d.get("color", "#c8c2b8")), Color(0.78, 0.76, 0.72))}


# --------------------------------------------------------------------- API

## Queue every line of one sequence. False if it doesn't exist.
func play(dialogue_id: String, key: String) -> bool:
	var d := _dialogue(dialogue_id)
	var seqs: Dictionary = d.get("sequences", {})
	if not seqs.has(key):
		push_warning("CaptionManager: no sequence '%s' in %s" % [key, dialogue_id])
		return false
	var lines: Array = seqs[key]
	for i in lines.size():
		var line: Dictionary = (lines[i] as Dictionary).duplicate()
		line["_seq"] = [dialogue_id, key] if i == lines.size() - 1 else []
		line["_from"] = dialogue_id
		line["_key"] = key
		_queue.append(line)
	if _current.is_empty() and not _waiting:
		_next()
	return true


## One line, not from a file.
func say(speaker_id: String, text: String, duration := -1.0) -> void:
	_queue.append({"speaker": speaker_id, "text": text, "duration": duration, "_seq": []})
	if _current.is_empty() and not _waiting:
		_next()


## A line that can't wait (a soldier's shout, right after his "hello?"). If
## the same speaker's line is on screen, this one replaces it now. Otherwise
## it goes to the front of the queue, next after whatever's showing.
func cut_in(speaker_id: String, text: String, duration := -1.0) -> void:
	var line := {"speaker": speaker_id, "text": text, "duration": duration, "_seq": []}
	if not _current.is_empty() and str(_current.get("speaker", "")) == speaker_id \
			and (_current.get("_seq", []) as Array).is_empty():
		_show(line)
		return
	_queue.push_front(line)
	if _current.is_empty() and not _waiting:
		_next()


## Drop everything (a death, a chapter card).
func clear() -> void:
	_queue.clear()
	_waiting = false
	if not _current.is_empty():
		_current = {}
		line_hidden.emit()


## Drop every line from one dialogue file, queued or showing (you hung up
## the phone mid-message), or only one sequence of it (key: you walked away
## from the radio). Its sequence never reports finished.
func drop(dialogue_id: String, key := "") -> void:
	var keep: Array[Dictionary] = []
	for l in _queue:
		if not _from(l, dialogue_id, key):
			keep.append(l)
	_queue = keep
	if _waiting and _queue.is_empty():
		_waiting = false
	if not _current.is_empty() and _from(_current, dialogue_id, key):
		_current = {}
		line_hidden.emit()
		if not _waiting:
			_next()


func _from(line: Dictionary, dialogue_id: String, key: String) -> bool:
	return str(line.get("_from", "")) == dialogue_id and (key == "" or str(line.get("_key", "")) == key)


func is_busy() -> bool:
	return not _current.is_empty() or _waiting or not _queue.is_empty()


func rename(speaker_id: String, new_name: String) -> void:
	_renamed[speaker_id] = new_name


func speaker_name(speaker_id: String) -> String:
	if _renamed.has(speaker_id):
		return Names.fill(str(_renamed[speaker_id]))
	return Names.fill(str(_speakers.get(speaker_id, {}).get("name", speaker_id)))


func speaker_color(speaker_id: String) -> Color:
	return _speakers.get(speaker_id, {}).get("color", Color(0.78, 0.76, 0.72))


## "[door slams] get DOWN, {brother}" -> "get down, jamie"
func clean(text: String) -> String:
	var t := Names.fill(_tag_re.sub(text, "", true)).strip_edges().to_lower()
	while t.contains("  "):
		t = t.replace("  ", " ")
	return t


func duration_for(text: String) -> float:
	return clampf(BASE_TIME + text.length() * PER_CHAR, MIN_TIME, MAX_TIME)


# ------------------------------------------------------------------ saving

func get_state() -> Dictionary:
	return {"renamed": _renamed.duplicate()}


func set_state(d: Dictionary) -> void:
	clear()
	_renamed = (d.get("renamed", {}) as Dictionary).duplicate()


# ---------------------------------------------------------------- playback

func _process(delta: float) -> void:
	if _current.is_empty() and not _waiting:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	if _waiting:
		_waiting = false
		_show(_queue.pop_front())
		return
	var finished_seq: Array = _current.get("_seq", [])
	_current = {}
	line_hidden.emit()
	if not finished_seq.is_empty():
		sequence_finished.emit(finished_seq[0], finished_seq[1])
	_next()


func _next() -> void:
	if _queue.is_empty():
		return
	var line: Dictionary = _queue[0]
	_waiting = true
	_timer = GAP + float(line.get("delay", 0.0))


func _show(line: Dictionary) -> void:
	var sid := str(line.get("speaker", ""))
	var renames: Dictionary = line.get("rename", {})
	for k: String in renames:
		rename(k, str(renames[k]))
	if line.has("flag"):
		ChapterManager.set_flag(str(line.flag), true)
	var text := clean(str(line.get("text", "")))
	if text.is_empty():
		_current = line
		_timer = 0.0
		return
	var dur := float(line.get("duration", -1.0))
	if dur <= 0.0:
		dur = duration_for(text)
	_current = line
	_timer = dur
	line_shown.emit(sid, speaker_name(sid), speaker_color(sid), text, dur)


func _dialogue(id: String) -> Dictionary:
	if not _dialogue_cache.has(id):
		var data = _read_json(DIALOGUE_DIR + id + ".json")
		_dialogue_cache[id] = data if data is Dictionary else {}
	return _dialogue_cache[id]


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))

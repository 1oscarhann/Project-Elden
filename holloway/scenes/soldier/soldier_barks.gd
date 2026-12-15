class_name SoldierBarks
extends RefCounted
## What the soldiers say on their own: data/dialogue/soldier.json "barks", by
## key (suspicious, search, lost, alert, found, engage, alarm, searchlight).
##
## Captioned (speech only, speaker "soldier"), and only when you'd hear it:
## your lane, within RANGE. One bark at a time across every soldier (GAP), and
## never the same line twice running. Never over a scene, or while other
## captions are up, unless it's `urgent` (the shout before the shot, being
## pulled out): that one cuts in over his own last bark, or goes next.

const PATH := "res://data/dialogue/soldier.json"
const RANGE := 340.0
const GAP := 2.4

static var _barks := {}
static var _next_ok := 0.0
static var _last := {}
## The last bark shown, for tests: [key, text].
static var last_said := ["", ""]


static func lines(key: String) -> Array:
	if _barks.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_barks = (d as Dictionary).get("barks", {}) if d is Dictionary else {}
	return _barks.get(key, [])


## Say one of `key`'s lines from `from` (a Node2D), if you're there to hear it.
static func say(from: Node2D, key: String, urgent := false) -> bool:
	if from == null or not from.is_inside_tree():
		return false
	var tree := from.get_tree()
	var p := tree.get_first_node_in_group("player") as Player
	if p == null or p.is_dead():
		return false
	if Lanes.of(p.global_position.y) != Lanes.of(from.global_position.y) \
			or absf(p.global_position.x - from.global_position.x) > RANGE:
		return false
	var seq := tree.get_first_node_in_group("sequences") as SequencePlayer
	if seq != null and seq.is_playing():
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if not urgent and (now < _next_ok or CaptionManager.is_busy()):
		return false
	var options := lines(key)
	if options.is_empty():
		return false
	var i := randi() % options.size()
	if options.size() > 1 and i == int(_last.get(key, -1)):
		i = (i + 1) % options.size()
	_last[key] = i
	_next_ok = now + GAP
	var text := Names.fill(str(options[i]))
	last_said = [key, text]
	if urgent:
		CaptionManager.cut_in("soldier", text)
	else:
		CaptionManager.say("soldier", text)
	return true


## Forget the cooldown (tests, a new area).
static func reset() -> void:
	_next_ok = 0.0
	last_said = ["", ""]

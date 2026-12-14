class_name SequencePlayer
extends Node
## Plays scripted scenes: data/sequences/<id>.json, one step after another.
##
##   {"dialogue": "ch01_jamie",           default dialogue for "say" (else
##                                        the chapter's)
##    "end": "release" | "keep",          release (default): when it's over,
##                                        you get control back, the camera
##                                        follows you again, Jamie follows
##                                        you again. keep: leave it all.
##    "steps": [{"do": "<step>", ...}, ...]}
##
## Each step is its own script, scripts/sequence/steps/<step>.gd, with a
## static run(seq, args): a new kind of step is a new file, never an edit
## here. A step blocks until it's done unless it says "wait": false (then it
## runs alongside what follows). "together" runs a list of steps at once.
##
## Any step can say "if": "<flag>" (only if that story flag is set) or
## "unless": "<flag>" (skipped if it is): the last call, only if your phone
## still has charge.
##
## You keep control unless a step takes it ({"do": "control", "on": false}).
## Nothing saves while a sequence plays (SaveManager.blocked). When one has
## played to the end, the story flag "done_<id>" is set (a chapter's opening
## that never finished plays again when its save loads).
##
## Places in args (seq.point): a number (an x on the actor's floor),
## "marker:NAME" (the area's Spawns/NAME), an actor's name ("player",
## "jamie", anything spawned), {"x": .., "y": ..}, or {"rel": dx} from the
## actor; any of them plus "offset": [dx, dy].

signal started(id: String)
signal finished(id: String)

const DIR := "res://data/sequences/"
const STEP_DIR := "res://scripts/sequence/steps/"

## Tests that walk a level without its script (tests/walk.tscn) turn every
## scripted scene off.
static var disabled := false

## Main (set by Main): the player, Jamie, the camera, the UI, the area.
var main: Node = null
var playing := ""
var dialogue := ""
## Things a sequence spawned (soldiers, the truck), by name.
var actors := {}

var _steps := {}


func _ready() -> void:
	add_to_group("sequences")
	process_mode = Node.PROCESS_MODE_PAUSABLE


func is_playing() -> bool:
	return playing != ""


## Play data/sequences/<id>.json. Await it to wait for the end.
func play(id: String) -> void:
	if disabled:
		return
	if playing != "":
		push_warning("SequencePlayer: '%s' asked to play during '%s'" % [id, playing])
		return
	var path := DIR + id + ".json"
	var data = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not (data is Dictionary):
		push_warning("SequencePlayer: no sequence " + path)
		return
	playing = id
	dialogue = str(data.get("dialogue", ChapterManager.current().get("dialogue", "")))
	SaveManager.blocked += 1
	started.emit(id)
	await run_steps(data.get("steps", []))
	if not is_inside_tree():
		return
	ChapterManager.set_flag("done_" + id)
	SaveManager.blocked = maxi(0, SaveManager.blocked - 1)
	if str(data.get("end", "release")) == "release":
		release_all()
	playing = ""
	finished.emit(id)


func run_steps(steps: Array) -> void:
	for st in steps:
		if not is_inside_tree():
			return
		await run_step(st as Dictionary)


func run_step(st: Dictionary) -> void:
	if st.has("if") and not ChapterManager.get_flag(str(st["if"])):
		return
	if st.has("unless") and ChapterManager.get_flag(str(st["unless"])):
		return
	var kind := str(st.get("do", ""))
	var script := _step(kind)
	if script == null:
		push_warning("SequencePlayer: no step '%s'" % kind)
		return
	if bool(st.get("wait", true)):
		await script.run(self, st)
	else:
		script.run(self, st)


## Control back, camera back, Jamie back to following you.
func release_all() -> void:
	var p := player()
	if p != null:
		p.set_control(true)
		p.hold_pose("")
		p.auto_x = NAN
	if main != null and main.camera != null:
		main.camera.release_focus()
	var b := brain()
	if b != null and b.mode == Companion.Mode.SCRIPTED:
		b.script_release()


# ------------------------------------------------------------ for the steps

func player() -> Player:
	return main.player if main != null else null


func brain() -> Companion:
	return main.brain() if main != null else null


## An actor by name: "player", "jamie", something a step spawned, or one
## standing in the area (Area.actor: the evacuation point's people).
## Asking for Jamie takes him over from his Companion (until release_all).
func actor(actor_name: String) -> Node2D:
	match actor_name:
		"player", "you":
			return player()
		"jamie":
			var b := brain()
			if b != null and b.mode != Companion.Mode.SCRIPTED:
				b.script_take()
			return main.companion
	var a = actors.get(actor_name)
	if a != null and is_instance_valid(a):
		return a as Node2D
	return main.area.actor(actor_name) if main != null and main.area != null else null


## A place in the world from a step's args (see the header).
func point(spec: Variant, who: Node2D = null) -> Vector2:
	var base := who.global_position if who != null else (player().global_position if player() != null else Vector2.ZERO)
	var out := base
	if spec is float or spec is int:
		out = Vector2(float(spec), base.y)
	elif spec is String:
		var s := spec as String
		if s.begins_with("marker:"):
			var area: Area = main.area
			var m := s.substr(7)
			out = area.spawn_point(m) if area != null and area.has_spawn(m) else base
		else:
			var a: Node2D = actor(s) if s != "jamie" else main.companion
			out = a.global_position if a != null else base
	elif spec is Dictionary:
		var d := spec as Dictionary
		if d.has("rel"):
			out = base + Vector2(float(d.rel), 0)
		elif d.has("x"):
			out = Vector2(float(d.x), float(d.get("y", base.y)))
		elif d.has("at"):
			out = point(d.at, who)
		if d.has("offset"):
			out += Vector2(float(d.offset[0]), float(d.offset[1]))
	return out


## Seconds of game time (stops while paused).
func wait(t: float) -> void:
	if t > 0.0:
		await get_tree().create_timer(t, false, true).timeout


## Until cond() is true, or timeout seconds pass.
func until(cond: Callable, timeout := 600.0) -> void:
	var t := 0.0
	while t < timeout and not cond.call():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func _step(kind: String) -> GDScript:
	if not _steps.has(kind):
		var path := STEP_DIR + kind + ".gd"
		_steps[kind] = load(path) if ResourceLoader.exists(path) else null
	return _steps[kind]

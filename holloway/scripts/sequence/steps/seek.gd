extends SequenceStep
## Hide-and-seek (beat a): Jamie counts, you hide, he comes looking. The
## hiding tutorial: it teaches holding your breath.
##   {"do": "seek", "at": <place>, "face": 1, "rounds": 3,
##    "count": "seek_count", "not_hidden": "seek_not_hidden",
##    "look": {"under_stairs": "seek_stairs", "cupboard": "seek_cupboard"},
##    "found": "seek_found", "found_last": "seek_found_last",
##    "give_up": "seek_give_up", "hello": "seek_hello", "won": "seek_won"}
## (every value a key in the sequence's dialogue.)
## He goes to "at", faces the wall and counts (anim "count"). You have
## control and the house's hiding spots. When he's done:
##   not hidden: "not_hidden", and he counts again (that go doesn't count)
##   hidden: he checks the other spots one by one ("look" line per kind),
##     taking the stairs where he has to, then yours. At yours he stops and
##     listens: hold your breath ([sprint]) or he hears you ("found", and
##     again from the count). Hold it the whole time and he gives up
##     ("give_up"); come out ("hello" if you take your time) and "won".
## After "rounds" goes he finds you for the last time ("found_last") and
## that's it. Flags: seek_won, seek_heard_you.

const LISTEN := 2.4        # seconds he stands at your spot, listening
const GRACE := 0.6         # first, a beat to hold it
const BREATHED := 0.45     # this long breathing while he listens and he hears
const SPEED := 40.0
const MAX_GOES := 6        # counts, whatever happens (it always ends)


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var j := seq.actor("jamie") as Human
	var p := seq.player()
	if j == null or p == null:
		return
	var at := seq.point(a.get("at"), j)
	var looks: Dictionary = a.get("look", {})
	var rounds := int(a.get("rounds", 3))
	var hidden_goes := 0
	for _go in MAX_GOES:
		await _walk_to(seq, j, at)
		j.set_facing(int(a.get("face", 1)))
		j.hold_anim("count")
		await _say(seq, a, "count")
		j.hold_anim("")
		if not p.is_hidden():
			j.face_toward(p.global_position)
			await _say(seq, a, "not_hidden")
			continue
		hidden_goes += 1
		var yours: HidingSpot = p.hide.spot
		for s in _others(seq, j, at, yours):
			await _check(seq, j, s)
			if not p.is_hidden():
				break
			await _say_key(seq, str(looks.get(s.kind, looks.get("default", ""))))
		if not p.is_hidden():
			j.face_toward(p.global_position)
			await _say(seq, a, "not_hidden")
			continue
		await _check(seq, j, yours, false)
		if await _heard(seq, j, p):
			ChapterManager.set_flag("seek_heard_you")
			if p.is_hidden():
				p.hide.leave()
			j.face_toward(p.global_position)
			if hidden_goes < rounds:
				await _say(seq, a, "found")
				continue
			await _say(seq, a, "found_last")
			break
		await _say(seq, a, "give_up")
		await seq.until(func(): return not p.is_hidden(), 8.0)
		if p.is_hidden():
			await _say(seq, a, "hello")
			await seq.until(func(): return not p.is_hidden(), 30.0)
		ChapterManager.set_flag("seek_won")
		j.face_toward(p.global_position)
		await _say(seq, a, "won")
		break
	AudioDirector.tension = 0.0


## He stands at your spot and listens. True: he heard you (or you came out).
static func _heard(seq: SequencePlayer, j: Human, p: Player) -> bool:
	await seq.wait(GRACE)
	var t := 0.0
	var breathing := 0.0
	var cue := 0.0
	while t < LISTEN:
		await seq.get_tree().physics_frame
		var dt := seq.get_physics_process_delta_time()
		t += dt
		if not p.is_hidden():
			return true
		AudioDirector.tension = maxf(AudioDirector.tension, 0.7)
		if not p.hide.holding:
			breathing += dt
			cue -= dt
			if cue <= 0.0:
				cue = 1.0
				AudioDirector.play_ui("breath_out", -14.0)
			if breathing >= BREATHED:
				return true
	return false


## Over to a hiding spot (round by the stairs if it's on the other floor),
## stop beside it and look at it (open it: `look`). At yours he goes straight
## to listening: you've only got 4 s of breath.
static func _check(seq: SequencePlayer, j: Human, s: HidingSpot, look := true) -> void:
	if s == null or not is_instance_valid(s):
		return
	var side := signf(j.global_position.x - s.global_position.x) if absf(j.global_position.y - s.global_position.y) < 30.0 else 1.0
	if side == 0.0:
		side = 1.0
	await _walk_to(seq, j, s.global_position + Vector2(side * 14.0, 0))
	j.face_toward(s.global_position)
	if not look:
		return
	await seq.wait(0.5)
	if s.sound != "" and s.occupant == null:
		AudioDirector.play_at(s.sound, s.global_position, -12.0)
	await seq.wait(0.4)


## Walk him to `to`, taking the house's stairs if it's another floor.
static func _walk_to(seq: SequencePlayer, j: Human, to: Vector2) -> void:
	if absf(to.y - j.global_position.y) > 30.0:
		var up := to.y < j.global_position.y
		var cp := _stairs(seq, j.global_position, to)
		if cp != null:
			var start := cp.bottom_global() if up else cp.top_global()
			await walk(seq, j, start.x, SPEED)
			await climb(seq, j, cp, up)
	await walk(seq, j, to.x, SPEED)


## The flight between his floor and that one.
static func _stairs(seq: SequencePlayer, from: Vector2, to: Vector2) -> ClimbPath:
	var lo := maxf(from.y, to.y)
	var hi := minf(from.y, to.y)
	var best: ClimbPath = null
	var best_d := INF
	for n in seq.get_tree().get_nodes_in_group("climb_paths"):
		var cp := n as ClimbPath
		if cp == null or cp.kind != "stairs":
			continue
		if absf(cp.bottom_global().y - lo) > 12.0 or absf(cp.top_global().y - hi) > 12.0:
			continue
		var d := absf(cp.bottom_global().x - from.x)
		if d < best_d:
			best_d = d
			best = cp
	return best


## The house's other hiding spots, the nearest first (another floor counts
## as further).
static func _others(seq: SequencePlayer, j: Human, at: Vector2, yours: HidingSpot) -> Array:
	var out := []
	for n in seq.get_tree().get_nodes_in_group("hiding_spots"):
		var s := n as HidingSpot
		if s == null or s == yours or Lanes.of(s.global_position.y) != Lanes.of(at.y) \
				or absf(s.global_position.x - at.x) > 240.0:
			continue
		out.append(s)
	var from := j.global_position
	out.sort_custom(func(x: HidingSpot, y: HidingSpot):
		return _cost(from, x.global_position) < _cost(from, y.global_position))
	return out


static func _cost(from: Vector2, to: Vector2) -> float:
	return absf(to.x - from.x) + (120.0 if absf(to.y - from.y) > 30.0 else 0.0)


static func _say(seq: SequencePlayer, a: Dictionary, which: String) -> void:
	await _say_key(seq, str(a.get(which, "")))


static func _say_key(seq: SequencePlayer, key: String) -> void:
	if key == "":
		return
	var say: GDScript = seq._step("say")
	await say.run(seq, {"line": key})

class_name Horde
extends Node
## A horde: a handful of zombies that move as one (the layout's HORDES).
##
##   calm      they shamble along the route together, a loose pack round a
##             moving anchor, each keeping to its own place in it (Zombie.drift_x)
##             at its own pace, out of step, with the odd stop to sway. The anchor
##             waits for stragglers.
##   stirred   one of them notices something, and they all turn: a noise or a
##             glimpse sends the rest to look (brain.alert); one chasing, or hit,
##             sends the rest at a run (brain.rush_to). From there every member
##             hunts with its own brain.
##   regroup   once they've all given up (back to idle), the anchor moves to
##             where they are, and the pack forms up and carries on.
##
## The horde owns its members' lives, not the chunks: a member exists only while
## the ground under it is loaded (spawned here as a child, never saved with a
## chunk), and its record (where, hp, dead) lives here and in the save. So a pack
## that walks out of the chunk it started in comes back where it is, not where
## it was. The anchor only moves while some of them are around (you're near),
## so a horde is where the level put it when you get there.
## A Node, not a Node2D: its zombies keep their own global positions.

const ZOMBIE := preload("res://scenes/zombie/zombie.tscn")
## How far from its place a member can be before the pack waits for it.
const SLACK := 46.0

@export var horde_id := ""
@export var lane_y := 0.0
@export var anchor_x := 0.0
## The stretch it walks, end to end and back (from_x == to_x: it mills about).
@export var from_x := 0.0
@export var to_x := 0.0
## One member per entry, by sheet (zombie_a, zombie_hivis, zombie_farm, zombie_line).
@export var skins := PackedStringArray(["zombie_a"])
@export var spread := 72.0
@export var speed := 11.0

## Area.persist_key reads this.
var persist_id := ""
var dir := 1
var calm := true
## One record per member: pid, skin, off (its place in the pack), pace, pos
## ([x, y]), hp, dead.
var members: Array[Dictionary] = []
var _nodes := {}            # pid -> Zombie, the ones that exist right now
var _area: Area


func _ready() -> void:
	persist_id = "horde_" + horde_id
	add_to_group("persist")
	add_to_group("hordes")
	_area = owner as Area
	if _area == null:
		var n := get_parent()
		while n != null and not (n is Area):
			n = n.get_parent()
		_area = n as Area
	if members.is_empty():
		_make_members()


func _make_members() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(horde_id)
	var n := skins.size()
	for i in n:
		var off := -spread * 0.5 + spread * (i + 0.5) / n + rng.randf_range(-6.0, 6.0)
		members.append({"pid": "%s_%d" % [horde_id, i], "skin": skins[i], "off": off,
				"pace": rng.randf_range(0.85, 1.15), "pos": [anchor_x + off, lane_y],
				"hp": Zombie.MAX_HP, "dead": false})


# ------------------------------------------------------------------- frame

func _physics_process(delta: float) -> void:
	if _area == null or _area.streamer == null:
		return
	var any_live := false
	for m in members:
		var z := member(str(m.pid))
		if z != null:
			_record(m, z)
			if not _ground(z.global_position):
				_despawn(m, z)
				continue
			any_live = any_live or not z.dead
		else:
			var at := _where(m)
			if _ground(at):
				z = _spawn(m, at)
				any_live = any_live or not z.dead
	if not calm and _all_idle():
		_regroup()
	if calm and any_live:
		_advance(delta)
	for m in members:
		var z := member(str(m.pid))
		if z != null and not z.dead:
			z.drift_x = anchor_x + float(m.off) if calm else NAN


## A member that exists right now (null if its ground isn't loaded).
func member(pid: String) -> Zombie:
	var z = _nodes.get(pid)
	if not is_instance_valid(z):
		_nodes.erase(pid)
		return null
	return z as Zombie


## The members that exist right now.
func live_members() -> Array[Zombie]:
	var out: Array[Zombie] = []
	for m in members:
		var z := member(str(m.pid))
		if z != null and not z.dead:
			out.append(z)
	return out


func _ground(pos: Vector2) -> bool:
	return _area.streamer.loaded.has(_area.chunk_index(pos.x))


## Where a member that isn't there should appear: its place in the pack if
## they're calm, else (or dead) where it was.
func _where(m: Dictionary) -> Vector2:
	if calm and not bool(m.dead):
		return Vector2(anchor_x + float(m.off), lane_y)
	return SaveManager.a2v(m.pos, Vector2(anchor_x, lane_y))


func _spawn(m: Dictionary, at: Vector2) -> Zombie:
	var z: Zombie = ZOMBIE.instantiate()
	z.persist_id = str(m.pid)
	z.horde = horde_id
	z.skin = str(m.skin)
	z.pace = float(m.pace)
	z.patrol = 24.0
	add_child(z)
	z.load_state({"pos": SaveManager.v2a(at), "home": SaveManager.v2a(at), "hp": m.hp,
			"dead": m.dead, "facing": dir})
	z.brain.state_changed.connect(_on_member_state.bind(z))
	_nodes[str(m.pid)] = z
	return z


func _despawn(m: Dictionary, z: Zombie) -> void:
	_record(m, z)
	_nodes.erase(str(m.pid))
	_free(z)


## Out of the "zombies" group at once, so a copy spawned before it's gone
## doesn't think it's the duplicate (Zombie._ready).
func _free(z: Zombie) -> void:
	z.remove_from_group("zombies")
	z.queue_free()


func _record(m: Dictionary, z: Zombie) -> void:
	m.pos = SaveManager.v2a(z.global_position)
	m.hp = z.hp
	m.dead = z.dead


## Calm: the anchor walks the route, waiting for anyone who's fallen behind.
func _advance(delta: float) -> void:
	if is_equal_approx(from_x, to_x):
		return
	for m in members:
		var z := member(str(m.pid))
		if z != null and not z.dead and absf(z.global_position.x - (anchor_x + float(m.off))) > SLACK:
			return
	var lo := minf(from_x, to_x)
	var hi := maxf(from_x, to_x)
	anchor_x += dir * speed * delta
	if anchor_x >= hi:
		anchor_x = hi
		dir = -1
	elif anchor_x <= lo:
		anchor_x = lo
		dir = 1


## One of them noticed something: they all turn.
func _on_member_state(s: int, z: Zombie) -> void:
	if not calm or not is_instance_valid(z) or z.dead:
		return
	if s not in [ZombieBrain.S.ALERTED, ZombieBrain.S.CHASE, ZombieBrain.S.SEARCH, ZombieBrain.S.STAGGER]:
		return
	calm = false
	var t: Vector2 = z.brain.target
	var run := s in [ZombieBrain.S.CHASE, ZombieBrain.S.STAGGER] or z.brain.is_rushing()
	for o in live_members():
		if o == z:
			continue
		o.drift_x = NAN
		if run:
			o.brain.rush_to(t)
		else:
			o.brain.alert(t)


func _all_idle() -> bool:
	for z in live_members():
		if z.brain.state != ZombieBrain.S.IDLE:
			return false
	return true


## They've all given up: the pack forms up where they are.
func _regroup() -> void:
	calm = true
	var live := live_members()
	if live.is_empty():
		return
	var sum := 0.0
	for z in live:
		sum += z.global_position.x
	var lo := minf(from_x, to_x)
	var hi := maxf(from_x, to_x)
	anchor_x = clampf(sum / live.size(), lo, hi)


# ------------------------------------------------------------------ saving

func save_state() -> Dictionary:
	for m in members:
		var z := member(str(m.pid))
		if z != null:
			_record(m, z)
	return {"anchor": anchor_x, "dir": dir, "members": members.duplicate(true)}


## Loaded: everyone comes back calm, from their records.
func load_state(d: Dictionary) -> void:
	for z in _nodes.values():
		if is_instance_valid(z):
			_free(z)
	_nodes.clear()
	anchor_x = float(d.get("anchor", anchor_x))
	dir = int(d.get("dir", dir))
	calm = true
	var ms: Array = d.get("members", [])
	if not ms.is_empty():
		members.assign(ms.map(func(m): return (m as Dictionary).duplicate(true)))

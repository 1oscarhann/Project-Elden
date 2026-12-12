extends SequenceStep
## A zombie, from a sequence (Mr Pryce at the gate):
##   {"do": "zombie", "who": "pryce", "as": "scratcher", "or": "gate_zombie",
##    "place": <place>, "face": -1}
## Finds the zombie by name: one a step already named, or a persist_id (the
## area's own, even if its chunk isn't loaded right now: then it's brought
## back where "place" says). Takes it over from its brain (it stands where
## it is until told), and calls it "as" from then on. If it's dead (you
## killed Mr Pryce on the street), "or" is spawned fresh instead, so the
## scene still plays.
## Then, in this order, any of:
##   "place": <place>            put it there (out of sight)
##   "face": -1 / 1 / <place>
##   "anim": "attack"            play that anim
##   "sound": "growl"
##   "walk": <place>, "speed": 60  walk there (waits; lurches if fast)
##   "hit": 1, "dir": 1          hurt it (it bleeds; at 0 hp it dies)
##   "kill": true, "dir": 1      it drops
##   "release": true             its brain back, coming for you
const SCENE := "res://scenes/zombie/zombie.tscn"


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var z := _take(seq, a)
	if z == null:
		push_warning("zombie: no zombie '%s'" % a.get("who", ""))
		return
	z.scripted = not bool(a.get("release", false))
	if a.has("place"):
		z.place(seq.point(a.place, z))
	if a.has("face"):
		if a.face is float or a.face is int:
			z.set_facing(int(a.face))
		else:
			z.face_toward(seq.point(a.face, z))
	if a.has("sound"):
		z.sound(str(a.sound), float(a.get("volume", -4.0)))
	if a.has("anim") and not z.dead:
		z.visual.play(str(a.anim), 1.0, true)
	if a.has("walk"):
		var to := seq.point(a.walk, z)
		var speed := float(a.get("speed", Zombie.WALK))
		if not a.has("anim"):
			z.visual.play("lurch" if speed > Zombie.WALK else "shamble")
		await seq.until(func(): return not is_instance_valid(z) or z.dead or z.walk_to_x(to.x, speed), 10.0)
		if is_instance_valid(z) and not z.dead and not a.has("anim"):
			z.visual.play("idle")
	if a.has("hit"):
		z.take_hit(int(a.hit), int(a.get("dir", -z.facing)), "hit")
		if not z.dead:
			z.velocity.x = 0.0
			z.visual.play("stagger", 1.0, true)
	if bool(a.get("kill", false)) and not z.dead:
		z.take_hit(z.hp, int(a.get("dir", -z.facing)), "hit")
	if bool(a.get("release", false)) and not z.dead:
		var p := seq.player()
		if p != null:
			z.brain.alert(p.global_position)


## The zombie the step means (see the header), taken over.
static func _take(seq: SequencePlayer, a: Dictionary) -> Zombie:
	var who := str(a.get("who", ""))
	var as_name := str(a.get("as", who))
	var z := _find(seq, who)
	if z == null and _alive_unloaded(seq, who):
		z = _spawn(seq, who, a)
	if (z == null or z.dead) and a.has("or"):
		z = _find(seq, str(a.or))
		if z == null or z.dead:
			z = _spawn(seq, str(a.or), a)
	if z != null:
		seq.actors[as_name] = z
	return z


static func _find(seq: SequencePlayer, n: String) -> Zombie:
	var a = seq.actors.get(n)
	if a is Zombie and is_instance_valid(a) and not (a as Node).is_queued_for_deletion():
		return a
	for z in seq.get_tree().get_nodes_in_group("zombies"):
		if z is Zombie and z.persist_id == n and not z.is_queued_for_deletion():
			return z
	return null


## Its chunk's unloaded but it's still out there, alive.
static func _alive_unloaded(seq: SequencePlayer, n: String) -> bool:
	var area: Area = seq.main.area if seq.main != null else null
	var k := Area.id_key(n)
	if area == null or not area.streamer.saved.has(k):
		return false
	return not bool((area.streamer.saved[k] as Dictionary).get("dead", false))


## A zombie with this persist_id, in the loaded chunk where it'll stand. Its
## stale copy (in a chunk that loads later) sees it and goes.
static func _spawn(seq: SequencePlayer, n: String, a: Dictionary) -> Zombie:
	var area: Area = seq.main.area
	var at := seq.point(a.get("place", "player"), null)
	area.streamer.saved.erase(Area.id_key(n))
	var z := (load(SCENE) as PackedScene).instantiate() as Zombie
	z.persist_id = n
	z.name = n
	z.patrol = 0.0
	z.scripted = true
	var parent: Node = area.streamer.loaded.get(area.chunk_index(at.x), area.chunks)
	parent.add_child(z)
	z.place(at)
	z.home = at
	return z

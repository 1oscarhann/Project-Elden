extends SequenceStep
## {"do": "spawn", "what": "marsh", "as": "marsh", "at": <place>, "face": -1,
##  "anim": "idle", "set": {"flood_on": true}}: bring someone or something in,
## from data/actors.json (soldiers, Marsh, the truck, the patrol, a
## floodlight). Later steps call it by its "as" name (default: what). It
## belongs to the area, so it goes when the area does. Vehicles sit on the
## road line unless "at" gives a y.

const ACTORS := "res://data/actors.json"


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var what := str(a.get("what", ""))
	var as_name := str(a.get("as", what))
	var defs = JSON.parse_string(FileAccess.get_file_as_string(ACTORS))
	if not (defs is Dictionary) or not defs.has(what):
		push_warning("spawn: no actor '%s' in %s" % [what, ACTORS])
		return
	var def: Dictionary = defs[what]
	var n: Node2D = null
	if def.has("scene"):
		n = (load(str(def.scene)) as PackedScene).instantiate() as Node2D
	elif def.has("script"):
		n = Node2D.new()
		n.set_script(load(str(def.script)))
	if n == null:
		return
	var props: Dictionary = def.get("set", {}).duplicate()
	props.merge(a.get("set", {}), true)
	for k in props:
		n.set(k, props[k])
	if a.has("face") and "facing" in n:
		n.set("facing", int(a.face))
	n.name = as_name
	var at := seq.point(a.get("at"), null)
	var spec = a.get("at")
	if bool(def.get("road", false)) and not (spec is Dictionary and (spec as Dictionary).has("y")):
		at.y = Lanes.floor_y(Lanes.of(at.y)) + Vehicle.ROAD_Y
	var parent: Node = seq.main.area if seq.main.area != null else seq.main.world
	# Replacing one with the same name: the old one goes.
	var old = seq.actors.get(as_name)
	if old != null and is_instance_valid(old):
		old.queue_free()
	parent.add_child(n)
	n.global_position = at
	if n is CharacterBody2D:
		n.reset_physics_interpolation()
	if a.has("face") and n.has_method("set_facing"):
		n.set_facing(int(a.face))
	if a.has("anim") and n.has_method("hold_anim"):
		n.hold_anim(str(a.anim))
	seq.actors[as_name] = n

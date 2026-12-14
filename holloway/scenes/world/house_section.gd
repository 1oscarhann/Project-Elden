class_name HouseSection
extends Node2D
## A house cut open (This War of Mine style), built from the layout the art
## tool wrote next to the art: art/interior/<layout>.json. Collision, stairs,
## the cellar ladder, doors, hiding spots, the safe spot, lights and pickups
## all come from the same numbers the pixels were drawn from, so they can't
## drift apart. The node is the ground-floor floor line, left wall at x = 0.

@export var layout := "house14"
## 2: inside, the camera comes in close (whole numbers only) on the inside
## itself, filling the screen, instead of the whole drawn canvas.
@export var zoom := 1
## LaneDoor pair ids for the front door, the back door and the coal hatch.
@export var front_pair := ""
@export var back_pair := ""
@export var grate_pair := ""
## The ways out (the front door, the grate) stay shut until this story flag
## (No. 14 until the evacuation: mum said don't open the door). "" = open.
@export var exit_flag := ""
## "dialogue_id:key" said the first time one won't open.
@export var exit_locked_line := ""
## The back door alone stays shut until this flag (the petrol station's,
## until you've slept). "" = it follows nothing.
@export var back_flag := ""
@export var back_locked_line := ""

const LIGHTS := {
	# kind: [radius, colour, energy, stealth strength, flicker, (height: 16)]
	"tv": [80.0, Color(0.6, 0.7, 0.92), 1.0, 0.5, "tv"],
	"candle": [64.0, Color(1.0, 0.7, 0.38), 1.1, 0.45, "candle"],
	"moon": [60.0, Color(0.55, 0.62, 0.8), 0.45, 0.2, "none"],
	"street_spill": [50.0, Color(1.0, 0.68, 0.36), 0.45, 0.2, "none"],
	"grate": [44.0, Color(1.0, 0.68, 0.36), 0.55, 0.15, "none"],
	# Grey first light through a shop window: brighter than the moon, no warmth.
	"dawn": [80.0, Color(0.62, 0.68, 0.82), 0.7, 0.25, "none", 60.0],
	# The farm's yard lamp, mercury-white, through a gap in the barn boards.
	"yard": [96.0, Color(0.8, 0.88, 0.9), 0.9, 0.25, "none", 60.0],
}

var data := {}


## Its "dawn" window lights: in an area whose time of day changes
## (TimeOfDay), they turn to moonlight at night.
var _daylight: Array[Lamp] = []


func _ready() -> void:
	var path := "res://art/interior/%s.json" % layout
	data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary):
		push_warning("HouseSection: no layout %s" % path)
		return
	_art()
	_solids()
	_paths()
	_doors()
	_hiding()
	_lights()
	_pickups()
	_safe_and_camera()
	if not _daylight.is_empty():
		add_to_group("daylight")
		var tod := get_tree().get_first_node_in_group("time_of_day") as TimeOfDay
		if tod != null and tod.phase != "":
			set_daylight(tod.phase)


## TimeOfDay: the phase changed (or you just walked in).
func set_daylight(p: String) -> void:
	var spec: Array = LIGHTS.dawn if p == "dawn" else LIGHTS.moon
	for lamp in _daylight:
		lamp.restyle(spec[0], spec[1], spec[2], spec[3])
		lamp.height = spec[5] if spec.size() > 5 else 16.0


func _v(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


func _art() -> void:
	var s := Sprite2D.new()
	s.name = "Art"
	s.texture = load("res://art/interior/%s.tres" % layout)
	s.centered = false
	s.position = _v(data.canvas_offset)
	s.z_index = -2
	add_child(s)


func _solids() -> void:
	var i := 0
	for r in data.solids:
		var b := SolidBlock.new()
		b.name = "Solid%d" % i
		b.position = Vector2(r[0], r[1])
		b.size = Vector2(r[2], r[3])
		b.occlude = true
		add_child(b)
		i += 1
	for r in data.platforms:
		var b := SolidBlock.new()
		b.name = "Platform%d" % i
		b.position = Vector2(r[0], r[1])
		b.size = Vector2(r[2], r[3])
		b.one_way = true
		add_child(b)
		i += 1
	for r in data.occluders:
		var o := LightOccluder2D.new()
		var poly := OccluderPolygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(r[0], r[1]), Vector2(r[0] + r[2], r[1]),
				Vector2(r[0] + r[2], r[1] + r[3]), Vector2(r[0], r[1] + r[3])])
		o.occluder = poly
		add_child(o)


func _paths() -> void:
	var i := 0
	for s in data.stairs:
		var cp := ClimbPath.new()
		cp.name = "Stairs%d" % i
		cp.kind = "stairs"
		cp.bottom = _v(s.bottom)
		cp.top = _v(s.top)
		add_child(cp)
		i += 1
	for l in data.ladders:
		var cp := ClimbPath.new()
		cp.name = "Ladder%d" % i
		cp.kind = "ladder"
		cp.bottom = _v(l.bottom)
		cp.top = _v(l.top)
		add_child(cp)
		i += 1


func _doors() -> void:
	var doors: Dictionary = data.doors
	for k in [["front", front_pair], ["back", back_pair]]:
		if doors.has(k[0]) and k[1] != "":
			var d := LaneDoor.new()
			d.name = "Door_" + k[0]
			d.pair_id = k[1]
			d.position = _v(doors[k[0]])
			if k[0] == "front":
				_shut(d)
			elif back_flag != "":
				d.opens_on_flag = back_flag
				d.locked_line = back_locked_line
			add_child(d)
	if grate_pair != "":
		for l in data.lights:
			if l.kind == "grate":
				var d := LaneDoor.new()
				d.name = "Door_grate"
				d.pair_id = grate_pair
				d.sound = "clunk"
				d.crouch_through = true
				d.position = Vector2(l.pos[0], data.floors.cellar)
				_shut(d)
				add_child(d)


func _shut(d: LaneDoor) -> void:
	d.opens_on_flag = exit_flag
	d.locked_line = exit_locked_line


func _hiding() -> void:
	for h in data.hide:
		var s := HidingSpot.new()
		s.name = "Hide_" + str(h.kind)
		s.kind = h.kind
		s.position = _v(h.pos)
		s.hidden_z = -3                # behind the house art: properly gone
		# A door to pull to; behind a counter or into hay there's no door.
		s.sound = "door" if str(h.kind) in ["under_stairs", "cupboard", "wardrobe"] else "step"
		add_child(s)


func _lights() -> void:
	for l in data.lights:
		var spec: Array = LIGHTS.get(l.kind, LIGHTS.moon)
		var lamp := Lamp.new()
		lamp.name = "Light_" + str(l.kind)
		lamp.position = _v(l.pos)
		lamp.radius = spec[0]
		lamp.color = spec[1]
		lamp.energy = spec[2]
		lamp.strength = spec[3]
		lamp.flicker = spec[4]
		lamp.height = spec[5] if spec.size() > 5 else 16.0     # light from outside comes in high
		lamp.shadow_enabled = true
		lamp.shadow_color = Color(0, 0, 0, 0.9)
		add_child(lamp)
		if l.kind == "dawn":
			_daylight.append(lamp)
		if l.kind == "candle":
			var flame := ColorRect.new()
			flame.color = Color(1.0, 0.86, 0.55)
			flame.position = _v(l.pos) + Vector2(0, -2)
			flame.size = Vector2(1, 2)
			var mat := CanvasItemMaterial.new()
			mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			flame.material = mat
			add_child(flame)


func _pickups() -> void:
	var scene := preload("res://scenes/props/pickup.tscn")
	var i := 0
	for p in data.pickups:
		var pk: Pickup = scene.instantiate()
		pk.name = "Pickup_%s_%d" % [p.kind, i]
		pk.item = p.kind
		pk.position = _v(p.pos)
		add_child(pk)
		i += 1


func _safe_and_camera() -> void:
	if data.has("safe_spot"):
		var s := SafeSpot.new()
		s.name = "Safe"
		s.position = _v(data.safe_spot)
		s.reach = Vector2(70, 70)
		add_child(s)
	# Inside, the camera stops following and frames the whole drawn canvas
	# (the house, its neighbours' walls, the sky over the roof), like a stage.
	var art := get_node("Art") as Sprite2D
	var canvas := Rect2(_v(data.canvas_offset), art.texture.get_size())
	var z := CameraZone.new()
	z.name = "CameraZone"
	z.position = canvas.position - Vector2(40, 40)
	z.size = canvas.size + Vector2(80, 80)
	z.fixed = true
	z.fixed_center = canvas.get_center() - z.position
	z.priority = 10
	if zoom > 1:
		# The inside: the walls' box, the floor slab at the bottom.
		var size := _v(data.size)
		var inside := Rect2(Vector2(0, 12.0 - size.y), size)
		z.zoom = zoom
		z.fixed_center = inside.get_center() - z.position
	add_child(z)

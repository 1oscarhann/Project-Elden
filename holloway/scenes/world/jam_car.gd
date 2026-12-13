@tool
class_name JamCar
extends Node2D
## One of the bypass jam's abandoned cars (art/jam/<kind>.png/.json). The node
## sits at the bottom centre of the car, on the carriageway; facing 1 = nose
## right. Its .json gives anchors in sprite pixels: head, tail (lights),
## inside (an open door: where a pickup or a hide goes), cover (x0..x1 of the
## body, for its shadow), and for some kinds mark (the van's crossroads mark)
## or fire (the burnt one's seat of the fire).
##   lights "off"    flat batteries, or nobody left them on
##          "on"     headlights left on: a beam forward (throws shadows), a
##                   glow round the lens, the lens itself, and a red tail
##          "dying"  on, but going: they dim, yellow, stutter, and give out
##                   after `life` seconds, for good
## The burnt one never has lights; with `burning` it carries a Fire.

const ART := "res://art/jam/"
const HEAD := Color(1.0, 0.94, 0.8)
const TAIL := Color(0.9, 0.08, 0.06)

@export_enum("estate", "hatch", "mpv", "saloon", "van", "burnt") var kind := "estate"
@export var facing := 1
@export_enum("off", "on", "dying") var lights := "off"
## "dying": seconds of battery left once the scene starts.
@export var life := 40.0
## The burnt one only: still alight.
@export var burning := true
## Lights stay off until this story flag is set ("dusk": a battery shouldn't
## run down while you sleep through the day). "" = on from the start.
@export var lights_flag := ""

var spec := {}
var head: Lamp
var fire: Fire
var _rig: Node2D
var _lens: ColorRect
var _glow: Lamp
var _tail: ColorRect
var _tail_glow: Lamp


func _ready() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(ART + kind + ".json"))
	spec = d if d is Dictionary else {"size": [120, 58], "cover": [18, 100]}
	var size: Array = spec.size
	# Everything on a rig mirrored by facing, so anchors flip with the art.
	_rig = Node2D.new()
	_rig.scale.x = -1.0 if facing < 0 else 1.0
	add_child(_rig)
	var s := Sprite2D.new()
	s.texture = load(ART + kind + ".tres")
	s.centered = false
	s.position = Vector2(-float(size[0]) * 0.5, -float(size[1]))
	_rig.add_child(s)
	if Engine.is_editor_hint():
		return
	_shadow()
	if kind == "burnt":
		if burning and spec.has("fire"):
			fire = Fire.new()
			fire.position = at(spec.fire) + Vector2(0, 8)
			_rig.add_child(fire)
	elif lights != "off":
		if lights_flag != "" and not ChapterManager.get_flag(lights_flag):
			ChapterManager.flag_changed.connect(_on_flag)
		else:
			_lights()
	add_to_group("persist")


## Sprite pixels to rig-local (rig origin = bottom centre of the art).
func at(p: Array) -> Vector2:
	var size: Array = spec.size
	return Vector2(float(p[0]) - float(size[0]) * 0.5, float(p[1]) - float(size[1]))


## An anchor in world space (facing applied).
func anchor(key: String) -> Vector2:
	if not spec.has(key):
		return global_position
	return _rig.to_global(at(spec[key]))


func lights_on() -> bool:
	return head != null and head.is_lit()


## The body throws a shadow: its lower half, between the wheels' arches.
func _shadow() -> void:
	var c: Array = spec.cover
	var x0 := at([c[0], 0]).x
	var x1 := at([c[1], 0]).x
	var occ := LightOccluder2D.new()
	var poly := OccluderPolygon2D.new()
	poly.polygon = PackedVector2Array([Vector2(x0 + 2, -26), Vector2(x1 - 2, -26),
			Vector2(x1, -6), Vector2(x0, -6)])
	occ.occluder = poly
	_rig.add_child(occ)


func _lights() -> void:
	var hp := at(spec.head)
	head = Lamp.new()
	head.name = "Headlight"
	head.falloff = "beam"
	head.beam_deg = 28.0
	head.radius = 260.0
	head.strength = 0.85
	head.color = HEAD
	head.energy = 2.2
	head.height = 16.0
	head.shadow_enabled = true
	head.shadow_color = Color(0, 0, 0, 0.85)
	head.position = hp + Vector2(2, 0)
	if lights == "dying":
		head.flicker = "dying"
		head.life = life
		head.died.connect(_on_died)
	_rig.add_child(head)
	_glow = Lamp.new()
	_glow.radius = 26.0
	_glow.strength = 0.15
	_glow.color = HEAD
	_glow.energy = 1.0
	_glow.position = hp
	_rig.add_child(_glow)
	_lens = ColorRect.new()
	_lens.color = HEAD
	_lens.size = Vector2(2, 3)
	_lens.position = hp - Vector2(1, 1)
	_lens.material = _unshaded()
	_rig.add_child(_lens)
	if spec.has("tail"):
		var tp := at(spec.tail)
		_tail = ColorRect.new()
		_tail.color = TAIL
		_tail.size = Vector2(2, 3)
		_tail.position = tp - Vector2(1, 1)
		_tail.material = _unshaded()
		_rig.add_child(_tail)
		_tail_glow = Lamp.new()
		_tail_glow.radius = 34.0
		_tail_glow.strength = 0.08
		_tail_glow.color = TAIL
		_tail_glow.energy = 1.1
		_tail_glow.position = tp - Vector2(3, 0)
		_rig.add_child(_tail_glow)


## The glow, lens and tail follow the beam down as the battery goes.
func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or head == null or lights != "dying" or not head.is_lit():
		return
	var k := head.energy / 2.2
	_glow.energy = 1.0 * k
	_lens.modulate.a = clampf(0.3 + k, 0.0, 1.0)
	if _tail_glow != null:
		_tail_glow.energy = 1.1 * k
		_tail.modulate.a = clampf(0.3 + k, 0.0, 1.0)


func _on_flag(flag_name: String, value: Variant) -> void:
	if flag_name == lights_flag and value and head == null:
		ChapterManager.flag_changed.disconnect(_on_flag)
		_lights()


## A dying battery stays as run down as you left it (chunks come and go).
func save_state() -> Dictionary:
	return {"life": head.life if head != null else life, "dead": head != null and not head.is_lit()}


func load_state(d: Dictionary) -> void:
	if head == null or lights != "dying":
		return
	head.life = float(d.get("life", head.life))
	if bool(d.get("dead", false)):
		head.set_lit(false)
		_on_died()


func _on_died() -> void:
	for n: Lamp in [_glow, _tail_glow]:
		if n != null:
			n.set_lit(false)
	for r: ColorRect in [_lens, _tail]:
		if r != null:
			r.visible = false


func _unshaded() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m

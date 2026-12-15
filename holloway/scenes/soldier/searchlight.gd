class_name Searchlight
extends Node2D
## A watchtower's searchlight (the layout's `SEARCHLIGHTS`). The node sits at
## the lamp, up on the tower. Its beam comes down onto the ground `drop` px
## below and sweeps between sweep_from and sweep_to (x offsets from the lamp)
## and back, once every `period` seconds.
##
## Where it lands is a hard white pool. You're lit in it (it's a light source,
## so the dead see you too), and the sentry up there sees you. The moment it's
## on you the beam slows (LINGER: he's not sure), which is your tell: get out
## of it. SPOT_TIME in it and it's the alarm (CampAlarm), and the beam stays
## on you while you're in the open. Hidden, you're not there. Out of it for
## LOSE_TIME, it goes back to sweeping.

const POOL := 30.0               # half the pool's width on the ground: "in the beam"
const SPOT_TIME := 0.6
## The sweep's speed while he's half seen something.
const LINGER := 0.25
const TRACK_SPEED := 120.0
const LOSE_TIME := 2.0
const WHITE := Color(0.9, 0.95, 1.0)

@export var sweep_from := -140.0
@export var sweep_to := 140.0
@export var period := 10.0
@export var drop := 170.0
@export var on := true
@export var persist_id := ""

## Where the beam lands now (x offset from the lamp).
var aim_x := 0.0
var tracking := false
## How long you've been in the beam (towards SPOT_TIME).
var seen := 0.0

var beam: Lamp
var pool: Lamp
var _phase := 0.0
var _lost := 0.0
var _report_t := 0.0
var _lens: ColorRect


func _ready() -> void:
	add_to_group("searchlights")
	add_to_group("persist")
	z_index = 2
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	beam = Lamp.new()
	beam.falloff = "beam"
	beam.radius = drop * 1.4
	beam.beam_deg = 9.0
	beam.strength = 0.0             # the pool is what counts for stealth
	beam.color = WHITE
	beam.energy = 1.2
	beam.height = 60.0
	add_child(beam)
	pool = Lamp.new()
	pool.falloff = "pool"
	pool.radius = 72.0
	pool.scale = Vector2(1.0, 0.45)
	pool.strength = 1.0
	pool.color = WHITE
	pool.energy = 3.2
	pool.height = 90.0
	add_child(pool)
	_lens = ColorRect.new()
	_lens.size = Vector2(4, 3)
	_lens.position = Vector2(-2, -1)
	_lens.color = WHITE
	_lens.use_parent_material = false
	var lm := CanvasItemMaterial.new()
	lm.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_lens.material = lm
	add_child(_lens)
	aim_x = sweep_from
	set_on(on)
	_place()


func set_on(value: bool) -> void:
	on = value
	beam.set_lit(on)
	pool.set_lit(on)
	_lens.visible = on
	if not on:
		tracking = false
		seen = 0.0
	queue_redraw()


func ground_y() -> float:
	return global_position.y + drop


## The player's standing in the pool, in the open.
func in_beam(p: Player) -> bool:
	if p == null or not on or p.is_dead() or p.is_hidden():
		return false
	if Lanes.of(p.global_position.y) != Lanes.of(ground_y()) or absf(p.global_position.y - ground_y()) > 40.0:
		return false
	return absf(p.global_position.x - (global_position.x + aim_x)) <= POOL


func _physics_process(delta: float) -> void:
	if not on:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	var hit := in_beam(p)
	if tracking:
		if hit or (p != null and not p.is_hidden() and not p.is_dead()
				and absf(p.global_position.x - (global_position.x + aim_x)) <= POOL * 3.0
				and Lanes.of(p.global_position.y) == Lanes.of(ground_y())):
			_lost = 0.0
			var want := clampf(p.global_position.x - global_position.x, minf(sweep_from, sweep_to) - 80.0,
					maxf(sweep_from, sweep_to) + 80.0)
			aim_x = move_toward(aim_x, want, TRACK_SPEED * delta)
			_report_t -= delta
			if _report_t <= 0.0:
				_report_t = 1.0
				get_tree().call_group("alarm", "report", p.global_position)
		else:
			_lost += delta
			if _lost >= LOSE_TIME:
				tracking = false
				seen = 0.0
				_phase = _phase_for(aim_x)
	else:
		_phase = fmod(_phase + delta / period * (LINGER if seen > 0.0 else 1.0), 1.0)
		aim_x = lerpf(sweep_from, sweep_to, (1.0 - cos(_phase * TAU)) * 0.5)
		if hit:
			seen += delta
			if seen >= SPOT_TIME:
				tracking = true
				_lost = 0.0
				_report_t = 1.0
				SoldierBarks.say(self, "searchlight", true)
				get_tree().call_group("alarm", "raise", p.global_position, self)
		else:
			seen = maxf(0.0, seen - delta * 0.5)
	_place()


## Where in its sweep (0..1) the beam is at offset x, heading on.
func _phase_for(x: float) -> float:
	var span := sweep_to - sweep_from
	if absf(span) < 1.0:
		return 0.0
	var k := clampf((x - sweep_from) / span, 0.0, 1.0)
	return acos(1.0 - 2.0 * k) / TAU


func _place() -> void:
	var land := Vector2(aim_x, drop - 8.0)
	pool.position = land
	beam.rotation = land.angle()
	queue_redraw()


## The shaft in the air: faint, additive, brighter at the lamp.
func _draw() -> void:
	if not on:
		return
	var land := Vector2(aim_x, drop)
	var side := (land.normalized().orthogonal()) * POOL * 0.9
	var pts := PackedVector2Array([Vector2(-2, 0), Vector2(2, 0), land + side, land - side])
	var c0 := Color(WHITE, 0.10)
	var c1 := Color(WHITE, 0.025)
	draw_polygon(pts, PackedColorArray([c0, c0, c1, c1]))


func save_state() -> Dictionary:
	return {"on": on, "aim": aim_x, "phase": _phase}


func load_state(d: Dictionary) -> void:
	_phase = float(d.get("phase", _phase))
	aim_x = float(d.get("aim", aim_x))
	tracking = false
	seen = 0.0
	set_on(bool(d.get("on", on)))
	_place()

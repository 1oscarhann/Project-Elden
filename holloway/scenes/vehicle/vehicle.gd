class_name Vehicle
extends Node2D
## The line's vehicles: the patrol 4x4 and the floodlight truck. Scripted only:
## the `vehicle` sequence step drives them (drive_to), switches the engine
## and the lights, fades the tail lights.
##
## The node sits on the road surface (street lane: y 44, where parked cars
## sit) under the middle of the body. The art and every anchor (wheels,
## headlight, tail light, floodlight) come from art/line/<kind>.png/.json,
## written by tools/art/vehicles.py: nothing here knows a pixel.
##
##   headlights  a beam Lamp with shadows, and the lens glowing (unshaded)
##   tail lights red, unshaded: in the dark they're the last colour on screen
##   floodlight  the truck's mast: a hard white Lamp and a pool on the road
##   engine      a looping diesel (pitch rises with speed) and a noise every
##               half second (NoiseManager "engine", 380 px): zombies hear it

signal arrived

const ART := "res://art/line/"
## Where the road is, below a lane's floor (the parked cars' line).
const ROAD_Y := 44.0
const HEAD := Color(1.0, 0.95, 0.84)
const TAIL := Color(0.78, 0.07, 0.06)
const FLOOD := Color(0.9, 0.95, 1.0)
const NOISE_EVERY := 0.5

@export_enum("patrol", "truck") var kind := "truck"
## +1 faces right, -1 left (the whole vehicle is mirrored, lights and all).
@export var facing := 1
@export var engine_on := true
@export var lights_on := true
@export var flood_on := false

var speed := 0.0
var spec := {}

var _body: Node2D
var _sprite: Sprite2D
var _wheels: Array[Sprite2D] = []
var _wheel_r: Array[float] = []
var _head: Lamp
var _head_glow: Lamp
var _lens: ColorRect
var _tail: ColorRect
var _tail_glow: Lamp
var _flood: Lamp
var _flood_pool: Lamp
var _flood_lens: ColorRect
var _engine: AudioStreamPlayer2D
var _target := NAN
var _max_speed := 80.0
var _accel := 40.0
var _brake := true
var _travel := 0.0
var _noise_t := 0.0
var _idle_t := 0.0


func _ready() -> void:
	add_to_group("vehicles")
	var d = JSON.parse_string(FileAccess.get_file_as_string(ART + kind + ".json"))
	spec = d if d is Dictionary else {}
	_build()
	set_facing(facing)
	set_lights(lights_on)
	set_flood(flood_on)
	set_engine(engine_on)


# --------------------------------------------------------------------- API

## Drive to x and stop there (braking in time). max_speed px/s.
func drive_to(x: float, max_speed := 80.0, accel := 40.0) -> void:
	_target = x
	_max_speed = max_speed
	_accel = accel
	_brake = true
	if not engine_on:
		set_engine(true)


## Drive away along dir and keep going (never "arrives"): the end of (e).
func drive_off(dir: int, max_speed := 90.0, accel := 30.0) -> void:
	set_facing(dir)
	_target = global_position.x + dir * 100000.0
	_max_speed = max_speed
	_accel = accel
	_brake = false
	if not engine_on:
		set_engine(true)


func is_driving() -> bool:
	return not is_nan(_target)


func stop() -> void:
	_target = NAN
	speed = 0.0


func set_facing(dir: int) -> void:
	if dir == 0:
		return
	facing = signi(dir)
	if _body != null:
		_body.scale.x = facing


func set_engine(on: bool) -> void:
	engine_on = on
	if _engine == null:
		return
	if on and not _engine.playing:
		_engine.play()
	elif not on:
		_engine.stop()


func set_lights(on: bool) -> void:
	lights_on = on
	for n in [_head, _head_glow, _tail_glow]:
		if n != null:
			n.set_lit(on)
	for r in [_lens, _tail]:
		if r != null:
			r.visible = on
			r.modulate.a = 1.0


func set_flood(on: bool) -> void:
	flood_on = on
	for n in [_flood, _flood_pool]:
		if n != null:
			n.set_lit(on)
	if _flood_lens != null:
		_flood_lens.visible = on


## Tail lights (and headlights) fade out over `time`: the truck going into
## the dark at the end of the prologue.
func fade_lights(time: float) -> void:
	var tw := create_tween().set_parallel(true)
	for n in [_head, _head_glow, _tail_glow, _flood, _flood_pool]:
		if n != null and n.is_lit():
			tw.tween_property(n, "energy", 0.0, time)
	for r in [_lens, _tail, _flood_lens]:
		if r != null and r.visible:
			tw.tween_property(r, "modulate:a", 0.0, time)


func headlight() -> Lamp:
	return _head


func floodlight() -> Lamp:
	return _flood


# ------------------------------------------------------------------ inside

func _physics_process(delta: float) -> void:
	if not is_nan(_target):
		var dist := _target - global_position.x
		var want := signf(dist) * _max_speed
		if _brake:
			# Slow down in time to stop on the mark: v = sqrt(2 a d).
			want = signf(dist) * minf(_max_speed, sqrt(2.0 * _accel * absf(dist)))
		speed = move_toward(speed, want, _accel * delta)
		set_facing(int(signf(speed)) if absf(speed) > 1.0 else facing)
		global_position.x += speed * delta
		if _brake and absf(dist) < 0.6 and absf(speed) < 3.0:
			global_position.x = _target
			_target = NAN
			speed = 0.0
			arrived.emit()
	_travel += absf(speed) * delta
	_animate(delta)
	if engine_on:
		_noise_t -= delta
		if _noise_t <= 0.0:
			_noise_t = NOISE_EVERY
			NoiseManager.make(global_position, "engine", -1.0, self)
		if _engine != null:
			_engine.pitch_scale = 0.8 + absf(speed) / 140.0


func _animate(delta: float) -> void:
	# Wheels: 4 frames is a fifth of a turn (five studs).
	for i in _wheels.size():
		var circ := TAU * _wheel_r[i] / 5.0
		_wheels[i].frame = int(_travel / (circ / 4.0)) % 4
	# The body: a little float on the springs when moving, a shudder idling.
	if _sprite == null:
		return
	if absf(speed) > 2.0:
		_sprite.position.y = _base_y() - (1.0 if sin(_travel * 0.09) > 0.6 else 0.0)
	elif engine_on:
		_idle_t += delta
		_sprite.position.y = _base_y() - (1.0 if fmod(_idle_t, 0.16) < 0.05 else 0.0)
	else:
		_sprite.position.y = _base_y()


func _base_y() -> float:
	return -float(spec.get("size", [0, 0])[1])


## Sprite pixel (from the .json) to the body's local space.
func _at(p: Array) -> Vector2:
	var size: Array = spec.get("size", [0, 0])
	return Vector2(float(p[0]) - float(size[0]) * 0.5, float(p[1]) - float(size[1]))


func _unshaded() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m


func _build() -> void:
	var size: Array = spec.get("size", [96, 56])
	_body = Node2D.new()
	_body.name = "Body"
	add_child(_body)
	_sprite = Sprite2D.new()
	_sprite.texture = load(ART + kind + ".tres")
	_sprite.centered = false
	_sprite.position = Vector2(-float(size[0]) * 0.5, -float(size[1]))
	_body.add_child(_sprite)
	for w: Array in spec.get("wheels", []):
		var r := int(w[2])
		var ws := Sprite2D.new()
		ws.texture = load(ART + "wheel_%d.tres" % r)
		ws.hframes = 4
		ws.position = _at([w[0], w[1]])
		_body.add_child(ws)
		_wheels.append(ws)
		_wheel_r.append(float(r))
	# The headlight: a beam forward that throws shadows, a soft glow round the
	# lens, and the lens itself.
	if spec.has("head"):
		var hp := _at(spec.head)
		_head = Lamp.new()
		_head.falloff = "beam"
		_head.beam_deg = 30.0
		_head.radius = 300.0
		_head.strength = 0.9
		_head.color = HEAD
		_head.energy = 2.4
		_head.height = 18.0
		_head.shadow_enabled = true
		_head.shadow_color = Color(0, 0, 0, 0.85)
		_head.position = hp + Vector2(2, 0)
		_body.add_child(_head)
		_head_glow = Lamp.new()
		_head_glow.radius = 30.0
		_head_glow.strength = 0.2
		_head_glow.color = HEAD
		_head_glow.energy = 1.2
		_head_glow.position = hp
		_body.add_child(_head_glow)
		_lens = ColorRect.new()
		_lens.color = HEAD
		_lens.size = Vector2(3, 3)
		_lens.position = hp - Vector2(1, 1)
		_lens.material = _unshaded()
		_body.add_child(_lens)
	# The tail light: red, unshaded, with a small red glow on the road.
	if spec.has("tail"):
		var tp := _at(spec.tail)
		_tail = ColorRect.new()
		_tail.color = TAIL
		_tail.size = Vector2(2, 4)
		_tail.position = tp - Vector2(1, 2)
		_tail.material = _unshaded()
		_body.add_child(_tail)
		_tail_glow = Lamp.new()
		_tail_glow.radius = 46.0
		_tail_glow.strength = 0.1
		_tail_glow.color = TAIL
		_tail_glow.energy = 1.4
		_tail_glow.position = tp - Vector2(4, 0)
		_body.add_child(_tail_glow)
	# The truck's floodlight: hard white from the mast, and a pool ahead.
	if spec.has("flood"):
		var fp := _at(spec.flood)
		_flood = Lamp.new()
		_flood.radius = 380.0
		_flood.strength = 1.0
		_flood.color = FLOOD
		_flood.energy = 3.0
		_flood.height = 90.0
		_flood.shadow_enabled = true
		_flood.shadow_color = Color(0, 0, 0, 0.9)
		_flood.position = fp
		_body.add_child(_flood)
		_flood_pool = Lamp.new()
		_flood_pool.radius = 200.0
		_flood_pool.falloff = "pool"
		_flood_pool.strength = 0.7
		_flood_pool.color = FLOOD
		_flood_pool.energy = 2.6
		_flood_pool.height = 120.0
		_flood_pool.scale = Vector2(1.0, 0.4)
		_flood_pool.position = Vector2(fp.x + 40.0, -ROAD_Y + 6.0)
		_body.add_child(_flood_pool)
		_flood_lens = ColorRect.new()
		_flood_lens.color = FLOOD
		_flood_lens.size = Vector2(2, 6)
		_flood_lens.position = fp - Vector2(1, 3)
		_flood_lens.material = _unshaded()
		_body.add_child(_flood_lens)
	_engine = AudioStreamPlayer2D.new()
	_engine.stream = AudioDirector.get_stream("engine")
	_engine.volume_db = -8.0
	_engine.max_distance = 900.0
	_engine.attenuation = 1.4
	_engine.bus = AudioDirector.WORLD_BUS
	add_child(_engine)

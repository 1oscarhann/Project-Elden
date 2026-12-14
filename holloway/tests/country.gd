extends "res://tests/smoke.gd"
## Phase 3.3: the countryside art, lit. No game: it builds dioramas of the
## new pieces in code (the bypass jam, the petrol station, a hedged lane, the
## farm, the fields under the bypass bridge, the valley with the line's camp,
## and the three cross-sections: the petrol shop, the farmhouse, the barn),
## each with its sky, the darkness, the moon and its own lights, and shoots
## every one at night and again at dawn.
##     godot --path . res://tests/country.tscn            (with screenshots)
##     godot --headless --path . res://tests/country.tscn (the checks only)
## Headless it checks the pieces themselves: every texture is there at its
## size, each layout builds a HouseSection whose stairs, ladders, hides and
## safe spot stand on floors, a jam car's headlight sits on its lens and
## dies when its battery does, a fire lights you up for LightSense, the yard
## lamp is lit, the new hiding kinds hold two.

const SIZES := {
	"characters/raider_a": Vector2(384, 96), "country/armco": Vector2(128, 20),
	"country/bank": Vector2(256, 120), "country/bank_path": Vector2(256, 120),
	"country/bypass_ground": Vector2(128, 96), "country/far_camp": Vector2(320, 90),
	"country/far_dawn": Vector2(640, 120), "country/far_night": Vector2(640, 120),
	"country/field_back": Vector2(256, 140), "country/field_ground": Vector2(128, 48),
	"country/gate": Vector2(64, 50), "country/hedge_tree_a": Vector2(168, 176),
	"country/hedge_tree_b": Vector2(168, 176), "country/hedgerow": Vector2(256, 96),
	"country/hedgerow_gap": Vector2(256, 96), "country/hill_crest": Vector2(640, 120),
	"country/lane_ground": Vector2(128, 96), "country/moon": Vector2(48, 48),
	"country/overpass": Vector2(224, 170), "country/road_sign": Vector2(64, 84),
	"country/sky_dawn": Vector2(320, 220), "country/sky_night": Vector2(320, 220),
	"country/track_ground": Vector2(128, 96), "country/valley": Vector2(640, 220),
	"country/valley_dawn": Vector2(640, 220),
	"country/yard_ground": Vector2(128, 96), "farm/bales": Vector2(88, 58),
	"farm/barn": Vector2(288, 200), "farm/house": Vector2(256, 210), "farm/trough": Vector2(44, 18),
	"farm/yard_lamp": Vector2(34, 120), "fg/country_strip": Vector2(1024, 96),
	"fg/hedge_strip": Vector2(1024, 96), "interior/barn": Vector2(448, 220),
	"interior/farmhouse": Vector2(480, 264), "interior/petrol": Vector2(344, 152),
	"jam/burnt": Vector2(119, 58), "jam/estate": Vector2(125, 58), "jam/fire": Vector2(320, 56),
	"jam/hatch": Vector2(107, 58), "jam/mark": Vector2(80, 40), "jam/mpv": Vector2(121, 58),
	"jam/saloon": Vector2(119, 58), "jam/smoke": Vector2(384, 80), "jam/stencils": Vector2(576, 28),
	"jam/strewn": Vector2(192, 12), "jam/tracks": Vector2(128, 12), "jam/van": Vector2(139, 58),
	"petrol/canopy": Vector2(288, 112), "petrol/forecourt": Vector2(256, 96),
	"petrol/pumps": Vector2(72, 60), "petrol/shop": Vector2(256, 150),
	"petrol/totem": Vector2(44, 128),
}

## The darkness by time of day (TimeOfDay.DARKNESS): night as in town; dawn
## lighter, colder and (with the post FX haze) flatter.
const DARK := TimeOfDay.DARKNESS
## Behind the sky art (only shows if something's left a gap).
const BACKING := {"night": Color(0.02, 0.024, 0.035), "dawn": Color(0.14, 0.15, 0.18)}

## Each set is a 640x360 frame of world, this far apart (lights don't reach).
const SET_W := 3000.0
## Floor at 0 (street lane); the camera frames y -260..100, like a street.
const CAM_Y := -80.0

var stage: Node2D
var dark: CanvasModulate
var cam: Camera2D
var moon: Moonlight
var fx: CanvasLayer
var _unshaded: CanvasItemMaterial
## COUNTRY_ONLY=bypass,inside (env): shoot just those sets (quick looks).
var _only: PackedStringArray = []


func _init() -> void:
	suite = "country"


func _run() -> void:
	await _frames(2)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	var only := OS.get_environment("COUNTRY_ONLY")
	if only != "":
		_only = only.split(",")
	_unshaded = CanvasItemMaterial.new()
	_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	fx = load("res://scenes/ui/post_fx.tscn").instantiate()
	get_tree().root.add_child(fx)
	await _pieces()
	await _sections()
	await _runtime()
	for mode in ["night", "dawn"]:
		await _shoot(mode)
	_finish()


# ------------------------------------------------------------------ checks

func _pieces() -> void:
	var bad: Array[String] = []
	for k: String in SIZES:
		var t := load("res://art/%s.tres" % k) as Texture2D
		if t == null or t.get_size() != SIZES[k]:
			bad.append("%s (%s)" % [k, t.get_size() if t else "missing"])
	_check(bad.is_empty(), "every countryside texture loads at its size (%d)%s" % [SIZES.size(),
			"" if bad.is_empty() else ": " + ", ".join(bad)])
	var jsons := 0
	for kind in ["estate", "hatch", "mpv", "saloon", "van", "burnt"]:
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://art/jam/%s.json" % kind))
		if d is Dictionary and d.has("head") and d.has("cover") and d.has("inside"):
			jsons += 1
	_check(jsons == 6, "each jam car has its anchors (head, cover, inside): %d of 6" % jsons)
	var van = JSON.parse_string(FileAccess.get_file_as_string("res://art/jam/van.json"))
	var burnt = JSON.parse_string(FileAccess.get_file_as_string("res://art/jam/burnt.json"))
	_check(van.has("mark") and burnt.has("fire"), "the van carries the crossroads' mark, the burnt car a fire")
	var raider := SheetAnimator.new()
	raider.sheet = "raider_a"
	add_child(raider)
	_check(raider.has_anim("idle") and raider.has_anim("dead"), "the raider's sheet has idle and dead")
	raider.queue_free()


func _sections() -> void:
	for spec in [["petrol", 0, 0, 2, true], ["farmhouse", 1, 0, 2, true], ["barn", 0, 1, 2, false]]:
		var layout: String = spec[0]
		var hs := HouseSection.new()
		hs.layout = layout
		hs.position = Vector2(20000, -2000)
		add_child(hs)
		await _frames(1)
		var stairs := 0
		var ladders := 0
		var ends_ok := true
		var hides := 0
		var two := 0
		var safe := false
		for c in hs.get_children():
			if c is ClimbPath:
				if c.kind == "stairs":
					stairs += 1
				else:
					ladders += 1
				ends_ok = ends_ok and _on_floor(hs.data, c.bottom) and _on_floor(hs.data, c.top)
			elif c is HidingSpot:
				hides += 1
				two += 1 if c.capacity >= 2 else 0
				ends_ok = ends_ok and _on_floor(hs.data, [c.position.x, c.position.y])
			elif c is SafeSpot:
				safe = _on_floor(hs.data, [c.position.x, c.position.y])
		_check(stairs == spec[1] and ladders == spec[2] and hides == spec[3] and ends_ok and safe == spec[4],
				"the %s cross-section builds: %d stairs, %d ladders, %d hides (%d for two), safe spot %s, all on floors"
				% [layout, stairs, ladders, hides, two, safe])
		if layout == "barn":
			_check(two == 2, "hiding in the hay has room for two")
		var lit := 0
		for c in hs.get_children():
			if c is Lamp:
				lit += 1
		_check(lit == hs.data.lights.size(), "the %s's %d lights are lamps" % [layout, lit])
		hs.queue_free()
	await _frames(1)


## A point (layout coords) stands on the ground floor, or on top of a
## platform or a solid.
func _on_floor(data: Dictionary, p) -> bool:
	var x := float(p[0])
	var y := float(p[1])
	if absf(y) < 0.5:
		return true
	for r in data.platforms + data.solids:
		if absf(float(r[1]) - y) < 0.5 and x >= float(r[0]) - 1.0 and x <= float(r[0]) + float(r[2]) + 1.0:
			return true
	return false


func _runtime() -> void:
	var at := Vector2(30000, 0)
	# A car facing left, headlights on a battery that's nearly gone.
	var car := JamCar.new()
	car.kind = "estate"
	car.facing = -1
	car.lights = "dying"
	car.life = 0.6
	car.position = at + Vector2(0, 44)
	add_child(car)
	await _frames(2)
	var head := car.head
	var lens := car.anchor("head")
	_check(head != null and head.is_lit() and head.global_position.distance_to(lens) < 3.5
			and head.global_transform.x.x < 0.0,
			"a jam car's headlight sits on its lens and points the way the car faces")
	var ahead := LightSense.at(get_tree(), lens + Vector2(-80, 4))
	var behind := LightSense.at(get_tree(), lens + Vector2(80, 4))
	_check(ahead > behind + 0.1, "the beam lights what's in front of the car (%.2f), not behind (%.2f)" % [ahead, behind])
	var died := [false]
	head.died.connect(func(): died[0] = true)
	await _wait(1.0)
	_check(died[0] and not car.lights_on() and head.light_strength == 0.0,
			"when the battery's gone the headlights go out for good")
	car.queue_free()
	# A lamp left to run down on its own.
	var lamp := Lamp.new()
	lamp.flicker = "dying"
	lamp.life = 0.3
	lamp.position = at + Vector2(400, 0)
	add_child(lamp)
	await _wait(0.6)
	_check(not lamp.is_lit(), "a dying lamp goes dark after its life")
	lamp.queue_free()
	# The burnt car, still burning: the fire's a light you can be seen in.
	var burnt := JamCar.new()
	burnt.kind = "burnt"
	burnt.position = at + Vector2(800, 44)
	add_child(burnt)
	await _frames(2)
	var fire := burnt.fire
	var by_fire := LightSense.at(get_tree(), fire.global_position + Vector2(30, -10)) if fire else 0.0
	_check(fire != null and fire.is_lit() and fire.lamp.is_in_group("light_sources") and by_fire > 0.5
			and burnt.head == null,
			"the burnt car burns (no headlights), and standing by it you're lit (%.2f)" % by_fire)
	var lows := 9.0
	var highs := 0.0
	var t := 0.0
	while t < 1.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		lows = minf(lows, fire.lamp.energy)
		highs = maxf(highs, fire.lamp.energy)
	_check(highs - lows > 0.15, "the fire flickers (%.2f..%.2f)" % [lows, highs])
	burnt.queue_free()
	# The yard lamp: lit, with its pool.
	var yl := YardLamp.new()
	yl.position = at + Vector2(1200, 0)
	add_child(yl)
	await _frames(2)
	_check(yl.lamp.is_lit() and yl.pool.is_lit() and LightSense.at(get_tree(), yl.pool.global_position) > 0.5,
			"the yard lamp is lit and stands in a pool of its own light")
	yl.queue_free()
	await _frames(1)


# ------------------------------------------------------------------ shots

func _shoot(mode: String) -> void:
	_build(mode)
	await _frames(2)
	var sets := ["bypass", "petrol", "lane", "farm", "fields", "valley"]
	for i in sets.size():
		if not _wanted(sets[i]):
			continue
		await _frame_set(i, CAM_Y)
		await _shot("%d_%s_%s" % [70 + i * 2 + (1 if mode == "dawn" else 0), sets[i], mode])
	var haze := float((fx.get_node("Screen").material as ShaderMaterial).get_shader_parameter("haze"))
	if mode == "dawn":
		_check(haze > 0.15, "dawn: the post FX hazes it (haze %.2f)" % haze)
	if mode == "night" and _wanted("bypass"):
		# The bypass again when the jam's batteries have gone: only the fire.
		await _frame_set(0, CAM_Y)
		await _wait(6.5)
		await _shot("82_bypass_batteries_dead")
	# Inside, as the game frames it (HouseSection.zoom 2): the inside's box
	# centred, the camera in at 2x, the inside lane's post FX.
	if _wanted("inside"):
		fx.set_lane(Lanes.INTERIOR)
	var inside := ["petrol", "farmhouse", "barn"]
	for i in inside.size():
		if not _wanted("inside"):
			break
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://art/interior/%s.json" % inside[i]))
		var size := Vector2(d.size[0], d.size[1])
		cam.zoom = Vector2(2, 2)
		cam.position = Vector2(i * SET_W, -2000) + Rect2(Vector2(0, 12.0 - size.y), size).get_center()
		await _wait(1.2)
		await _shot("%d_%s_inside_%s" % [84 + i * 2 + (1 if mode == "dawn" else 0), inside[i], mode])
	cam.zoom = Vector2.ONE
	fx.set_lane(Lanes.STREET)
	stage.queue_free()
	dark.queue_free()
	moon.queue_free()
	cam.queue_free()
	await _frames(2)


func _wanted(set_name: String) -> bool:
	return _only.is_empty() or set_name in _only


func _frame_set(i: int, y: float) -> void:
	cam.position = Vector2(i * SET_W + 320.0, y)
	await _wait(0.8)


func _build(mode: String) -> void:
	stage = Node2D.new()
	stage.name = "Stage"
	get_tree().root.add_child(stage)
	dark = CanvasModulate.new()
	dark.color = DARK[mode]
	get_tree().root.add_child(dark)
	moon = Moonlight.new()
	moon.phase = mode
	fx.set_phase(mode)
	get_tree().root.add_child(moon)
	cam = Camera2D.new()
	get_tree().root.add_child(cam)
	cam.make_current()
	_set_bypass(_new_set(0), mode)
	_set_petrol(_new_set(1), mode)
	_set_lane(_new_set(2), mode)
	_set_farm(_new_set(3), mode)
	_set_fields(_new_set(4), mode)
	_set_valley(_new_set(5), mode)
	for i in 3:
		var hs := HouseSection.new()
		hs.layout = ["petrol", "farmhouse", "barn"][i]
		hs.position = Vector2(i * SET_W, -2000)
		stage.add_child(hs)
		hs.set_daylight(mode)       # no TimeOfDay here: the windows by hand


func _new_set(i: int) -> Node2D:
	var n := Node2D.new()
	n.name = "Set%d" % i
	n.position = Vector2(i * SET_W, 0)
	stage.add_child(n)
	return n


# One frame of world, back to front. y is world (floor 0); x from the set's
# left edge (0..640 on screen).

func _sky(s: Node2D, mode: String, far_y := -210.0, moon_at := Vector2(470, -236), camp := false,
		far := true) -> void:
	var back := ColorRect.new()
	back.color = BACKING[mode]
	back.position = Vector2(-40, -420)
	back.size = Vector2(720, 560)
	back.material = _unshaded
	back.z_index = -12
	s.add_child(back)
	# The sky's pale foot sits just behind the far hills.
	for k in 3:
		_spr(s, "country/sky_" + mode, Vector2(-40 + k * 320, far_y - 160), -11, true)
	if mode == "night" and moon_at != Vector2.ZERO:
		_spr(s, "country/moon", moon_at - Vector2(24, 24), -11, true)
	if far:
		_spr(s, "country/far_" + mode, Vector2(0, far_y), -10, true)
	# The line's camp miles off: its glow over a ridge in the hills' colour.
	# Night only (by first light its floods are lost in the grey).
	if camp and mode == "night":
		_spr(s, "country/far_camp", Vector2(70, far_y - 4), -10, true)


func _fg(s: Node2D, strip: String, x := -120.0) -> void:
	for k in 2:
		_spr(s, "fg/" + strip, Vector2(x + k * 1024, 8), 20, true)


func _bypass_cars(s: Node2D, mode: String) -> void:
	# Night: two left with their lights on, running down. Dawn: all flat.
	var night := mode == "night"
	_car(s, "estate", 50, "dying" if night else "off", 7.0)
	_car(s, "hatch", 172, "off")
	_car(s, "van", 352, "off")
	_car(s, "mpv", 482, "dying" if night else "off", 5.5)
	_car(s, "burnt", 598, "off")


func _set_bypass(s: Node2D, mode: String) -> void:
	_sky(s, mode, -214.0, Vector2(500, -238), true)
	_tile(s, "country/bank", -40, 680, -8)
	_foot(s, "country/road_sign", 24, -8)
	_tile(s, "country/armco", -40, 680, -4, 1)
	_tile(s, "country/bypass_ground", -40, 680, -8 + 96, -1)
	_spr(s, "jam/tracks", Vector2(380, -6), 0)
	# What fell out of the cars, and who came for it first.
	for f in [[120, 0], [160, 3], [262, 5], [430, 1], [540, 6]]:
		_spr(s, "jam/strewn", Vector2(f[0], -8), 0, false, 8, f[1])
	_body(s, "raider_a", Vector2(252, 2), "dead")
	_spr(s, "jam/stencils", Vector2(232, 58), 2, false, 6, 0)
	_bypass_cars(s, mode)
	for z in [["zombie_a", 140, "idle"], ["zombie_hivis", 404, "shamble"], ["zombie_a", 530, "idle"]]:
		_body(s, z[0], Vector2(z[1], 0), z[2])
	_fg(s, "country_strip")


func _set_petrol(s: Node2D, mode: String) -> void:
	_sky(s, mode, -232.0, Vector2(120, -240))
	_tile(s, "country/field_back", -40, 680, -12, 0, false, Moonlight.DISTANT)
	_tile(s, "country/hedgerow", 560, 900, -8)
	_foot(s, "petrol/shop", 316, -8)
	_spr(s, "jam/stencils", Vector2(324, -130), 1, false, 6, 1)
	_foot(s, "petrol/totem", 600, -8)
	_tile(s, "petrol/forecourt", -40, 680, -8 + 96, -1)
	_foot(s, "petrol/canopy", 10, 4)
	_foot(s, "petrol/pumps", 118, 2)
	_car(s, "saloon", 156, "dying" if mode == "night" else "off", 30.0)
	_body(s, "zombie_a", Vector2(400, 0), "idle")
	_fg(s, "country_strip", -400)


func _set_lane(s: Node2D, mode: String) -> void:
	_sky(s, mode, -232.0, Vector2(560, -236))
	_tile(s, "country/field_back", -40, 680, -12, 0, false, Moonlight.DISTANT)
	_tree(s, "country/hedge_tree_a", 120)
	_tree(s, "country/hedge_tree_b", 500)
	_foot(s, "country/hedgerow", -60, -8)
	_foot(s, "country/hedgerow_gap", 196, -8)
	_foot(s, "country/hedgerow", 452, -8)
	_foot(s, "country/gate", 360, -8)
	_tile(s, "country/lane_ground", -40, 680, -8 + 96, -1)
	_body(s, "zombie_farm", Vector2(326, -4), "idle")
	_fg(s, "hedge_strip")


func _set_farm(s: Node2D, mode: String) -> void:
	_sky(s, mode, -232.0, Vector2(330, -246))
	_tile(s, "country/field_back", -40, 680, -12, 0, false, Moonlight.DISTANT)
	_foot(s, "farm/house", -20, -8)
	_foot(s, "farm/barn", 360, -8)
	var yl := YardLamp.new()
	yl.position = Vector2(290, -6)
	s.add_child(yl)
	_foot(s, "farm/trough", 244, 0)
	_foot(s, "farm/bales", 548, 2)
	_tile(s, "country/yard_ground", -40, 680, -8 + 96, -1)
	_spr(s, "jam/stencils", Vector2(20, -58), 1, false, 6, 4)
	_body(s, "zombie_farm", Vector2(470, 0), "shamble")
	_fg(s, "country_strip", -700)


func _set_fields(s: Node2D, mode: String) -> void:
	# The back lane: a field-edge path along the foot of the bypass's
	# embankment, where it crosses the lane on its bridge.
	_sky(s, mode, -250.0, Vector2(90, -238))
	_tile(s, "country/bank", -40, 160, -8)
	_tile(s, "country/bank", 384, 440, -8)
	_tile(s, "country/bank_path", 440, 700, -8)
	_foot(s, "country/overpass", 160, -4)
	_spr(s, "jam/stencils", Vector2(224, -137), 1, false, 6, 0)
	_tile(s, "country/field_ground", -40, 680, -4 + 48, -1)
	_tile(s, "country/track_ground", -40, 680, 44 + 96, -2)
	_body(s, "zombie_a", Vector2(300, -4), "idle")
	_fg(s, "hedge_strip", -500)


func _set_valley(s: Node2D, mode: String) -> void:
	# From the hill: the valley below with the line's camp in it, lit.
	# The valley's own ridge is the skyline (no far layer); the sky's pale
	# foot sits just over it.
	_sky(s, mode, -275.0, Vector2(140, -242), false, false)
	_spr(s, "country/valley" + ("" if mode == "night" else "_dawn"), Vector2(0, -262), -9, true)
	_foot(s, "country/hill_crest", 0, -6)
	_tile(s, "country/track_ground", -40, 680, -8 + 96, -1)
	_fg(s, "country_strip", -200)


# ------------------------------------------------------------- placement

func _spr(s: Node2D, art: String, pos: Vector2, z := 0, unshaded := false, frames := 1,
		frame := 0) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load("res://art/%s.tres" % art)
	sp.centered = false
	sp.position = pos
	sp.z_index = z
	sp.hframes = frames
	sp.frame = frame
	if unshaded:
		sp.material = _unshaded
	s.add_child(sp)
	return sp


## Stand a piece on foot_y (its bottom edge there), its left edge at x.
func _foot(s: Node2D, art: String, x: float, foot_y: float, z := 0) -> Sprite2D:
	var h := (load("res://art/%s.tres" % art) as Texture2D).get_height()
	return _spr(s, art, Vector2(x, foot_y - h), z)


## Repeat a piece across x0..x1 with its bottom edge at foot_y (a ground
## strip: its top edge at -8, so its foot at -8 + its height).
func _tile(s: Node2D, art: String, x0: float, x1: float, foot_y: float, z := 0, unshaded := false,
		mask := 1) -> void:
	var t := load("res://art/%s.tres" % art) as Texture2D
	var x := x0
	while x < x1:
		_spr(s, art, Vector2(x, foot_y - t.get_height()), z, unshaded).light_mask = mask
		x += t.get_width()


## A hedgerow tree: its foot (x) down behind the hedge.
func _tree(s: Node2D, art: String, x: float) -> void:
	_spr(s, art, Vector2(x - 84, -12 - 176), 0)


func _body(s: Node2D, sheet: String, pos: Vector2, anim: String) -> void:
	var a := SheetAnimator.new()
	a.sheet = sheet
	a.position = pos
	a.z_index = 3
	s.add_child(a)
	a.play(anim)
	if anim == "dead":
		a.flip_h = true


func _car(s: Node2D, kind: String, x: float, lights: String, life := 40.0) -> JamCar:
	var c := JamCar.new()
	c.kind = kind
	c.lights = lights
	c.life = life
	c.position = Vector2(x, 44)
	c.z_index = 4
	s.add_child(c)
	return c

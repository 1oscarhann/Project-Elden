extends SequenceStep
## {"do": "closeup", "of": "marsh", "light": 200, "height": 90, "time": 2.0}:
## a hard cut to a close-up drawing (art/closeup/<of>, at 1 texel = 1 px),
## lit by the floodlight from that angle (0 right, 90 below, 180 left, 270
## above), "orbit" px out (default 260; closer lights a flat drawing evenly).
## "light": [from, to] sweeps it round over "time" (the light finding
## his face as he turns to you). Then "hold" seconds, then it cuts back,
## unless "stay": true. {"do": "closeup", "close": true} cuts back.
## "color" / "ambient": [r, g, b] (0..1), the light's colour and the dark's
## (default: the floodlight's white and near-black).


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var c := seq.main.get_node_or_null("Closeup") as Closeup
	if c == null:
		c = Closeup.new()
		c.name = "Closeup"
		seq.main.add_child(c)
	if bool(a.get("close", false)):
		c.close()
		return
	c.set_colors(_color(a.get("color"), Closeup.FLOOD), _color(a.get("ambient"), Closeup.AMBIENT))
	var light = a.get("light", 200.0)
	var h := float(a.get("height", 90.0))
	var orbit := float(a.get("orbit", Closeup.ORBIT))
	var time := float(a.get("time", 0.0))
	if light is Array:
		c.open(str(a.get("of", "marsh")), float(light[0]), h, orbit)
		await c.sweep(float(light[0]), float(light[1]), maxf(0.05, time))
	else:
		c.open(str(a.get("of", "marsh")), float(light), h, orbit)
		await seq.wait(time)
	await seq.wait(float(a.get("hold", 0.0)))
	if not bool(a.get("stay", false)):
		c.close()


static func _color(v: Variant, fallback: Color) -> Color:
	if v is Array and (v as Array).size() >= 3:
		return Color(float(v[0]), float(v[1]), float(v[2]))
	return fallback

extends SequenceStep
## Drive a spawned vehicle, or switch its bits:
##   {"do": "vehicle", "who": "truck", "drive": <place>, "speed": 80, "accel": 40}
##       drive there and stop (waits until it's there)
##   {"do": "vehicle", "who": "truck", "off": 1, "speed": 90, "time": 6}
##       drive away that way and keep going ("time": wait that long)
##   "engine": true/false, "lights": true/false, "flood": true/false,
##   "face": 1/-1, "fade": seconds (headlights and tail lights die away)
## Any of them in one step.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var v := seq.actor(str(a.get("who", "truck"))) as Vehicle
	if v == null:
		push_warning("vehicle: no vehicle '%s'" % a.get("who", "truck"))
		return
	if a.has("face"):
		v.set_facing(int(a.face))
	if a.has("engine"):
		v.set_engine(bool(a.engine))
	if a.has("lights"):
		v.set_lights(bool(a.lights))
	if a.has("flood"):
		v.set_flood(bool(a.flood))
	if a.has("fade"):
		v.fade_lights(float(a.fade))
	if a.has("drive"):
		var to := seq.point(a.drive, v)
		v.drive_to(to.x, float(a.get("speed", 80.0)), float(a.get("accel", 40.0)))
		await seq.until(func(): return not is_instance_valid(v) or not v.is_driving())
	elif a.has("off"):
		v.drive_off(int(a.off), float(a.get("speed", 90.0)), float(a.get("accel", 30.0)))
		await seq.wait(float(a.get("time", 0.0)))
	elif a.has("fade"):
		await seq.wait(float(a.fade))

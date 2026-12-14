extends SequenceStep
## {"do": "camera", "focus": <place>} looks there (it drifts over);
## {"do": "camera", "release": true} follows you again; "snap": true jumps.
## "zoom": 3 cuts in close (whole numbers; 1 cuts back out), framing "focus"
## at once. "lift": the centre's height off the place (default -46: above it).


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var cam: CinematicCamera = seq.main.camera
	if bool(a.get("release", false)):
		cam.release_focus()
	elif a.has("focus"):
		cam.focus_on(seq.point(a.focus) + Vector2(0, float(a.get("lift", -46.0))))
	if a.has("zoom"):
		cam.set_scene_zoom(int(a.zoom))
	if bool(a.get("snap", false)):
		cam.snap()
	if a.has("time"):
		await seq.wait(float(a.time))

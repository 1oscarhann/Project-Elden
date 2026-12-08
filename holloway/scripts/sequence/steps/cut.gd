extends SequenceStep
## A hard cut to black: {"do": "cut", "sound": "gunshot_jamie", "hold": 2.5,
## "in_black": [steps], "back": 0}. Black at once; the sound plays in the
## dark; the "in_black" steps run unseen (move people, despawn someone);
## after "hold" seconds the picture comes back (hard, or fading over "back").


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var ui = seq.main.ui
	ui.black(true, 0.0)
	CaptionManager.clear()
	if a.has("sound"):
		AudioDirector.play_ui(str(a.sound), float(a.get("volume", 0.0)))
	await seq.run_steps(a.get("in_black", []))
	await seq.wait(float(a.get("hold", 1.5)))
	if bool(a.get("stay", false)):
		return
	ui.black(false, float(a.get("back", 0.0)))

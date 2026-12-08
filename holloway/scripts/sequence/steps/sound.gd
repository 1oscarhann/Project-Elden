extends SequenceStep
## {"do": "sound", "name": "door", "at": <place>, "volume": -6}: a sound in
## the world (for your ears only: "noise" is what zombies hear). "ui": true
## plays it flat, not in the world (inside a cut to black).


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var n := str(a.get("name", ""))
	var vol := float(a.get("volume", 0.0))
	if bool(a.get("ui", false)):
		AudioDirector.play_ui(n, vol)
	else:
		AudioDirector.play_at(n, seq.point(a.get("at", "player")), vol, float(a.get("jitter", 0.0)))

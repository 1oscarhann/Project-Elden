extends SequenceStep
## {"do": "face", "who": "jamie", "dir": -1} or "to": <place> (turn to look).


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var who := seq.actor(str(a.get("who", "player")))
	if who == null or not who.has_method("set_facing"):
		return
	if a.has("dir"):
		who.set_facing(int(a.dir))
	elif a.has("to"):
		var to := seq.point(a.to, who)
		if absf(to.x - who.global_position.x) > 1.0:
			who.set_facing(int(signf(to.x - who.global_position.x)))

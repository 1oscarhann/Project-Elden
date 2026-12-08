extends SequenceStep
## {"do": "move", "who": "jamie", "to": <place>, "speed": 50, "gait": "walk"}:
## walk there (gait: sneak / walk / sprint, for a Human's footsteps). The
## player is walked too (with their control off, or it fights the input).


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var who := seq.actor(str(a.get("who", "player")))
	if who == null:
		return
	if who is Human and a.has("gait"):
		(who as Human).gait = str(a.gait)
		(who as Human).crouching = str(a.gait) == "sneak"
	var to := seq.point(a.get("to"), who)
	await walk(seq, who, to.x, float(a.get("speed", -1.0)))

extends SequenceStep
## {"do": "wait_near", "who": "player", "to": "marker:gate", "dist": 24}:
## until they get there (on their own: you keep control).


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var who := seq.actor(str(a.get("who", "player")))
	if who == null:
		return
	var to := seq.point(a.get("to"), who)
	var dist := float(a.get("dist", 24.0))
	await seq.until(func(): return not is_instance_valid(who) or who.global_position.distance_to(to) <= dist,
			float(a.get("timeout", 3600.0)))

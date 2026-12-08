extends SequenceStep
## {"do": "place", "who": "jamie", "at": <place>, "face": -1}: put them there,
## no walking (out of sight, or inside a cut to black).


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var who := seq.actor(str(a.get("who", "player")))
	if who == null:
		return
	var at := seq.point(a.get("at"), who)
	if who is Player:
		(who as Player).teleport(at)
	elif who.has_method("place"):
		who.place(at)
	else:
		who.global_position = at
	if a.has("face") and who.has_method("set_facing"):
		who.set_facing(int(a.face))

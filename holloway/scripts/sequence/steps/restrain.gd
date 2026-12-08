extends SequenceStep
## {"do": "restrain", "who": "player", "by": ["soldier_a", "soldier_b"],
##  "toward": <place>}: they hold you back. The first gets behind you and
## hangs on (anim "restrain"), the second stands in front pushing you back
## ("push"). You strain toward `toward` (anim "reach_out"), and you can't
## move. {"do": "restrain", "who": "player", "by": [...], "release": true}:
## they let go.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var who := seq.actor(str(a.get("who", "player")))
	if who == null:
		return
	var by: Array = a.get("by", [])
	if bool(a.get("release", false)):
		for n in by:
			var s := seq.actor(str(n))
			if s != null and s.has_method("hold_anim"):
				s.hold_anim("")
		if who is Player:
			(who as Player).hold_pose("")
		elif who.has_method("hold_anim"):
			who.hold_anim("")
		return
	var to := seq.point(a.get("toward", {"rel": 100}), who)
	var dir := 1 if to.x >= who.global_position.x else -1
	var base := who.global_position
	if who is Player:
		var p := who as Player
		p.set_control(false)
		p.velocity = Vector2.ZERO
		p.set_facing(dir)
		p.hold_pose("reach_out")
	var spots := [[-11, dir, "restrain"], [15, -dir, "push"]]
	for i in mini(by.size(), spots.size()):
		var s := seq.actor(str(by[i]))
		if s == null:
			continue
		var sp: Array = spots[i]
		if s.has_method("place"):
			s.place(base + Vector2(float(sp[0]) * dir, 0))
		if s.has_method("set_facing"):
			s.set_facing(int(sp[1]))
		if s.has_method("hold_anim"):
			s.hold_anim(str(sp[2]))

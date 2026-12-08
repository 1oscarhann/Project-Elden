extends SequenceStep
## {"do": "anim", "who": "jamie", "anim": "show"}: hold a pose ("" lets it go
## back to moving normally). "time": hold it that long, then let go.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var who := seq.actor(str(a.get("who", "player")))
	if who == null:
		return
	var anim := str(a.get("anim", ""))
	_pose(who, anim)
	if a.has("time"):
		await seq.wait(float(a.time))
		if is_instance_valid(who):
			_pose(who, "")


static func _pose(who: Node2D, anim: String) -> void:
	if who is Player:
		(who as Player).hold_pose(anim)
	elif who.has_method("hold_anim"):
		who.hold_anim(anim)

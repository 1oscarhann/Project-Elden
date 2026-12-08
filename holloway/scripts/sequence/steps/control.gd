extends SequenceStep
## {"do": "control", "on": false}: take control away from the player (true:
## give it back). Locking also stops them where they are.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var p := seq.player()
	if p == null:
		return
	var on := bool(a.get("on", true))
	p.set_control(on)
	if not on and p.is_hidden() and bool(a.get("unhide", false)):
		p.hide.leave()

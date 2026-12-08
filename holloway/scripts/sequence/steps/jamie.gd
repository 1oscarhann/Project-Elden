extends SequenceStep
## Jamie's brain, from a sequence:
##   {"do": "jamie", "release": true, "hold": true}  back to following you
##                                                  (holding your hand)
##   {"do": "jamie", "hand": true}                   take / let go of your hand
##   {"do": "jamie", "scratched": true}              the story marks him
## (Moving him, or any step that names him, takes him over first.)


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var b := seq.brain()
	if b == null:
		return
	if a.has("scratched"):
		b.scratched = bool(a.scratched)
	if bool(a.get("take", false)) and b.mode != Companion.Mode.SCRIPTED:
		b.script_take()
	if bool(a.get("release", false)):
		b.script_release(bool(a.get("hold", false)))
	elif a.has("hand"):
		b.set_hand(bool(a.hand))

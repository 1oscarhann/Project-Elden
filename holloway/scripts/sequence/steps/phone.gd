extends SequenceStep
## {"do": "phone"}: you ring mum, the same call the `phone` action makes
## (PlayerPhone), on the same battery: three rings, her answerphone, your
## next message. Waits until the phone's put away. "last": true makes it
## the call the battery dies on, whatever's left in it; a dead phone just
## gets looked at.
## {"do": "phone", "on": true}: switch the phone on (the flag `phone`), so
## the `phone` action works from here.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	if a.has("on"):
		ChapterManager.set_flag("phone", bool(a.on))
		return
	var p := seq.actor("player") as Player
	if p == null:
		return
	var ph := p.phone
	ph.call_mum(bool(a.get("last", false)))
	await seq.until(func(): return not is_instance_valid(ph) or not ph.is_up(), 120.0)

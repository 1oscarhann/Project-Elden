extends SequenceStep
## {"do": "phone"}: you ring mum, the same call the `phone` action makes
## (PlayerPhone), on the same battery: three rings, her answerphone, your
## next message. Waits until the phone's put away. "last": true makes it
## the call the battery dies on, whatever's left in it; a dead phone just
## gets looked at.
## {"do": "phone", "on": true}: switch the phone on (the flag `phone`), so
## the `phone` action works from here.
## {"do": "phone", "offer": true}: the game asks once: the phone comes out
## in your hand, mum on the screen, and waits for you (control on). `phone`
## rings her; moving puts it away. Waits until it's put away; "flag" is set
## if you rang.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	if a.has("on"):
		ChapterManager.set_flag("phone", bool(a.on))
		return
	var p := seq.actor("player") as Player
	if p == null:
		return
	var ph := p.phone
	if bool(a.get("offer", false)):
		var rang := [false]
		ph.offer()
		await seq.until(func():
			if not is_instance_valid(ph):
				return true
			if ph.up >= PlayerPhone.Up.RINGING:
				rang[0] = true
			return not ph.is_up(), 600.0)
		if is_instance_valid(ph) and ph.is_up():
			ph.hang_up()
		if rang[0] and a.has("flag"):
			ChapterManager.set_flag(str(a.flag))
		return
	ph.call_mum(bool(a.get("last", false)))
	await seq.until(func(): return not is_instance_valid(ph) or not ph.is_up(), 120.0)

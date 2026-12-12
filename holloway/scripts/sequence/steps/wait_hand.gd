extends SequenceStep
## {"do": "wait_hand", "timeout": 20, "then": "hand_yes", "else": "hand_please",
##  "flag": "held_hands"}: until you take Jamie's hand yourself ([interact]
## on him; you keep control). Taken: "then" plays (a line from the
## sequence's dialogue) and "flag" is set. Not taken in time: "else" plays,
## once, and it waits the same again; still not: it gives up (you don't
## have to). Jamie needs to be following you for this (release him first).
## While he's asking, his hand beats anything else in reach for the button
## (normally it's the other way round: CompanionHand.reach_bias).

const ASKING_BIAS := -60.0


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var b := seq.brain()
	if b == null:
		return
	var hand := b.get_node_or_null("../Hand") as CompanionHand
	var bias := hand.reach_bias if hand != null else 0.0
	if hand != null:
		hand.reach_bias = ASKING_BIAS
	await _wait(seq, b, a)
	if hand != null and is_instance_valid(hand):
		hand.reach_bias = bias


static func _wait(seq: SequencePlayer, b: Companion, a: Dictionary) -> void:
	var timeout := float(a.get("timeout", 20.0))
	for i in 2:
		await seq.until(func(): return not is_instance_valid(b) or b.is_holding(), timeout)
		if not is_instance_valid(b):
			return
		if b.is_holding():
			if a.has("flag"):
				ChapterManager.set_flag(str(a.flag))
			if a.has("then"):
				await _say(seq, str(a.then))
			return
		if i == 0 and a.has("else"):
			await _say(seq, str(a.get("else")))


static func _say(seq: SequencePlayer, key: String) -> void:
	var say: GDScript = seq._step("say")
	await say.run(seq, {"line": key})

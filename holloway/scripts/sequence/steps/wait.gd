extends SequenceStep
## {"do": "wait", "time": 1.5}: seconds of game time.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	await seq.wait(float(a.get("time", 1.0)))

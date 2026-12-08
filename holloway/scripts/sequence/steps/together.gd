extends SequenceStep
## {"do": "together", "steps": [...]}: run them all at once; done when the
## last one is.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var steps: Array = a.get("steps", [])
	var left := [steps.size()]
	for st in steps:
		_one(seq, st as Dictionary, left)
	await seq.until(func(): return left[0] <= 0)


static func _one(seq: SequencePlayer, st: Dictionary, left: Array) -> void:
	await seq.run_step(st)
	left[0] -= 1

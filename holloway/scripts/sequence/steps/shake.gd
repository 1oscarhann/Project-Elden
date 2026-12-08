extends SequenceStep
## {"do": "shake", "amount": 4}: the camera shakes (if the setting allows).


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	seq.get_tree().call_group("camera", "shake", float(a.get("amount", 3.0)))

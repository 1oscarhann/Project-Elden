extends SequenceStep
## {"do": "fade", "to": "black" | "clear", "time": 1.0}: a slow fade.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var t := float(a.get("time", 1.0))
	seq.main.ui.black(str(a.get("to", "black")) == "black", t)
	await seq.wait(t)

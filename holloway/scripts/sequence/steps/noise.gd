extends SequenceStep
## {"do": "noise", "kind": "glass", "at": <place>, "radius": 300}: a noise
## the zombies hear (NoiseManager).


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	NoiseManager.make(seq.point(a.get("at", "player")), str(a.get("kind", "shout")), float(a.get("radius", -1.0)))

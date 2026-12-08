extends SequenceStep
## {"do": "wait_caption"}: until nobody is talking.


static func run(seq: SequencePlayer, _a: Dictionary) -> void:
	await seq.until(func(): return not CaptionManager.is_busy(), 120.0)

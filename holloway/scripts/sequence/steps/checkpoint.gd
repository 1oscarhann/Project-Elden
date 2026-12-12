extends SequenceStep
## {"do": "checkpoint", "id": "e"}: a hidden retry checkpoint from a scene.
## Nothing saves while a sequence plays, so it's written the moment this one
## ends (SaveManager.checkpoint): dying after that comes back to here.


static func run(_seq: SequencePlayer, a: Dictionary) -> void:
	SaveManager.checkpoint(str(a.get("id", "")))

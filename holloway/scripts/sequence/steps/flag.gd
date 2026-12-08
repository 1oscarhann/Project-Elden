extends SequenceStep
## {"do": "flag", "name": "met_jamie", "value": true}: a story flag (saved).


static func run(_seq: SequencePlayer, a: Dictionary) -> void:
	ChapterManager.set_flag(str(a.get("name", "")), a.get("value", true))

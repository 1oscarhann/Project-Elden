extends SequenceStep
## {"do": "wait_flag", "flag": "name"}: until the story flag is set (a trigger,
## a caption line, another sequence).


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var f := str(a.get("flag", ""))
	await seq.until(func(): return ChapterManager.has_flag(f), float(a.get("timeout", 3600.0)))

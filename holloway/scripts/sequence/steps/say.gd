extends SequenceStep
## Captions: {"do": "say", "line": "key"} plays that sequence of lines from the
## sequence's dialogue, or "line": "dialogue_id:key" from anywhere (a named
## line, like "ch01_jamie:last_line"). Waits until the last line is gone.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var line := str(a.get("line", ""))
	var did := seq.dialogue
	var key := line
	if line.contains(":"):
		did = line.get_slice(":", 0)
		key = line.get_slice(":", 1)
	var done := [false]
	var cb := func(d: String, k: String):
		if d == did and k == key:
			done[0] = true
	CaptionManager.sequence_finished.connect(cb)
	if CaptionManager.play(did, key):
		await seq.until(func(): return done[0] or not CaptionManager.is_busy(), 120.0)
	CaptionManager.sequence_finished.disconnect(cb)

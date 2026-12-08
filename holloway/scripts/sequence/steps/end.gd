extends SequenceStep
## {"do": "end", "to": "title"}: the chapter's over. "title" goes back to the
## title screen (until the next chapter exists); "next" starts the next one.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	CaptionManager.clear()
	if str(a.get("to", "title")) == "next":
		var nid := ChapterManager.next_id(ChapterManager.current_id)
		if nid != "" and str(ChapterManager.get_chapter(nid).get("area", "")) != "":
			ChapterManager.start(nid)
			return
	seq.get_tree().change_scene_to_file.call_deferred(SaveManager.TITLE_SCENE)

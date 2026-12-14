extends SequenceStep
## {"do": "end", "to": "title"}: the chapter's over. "title" goes back to the
## title screen; "next" starts the next chapter. A next chapter that isn't
## built yet (no area) still gets its card on black ("chapter three / the
## line"), then the title: the save stays where it was.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	CaptionManager.clear()
	if str(a.get("to", "title")) == "next":
		var nid := ChapterManager.next_id(ChapterManager.current_id)
		var c := ChapterManager.get_chapter(nid) if nid != "" else {}
		if str(c.get("area", "")) != "":
			ChapterManager.start(nid)
			return
		if not c.is_empty():
			var card: TitleCard = seq.main.ui.title_card
			card.play(ChapterManager.card_heading(c), ChapterManager.card_title(c), false,
					float(a.get("hold", TitleCard.HOLD)))
			await card.finished
	seq.get_tree().change_scene_to_file.call_deferred(SaveManager.TITLE_SCENE)

extends SequenceStep
## {"do": "title_card", "heading": "", "title": "{game}", "lift": false}:
## a card on black (names filled in). lift false: it stays black after.


static func run(seq: SequencePlayer, a: Dictionary) -> void:
	var card: TitleCard = seq.main.ui.title_card
	CaptionManager.clear()
	card.play(str(a.get("heading", "")), str(a.get("title", "")), bool(a.get("lift", true)),
			float(a.get("hold", TitleCard.HOLD)))
	await card.finished

extends CanvasLayer
## Everything drawn over the game: captions, chapter cards, the door dip to
## black, the death screen, the struggle prompt, the pause menu, the little
## "safe" and "saved" notes. No HUD otherwise (Night Shift's rule).

signal death_done
signal pause_save
signal pause_load
signal pause_quit

const DEATH_TEXT := {
	"bitten": "you turned.",
	"fall": "you didn't get up.",
	"shot": "they didn't ask.",
}

@onready var captions: CaptionDisplay = $Captions
@onready var title_card: TitleCard = $TitleCard
@onready var pause_menu: Control = $PauseMenu

var _fade: ColorRect
var _death: Label
var _note: Label
var _struggle: Label
var _note_t := 0.0


func _ready() -> void:
	add_to_group("transition")
	add_to_group("ui")
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	add_child(_fade)
	move_child(_fade, title_card.get_index())
	_death = _label(GameFonts.DISPLAY_BIG, Color(0.92, 0.9, 0.86), Vector2(0, 168), 640, HORIZONTAL_ALIGNMENT_CENTER)
	_death.modulate.a = 0.0
	_note = _label(GameFonts.DISPLAY_SIZE, Color(0.6, 0.59, 0.56), Vector2(12, 340), 300, HORIZONTAL_ALIGNMENT_LEFT)
	_struggle = _label(GameFonts.DISPLAY_SIZE, Color(0.95, 0.93, 0.9), Vector2(0, 288), 640, HORIZONTAL_ALIGNMENT_CENTER)
	_struggle.visible = false
	pause_menu.save_requested.connect(func(): pause_save.emit())
	pause_menu.load_requested.connect(func(): pause_load.emit())
	pause_menu.quit_requested.connect(func(): pause_quit.emit())
	SaveManager.saved.connect(func(slot: String): show_note("saved" if slot == "manual" else "auto-saved"))


func _label(fs: int, col: Color, pos: Vector2, w: float, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	GameFonts.use_display(l, fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 2)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.horizontal_alignment = align
	l.position = pos
	l.size = Vector2(w, 20)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _process(delta: float) -> void:
	_note_t -= delta
	if _note_t <= 0.0:
		_note.text = "safe here. you can save." if SaveManager.can_manual_save() else ""
		_note.modulate.a = 0.6


func show_note(t: String) -> void:
	_note.text = t
	_note_t = 2.0


## A door: dip to black, do the move, come back up.
func door_fade(cb: Callable) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, 0.16)
	tw.tween_callback(cb)
	tw.tween_interval(0.08)
	tw.tween_property(_fade, "modulate:a", 0.0, 0.28)


## Black over the game (a sequence's cut or fade). time 0 = a hard cut.
func black(on: bool, time := 0.0) -> void:
	if time <= 0.0:
		_fade.modulate.a = 1.0 if on else 0.0
		return
	create_tween().tween_property(_fade, "modulate:a", 1.0 if on else 0.0, time)


func is_black() -> bool:
	return _fade.modulate.a > 0.99


func fade_in(time := 0.8) -> void:
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, time)


func set_struggle(progress: float) -> void:
	_struggle.visible = progress >= 0.0
	if progress >= 0.0:
		var keys := Controls.keys_text(["attack"])
		var pips := ""
		for i in PlayerHealth.STRUGGLE_PRESSES:
			pips += "|" if float(i) < progress * PlayerHealth.STRUGGLE_PRESSES else "."
		_struggle.text = "shove it off  [%s]  %s" % [keys, pips]


func show_death(cause: String) -> void:
	CaptionManager.clear()
	_struggle.visible = false
	_death.text = DEATH_TEXT.get(cause, "you didn't make it.")
	var tw := create_tween()
	if cause == "shot":
		# No fade: black, the one shot ringing out over it, then quiet.
		_fade.modulate.a = 1.0
		AudioDirector.play_ui("gunshot", 2.0)
		tw.tween_interval(1.6)
	else:
		tw.tween_property(_fade, "modulate:a", 1.0, 1.4)
	tw.tween_property(_death, "modulate:a", 1.0, 0.8)
	tw.tween_interval(2.2)
	tw.tween_property(_death, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func(): death_done.emit())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not pause_menu.is_open() and not title_card.showing:
		pause_menu.open()
		get_viewport().set_input_as_handled()

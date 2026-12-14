class_name TimeOfDay
extends Node
## An area whose light changes with the story: chapter two starts at dawn
## and, once you've slept through the day (the flag `dusk`), it's night.
## Owns the area's Darkness (CanvasModulate) and Moonlight, and tells the
## BackdropLayers which sky to show (TimeOfDay.current), and the sections'
## window lights (dawn grey, or moonlight: HouseSection.set_daylight).
##
## On load it snaps to the right phase; when the flag changes mid-scene (the
## sleep, under a fade) it eases over `fade` seconds.
## Debug builds: F7 flips it (sets or clears the flag).

## Dawn is lighter and colder than night, and greyer: the post FX hazes it
## too (PostFx.set_phase), so it reads as a different time, not a brighter night.
const DARKNESS := {"night": Color(0.42, 0.44, 0.55), "dawn": Color(0.64, 0.68, 0.77)}

## The phase backdrop layers show. One area at a time owns it.
static var current := "night"

@export var flag := "dusk"
@export_enum("night", "dawn") var before := "dawn"
@export_enum("night", "dawn") var after := "night"
@export var fade := 2.0

var phase := ""

@onready var darkness: CanvasModulate = get_node_or_null("../Darkness")
@onready var moon: Moonlight = get_node_or_null("../Moonlight")


func _ready() -> void:
	add_to_group("time_of_day")
	_set_phase(after if ChapterManager.get_flag(flag) else before, true)
	ChapterManager.flag_changed.connect(_on_flag)


func _exit_tree() -> void:
	if is_inside_tree():
		get_tree().call_group("post_fx", "set_phase", "night", 0.0)
	if ChapterManager.flag_changed.is_connected(_on_flag):
		ChapterManager.flag_changed.disconnect(_on_flag)


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).keycode == KEY_F7:
		ChapterManager.set_flag(flag, not ChapterManager.get_flag(flag))


func _on_flag(flag_name: String, value: Variant) -> void:
	if flag_name == flag:
		_set_phase(after if value else before, false)


func _set_phase(p: String, snap: bool) -> void:
	if p == phase:
		return
	phase = p
	current = p
	# The windows' dawn light (HouseSection) goes with it, at once: it only
	# changes under the sleep's fade or the F7 key.
	get_tree().call_group("daylight", "set_daylight", p)
	get_tree().call_group("post_fx", "set_phase", p, 0.0 if snap else fade)
	if moon != null:
		moon.phase = p
	if darkness == null:
		return
	if snap or fade <= 0.0:
		darkness.color = DARKNESS[p]
	else:
		var tw := create_tween()
		tw.tween_property(darkness, "color", DARKNESS[p], fade)

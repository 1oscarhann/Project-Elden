class_name StoryTrigger
extends Area2D
## The player walks in: a caption sequence plays (once, remembered in the save as a
## flag), or a scripted scene (`plays`: a data/sequences id). Optionally only
## after / before another flag. While a scripted scene is playing it waits.

## Captions file (data/dialogue/<dialogue>.json); "" = the chapter's.
@export var dialogue := ""
@export var sequence := ""
## A scripted scene to play (data/sequences/<plays>.json) instead of captions.
@export var plays := ""
@export var once := true
@export var requires_flag := ""
@export var blocked_by_flag := ""
@export var sets_flag := ""
@export var reach := Vector2(40, 80)

## The player is inside but a required flag isn't set yet: keep checking.
var _waiting: Node = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	AreaShape.ensure(self, reach)
	body_entered.connect(_on_body)
	body_exited.connect(func(b: Node): if b == _waiting: _waiting = null)


func flag_key() -> String:
	return "played_" + plays if plays != "" else "said_%s_%s" % [_dialogue(), sequence]


func _dialogue() -> String:
	return dialogue if dialogue != "" else str(ChapterManager.current().get("dialogue", ""))


func _on_body(b: Node) -> void:
	if b is Player and not fire():
		_waiting = b


func _physics_process(_delta: float) -> void:
	if _waiting != null and fire():
		_waiting = null


## True once it has fired (or never will: already said / blocked).
func fire() -> bool:
	if once and ChapterManager.has_flag(flag_key()):
		return true
	if blocked_by_flag != "" and ChapterManager.has_flag(blocked_by_flag):
		return true
	if requires_flag != "" and not ChapterManager.has_flag(requires_flag):
		return false
	# A scripted scene is already playing: this one waits its turn.
	var seq := get_tree().get_first_node_in_group("sequences") as SequencePlayer
	if seq != null and seq.is_playing():
		return false
	if plays != "" and SequencePlayer.disabled:
		return true
	ChapterManager.set_flag(flag_key())
	if sets_flag != "":
		ChapterManager.set_flag(sets_flag)
	if plays != "":
		get_tree().call_group("sequences", "play", plays)
	else:
		CaptionManager.play(_dialogue(), sequence)
	return true

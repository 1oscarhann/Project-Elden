class_name UseSpot
extends Area2D
## Something you use ([interact]) that plays a scripted scene (`plays`: a
## data/sequences id): his drawing on the road, the office floor you sleep
## on. Its child sprite, if any, is the thing itself; `take` = it's gone once
## used (you picked it up), and stays gone (the flag "used_<plays>" is saved).
## Optionally only after / before a flag. It waits while a scene plays.

@export var plays := ""
@export var reach := Vector2(20, 30)
@export var once := true
@export var take := false
@export var requires_flag := ""
@export var blocked_by_flag := ""
## Where the "you can use this" ring sits, from here.
@export var prompt_offset := Vector2(0, -20)


func _ready() -> void:
	AreaShape.ensure(self, reach)
	collision_layer = Layers.INTERACT
	collision_mask = 0
	monitoring = false
	ChapterManager.flag_changed.connect(_on_flag)
	_refresh()


func _exit_tree() -> void:
	if ChapterManager.flag_changed.is_connected(_on_flag):
		ChapterManager.flag_changed.disconnect(_on_flag)


func used_flag() -> String:
	return "used_" + plays


func can_interact(_p: Node) -> bool:
	if once and ChapterManager.has_flag(used_flag()):
		return false
	if requires_flag != "" and not ChapterManager.has_flag(requires_flag):
		return false
	if blocked_by_flag != "" and ChapterManager.has_flag(blocked_by_flag):
		return false
	var seq := get_tree().get_first_node_in_group("sequences") as SequencePlayer
	return seq == null or not seq.is_playing()


func interact(_p: Node) -> void:
	ChapterManager.set_flag(used_flag())
	if plays != "":
		get_tree().call_group("sequences", "play", plays)


func prompt_position() -> Vector2:
	return global_position + prompt_offset


func _on_flag(flag_name: String, _value: Variant) -> void:
	if flag_name == used_flag():
		_refresh()


func _refresh() -> void:
	if not take:
		return
	var gone := ChapterManager.has_flag(used_flag())
	for c in get_children():
		if c is CanvasItem:
			(c as CanvasItem).visible = not gone

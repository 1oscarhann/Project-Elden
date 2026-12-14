class_name LastHand
extends Area2D
## His hand, where he fell (ch2, beat a). [interact] and you walk the last
## step, kneel by him and hold it: the kneel_hold pose, the soft sound, no
## caption, no words on screen. It's the title.
##
## You let go when you choose: [interact] again, or any move or button.
## Anything that grabs or hurts you lets go for you. The first time sets
## `flag`. It can be held again, as often as you like.

@export var reach := Vector2(26, 34)
## You kneel this far from the hand, facing it (humans.py KNEEL_HAND).
@export var kneel_dx := 12.0
## The side of the hand you kneel on: 1 = to its right, facing left.
@export var side := 1
@export var flag := "held_his_hand"

enum Step { NONE, WALKING, HOLDING }

var step := Step.NONE
var _p: Player = null
## The press that started it mustn't end it.
var _since := 0


func _ready() -> void:
	AreaShape.ensure(self, reach)
	collision_layer = Layers.INTERACT
	collision_mask = 0
	monitoring = false


func can_interact(p: Node) -> bool:
	var pl := p as Player
	return step == Step.NONE and pl != null and pl.is_on_floor() and not pl.phone.is_up() \
			and not pl.motor.crouching


func interact(p: Node) -> void:
	_p = p as Player
	_since = Engine.get_physics_frames()
	_p.set_control(false)
	_p.walk_to(global_position.x + side * kneel_dx, 34.0)
	step = Step.WALKING


func prompt_position() -> Vector2:
	return global_position + Vector2(0, -22)


func is_holding() -> bool:
	return step == Step.HOLDING


func _physics_process(_delta: float) -> void:
	if step == Step.NONE:
		return
	if not is_instance_valid(_p) or _p.state != Player.State.NORMAL:
		_end(false)
		return
	if step == Step.WALKING and not _p.is_walking_to():
		_p.set_facing(-side)
		_p.hold_pose("kneel_hold")
		AudioDirector.play_at("hand_take", global_position, -4.0, 0.0)
		if flag != "":
			ChapterManager.set_flag(flag)
		step = Step.HOLDING


func _unhandled_input(event: InputEvent) -> void:
	if step != Step.HOLDING or Engine.get_physics_frames() - _since < 2:
		return
	for a in ["interact", "move_left", "move_right", "move_up", "move_down", "jump", "crouch", "sprint",
			"attack", "aim", "phone"]:
		if event.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			_end(true)
			return


## Let go (sound: you did; quiet: something made you).
func _end(sound: bool) -> void:
	if is_instance_valid(_p):
		if _p.pose == "kneel_hold":
			_p.hold_pose("")
		_p.auto_x = NAN
		if _p.state == Player.State.NORMAL or _p.state == Player.State.GRABBED:
			_p.set_control(true)
		if sound and step == Step.HOLDING:
			AudioDirector.play_at("hand_let", global_position, -6.0, 0.0)
	step = Step.NONE
	_p = null

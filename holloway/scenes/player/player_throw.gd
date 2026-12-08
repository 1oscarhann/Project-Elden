class_name PlayerThrow
extends Node2D
## Carry one throwable (a bottle or a brick) and throw it to pull zombies away.
##   hold [aim]       stop and aim; the arc shows where it lands
##                    (mouse: points at the cursor; keys/pad: up/down)
##   let go of [aim]  throw
## Bottles smash (very loud, the best lure). Bricks thud (less loud) and stay
## where they land, so you can pick them up again. Either one staggers a zombie
## it hits.

const SPEED := {"bottle": 250.0, "brick": 215.0}
const ANGLE_MIN := deg_to_rad(10.0)
const ANGLE_MAX := deg_to_rad(75.0)
const HAND := Vector2(6, -26)
const THROWN := preload("res://scenes/props/thrown_item.tscn")

var held := ""
var aiming := false
var angle := deg_to_rad(35.0)     # above horizontal
var _after := 0.0
var _mouse_aim := false

@onready var p: Player = owner
@onready var arc: ThrowArc = $Arc


func busy() -> bool:
	return aiming or _after > 0.0


func start_aim() -> void:
	if held == "" or p.state != Player.State.NORMAL or not p.is_on_floor():
		return
	aiming = true
	_mouse_aim = false
	p.visual.play("throw", 0.0, true)
	arc.visible = true


func release() -> void:
	if not aiming:
		return
	aiming = false
	arc.visible = false
	var item: ThrownItem = THROWN.instantiate()
	item.kind = held
	item.velocity = launch_velocity()
	item.thrower = p
	p.get_parent().add_child(item)
	item.global_position = hand_global()
	held = ""
	_after = 0.3
	p.visual.play("throw", 1.0, true)
	AudioDirector.play_at("swing", p.global_position, -14.0, 0.15)


func cancel() -> void:
	aiming = false
	if arc:
		arc.visible = false


func hand_global() -> Vector2:
	return p.global_position + Vector2(HAND.x * p.facing, HAND.y)


func launch_velocity() -> Vector2:
	var s: float = SPEED.get(held, 230.0)
	return Vector2(cos(angle) * p.facing, -sin(angle)) * s


func _input(event: InputEvent) -> void:
	if aiming and event is InputEventMouseMotion:
		_mouse_aim = true


func _physics_process(delta: float) -> void:
	_after = maxf(0.0, _after - delta)
	if not aiming:
		return
	if p.state != Player.State.NORMAL:
		cancel()
		return
	if _mouse_aim:
		var to := p.get_global_mouse_position() - hand_global()
		if absf(to.x) > 2.0:
			p.set_facing(int(signf(to.x)))
		angle = clampf(atan2(-to.y, absf(to.x)), ANGLE_MIN, ANGLE_MAX)
	else:
		var y := p.input_y()
		angle = clampf(angle - y * 1.4 * delta, ANGLE_MIN, ANGLE_MAX)
		var x := p.input_x()
		if absf(x) > 0.5:
			p.set_facing(int(signf(x)))
	arc.show_arc(hand_global(), launch_velocity(), ThrownItem.GRAVITY)

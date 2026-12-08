class_name PlayerMotor
extends Node
## Walk / sprint / sneak on the ground, gravity, one-way platforms, footsteps.
## Every footstep is a noise (NoiseManager): sprint carries ~3x as far as a
## walk, sneaking hardly at all. Speeds and radii from Night Shift's player,
## retuned for the open street.

const WALK := 52.0
const SPRINT := 108.0
const SNEAK := 24.0
const ACCEL := 700.0
const GRAVITY := 900.0
const MAX_FALL := 520.0
## Distance between footsteps by gait.
const STRIDE := {"sneak": 16.0, "walk": 22.0, "sprint": 30.0}
## Falls faster than this hurt (px/s at landing); faster than SAFE_FALL is loud.
const SAFE_FALL := 300.0
const HURT_FALL := 430.0
const STAND_SIZE := Vector2(10, 30)
const CROUCH_SIZE := Vector2(10, 18)

var crouching := false
var sprinting := false
var _stride := 0.0
var _drop_t := 0.0
var _air_speed := 0.0

@onready var p: Player = owner
@onready var shape: CollisionShape2D = $"../Shape"


func physics(delta: float) -> void:
	var x := p.input_x()
	var want_crouch := Input.is_action_pressed("crouch")
	if want_crouch != crouching:
		if want_crouch or _has_headroom():
			_set_crouch(want_crouch)
	sprinting = Input.is_action_pressed("sprint") and absf(x) > 0.1 and not crouching and p.is_on_floor() \
			and not p.hand_mode
	var speed := SNEAK if crouching else (SPRINT if sprinting else WALK)
	if absf(x) > 0.1:
		p.set_facing(int(signf(x)))
	p.velocity.x = move_toward(p.velocity.x, x * speed, ACCEL * delta)
	_gravity(delta)
	# Down + climb on a one-way platform (shed roof, wall top): drop through.
	if p.is_on_floor() and Input.is_action_pressed("move_down") and Input.is_action_just_pressed("jump"):
		_drop_t = 0.25
		p.traversed.emit({"kind": "drop", "from": p.global_position, "to": p.global_position})
	_drop_t = maxf(0.0, _drop_t - delta)
	p.set_collision_mask_value(3, _drop_t <= 0.0)
	var was_air := not p.is_on_floor()
	p.move_and_slide()
	if was_air and p.is_on_floor():
		_land()
	_steps(delta)
	_animate(x)


## No input: slow to a stop, still fall.
func stop(delta: float) -> void:
	sprinting = false
	p.velocity.x = move_toward(p.velocity.x, 0.0, ACCEL * delta)
	_gravity(delta)
	if p.state == Player.State.NORMAL:
		var was_air := not p.is_on_floor()
		p.move_and_slide()
		if was_air and p.is_on_floor():
			_land()
		if not p.melee.busy() and not p.thrower.busy():
			_animate(0.0)


## A sequence is walking you to p.auto_x (no input).
func auto(delta: float) -> void:
	sprinting = false
	var dx := p.auto_x - p.global_position.x
	var step := p.auto_speed * delta
	if absf(dx) <= step:
		p.global_position.x = p.auto_x
		p.velocity.x = 0.0
		p.auto_x = NAN
	else:
		p.velocity.x = signf(dx) * p.auto_speed
		p.set_facing(int(signf(dx)))
	_gravity(delta)
	p.move_and_slide()
	_steps(delta)
	_animate(signf(p.velocity.x))


## After a vault / mantle: feet placed, no landing thump.
func landed_quietly() -> void:
	_air_speed = 0.0


func _gravity(delta: float) -> void:
	if not p.is_on_floor():
		p.velocity.y = minf(p.velocity.y + GRAVITY * delta, MAX_FALL)
		_air_speed = p.velocity.y
	elif p.velocity.y > 0.0:
		p.velocity.y = 0.0


func _land() -> void:
	var v := _air_speed
	_air_speed = 0.0
	if v > SAFE_FALL:
		NoiseManager.make(p.global_position, "land", -1.0, p)
		AudioDirector.play_at("land", p.global_position, -4.0)
	if v > HURT_FALL:
		p.health.damage(lerpf(10.0, 45.0, clampf((v - HURT_FALL) / 90.0, 0.0, 1.0)), "fall")
		get_tree().call_group("camera", "shake", 3.0)


func _steps(_delta: float) -> void:
	if not p.is_on_floor() or absf(p.velocity.x) < 4.0:
		_stride = 0.0
		return
	var gait := "sneak" if crouching else ("sprint" if sprinting else "walk")
	_stride += absf(p.velocity.x) * get_physics_process_delta_time()
	if _stride >= float(STRIDE[gait]):
		_stride = 0.0
		NoiseManager.make(p.global_position, "step_" + gait, -1.0, p)
		var vol := {"sneak": -24.0, "walk": -14.0, "sprint": -6.0}
		AudioDirector.play_at("step", p.global_position, vol[gait], 0.12)


func _animate(x: float) -> void:
	var v := p.visual
	if p.pose != "":
		v.play(p.pose)
	elif crouching:
		v.play("crouch_walk" if absf(x) > 0.1 else "crouch")
	elif p.hand_joined:
		v.play("hold_walk" if absf(x) > 0.1 else "hold_idle")
	elif absf(p.velocity.x) > 70.0:
		v.play("run")
	elif absf(x) > 0.1:
		v.play("walk")
	else:
		v.play("idle")


func _set_crouch(on: bool) -> void:
	crouching = on
	var r := shape.shape as RectangleShape2D
	var s := CROUCH_SIZE if on else STAND_SIZE
	r.size = s
	shape.position.y = -s.y * 0.5


## Room to stand up (Night Shift's _has_headroom).
func _has_headroom() -> bool:
	var t := Transform2D(0.0, p.global_position)
	return not p.test_move(t, Vector2(0, -(STAND_SIZE.y - CROUCH_SIZE.y)))

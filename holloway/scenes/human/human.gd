class_name Human
extends CharacterBody2D
## A person who isn't you: Jamie, the line's soldiers, Marsh.
## Only the body: gravity, walking along x, facing, the sprite sheet and
## footsteps. Something else drives it, a Companion brain or a sequence step,
## by calling move_to / halt / place / hold_anim.
##
## Nothing collides with a Human (collision layer 0) and zombies never look for
## one: their senses only ever see the "player" group. Footsteps still go
## through NoiseManager, so a Human is heard.

signal arrived

const GRAVITY := 900.0
const MAX_FALL := 520.0
const ACCEL := 700.0
const SPEED := {"sneak": 24.0, "walk": 50.0, "sprint": 100.0}
## Distance between footsteps by gait.
const STRIDE := {"sneak": 14.0, "walk": 18.0, "sprint": 26.0}

@export var sheet := "jamie"
## Footstep noise as a share of the player's radius (Jamie is light).
@export var step_noise := 0.7
## Footstep volume in dB, on top of the gait's.
@export var step_volume := -4.0
## The footstep sound ("marsh_step": his are his own, and never vary).
@export var step_sound := "step"
@export var step_jitter := 0.15
## A gun they carry (data/weapons.json id), "" for none. The line's soldiers
## carry rifles, Marsh a sidearm. Only sequences fire them.
@export var weapon_id := ""

var weapon: Weapon = null

var facing := 1
var lane := Lanes.STREET
## The gait sets the footstep noise and the default speed.
var gait := "walk"
var crouching := false
## Holding hands (the hold_* anims instead of idle / walk).
var holding := false
## A pose that overrides the automatic one ("huddle" in a hiding spot,
## "draw" on the floor). "" = animate from movement.
var pose := ""
## Placed by hand each frame (a climb, a vault): no gravity, no sliding.
var frozen := false
## A stance's own idle / walk / run, where the sheet has them ("ready": a
## soldier at night, rifle up, its light on: ready_idle, ready_walk,
## ready_run). "" = the plain ones.
var stance := ""

var _target_x := NAN
var _drive_vx := NAN
var _speed := 0.0
var _stride := 0.0
var _drop_t := 0.0

@onready var visual: SheetAnimator = $Visual


func _ready() -> void:
	visual.set_sheet(sheet)
	lane = Lanes.of(global_position.y)
	if weapon_id != "":
		weapon = Weapon.make(weapon_id)


func _physics_process(delta: float) -> void:
	if frozen:
		velocity = Vector2.ZERO
		lane = Lanes.of(global_position.y)
		_animate()
		return
	if not is_nan(_target_x):
		var dx := _target_x - global_position.x
		if absf(dx) <= maxf(1.0, _speed * delta):
			velocity.x = 0.0
			global_position.x = _target_x
			_target_x = NAN
			arrived.emit()
		else:
			velocity.x = move_toward(velocity.x, signf(dx) * _speed, ACCEL * delta)
			set_facing(int(signf(dx)))
	elif not is_nan(_drive_vx):
		velocity.x = _drive_vx
	else:
		velocity.x = move_toward(velocity.x, 0.0, ACCEL * delta)
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	elif velocity.y > 0.0:
		velocity.y = 0.0
	_drop_t = maxf(0.0, _drop_t - delta)
	set_collision_mask_value(3, _drop_t <= 0.0)
	move_and_slide()
	lane = Lanes.of(global_position.y)
	_steps(delta)
	_animate()


# --------------------------------------------------------------------- API

## Walk (or run, or sneak) to x on this floor. speed < 0: the gait's speed.
func move_to(x: float, speed := -1.0) -> void:
	_drive_vx = NAN
	_target_x = x
	_speed = speed if speed > 0.0 else float(SPEED.get(gait, 50.0))


func is_moving() -> bool:
	return not is_nan(_target_x)


func halt() -> void:
	_target_x = NAN
	_drive_vx = NAN
	velocity.x = 0.0


## Move at exactly this x velocity until halt() / move_to() (walking hand in
## hand: your speed, so the walk anim and the footsteps match yours).
func drive(vx: float) -> void:
	_target_x = NAN
	_drive_vx = vx


## Put them somewhere (a door, a catch-up, a sequence). No walking there.
func place(pos: Vector2) -> void:
	halt()
	global_position = pos
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	lane = Lanes.of(pos.y)


func set_facing(dir: int) -> void:
	if dir == 0:
		return
	facing = signi(dir)
	visual.flip_h = facing < 0


func face_toward(pos: Vector2) -> void:
	if absf(pos.x - global_position.x) > 1.0:
		set_facing(int(signf(pos.x - global_position.x)))


## Hold a pose ("" to go back to animating from movement).
func hold_anim(anim: String) -> void:
	pose = anim
	if anim != "":
		visual.play(anim)


## Through a one-way platform (the wall top, the shed roof), like you.
func drop_through() -> void:
	_drop_t = 0.3


# ------------------------------------------------------------------ inside

func _steps(_delta: float) -> void:
	if not is_on_floor() or absf(velocity.x) < 4.0 or step_noise <= 0.0:
		_stride = 0.0
		return
	var g := "sneak" if crouching else gait
	_stride += absf(velocity.x) * get_physics_process_delta_time()
	if _stride >= float(STRIDE.get(g, 18.0)):
		_stride = 0.0
		var kind := "step_" + g
		NoiseManager.make(global_position, kind, float(NoiseManager.RADIUS.get(kind, 70.0)) * step_noise, self)
		var vol := {"sneak": -28.0, "walk": -18.0, "sprint": -10.0}
		AudioDirector.play_at(step_sound, global_position, float(vol.get(g, -18.0)) + step_volume, step_jitter)


func _animate() -> void:
	if pose != "":
		visual.play(pose)
		return
	var moving := absf(velocity.x) > 4.0
	if crouching:
		visual.play("crouch_walk" if moving else "crouch")
	elif holding:
		visual.play("hold_walk" if moving else "hold_idle")
	elif absf(velocity.x) > 70.0:
		visual.play(_in_stance("run"))
	elif moving:
		visual.play(_in_stance("walk"))
	else:
		visual.play(_in_stance("idle"))


func _in_stance(anim: String) -> String:
	if stance == "":
		return anim
	var a := stance + "_" + anim
	return a if visual.has_anim(a) else anim

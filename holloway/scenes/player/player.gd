class_name Player
extends CharacterBody2D
## The player ("you": never named). The hub: holds the state and the input, and hands each frame to the
## component that owns the current state. Each component is a child node with
## one job:
##   Motor     walk / sprint / sneak, gravity, footstep noise, landing
##   Climb     vault fences, mantle onto low roofs, ladders and stairs
##   Reach     what's in reach (doors, pickups, hiding spots, climbables)
##   Hide      in and out of hiding spots, holding your breath
##   Melee     the pipe
##   Throw     aim + throw a bottle / brick
##   Health    hp, hurt, the bite
##   Phone     ring mum (ch2 on): the answerphone, the battery, the screen's light
##   Visual    the sprite sheet (SheetAnimator)
## (Night Shift's player, minus the torch, split up.)

signal died(cause: String)
signal hid(spot: Node)
signal unhid
signal grabbed(by: Node)
signal lane_changed(lane: int)
## You got somewhere a companion has to follow you the same way: through a
## door, over a fence, up a ladder. step: {"kind": "door" | "vault" |
## "mantle" | "path" | "drop", "from": Vector2, "to": Vector2, ...}
signal traversed(step: Dictionary)

enum State { NORMAL, CLIMBING, HIDDEN, BUSY, GRABBED, DEAD }

var state := State.NORMAL
var facing := 1
## False during title cards / cutscenes: no input reaches the components.
var control := true
var lane := Lanes.STREET
## Holding Jamie's hand (his Companion sets these): hand_mode = no sprinting;
## hand_joined = the hands are actually together right now (the hold anims).
var hand_mode := false
var hand_joined := false
## Sequences: walk here on your own (control off), and a held pose
## ("reach_out" while soldiers hold you back). NAN / "" = none.
var auto_x := NAN
var auto_speed := 52.0
var pose := ""
## 0..1 how lit the player is (LightSense), refreshed a few times a second.
var lit := 0.3
var _lit_t := 0.0

@onready var motor: PlayerMotor = $Motor
@onready var climb: PlayerClimb = $Climb
@onready var reach: PlayerReach = $Reach
@onready var hide: PlayerHide = $Hide
@onready var melee: PlayerMelee = $Melee
@onready var thrower: PlayerThrow = $Throw
@onready var health: PlayerHealth = $Health
@onready var phone: PlayerPhone = $Phone
@onready var visual: SheetAnimator = $Visual


func _ready() -> void:
	add_to_group("player")
	lane = Lanes.of(global_position.y)
	health.died.connect(func(cause: String): _die(cause))


func _physics_process(delta: float) -> void:
	_lit_t -= delta
	if _lit_t <= 0.0:
		_lit_t = 0.15
		lit = LightSense.at(get_tree(), global_position + Vector2(0, -16))
	match state:
		State.NORMAL:
			if control:
				if thrower.busy() or melee.busy() or phone.is_up():
					motor.stop(delta)
				elif not climb.try_start():
					motor.physics(delta)
			elif not is_nan(auto_x):
				motor.auto(delta)
			else:
				motor.stop(delta)
		State.CLIMBING:
			climb.physics(delta)
		State.HIDDEN:
			hide.physics(delta)
		State.BUSY, State.GRABBED, State.DEAD:
			motor.stop(delta)
	var l := Lanes.of(global_position.y)
	if l != lane:
		lane = l
		lane_changed.emit(lane)


func _unhandled_input(event: InputEvent) -> void:
	if not control or state == State.DEAD:
		return
	if state == State.GRABBED:
		if event.is_action_pressed("attack") or event.is_action_pressed("interact"):
			health.struggle()
		return
	if event.is_action_pressed("phone"):
		phone.toggle()
		return
	if phone.is_up():
		# Anything else you'd do with your hands puts it away first.
		if event.is_action_pressed("interact") or event.is_action_pressed("attack") \
				or event.is_action_pressed("aim"):
			phone.hang_up()
		return
	if event.is_action_pressed("interact"):
		if state == State.HIDDEN:
			hide.leave()
		elif state == State.NORMAL and not thrower.aiming:
			reach.use()
	elif state == State.NORMAL:
		if event.is_action_pressed("attack") and not thrower.aiming:
			melee.swing()
		elif event.is_action_pressed("aim"):
			thrower.start_aim()
		elif event.is_action_released("aim"):
			thrower.release()


# ------------------------------------------------------------------ input

func input_x() -> float:
	return Input.get_axis("move_left", "move_right") if control else 0.0


func input_y() -> float:
	return Input.get_axis("move_up", "move_down") if control else 0.0


# ------------------------------------------------------------------ queries

func is_hidden() -> bool:
	return state == State.HIDDEN


func is_crouching() -> bool:
	return motor.crouching


func is_dead() -> bool:
	return state == State.DEAD


## How easy the player is to see, 0..1: light, then crouching, then moving fast.
func visibility() -> float:
	if state == State.HIDDEN:
		return 0.0
	var v := lit
	if motor.crouching:
		v *= 0.55
	if motor.sprinting:
		v = minf(1.0, v * 1.4 + 0.1)
	return v


## Where a zombie looks to see the player (chest height).
func eye_target() -> Vector2:
	return global_position + Vector2(0, -12 if motor.crouching else -22)


# ------------------------------------------------------------------ control

func set_control(on: bool) -> void:
	control = on
	if not on:
		thrower.cancel()


## A sequence walks you somewhere (control off). arrived: auto_x goes NAN.
func walk_to(x: float, speed := 52.0) -> void:
	auto_x = x
	auto_speed = speed


func is_walking_to() -> bool:
	return not is_nan(auto_x)


## Hold a pose ("" to let go of it).
func hold_pose(anim: String) -> void:
	pose = anim
	if anim != "":
		visual.play(anim)


## Put the player somewhere (doors, loading). Camera snaps.
func teleport(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	lane = Lanes.of(pos.y)
	lane_changed.emit(lane)
	get_tree().call_group("camera", "snap")


func set_facing(dir: int) -> void:
	if dir == 0:
		return
	facing = signi(dir)
	visual.flip_h = facing < 0


## A zombie got hold of the player (Health runs the struggle).
func grab(by: Node) -> bool:
	if state in [State.DEAD, State.GRABBED, State.HIDDEN] or not control:
		return false
	thrower.cancel()
	if state == State.CLIMBING:
		climb.abort()
	state = State.GRABBED
	health.start_struggle(by)
	grabbed.emit(by)
	return true


## Killed outright (a soldier's shot). Out of hiding first.
func kill(cause: String) -> void:
	if state == State.HIDDEN:
		hide.leave()
	_die(cause)


func _die(cause: String) -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	thrower.cancel()
	visual.play("dead")
	died.emit(cause)


# ------------------------------------------------------------------ saving

func save_state() -> Dictionary:
	return {"pos": SaveManager.v2a(global_position), "facing": facing, "hp": health.hp,
			"held": thrower.held, "crouch": motor.crouching, "phone": phone.save_state()}


func load_state(d: Dictionary) -> void:
	teleport(SaveManager.a2v(d.get("pos"), global_position))
	set_facing(int(d.get("facing", 1)))
	health.hp = float(d.get("hp", PlayerHealth.MAX_HP))
	thrower.held = str(d.get("held", ""))
	motor.crouching = bool(d.get("crouch", false))
	phone.load_state(d.get("phone", {}))

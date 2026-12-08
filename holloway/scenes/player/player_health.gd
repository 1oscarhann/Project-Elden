class_name PlayerHealth
extends Node
## Health, and the one thing health can't fix.
##   hp           falls, glass, being shoved about. Comes back slowly over time.
##   the bite     a zombie that gets hold of you starts a struggle: hammer
##                [attack] / [interact] to shove it off before it bites.
##                Fail and you're bitten. A bite or a scratch means you turn:
##                that's death, whatever hp says.

signal health_changed(hp: float)
signal hurt(amount: float)
signal died(cause: String)
signal struggle_changed(progress: float)

const MAX_HP := 100.0
const REGEN := 1.5                  # hp per second, after REGEN_DELAY
const REGEN_DELAY := 6.0
const STRUGGLE_TIME := 1.8          # seconds before the bite
const STRUGGLE_PRESSES := 6

var hp := MAX_HP
var _since_hurt := 99.0
var _grabber: Node = null
var _struggle_t := 0.0
var _presses := 0

@onready var p: Player = owner


func damage(amount: float, cause: String) -> void:
	if p.is_dead() or amount <= 0.0:
		return
	hp = maxf(0.0, hp - amount)
	_since_hurt = 0.0
	hurt.emit(amount)
	health_changed.emit(hp)
	AudioDirector.play_ui("gasp", -8.0)
	if hp <= 0.0:
		died.emit(cause)


func start_struggle(by: Node) -> void:
	_grabber = by
	_struggle_t = STRUGGLE_TIME
	_presses = 0
	p.visual.play("hurt")
	struggle_changed.emit(0.0)
	get_tree().call_group("camera", "shake", 3.0)


func struggle() -> void:
	if _grabber == null:
		return
	_presses += 1
	struggle_changed.emit(float(_presses) / STRUGGLE_PRESSES)
	get_tree().call_group("camera", "shake", 1.5)
	if _presses >= STRUGGLE_PRESSES:
		var z := _grabber
		_grabber = null
		struggle_changed.emit(-1.0)
		p.state = Player.State.NORMAL
		damage(8.0, "struggle")
		AudioDirector.play_at("hit", p.global_position, -4.0)
		if is_instance_valid(z) and z.has_method("shoved"):
			z.shoved(p.facing)


func _physics_process(delta: float) -> void:
	_since_hurt += delta
	if _since_hurt > REGEN_DELAY and hp < MAX_HP and not p.is_dead():
		hp = minf(MAX_HP, hp + REGEN * delta)
		health_changed.emit(hp)
	if _grabber != null:
		_struggle_t -= delta
		if not is_instance_valid(_grabber):
			_grabber = null
			struggle_changed.emit(-1.0)
			p.state = Player.State.NORMAL
		elif _struggle_t <= 0.0:
			_grabber = null
			struggle_changed.emit(-1.0)
			bitten()


## A bite or a scratch: you turn.
func bitten() -> void:
	AudioDirector.play_ui("caught", -2.0)
	hp = 0.0
	health_changed.emit(hp)
	died.emit("bitten")

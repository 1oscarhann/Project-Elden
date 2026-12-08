class_name PlayerMelee
extends Node2D
## The pipe. [attack]: one swing (the "swing" anim, 5 frames). The hitbox is
## live on frames 2-3 and hits each zombie once. A hit staggers; three kill.
## Loud: the whoosh is a small noise, a hit carries down the street.

const COOLDOWN := 0.25
const HIT_FRAMES := [2, 3]

var _swinging := false
var _hit: Array[Node] = []
var _cool := 0.0

@onready var p: Player = owner
@onready var hitbox: Area2D = $Hitbox


func busy() -> bool:
	return _swinging


func swing() -> void:
	if _swinging or _cool > 0.0 or p.state != Player.State.NORMAL or not p.is_on_floor():
		return
	_swinging = true
	_hit.clear()
	p.visual.play("swing", 1.0, true)
	scale.x = p.facing
	AudioDirector.play_at("swing", p.global_position, -8.0, 0.1)
	NoiseManager.make(p.global_position, "swing", -1.0, p)


func _physics_process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	if not _swinging:
		return
	if p.state != Player.State.NORMAL or p.visual.anim != "swing":
		_swinging = false
		return
	if p.visual.frame_index() in HIT_FRAMES:
		for b in hitbox.get_overlapping_bodies():
			if b in _hit or not b.has_method("take_hit"):
				continue
			_hit.append(b)
			b.take_hit(1, p.facing, "pipe")
			AudioDirector.play_at("hit", b.global_position, -2.0, 0.1)
			NoiseManager.make(b.global_position, "hit", -1.0, p)
			get_tree().call_group("camera", "shake", 2.0)
	if p.visual.is_done():
		_swinging = false
		_cool = COOLDOWN

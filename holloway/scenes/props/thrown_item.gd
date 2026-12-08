class_name ThrownItem
extends Node2D
## A bottle or a brick in flight. Moves itself (no RigidBody: a ray per frame,
## so it never tunnels and the arc preview matches exactly).
##   bottle  smashes on anything: glass noise (the loudest thing you can make)
##   brick   thuds; bounces off a wall once, then lies where it lands as a
##           Pickup again
## Hitting a zombie staggers it (a brick also hurts).

const GRAVITY := 600.0
const PICKUP := preload("res://scenes/props/pickup.tscn")

var kind := "bottle"
var velocity := Vector2.ZERO
var thrower: Node = null
var _bounced := false

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	sprite.texture = load("res://art/props/%s.tres" % kind)


func _physics_process(delta: float) -> void:
	var nv := velocity + Vector2(0, GRAVITY * delta)
	var to := global_position + (velocity + nv) * 0.5 * delta
	var mask := Layers.WORLD | Layers.ZOMBIES | (Layers.PLATFORM if nv.y > 0.0 else 0)
	var q := PhysicsRayQueryParameters2D.create(global_position, to, mask)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	velocity = nv
	sprite.rotation += signf(velocity.x) * 14.0 * delta
	if hit.is_empty():
		global_position = to
		if global_position.y > 4000.0:
			queue_free()
		return
	global_position = hit.position
	var body: Object = hit.collider
	if body != null and body.has_method("take_hit"):
		body.take_hit(1 if kind == "brick" else 0, int(signf(velocity.x)), kind)
		AudioDirector.play_at("hit", global_position, -6.0)
	_land(hit.normal)


func _land(normal: Vector2) -> void:
	if kind == "bottle":
		_smash()
		return
	if absf(normal.x) > 0.7 and not _bounced:
		_bounced = true
		velocity = Vector2(-velocity.x * 0.3, velocity.y * 0.4)
		global_position += normal * 2.0
		AudioDirector.play_at("thud", global_position, -6.0)
		return
	NoiseManager.make(global_position, "thud", -1.0, thrower)
	AudioDirector.play_at("thud", global_position, 0.0)
	var pickup: Pickup = PICKUP.instantiate()
	pickup.item = "brick"
	pickup.dropped = true
	get_parent().add_child(pickup)
	pickup.global_position = global_position + Vector2(0, -1)
	queue_free()


func _smash() -> void:
	NoiseManager.make(global_position, "glass", -1.0, thrower)
	AudioDirector.play_at("glass", global_position, 2.0, 0.1, 900.0)
	GlassBurst.spawn(get_parent(), global_position)
	queue_free()

class_name ZombieSenses
extends Node
## What a zombie notices.
##   sight    the player, in its lane, on its floor, in front of it, not hidden, with
##            nothing solid between. How far it sees depends on how visible they
##            are (Player.visibility: light, crouching, sprinting). Seeing them
##            fills `awareness`; at 1 it knows. A glimpse only alerts it.
##   hearing  every NoiseManager noise; how loud it is here (lanes muffle).
##   hiding   if it was watching when they hid, it knows where.

signal heard(pos: Vector2, loudness: float, kind: String)

const SIGHT_MIN := 34.0         # even in the dark, this close, it sees them
const SIGHT_MAX := 240.0        # lit up under a streetlight
const SAME_FLOOR := 40.0
const BEHIND := 14.0            # it "feels" them this close behind it
const EYE := Vector2(0, -38)

var awareness := 0.0
var sees := false
var last_seen := Vector2.ZERO
var knows_spot: Node = null      # the hiding spot it watched them get into

@onready var z: Zombie = owner


func _ready() -> void:
	NoiseManager.noise_made.connect(_on_noise)


func player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func tick(delta: float) -> void:
	var p := player()
	sees = can_see(p)
	if sees:
		var d := absf(p.global_position.x - z.global_position.x)
		var r := sight_range(p)
		awareness = minf(1.0, awareness + delta * (0.9 + 3.2 * (1.0 - d / r)))
		last_seen = p.global_position
	else:
		awareness = maxf(0.0, awareness - delta * 0.3)
	if knows_spot != null and (not is_instance_valid(knows_spot) or not knows_spot.occupied()):
		knows_spot = null


func sight_range(p: Player) -> float:
	return lerpf(SIGHT_MIN, SIGHT_MAX, p.visibility())


func can_see(p: Player) -> bool:
	if p == null or p.is_dead() or p.is_hidden() or z.dead:
		return false
	if Lanes.of(p.global_position.y) != Lanes.of(z.global_position.y):
		return false
	var d := p.global_position - z.global_position
	if absf(d.y) > SAME_FLOOR:
		return false
	if signf(d.x) != float(z.facing) and absf(d.x) > BEHIND:
		return false
	if absf(d.x) > sight_range(p):
		return false
	var q := PhysicsRayQueryParameters2D.create(z.global_position + EYE, p.eye_target(), Layers.WORLD)
	return z.get_world_2d().direct_space_state.intersect_ray(q).is_empty()


## The player just hid. If it was looking at them, it saw where.
func player_hid(spot: Node) -> void:
	if sees or awareness > 0.6:
		knows_spot = spot
		last_seen = (spot as Node2D).global_position


func _on_noise(n: Dictionary) -> void:
	if z.dead or n.source == z:
		return
	var loud := NoiseManager.loudness_at(n, z.global_position)
	if loud > 0.0:
		heard.emit(n.pos, loud, str(n.kind))

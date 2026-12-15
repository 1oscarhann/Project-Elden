class_name SoldierSenses
extends Node
## What a soldier notices. A zombie's senses (ZombieSenses), further and
## sharper:
##   sight     you, in his lane, on his floor, in front of him, not hidden, with
##             nothing solid between. 60 px in the dark, 320 px lit, scaled by
##             how visible you are (Player.visibility: light, which counts his
##             own torch on you, then crouching, then sprinting). Seeing you
##             fills `awareness`: half full he's suspicious, full he's seen you.
##   the dead  the nearest zombie in front of him that he can see: close in the
##             dark, out to ENGAGE_RANGE if it's lit. SoldierBrain shoots it.
##   hearing   every NoiseManager noise, except his mates' boots and shots (he
##             knows what those are). A mate's shout he hears.
##   hiding    if he was watching when you hid, he knows where.

signal heard(pos: Vector2, loudness: float, kind: String)

const SIGHT_MIN := 60.0          # even in the dark, this close, he sees you
const SIGHT_MAX := 320.0         # lit up: under a flood, in a searchlight, in his torch
const SAME_FLOOR := 40.0
const BEHIND := 12.0             # he "feels" you this close behind him
const EYE := Vector2(0, -40)
## Awareness at which he's suspicious (stops, torch on it, goes to look).
const SUSPICIOUS := 0.5
const ENGAGE_RANGE := 220.0      # one of the dead, lit
const ENGAGE_DARK := 80.0        # one of the dead, in the dark
const SCAN_EVERY := 0.25         # how often he looks for the dead
## Awareness he gains per second while he sees you: FILL + FILL_NEAR * how
## close (0 at the edge of his sight, 1 on top of him).
const FILL := 0.45
const FILL_NEAR := 1.6
const FADE := 0.2

var awareness := 0.0
var sees := false
var last_seen := Vector2.ZERO
var knows_spot: Node = null       # the hiding spot he watched you get into
var zombie: Zombie = null         # the one he can see (null: none)

var _scan_t := 0.0

@onready var s: Soldier = owner


func _ready() -> void:
	NoiseManager.noise_made.connect(_on_noise)


func player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func tick(delta: float) -> void:
	var p := player()
	sees = can_see(p)
	if sees:
		var d := absf(p.global_position.x - s.global_position.x)
		var r := sight_range(p)
		awareness = minf(1.0, awareness + delta * (FILL + FILL_NEAR * clampf(1.0 - d / r, 0.0, 1.0)))
		last_seen = p.global_position
	else:
		awareness = maxf(0.0, awareness - delta * FADE)
	if knows_spot != null and (not is_instance_valid(knows_spot) or not knows_spot.occupied()):
		knows_spot = null
	if zombie != null and (not is_instance_valid(zombie) or zombie.dead):
		zombie = null
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = SCAN_EVERY
		zombie = nearest_zombie()


func sight_range(p: Player) -> float:
	return lerpf(SIGHT_MIN, SIGHT_MAX, p.visibility())


func can_see(p: Player) -> bool:
	if p == null or p.is_dead() or p.is_hidden():
		return false
	return _in_view(p.global_position, sight_range(p), p.eye_target())


## Something at `pos` (feet) is in front of him, on his floor, in range, and
## nothing solid is in the way of `look_at`.
func _in_view(pos: Vector2, reach: float, look_at: Vector2) -> bool:
	if Lanes.of(pos.y) != Lanes.of(s.global_position.y):
		return false
	var d := pos - s.global_position
	if absf(d.y) > SAME_FLOOR:
		return false
	if signf(d.x) != float(s.facing) and absf(d.x) > BEHIND:
		return false
	if absf(d.x) > reach:
		return false
	var q := PhysicsRayQueryParameters2D.create(s.global_position + EYE, look_at, Layers.WORLD)
	return s.get_world_2d().direct_space_state.intersect_ray(q).is_empty()


## The nearest of the dead he can see. Not the ones a scene has.
func nearest_zombie() -> Zombie:
	var best: Zombie = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group("zombies"):
		var z := n as Zombie
		if z == null or z.dead or z.scripted or not z.is_inside_tree():
			continue
		var dx := absf(z.global_position.x - s.global_position.x)
		if dx >= best_d or dx > ENGAGE_RANGE:
			continue
		if _in_view(z.global_position, engage_range(z), z.global_position + Vector2(0, -22)):
			best = z
			best_d = dx
	return best


## How far off he'll pick out one of the dead: further the more lit it is.
func engage_range(z: Node2D) -> float:
	var lit := LightSense.at(get_tree(), z.global_position + Vector2(0, -16))
	return lerpf(ENGAGE_DARK, ENGAGE_RANGE, clampf((lit - LightSense.AMBIENT) / 0.35, 0.0, 1.0))


## You just hid. If he was looking at you as you got in, he saw where.
## (Stricter than the dead: being half-noticed a moment ago isn't watching.)
func player_hid(spot: Node) -> void:
	if sees:
		knows_spot = spot
		last_seen = (spot as Node2D).global_position


func _on_noise(n: Dictionary) -> void:
	var src = n.source
	if src == s:
		return
	# His mates: he knows their boots and their shots. Not their shouts. The
	# siren is his own camp's (CampAlarm tells him where to go).
	if (src is Soldier and str(n.kind) != "shout") or str(n.kind) == "siren":
		return
	var loud := NoiseManager.loudness_at(n, s.global_position)
	if loud > 0.0:
		heard.emit(n.pos, loud, str(n.kind))

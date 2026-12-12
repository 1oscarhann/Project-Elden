class_name PlayerReach
extends Area2D
## What the player can reach: an Area2D round them that sees interactables (layer 5)
## and climbables (layer 6). Owns the little "you can use this" ring.
##
## An interactable is any Area2D with
##   can_interact(player) -> bool, interact(player), prompt_position() -> Vector2
## and optionally reach_bias (px added to its distance: Jamie's hand has one,
## so a door, hiding spot or bottle right by him still wins the button).

@onready var p: Player = owner
@onready var prompt: InteractPrompt = $"../Prompt"


func _physics_process(_delta: float) -> void:
	var it := best_interactable() if p.state == Player.State.NORMAL and p.control else null
	if it != null:
		prompt.global_position = it.prompt_position()
		prompt.set_state(true, 0.0)
	else:
		prompt.set_state(false, 0.0)


func use() -> void:
	var it := best_interactable()
	if it != null:
		it.interact(p)


## The nearest usable thing, preferring what they're facing.
func best_interactable() -> Area2D:
	var best: Area2D = null
	var best_d := INF
	for a in get_overlapping_areas():
		if not a.has_method("interact") or not a.can_interact(p):
			continue
		var dx: float = a.global_position.x - p.global_position.x
		var d := absf(dx) + (0.0 if signf(dx) == p.facing or absf(dx) < 4.0 else 12.0)
		var bias = a.get("reach_bias")
		if bias != null:
			d += float(bias)
		if d < best_d:
			best_d = d
			best = a
	return best


func best_ledge() -> Ledge:
	var best: Ledge = null
	var best_d := INF
	for a in get_overlapping_areas():
		if a is Ledge:
			var d := absf((a as Ledge).top_global().x - p.global_position.x)
			if d < best_d:
				best_d = d
				best = a
	return best


## A ladder / stairs with one end close to their feet. any_end: either end will do.
func best_path_end(any_end: bool) -> ClimbPath:
	for a in get_overlapping_areas():
		if a is ClimbPath:
			var cp := a as ClimbPath
			for end in [cp.bottom_global(), cp.top_global()]:
				if p.global_position.distance_to(end) < 12.0:
					return cp
			if any_end:
				continue
	return null

class_name LightSense
extends RefCounted
## How lit a point is, 0..1, from the lights in the "light_sources" group (no
## render readback: each light says where it is, how far it reaches and how
## strong it is). Zombies see further into light than into dark.
##
## A light source is any Node2D with:
##   light_radius: float, light_strength: float (0..1), and is_lit() -> bool
## Lights only count in their own lane.

## Moonlight, sky glow: never fully black.
const AMBIENT := 0.18


static func at(tree: SceneTree, pos: Vector2) -> float:
	var lane := Lanes.of(pos.y)
	var total := AMBIENT
	for l in tree.get_nodes_in_group("light_sources"):
		var n := l as Node2D
		if n == null or not n.is_lit() or Lanes.of(n.global_position.y) != lane:
			continue
		var r: float = n.light_radius
		# A light squashed into an oval (a pool on the ground) reaches as far
		# as it looks: measure in its own scaled space.
		var sc := n.global_scale
		var d := ((pos - n.global_position) / Vector2(maxf(absf(sc.x), 0.01), maxf(absf(sc.y), 0.01))).length()
		if d < r:
			var f := 1.0 - d / r
			# A beam (headlights) only lights what's in front of it.
			var aim: float = n.reach_at(pos) if n.has_method("reach_at") else 1.0
			total += float(n.light_strength) * f * f * aim
	return clampf(total, 0.0, 1.0)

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
		var d := n.global_position.distance_to(pos)
		if d < r:
			var f := 1.0 - d / r
			total += float(n.light_strength) * f * f
	return clampf(total, 0.0, 1.0)

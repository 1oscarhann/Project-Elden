class_name ClimbPath
extends Area2D
## A ladder or a flight of stairs: a straight line from `bottom` to `top`
## (relative to the node). The player gets on at either end ([up] at the bottom,
## [down] at the top). Zombies can take stairs, never ladders.
## Builds its own reach area along the line.

@export_enum("ladder", "stairs") var kind := "ladder"
@export var bottom := Vector2.ZERO
@export var top := Vector2(0, -72)


func _ready() -> void:
	add_to_group("climb_paths")
	collision_layer = Layers.CLIMB
	collision_mask = 0
	monitoring = false
	for end in [bottom, top]:
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 10.0
		cs.shape = c
		cs.position = end + Vector2(0, -8)
		add_child(cs)


func bottom_global() -> Vector2:
	return global_position + bottom


func top_global() -> Vector2:
	return global_position + top


func point_at(t: float) -> Vector2:
	return bottom_global().lerp(top_global(), clampf(t, 0.0, 1.0))

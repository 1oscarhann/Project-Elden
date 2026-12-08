class_name AreaShape
extends RefCounted
## World triggers (doors, ledges, hiding spots, story triggers) carry a `reach`
## box instead of a hand-placed CollisionShape2D: this builds it, bottom-centred
## on the node (so a door's reach stands on the floor). A scene can still add
## its own CollisionShape2D; then nothing is built.


static func ensure(area: Area2D, size: Vector2, offset := Vector2.ZERO) -> void:
	for c in area.get_children():
		if c is CollisionShape2D or c is CollisionPolygon2D:
			return
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0, -size.y * 0.5) + offset
	area.add_child(cs)

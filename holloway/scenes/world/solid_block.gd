@tool
class_name SolidBlock
extends StaticBody2D
## A rectangle of collision from its top-left: a floor, a wall, a roof.
## one_way: you can stand on it and come up through it (shed roofs, wall tops).
## occlude: also blocks light (LightOccluder2D), for walls.

@export var size := Vector2(64, 16):
	set(v):
		size = v
		_build()
@export var one_way := false:
	set(v):
		one_way = v
		_build()
@export var occlude := false:
	set(v):
		occlude = v
		_build()

var _shape: CollisionShape2D
var _occ: LightOccluder2D


func _ready() -> void:
	_build()


func _build() -> void:
	if not is_inside_tree():
		return
	collision_layer = Layers.PLATFORM if one_way else Layers.WORLD
	collision_mask = 0
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r
	_shape.position = size * 0.5
	_shape.one_way_collision = one_way
	if occlude and _occ == null:
		_occ = LightOccluder2D.new()
		add_child(_occ)
	if _occ != null:
		_occ.visible = occlude
		var poly := OccluderPolygon2D.new()
		poly.polygon = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
		_occ.occluder = poly

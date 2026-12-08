class_name Pickup
extends Area2D
## Something on the ground the player can carry and throw: a bottle or a brick.
## [interact] picks it up; if they're already holding something, they swap.
## Saved: a placed pickup remembers being taken; a dropped one (a thrown brick
## lying where it landed) is saved by Main as a loose item.

@export_enum("bottle", "brick") var item := "bottle"
## Made at runtime (not placed in a scene).
var dropped := false

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group("dropped_items" if dropped else "persist")
	collision_layer = Layers.INTERACT
	collision_mask = 0
	monitoring = false
	AreaShape.ensure(self, Vector2(20, 20))
	sprite.texture = load("res://art/props/%s.tres" % item)
	sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.5)


func can_interact(_p: Node) -> bool:
	return visible


func prompt_position() -> Vector2:
	return global_position + Vector2(0, -16)


func interact(p: Node) -> void:
	var player := p as Player
	var had := player.thrower.held
	player.thrower.held = item
	AudioDirector.play_at("pickup", global_position, -10.0)
	NoiseManager.make(global_position, "pickup", -1.0, p)
	if had != "":
		item = had
		sprite.texture = load("res://art/props/%s.tres" % item)
		sprite.offset = Vector2(0, -sprite.texture.get_height() * 0.5)
	elif dropped:
		queue_free()
	else:
		_set_taken(true)


func _set_taken(on: bool) -> void:
	visible = not on
	set_deferred("monitorable", not on)


func save_state() -> Dictionary:
	return {"taken": not visible, "item": item}


func load_state(d: Dictionary) -> void:
	item = str(d.get("item", item))
	sprite.texture = load("res://art/props/%s.tres" % item)
	_set_taken(bool(d.get("taken", false)))

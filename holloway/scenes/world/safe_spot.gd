class_name SafeSpot
extends Area2D
## Somewhere safe enough to save: while the player's inside (and nothing is hunting
## them), the pause menu's "save" works.


@export var reach := Vector2(60, 60)


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	AreaShape.ensure(self, reach)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _on_enter(b: Node) -> void:
	if b is Player:
		SaveManager.safe_spots_inside += 1


func _on_exit(b: Node) -> void:
	if b is Player:
		SaveManager.safe_spots_inside = maxi(0, SaveManager.safe_spots_inside - 1)

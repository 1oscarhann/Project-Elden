class_name CompanionHand
extends Area2D
## Jamie's hand: the interactable that takes it ([interact] near him) or lets
## it go. Only a front for his Companion, which decides if you can.

@export var reach := Vector2(30, 34)
## He trails 8 to 40 px behind you, so he'd often be the nearest thing to the
## button: anything else in reach wins unless it's this much further away.
@export var reach_bias := 40.0

@onready var companion: Companion = $"../Companion"
@onready var body: Node2D = owner


func _ready() -> void:
	AreaShape.ensure(self, reach)
	collision_layer = Layers.INTERACT
	collision_mask = 0
	monitoring = false


func can_interact(_p: Node) -> bool:
	return companion.can_hold()


func interact(_p: Node) -> void:
	companion.toggle_hand()


func prompt_position() -> Vector2:
	return body.global_position + Vector2(0, -36)

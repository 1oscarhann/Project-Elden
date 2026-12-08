class_name CompanionHand
extends Area2D
## Jamie's hand: the interactable that takes it ([interact] near him) or lets
## it go. Only a front for his Companion, which decides if you can.

@export var reach := Vector2(30, 34)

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

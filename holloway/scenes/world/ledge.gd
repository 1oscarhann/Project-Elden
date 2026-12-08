class_name Ledge
extends Area2D
## Something to get over or up onto. The area is where the player can reach it from;
## `top` is the edge.
##   vault    a garden fence: over and down the other side
##   mantle   a shed roof, a wall top, a low roof: pull up onto it
## Not climbable (the tall wall): it says why, once.

@export_enum("vault", "mantle") var kind := "vault"
## The edge, relative to the node.
@export var top := Vector2(0, -40)
## Vaults: how far past the edge the player lands.
@export var land_distance := 14.0
@export var climbable := true
## "dialogue_id:sequence", said when the player can't.
@export var refuse_line := ""
## Where the player can reach it from (bottom-centred on the node).
@export var reach := Vector2(40, 40)

var _said := false


func _ready() -> void:
	add_to_group("climbables")
	AreaShape.ensure(self, reach)
	collision_layer = Layers.CLIMB
	collision_mask = 0
	monitoring = false


func top_global() -> Vector2:
	return global_position + top


func refuse() -> void:
	if refuse_line == "" or _said:
		return
	_said = true
	var parts := refuse_line.split(":")
	CaptionManager.play(parts[0], parts[1])

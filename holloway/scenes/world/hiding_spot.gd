class_name HidingSpot
extends Area2D
## Somewhere to disappear (Night Shift's HidingSpot, generalised):
##   car           crouched down behind a parked car (the player drawn behind it)
##   doorway       pressed into a dark door recess
##   under_stairs  the cupboard under the stairs
##   cupboard      a wardrobe / a cupboard
##   bins, sofa    low street clutter at the kerb: you huddle down behind it
##   mattress      a mattress leaning on a lamp post: squeezed in behind
##   wardrobe      a dumped wardrobe: in, door pulled to
##   shelter       the bus stop's ad panel: tucked in behind it
##   counter       down behind a shop counter
##   hay           burrowed into loose hay (the barn, the loft)
##   bales         wedged in a gap between stacked bales
##   in_car        in through a dead car's open door, down in the footwell
##   pier          in the black under the bypass bridge, flat to a pier
## Hidden and quiet, zombies lose you. Unless one watched you go in.
## Some spots have room for Jamie too (capacity 2: he's small). He's the
## spot's `guest`; `occupant` is always you.

@export_enum("car", "doorway", "under_stairs", "cupboard", "bins", "sofa", "mattress", "wardrobe",
		"shelter", "counter", "hay", "bales", "in_car", "pier") var kind := "doorway"
## The animation while hidden: "crouch", or "huddle" behind low cover.
@export var pose := "crouch"
## Where the player goes, and where they come back out (relative).
@export var hide_offset := Vector2.ZERO
@export var exit_offset := Vector2.ZERO
## z_index while hidden: below the thing hiding them.
@export var hidden_z := -1
@export var face := 1
@export var sound := ""
@export var reach := Vector2(28, 36)
## How many fit: 0 = by kind (ROOM), else this many.
@export var capacity := 0

## Room for two (you and Jamie) by kind; the rest hold one.
const ROOM := {"car": 2, "doorway": 2, "under_stairs": 2, "cupboard": 2, "sofa": 2, "shelter": 2,
		"counter": 2, "hay": 2, "in_car": 2, "pier": 2}

var occupant: Node = null
var guest: Node = null


func _ready() -> void:
	add_to_group("hiding_spots")
	if capacity <= 0:
		capacity = int(ROOM.get(kind, 1))
	AreaShape.ensure(self, reach)
	collision_layer = Layers.INTERACT
	collision_mask = 0
	monitoring = false


func occupied() -> bool:
	return occupant != null


func can_interact(_p: Node) -> bool:
	return occupant == null and (guest == null or capacity >= 2)


## Room for a companion to squeeze in (with you, or on his own).
func has_room_for_guest() -> bool:
	return guest == null and (occupant == null or capacity >= 2)


func prompt_position() -> Vector2:
	return global_position + Vector2(0, -30)


func interact(p: Node) -> void:
	(p as Player).hide.hide_in(self)


func hide_global() -> Vector2:
	return global_position + hide_offset


func exit_global() -> Vector2:
	return global_position + exit_offset

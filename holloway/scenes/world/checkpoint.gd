class_name Checkpoint
extends Area2D
## A hidden retry checkpoint (Phase 2: before (c), (d) and (e) of the
## prologue). Walk through it and the game quietly saves to the checkpoint
## slot, once. Nothing on screen, no slot to pick: dying loads the newest
## save, so you come back here, with Jamie as he was. If it can't save yet
## (a sequence playing, something hunting you) it saves as soon as it can.
## build_area.py places them from the layout's CHECKPOINTS.

@export var id := ""
@export var reach := Vector2(30, 80)


func _ready() -> void:
	collision_layer = 0
	collision_mask = Layers.PLAYER
	AreaShape.ensure(self, reach)
	body_entered.connect(func(b: Node): if b is Player: SaveManager.checkpoint(id))

class_name SequenceStep
extends RefCounted
## One kind of step in a scripted scene (SequencePlayer). Each lives in
## scripts/sequence/steps/<name>.gd, extends this, and implements
##     static func run(seq: SequencePlayer, a: Dictionary) -> void
## `a` is the step's JSON object ({"do": "<name>", ...}). It may await; the
## sequence waits for it unless the step says "wait": false.


## A Human or the Player: walk to x at speed (< 0: their own pace).
static func walk(seq: SequencePlayer, who: Node2D, x: float, speed: float) -> void:
	if who is Player:
		(who as Player).walk_to(x, speed if speed > 0.0 else PlayerMotor.WALK)
		await seq.until(func(): return not is_instance_valid(who) or not (who as Player).is_walking_to())
	elif who is Human:
		(who as Human).move_to(x, speed)
		await seq.until(func(): return not is_instance_valid(who) or not (who as Human).is_moving())

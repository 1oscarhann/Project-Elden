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


## A Human up or down a ClimbPath: stairs are walked, a ladder is climbed.
## He's put at the end he starts from (walk him there first).
static func climb(seq: SequencePlayer, h: Human, cp: ClimbPath, up: bool, speed := 44.0) -> void:
	var from_t := 0.0 if up else 1.0
	var to_t := 1.0 - from_t
	var along := cp.top_global() - cp.bottom_global()
	var t := from_t
	var stride := 0.0
	h.place(cp.point_at(from_t))
	h.frozen = true
	if cp.kind == "stairs":
		h.set_facing(int(signf(along.x * (1.0 if up else -1.0))))
	h.hold_anim("climb" if cp.kind == "ladder" else "walk")
	while t != to_t and is_instance_valid(h):
		await seq.get_tree().physics_frame
		var step := speed * seq.get_physics_process_delta_time()
		t = move_toward(t, to_t, step / maxf(1.0, along.length()))
		h.global_position = cp.point_at(t)
		stride += step
		if stride >= 16.0:
			stride = 0.0
			AudioDirector.play_at(h.step_sound, h.global_position, -20.0 + h.step_volume, h.step_jitter)
	if is_instance_valid(h):
		h.place(cp.point_at(to_t))
		h.frozen = false
		h.hold_anim("")

class_name PlayerHide
extends Node
## In and out of hiding spots (Night Shift's hide_in / leave_hiding + breath).
## Hidden, you can't be seen, only heard: and the only sound you make is your
## breathing when one of them is right on top of you. Hold [sprint] to hold
## your breath, 4 s at most; then you gasp (loud).

const BREATH_MAX := 4.0
const BREATH_EVERY := 1.7
const CLOSE := 70.0             # a zombie this close and you breathe quietly
const BREATH_RADIUS := 34.0
const GASP_RADIUS := 110.0

var spot: HidingSpot = null
var breath := BREATH_MAX
var holding := false
var _breath_t := 0.0
var _old_z := 0

@onready var p: Player = owner


func hide_in(s: HidingSpot) -> void:
	if p.state != Player.State.NORMAL or not s.can_interact(p):
		return
	spot = s
	s.occupant = p
	p.state = Player.State.HIDDEN
	p.velocity = Vector2.ZERO
	p.thrower.cancel()
	_old_z = p.z_index
	p.z_index = s.hidden_z
	p.global_position = s.hide_global()
	p.set_facing(s.face)
	p.visual.modulate = Color(0.5, 0.5, 0.55)
	p.visual.play(s.pose if p.visual.has_anim(s.pose) else "crouch")
	p.set_collision_layer_value(2, false)
	breath = BREATH_MAX
	if s.sound != "":
		AudioDirector.play_at(s.sound, s.global_position, -10.0)
	p.hid.emit(s)
	get_tree().call_group("zombies", "on_player_hid", s)
	get_tree().call_group("soldiers", "on_player_hid", s)


func leave() -> void:
	if spot == null:
		return
	var s := spot
	spot = null
	s.occupant = null
	p.global_position = s.exit_global()
	p.z_index = _old_z
	p.visual.modulate = Color.WHITE
	p.set_collision_layer_value(2, true)
	p.state = Player.State.NORMAL
	holding = false
	if s.sound != "":
		AudioDirector.play_at(s.sound, s.global_position, -12.0)
	p.unhid.emit()


## Pulled out (a zombie found you).
func force_out() -> void:
	leave()


func physics(delta: float) -> void:
	var close := _zombie_close()
	holding = Input.is_action_pressed("sprint") and breath > 0.0
	if holding:
		breath -= delta
		if breath <= 0.0:
			holding = false
			_gasp()
	else:
		breath = minf(BREATH_MAX, breath + delta * 0.8)
		if close:
			_breath_t -= delta
			if _breath_t <= 0.0:
				_breath_t = BREATH_EVERY
				NoiseManager.make(p.global_position, "breath", BREATH_RADIUS, p)
				AudioDirector.play_ui("breath_out", -16.0)
	AudioDirector.tension = maxf(AudioDirector.tension, 0.7 if close else 0.0)


func _gasp() -> void:
	breath = 0.0
	_breath_t = BREATH_EVERY
	NoiseManager.make(p.global_position, "gasp", GASP_RADIUS, p)
	AudioDirector.play_ui("gasp", -4.0)


func _zombie_close() -> bool:
	for z in get_tree().get_nodes_in_group("zombies"):
		var n := z as Node2D
		if n != null and not z.is_dead() and Lanes.of(n.global_position.y) == p.lane \
				and n.global_position.distance_to(p.global_position) < CLOSE:
			return true
	return false

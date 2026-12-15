class_name CampAlarm
extends Node2D
## The camp's alarm: one per area (the layout's `ALARM`), group "alarm". The
## node sits at the siren.
##
##   raise(pos)   a soldier's seen you, or a searchlight has: the siren winds up,
##                every floodlight comes on (group "floodlights", set_alarm), and
##                every soldier runs to search pos.
##   report(pos)  someone can still see you: it keeps going.
##
## `calm_time` with nothing new and it winds down: the siren stops, the floods go
## back to how they were, the soldiers go back to their rounds.
##
## The siren is a noise as well as a sound (pulses of SIREN_RADIUS): the dead
## come to it.

const SIREN_EVERY := 2.5
const SIREN_RADIUS := 700.0
## A new raise this far from the last one sends everyone there again.
const MOVED := 80.0

@export var persist_id := "alarm"
## Seconds with nothing new before it winds down.
@export var calm_time := 25.0

var active := false
var where := Vector2.ZERO
var _calm := 0.0
var _pulse := 0.0
var _siren: AudioStreamPlayer2D


func _ready() -> void:
	add_to_group("alarm")
	add_to_group("persist")
	_siren = AudioStreamPlayer2D.new()
	_siren.stream = AudioDirector.get_stream("siren")
	_siren.volume_db = -6.0
	_siren.max_distance = 3000.0
	_siren.attenuation = 0.5
	_siren.bus = AudioDirector.WORLD_BUS
	add_child(_siren)


func raise(pos: Vector2, by: Node = null) -> void:
	var moved := not active or pos.distance_to(where) > MOVED
	where = pos
	_calm = calm_time
	if not active:
		_set_active(true)
	if moved:
		for n in get_tree().get_nodes_in_group("soldiers"):
			if n != by and n.has_method("on_alarm"):
				n.on_alarm(pos)


func report(pos: Vector2) -> void:
	if active:
		where = pos
		_calm = calm_time


func calm() -> void:
	if active:
		_set_active(false)
		get_tree().call_group("soldiers", "on_alarm_over")


func _set_active(on: bool) -> void:
	active = on
	_pulse = 0.0
	get_tree().call_group("floodlights", "set_alarm", on)
	if on:
		_siren.play()
	else:
		_siren.stop()
		AudioDirector.play_at("clunk", global_position, -6.0)


func _physics_process(delta: float) -> void:
	if not active:
		return
	_calm -= delta
	if _calm <= 0.0:
		calm()
		return
	_pulse -= delta
	if _pulse <= 0.0:
		_pulse = SIREN_EVERY
		NoiseManager.make(global_position, "siren", SIREN_RADIUS, self)


func save_state() -> Dictionary:
	return {"active": active, "where": SaveManager.v2a(where), "calm": _calm}


func load_state(d: Dictionary) -> void:
	where = SaveManager.a2v(d.get("where"), where)
	if bool(d.get("active", false)) != active:
		_set_active(bool(d.get("active", false)))
	_calm = float(d.get("calm", calm_time))

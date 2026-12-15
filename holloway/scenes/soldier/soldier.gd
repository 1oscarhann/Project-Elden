class_name Soldier
extends Human
## One of the line's soldiers on his own (ch3 on). Still a Human body: it walks,
## faces, animates and makes footsteps. A SoldierSenses notices you and the
## dead, and a SoldierBrain decides (patrol, post, suspicious, search, alert,
## return, engage).
##
## He carries a rifle with a light clamped under its barrel: the torch, a beam
## Lamp. Where it points is lit for everyone (LightSense), so if it lands on
## you, he sees you further, and so do the dead. With the torch on he holds
## the rifle at the ready ("ready" stance); with it off, low across him, until
## something's up.
##
## A sequence can take him over (`scripted`), like a zombie: the brain stops
## and the sequence drives the body.

## Where the light sits on the rifle (from his feet, facing right) and where it
## points (radians below level): at the ready, and shouldered (aim, fire).
const TORCH_READY := Vector2(15, -18)
const TORCH_AIM := Vector2(17, -24)
const TORCH_READY_ANGLE := 0.12
const TORCH_RANGE := 230.0
const TORCH_DEG := 38.0
const TORCH_COLOR := Color(0.86, 0.91, 1.0)

@export var persist_id := ""
## A patrol: x points on his floor, walked in order and back again. Empty: he
## stands a post at home.
@export var route := PackedFloat32Array()
## At a post: seconds between looks behind him (0: he never turns).
@export var post_turn := 7.0
@export var torch_on := true
@export var start_facing := 1

var home := Vector2.ZERO
var scripted := false
var torch: Lamp
## Extra tilt on the torch (a search sweeps it), radians.
var torch_tilt := 0.0

var _rig: Node2D
var _lens: ColorRect
## The torch's spill back onto him (his hands, his chest): so you can see who's
## carrying it. Counts for nothing (strength 0).
var _spill: Lamp

@onready var senses: SoldierSenses = $Senses
@onready var brain: SoldierBrain = $Brain


func _ready() -> void:
	super._ready()
	add_to_group("soldiers")
	add_to_group("persist")
	home = global_position
	set_facing(start_facing)
	_build_torch()
	set_torch(torch_on)


func _physics_process(delta: float) -> void:
	if not scripted:
		brain.tick(delta)
	super._physics_process(delta)
	_aim_torch()


# --------------------------------------------------------------------- torch

func _build_torch() -> void:
	_rig = Node2D.new()
	_rig.name = "TorchRig"
	add_child(_rig)
	torch = Lamp.new()
	torch.falloff = "beam"
	torch.radius = TORCH_RANGE
	torch.beam_deg = TORCH_DEG
	torch.strength = 0.95
	torch.color = TORCH_COLOR
	torch.energy = 1.5
	torch.height = 24.0
	torch.shadow_enabled = true
	torch.shadow_color = Color(0, 0, 0, 0.85)
	_rig.add_child(torch)
	# A cheap torch, not a clean cone (the hot spot, the dirty lens).
	torch.texture = LightTextures.torch_beam(TORCH_RANGE, TORCH_DEG, 14.0)
	_spill = Lamp.new()
	_spill.radius = 38.0
	_spill.strength = 0.0
	_spill.color = TORCH_COLOR
	_spill.energy = 1.3
	_spill.height = 10.0
	_rig.add_child(_spill)
	# The lens itself: a couple of pixels you can see from anywhere.
	_lens = ColorRect.new()
	_lens.size = Vector2(2, 2)
	_lens.color = Color(0.95, 0.97, 1.0)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_lens.material = mat
	_rig.add_child(_lens)


func set_torch(on: bool) -> void:
	torch_on = on
	if torch != null:
		torch.set_lit(on)
		_spill.set_lit(on)
		_lens.visible = on
	_update_stance()


func torch_is_on() -> bool:
	return torch_on and torch != null and torch.is_lit()


## The torch follows the rifle: at the ready, or up at his shoulder.
func _aim_torch() -> void:
	if _rig == null:
		return
	_rig.scale.x = float(facing)
	var up := pose in ["aim", "fire"]
	var at := TORCH_AIM if up else TORCH_READY
	torch.position = at
	torch.rotation = (0.0 if up else TORCH_READY_ANGLE) + torch_tilt
	_lens.position = at - Vector2(1, 1)
	_spill.position = at + Vector2(-8, 3)


## Rifle at the ready when the torch is on or something's up; low otherwise.
func _update_stance() -> void:
	var busy := brain != null and brain.is_on_edge()
	stance = "ready" if torch_on or busy else ""


# ------------------------------------------------------------------- queries

## He has a gun on you (aiming at you, or walking over to pull you out).
func is_hunting() -> bool:
	return brain.state == SoldierBrain.S.ALERT and not scripted


func on_player_hid(spot: Node) -> void:
	senses.player_hid(spot)


## The camp's alarm went up: go and look where it says.
func on_alarm(pos: Vector2) -> void:
	if not scripted:
		brain.alarm(pos)


func on_alarm_over() -> void:
	if not scripted:
		brain.alarm_over()


# -------------------------------------------------------------------- saving

func save_state() -> Dictionary:
	return {"pos": SaveManager.v2a(global_position), "facing": facing, "torch": torch_on,
			"brain": brain.save_state(), "rounds": weapon.rounds if weapon != null else 0}


func load_state(d: Dictionary) -> void:
	place(SaveManager.a2v(d.get("pos"), global_position))
	set_facing(int(d.get("facing", facing)))
	set_torch(bool(d.get("torch", torch_on)))
	if weapon != null:
		weapon.rounds = int(d.get("rounds", weapon.rounds))
	brain.load_state(d.get("brain", {}))

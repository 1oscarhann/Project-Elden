class_name MuzzleFlash
extends Node2D
## A muzzle flash: two frames of art/line/muzzle (unshaded: it lights
## itself) and a hard white light that throws shadows for a blink, then gone.
## Each stage lasts FRAME_TIME and at least one drawn frame, so a slow frame
## can't swallow the flash whole.

const FRAME_TIME := 0.035


## Make one at `pos` under `parent`, pointing along `facing`.
static func burst(parent: Node, pos: Vector2, facing: int, power := 1.0) -> MuzzleFlash:
	if parent == null:
		return null
	var f := MuzzleFlash.new()
	parent.add_child(f)
	f.global_position = pos
	f.scale.x = float(signi(facing)) if facing != 0 else 1.0
	f._build(power)
	return f


var _sprite: Sprite2D
var _light: Lamp
var _t := 0.0
var _power := 1.0
var _stage := 0
var _stage_t := 0.0
var _stage_frames := 0


func _build(power: float) -> void:
	_power = power
	z_index = 5
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://art/line/muzzle.png")
	_sprite.hframes = 2
	_sprite.centered = false
	_sprite.position = Vector2(-2, -5)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_sprite.material = mat
	add_child(_sprite)
	_light = Lamp.new()
	_light.radius = 220.0 * power
	_light.strength = 1.0
	_light.color = Color(1.0, 0.92, 0.78)
	_light.energy = 3.2 * power
	_light.height = 20.0
	_light.shadow_enabled = true
	_light.shadow_color = Color(0, 0, 0, 0.9)
	_light.position = Vector2(6, 0)
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta
	_stage_t += delta
	_stage_frames += 1
	if _stage_t < FRAME_TIME or _stage_frames < 2:
		return
	_stage += 1
	_stage_t = 0.0
	_stage_frames = 0
	match _stage:
		1:
			_sprite.frame = 1
			_light.energy = 1.4 * _power
		2:
			_sprite.visible = false
			_light.energy = 0.5 * _power
		_:
			queue_free()

class_name SheetAnimator
extends Sprite2D
## Plays animations from a sheet the art tool wrote: art/characters/<name>.tres
## (a CanvasTexture, so lights shade it with its normal map) and <name>.json:
##   {"frame": [w, h], "columns": n, "anims": {name: {row, count, fps, loop}}}
## A Sprite2D with hframes/vframes, not AnimatedSprite2D + AtlasTextures, so the
## normal map always comes along.

signal finished(anim: String)

@export var sheet := "player"
## Feet at the node's origin: the sheet's floor row (humans.py FLOOR).
@export var floor_row := 46

var anim := ""
var _anims := {}
var _meta := {}
var _frame_t := 0.0
var _index := 0
var _speed := 1.0
var _done := false


func _ready() -> void:
	_load_sheet()


## Swap to another sheet with the same layout (Jamie's hood up / down),
## keeping the current animation and frame.
func set_sheet(n: String) -> void:
	if n == sheet:
		return
	sheet = n
	_load_sheet()
	if _anims.has(anim):
		_apply()


## Extra keys the art tool wrote into the sheet's json ("hold_gap").
func meta(key: String, default: Variant = null) -> Variant:
	return _meta.get(key, default)


func _load_sheet() -> void:
	var base := "res://art/characters/" + sheet
	texture = load(base + ".tres")
	var data = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if not (data is Dictionary):
		push_warning("SheetAnimator: no %s.json" % base)
		return
	_anims = data.anims
	_meta = data
	var fw := int(data.frame[0])
	var fh := int(data.frame[1])
	hframes = int(data.columns)
	vframes = maxi(1, texture.get_height() / fh)
	centered = true
	offset = Vector2(0, fh * 0.5 - floor_row)
	if fw % 2 == 1:
		offset.x = 0.5


func has_anim(n: String) -> bool:
	return _anims.has(n)


## Start `n` (no restart if it's already playing, unless `restart`).
func play(n: String, speed := 1.0, restart := false) -> void:
	_speed = speed
	if n == anim and not restart:
		return
	if not _anims.has(n):
		return
	anim = n
	_index = 0
	_frame_t = 0.0
	_done = false
	_apply()


func is_done() -> bool:
	return _done


## 0..1 through a non-looping anim.
func progress() -> float:
	if not _anims.has(anim):
		return 1.0
	return clampf(float(_index) / maxf(1.0, float(_anims[anim].count) - 1.0), 0.0, 1.0)


func frame_index() -> int:
	return _index


func _process(delta: float) -> void:
	if not _anims.has(anim) or _done:
		return
	var a: Dictionary = _anims[anim]
	_frame_t += delta * _speed * float(a.fps)
	while _frame_t >= 1.0:
		_frame_t -= 1.0
		_index += 1
		if _index >= int(a.count):
			if bool(a.get("loop", true)):
				_index = 0
			else:
				_index = int(a.count) - 1
				_done = true
				_apply()
				finished.emit(anim)
				return
	_apply()


func _apply() -> void:
	var a: Dictionary = _anims[anim]
	frame = int(a.row) * hframes + _index

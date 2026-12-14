class_name Closeup
extends CanvasLayer
## A close-up: one drawing at 1 texel = 1 screen pixel (never scaled), on
## black, lit by a single light at runtime through its normal map, stepped
## into 4 flat bands with a hard highlight where it's glossy. Night Shift's
## ending (warm_ending.gd), adapted. The drawings are tools/art/portraits.py.
##
## The light sits on a circle round the drawing: an angle (0 = from the right,
## 90 = from below, 180 = from the left, 270 = from above) and a height. Move
## it and the bands walk across the face: the floodlight finding Marsh as he
## turns to you. The `closeup` sequence step drives it.
##
## Layer 4: under the post FX (so it's desaturated, all but the red) and
## under the UI (so captions show over it).

const ART := "res://art/closeup/"
const VIEW := Vector2(640, 360)
## The close-up's dark: the unlit side of his face is nearly black.
const AMBIENT := Color(0.07, 0.07, 0.08)
const FLOOD := Color(0.9, 0.95, 1.0)
## How far round the drawing the light sits, px.
const ORBIT := 260.0
## Each light: N.L off the normal map x its texture x energy, stepped into
## flat bands (no dither, no gradient). A hard highlight where the specular
## map says glossy (the cap's peak, his eyes), only where it's already lit.
const LIGHT_SHADER := """
shader_type canvas_item;
uniform vec3 steps = vec3(0.10, 0.32, 0.62);
uniform vec4 bands = vec4(0.0, 0.34, 0.68, 1.0);
uniform float gain = 1.3;
uniform float wet = 0.6;
void light() {
	vec3 l = normalize(LIGHT_POSITION - LIGHT_VERTEX);
	float ndl = max(dot(NORMAL, l), 0.0);
	float fall = max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b)) * LIGHT_COLOR.a;
	float v = fall * LIGHT_ENERGY * ndl;
	float b = v < steps.x ? bands.x : (v < steps.y ? bands.y : (v < steps.z ? bands.z : bands.w));
	vec3 tint = LIGHT_COLOR.rgb / max(max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b)), 0.0001);
	vec3 c = COLOR.rgb * tint * b * gain;
	vec3 h = normalize(l + vec3(0.0, 0.0, 1.0));
	float s = pow(max(dot(NORMAL, h), 0.0), 4.0 + SPECULAR_SHININESS.a * 90.0);
	if (b >= bands.z && s > 0.5) {
		c += SPECULAR_SHININESS.rgb * tint * wet;
	}
	LIGHT = vec4(c, 1.0);
}
"""

## The drawing showing ("" = closed).
var showing := ""
## Where the light is: degrees round the drawing, and its height (px).
var angle := 180.0
var height := 90.0
## How far out the light sits (a flat drawing on paper wants it close, so
## it reaches the far side).
var orbit := ORBIT

var _bg: ColorRect
var _dark: CanvasModulate
var _drawing: Sprite2D
var _light: PointLight2D
var _tween: Tween


func _ready() -> void:
	layer = 4
	visible = false
	_bg = ColorRect.new()
	_bg.color = Color.BLACK
	_bg.size = VIEW
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_dark = CanvasModulate.new()
	_dark.color = AMBIENT
	add_child(_dark)
	_drawing = Sprite2D.new()
	_drawing.centered = false
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = LIGHT_SHADER
	mat.shader = sh
	_drawing.material = mat
	add_child(_drawing)
	_light = PointLight2D.new()
	_light.texture = LightTextures.radial(256)
	_light.texture_scale = ORBIT * 3.0 / 256.0
	_light.color = FLOOD
	_light.energy = 2.6
	# A light only reaches canvas items on the layers in its range, and that
	# range defaults to layer 0 (the world): this one lives on our layer.
	_light.range_layer_min = layer
	_light.range_layer_max = layer
	add_child(_light)


## Cut to a drawing (art/closeup/<drawing_name>), lit from `at_angle`.
func open(drawing_name: String, at_angle := 180.0, at_height := 90.0, at_orbit := ORBIT) -> void:
	var tex := load(ART + drawing_name + ".tres") as Texture2D
	if tex == null:
		push_warning("Closeup: no drawing " + drawing_name)
		return
	_drawing.texture = tex
	# 1 texel = 1 px, centred, on whole pixels.
	_drawing.position = ((VIEW - tex.get_size()) * 0.5).floor()
	showing = drawing_name
	orbit = at_orbit
	set_light(at_angle, at_height)
	visible = true


## Cut back (and back to the floodlight's colours for next time).
func close() -> void:
	if _tween != null:
		_tween.kill()
	showing = ""
	visible = false
	set_colors(FLOOD, AMBIENT)


## The light's colour and the dark's. Not the floodlight: his drawing in grey
## dawn light is a low, cool light and a dark that isn't black.
func set_colors(light_color: Color, ambient: Color) -> void:
	_light.color = light_color
	_dark.color = ambient


func set_light(at_angle: float, at_height := -1.0) -> void:
	angle = at_angle
	if at_height >= 0.0:
		height = at_height
	var centre := _drawing.position + (_drawing.texture.get_size() * 0.5 if _drawing.texture else Vector2.ZERO)
	_light.position = centre + Vector2.RIGHT.rotated(deg_to_rad(angle)) * orbit
	_light.height = height


## Move the light round from one angle to another over `time` seconds.
func sweep(from_angle: float, to_angle: float, time: float) -> void:
	if _tween != null:
		_tween.kill()
	set_light(from_angle)
	_tween = create_tween()
	_tween.tween_method(func(a: float): set_light(a), from_angle, to_angle, time) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tween.finished


## The drawing node (tests: it must never be scaled).
func drawing() -> Sprite2D:
	return _drawing

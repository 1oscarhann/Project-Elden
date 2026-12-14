shader_type canvas_item;
// Full-screen post effects (kept from Night Shift): film grain, vignette,
// desaturation, optional chromatic aberration. Grain is stronger in the shadows.
//
// hold my hand adds:
//   keep_red  red survives the desaturation: the more a pixel is "red" (red
//             channel well above green and blue), the less it's greyed. So
//             blood and the line's armbands stay the one loud colour on screen.
//   damage    0..1, a red-black closing of the edges when you are hurt.
//   haze      0..1, dawn: the darks lift towards haze_color (a cold grey) and
//             the contrast flattens, as if the air itself were grey.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float grain = 0.07;
uniform float vignette = 0.6;
uniform float desaturate = 0.35;
uniform float keep_red = 1.0;
uniform float damage = 0.0;
uniform float aberration = 0.0;
uniform float haze = 0.0;
uniform vec3 haze_color : source_color = vec3(0.36, 0.39, 0.45);
uniform vec2 res = vec2(640.0, 360.0);

float rand(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c;
	if (aberration > 0.0) {
		vec2 o = (uv - 0.5) * 2.0 * aberration / res;
		c = vec3(texture(screen_tex, uv + o).r, texture(screen_tex, uv).g, texture(screen_tex, uv - o).b);
	} else {
		c = texture(screen_tex, uv).rgb;
	}
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	// How red: red over the brighter of green/blue, relative to the pixel.
	float redness = clamp((c.r - max(c.g, c.b)) / max(c.r, 0.02) * 1.6 - 0.25, 0.0, 1.0);
	c = mix(c, vec3(l), desaturate * (1.0 - redness * keep_red));
	// Dawn haze: the shadows lift most, the lights barely move (low contrast).
	c = mix(c, haze_color, haze * (1.0 - clamp(l * 1.4, 0.0, 1.0) * 0.6));
	vec2 px = floor(uv * res);
	float n = rand(px + vec2(floor(TIME * 24.0) * 7.31, floor(TIME * 24.0) * 3.17)) - 0.5;
	c += n * grain * (0.35 + (1.0 - clamp(l * 2.0, 0.0, 1.0)) * 0.65);
	vec2 d = uv - 0.5;
	d.x *= res.x / res.y;
	float edge = smoothstep(0.3, 1.0, length(d));
	c *= 1.0 - edge * vignette;
	// Hurt: the edges close in, dark red.
	float hurt = smoothstep(0.15, 0.9, length(d)) * damage;
	c = mix(c, vec3(0.16, 0.01, 0.01), clamp(hurt, 0.0, 0.85));
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}

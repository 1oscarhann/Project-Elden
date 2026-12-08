shader_type canvas_item;
// Brightness (Settings): a gamma curve on the final image, over everything.
// Black stays black (pow(0, x) = 0), so it brightens the dark, never what
// isn't drawn: Light Only creatures outside the torch beam aren't drawn at all.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float gamma = 1.0;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	COLOR = vec4(pow(max(c, vec3(0.0)), vec3(1.0 / gamma)), 1.0);
}

shader_type canvas_item;
// D94: the game behind a menu panel, softly blurred and a little darker (frosted-glass look).
// 49 taps from the screen picture: works on the Compatibility renderer (no mipmaps needed).
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float radius = 14.0;
uniform float dim = 0.72;

void fragment() {
	vec2 step_px = SCREEN_PIXEL_SIZE * radius / 3.0;
	vec3 sum = vec3(0.0);
	float wsum = 0.0;
	for (int x = -3; x <= 3; x++) {
		for (int y = -3; y <= 3; y++) {
			float w = exp(-float(x * x + y * y) / 8.0);
			sum += texture(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * step_px).rgb * w;
			wsum += w;
		}
	}
	COLOR = vec4(sum / wsum * dim, 1.0);
}

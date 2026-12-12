shader_type canvas_item;
// Blurs the 3D view behind it when the teacher is low on coffee.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
// 0.0 = sharp, 1.0 = as blurry as it gets.
uniform float amount : hint_range(0.0, 1.0) = 0.0;
// Blur radius in pixels at amount 1.0.
uniform float max_pixels = 6.0;

void fragment() {
	vec2 step_size = SCREEN_PIXEL_SIZE * amount * max_pixels * 0.5;
	vec4 sum = vec4(0.0);
	float total = 0.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			float weight = 1.0 / (1.0 + float(x * x + y * y));
			sum += texture(screen_texture, SCREEN_UV + vec2(float(x), float(y)) * step_size) * weight;
			total += weight;
		}
	}
	COLOR = vec4((sum / total).rgb, 1.0);
}

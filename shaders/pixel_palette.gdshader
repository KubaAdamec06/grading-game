shader_type canvas_item;
// Shows the low-resolution 3D view with sharp pixels, a small colour palette and a light
// ordered (Bayer) dither, for the pixel art look.

// Colour steps per channel: fewer steps, chunkier colour bands.
uniform float color_levels = 10.0;
// How strongly the dither pattern breaks up the bands (0 = plain banding).
uniform float dither_strength : hint_range(0.0, 1.0) = 0.6;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	// The dither cell follows the low-res pixels, not the screen pixels.
	ivec2 pixel = ivec2(floor(UV / TEXTURE_PIXEL_SIZE));
	float threshold = BAYER[(pixel.x % 4) + (pixel.y % 4) * 4] / 16.0 - 0.5;
	float steps = max(color_levels - 1.0, 1.0);
	vec3 dithered = color.rgb + threshold * dither_strength / steps;
	COLOR = vec4(floor(clamp(dithered, 0.0, 1.0) * steps + 0.5) / steps, 1.0);
}

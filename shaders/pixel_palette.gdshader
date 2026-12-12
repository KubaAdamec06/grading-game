shader_type canvas_item;
// Shows the low-resolution 3D view with sharp pixels, a few brightness steps and a light
// ordered (Bayer) dither, for the pixel art look. Brightness is banded as a whole (not each
// colour channel on its own), so soft light on a plain wall gives clean bands, not rainbow
// fringes; colours are then snapped to a finer palette.

// Brightness steps: fewer steps, chunkier bands of light.
uniform float color_levels = 10.0;
// How strongly the dither pattern breaks up the bands (0 = plain banding).
uniform float dither_strength : hint_range(0.0, 1.0) = 0.2;
// Steps per channel for the final palette.
uniform float palette_levels = 32.0;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void fragment() {
	vec3 color = texture(TEXTURE, UV).rgb;
	// The dither cell follows the low-res pixels, not the screen pixels.
	ivec2 pixel = ivec2(floor(UV / TEXTURE_PIXEL_SIZE));
	float threshold = BAYER[(pixel.x % 4) + (pixel.y % 4) * 4] / 16.0 - 0.5;
	float steps = max(color_levels - 1.0, 1.0);
	float brightness = max(max(color.r, color.g), color.b);
	float banded = floor(clamp(brightness + threshold * dither_strength / steps, 0.0, 1.0) * steps + 0.5) / steps;
	vec3 shaded = brightness > 0.001 ? color * (banded / brightness) : vec3(0.0);
	float fine = max(palette_levels - 1.0, 1.0);
	COLOR = vec4(floor(clamp(shaded, 0.0, 1.0) * fine + 0.5) / fine, 1.0);
}

shader_type canvas_item;
// Shows the low-resolution 3D view with sharp pixels in one fixed palette (assets/palette,
// made by tools/make_palette.py): every pixel becomes its nearest palette colour through a
// 32x32x32 lookup, with a light ordered (Bayer) dither so soft light breaks into clean pixel
// steps instead of smooth gradients. One palette for the whole world is what makes the room,
// the students and the props look like they belong together.

// The nearest-colour lookup: 1024x32, x = blue * 32 + red, y = green.
uniform sampler2D palette_lut : filter_nearest, repeat_disable;
// How strongly the dither pattern breaks up the bands (0 = plain banding).
uniform float dither_strength : hint_range(0.0, 1.0) = 0.35;
// Before the lookup: lift the shadows a little and add a touch of contrast and saturation,
// so dark corners keep their colour and lit surfaces don't wash out.
uniform float contrast = 1.08;
uniform float saturation = 1.12;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void fragment() {
	vec3 color = texture(TEXTURE, UV).rgb;
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(vec3(grey), color, saturation);
	color = (color - 0.5) * contrast + 0.5;
	// The dither cell follows the low-res pixels, not the screen pixels.
	ivec2 pixel = ivec2(floor(UV / TEXTURE_PIXEL_SIZE));
	float threshold = BAYER[(pixel.x % 4) + (pixel.y % 4) * 4] / 16.0 - 0.5;
	color = clamp(color + threshold * dither_strength * 0.12, 0.0, 1.0);
	vec3 cell = floor(color * 31.0 + 0.5);
	vec2 at = vec2(cell.b * 32.0 + cell.r + 0.5, cell.g + 0.5) / vec2(1024.0, 32.0);
	COLOR = vec4(texture(palette_lut, at).rgb, 1.0);
}

shader_type canvas_item;
// Eyelids closing over the whole view: an upper and a lower lid with curved edges, meeting
// in the middle as `closure` goes from 0 (open) to 1 (shut).

uniform float closure : hint_range(0.0, 1.0) = 0.0;
uniform vec4 lid_color : source_color = vec4(0.08, 0.035, 0.03, 1.0);
// The eye opening is an ellipse this wide (in screen widths, from the middle)...
uniform float eye_half_width = 0.72;
// ...and, wide open, this tall (in screen heights, from the middle; over 0.5 so the corners
// are clear too).
uniform float open_half_height = 0.75;
// Soft lid edge (in screen heights).
uniform float softness = 0.025;

void fragment() {
	float across = (UV.x - 0.5) / eye_half_width;
	float curve = sqrt(max(1.0 - across * across, 0.0));
	float half_height = (1.0 - closure) * open_half_height * curve;
	float under_lid = abs(UV.y - 0.5) - half_height;
	// The soft edge moves in as the eyes shut, so at 1 the lids meet with no gap.
	COLOR = vec4(lid_color.rgb, lid_color.a * smoothstep(-softness, softness, under_lid + softness * closure));
}

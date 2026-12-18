// The view out of a classroom window, with depth: three pixel-art layers (WindowView) stand
// at different distances behind the glass, so they slide against each other as the teacher
// moves and the frame cuts them off like a real window. Each layer is hit where the line of
// sight through this point of the glass reaches its depth. Not lit by the room.
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D sky_layer : source_color, filter_nearest;
uniform sampler2D land_layer : source_color, filter_nearest;
uniform sampler2D tree_layer : source_color, filter_nearest;
// The glass (metres; the quad's own size).
uniform vec2 glass_size = vec2(1.5, 1.1);
// 0: the left window (the left half of the view), 0.5: the right window.
uniform float half_offset = 0.0;
// How far behind the glass the sky, the land and the trees stand (metres).
uniform vec3 depths = vec3(60.0, 15.0, 3.0);
// From this far in front of the glass the layers line up as painted.
uniform float line_up_distance = 6.0;
// How fast the clouds drift (view widths per second). A look, not a balance number, so it
// lives here with the other view settings rather than in config.gd.
uniform float cloud_speed = 0.002;

varying vec3 glass_point;
varying vec3 eye;

void vertex() {
	glass_point = VERTEX;
	// The camera in the window's own space: +z comes out of the glass into the room.
	eye = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
}

// Where in a layer `depth` metres behind the glass the line of sight lands (texture coords).
vec2 layer_uv(vec3 sight, float depth) {
	float t = depth / max(-sight.z, 0.05);
	vec2 hit = glass_point.xy + sight.xy * t;
	vec2 across = hit / (glass_size * (1.0 + depth / line_up_distance));
	return vec2(half_offset + (across.x + 0.5) * 0.5, 0.5 - across.y);
}

// A layer at `uv`: it wraps around side to side; above and below it its edge rows go on.
vec4 layer(sampler2D tex, vec2 uv) {
	return texture(tex, vec2(fract(uv.x), clamp(uv.y, 0.001, 0.999)));
}

void fragment() {
	vec3 sight = normalize(glass_point - eye);
	vec2 sky_uv = layer_uv(sight, depths.x);
	sky_uv.x += TIME * cloud_speed;
	vec3 color = layer(sky_layer, sky_uv).rgb;
	vec4 land = layer(land_layer, layer_uv(sight, depths.y));
	color = mix(color, land.rgb, land.a);
	vec4 trees = layer(tree_layer, layer_uv(sight, depths.z));
	color = mix(color, trees.rgb, trees.a);
	ALBEDO = color;
}

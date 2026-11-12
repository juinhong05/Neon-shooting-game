shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec3 p = abs(local_position);
	float low = min(p.x, min(p.y, p.z));
	float high = max(p.x, max(p.y, p.z));
	float middle = p.x + p.y + p.z - low - high;
	float seam = high - middle;
	// The curved sector carries a luminous rail between adjacent street grids.
	vec3 hue = p.y < p.x && p.y < p.z ? vec3(1.0, 0.28, 0.22) : vec3(0.10, 0.96, 0.83);
	if (local_position.y > 0.0 && p.y >= middle) {
		hue = vec3(0.58, 0.46, 1.0);
	}
	float bloom = exp(-seam * 1.55);
	float core = 1.0 - smoothstep(0.045, 0.17, seam);
	float rails = 1.0 - smoothstep(0.03, 0.10, abs(seam - 2.55));
	float tick = step(0.48, fract(low * 0.50));
	vec3 pavement = vec3(0.058, 0.081, 0.13);
	ALBEDO = pavement + hue * (0.34 * bloom + 0.7 * core + 0.52 * rails * tick);
}

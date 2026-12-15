shader_type spatial;
uniform vec4 room_tint : source_color = vec4(0.77, 0.72, 0.56, 1.0);
varying vec2 pane;
varying vec3 ray;
varying float room_seed;

void vertex() {
	pane = VERTEX.xy + vec2(0.5);
	vec3 eye_ray = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	ray = vec3(dot(eye_ray, normalize(MODEL_MATRIX[0].xyz)),
		dot(eye_ray, normalize(MODEL_MATRIX[1].xyz)),
		dot(eye_ray, normalize(MODEL_MATRIX[2].xyz)));
	room_seed = fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(3.17, 1.33, 8.15))) * 775.2);
}

void fragment() {
	// Cast from the pane into a shallow room and shade the first wall reached.
	vec3 d = normalize(vec3(ray.xy, max(abs(ray.z), 0.01)));
	vec2 bounds = mix(vec2(0.0), vec2(1.0), step(vec2(0.0), d.xy));
	vec2 t = max((bounds - pane) / (d.xy + vec2(0.0001)), vec2(0.0));
	float back = (0.38 + 0.15 * room_seed) / max(d.z, 0.001);
	float depth = min(back, min(t.x, t.y));
	vec2 wall = pane + depth * d.xy;
	float light = 0.26 + 0.28 * wall.y;
	if (depth < back - 0.0001) {
		light *= t.x < t.y ? 0.59 : (d.y < 0.0 ? 1.3 : 0.39);
	} else {
		float desk = step(wall.y, 0.22) * step(0.14, wall.x) * step(wall.x, 0.88);
		float monitor = step(0.37,wall.x) * step(wall.x,0.65) * step(0.22,wall.y) * step(wall.y,0.42);
		light *= 1.0 - 0.76 * max(desk, monitor);
	}
	float slat_position = pane.y * 14.0;
	float slat_pixel = fwidth(slat_position);
	float slat = smoothstep(.06 - slat_pixel, .06 + slat_pixel, abs(fract(slat_position) - .5));
	slat = mix(1.0 - slat, .12, smoothstep(.1, .65, slat_pixel));
	float blind = slat * smoothstep(0.75 - 0.23 * room_seed, 0.79 - 0.23 * room_seed, pane.y);
	light *= 1.0 - 0.54 * blind;
	float frame = smoothstep(0.0, 0.045, min(min(pane.x, 1.0-pane.x), min(pane.y,1.0-pane.y)));
	ALBEDO = vec3(0.05, 0.084, 0.095);
	EMISSION = room_tint.rgb * light * frame * (0.55 + room_seed);
	ROUGHNESS = 0.14;
	METALLIC = 0.46;
}

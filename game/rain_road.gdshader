shader_type spatial;
varying vec2 street;
void vertex() {
	street = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 cell = floor(street * 0.74);
	float seed = fract(sin(dot(cell, vec2(17.13, 91.73))) * 4375.13);
	float t = fract(TIME * 0.81 + seed);
	vec2 delta = fract(street * 0.74) - vec2(0.32 + 0.36 * seed, 0.50);
	float ring = 1.0 - smoothstep(0.012, 0.032, abs(length(delta) - t * 0.44));
	float sheen = smoothstep(0.27, 0.93, sin(street.x * 0.8 + sin(street.y * 0.56)) * 0.5 + 0.5);
	ALBEDO = mix(vec3(0.034, 0.058, 0.09), vec3(0.085, 0.18, 0.22), sheen);
	EMISSION = vec3(0.035, 0.09, 0.10) * ring * (1.0 - t) * sheen;
	NORMAL_MAP = vec3(0.5 + 0.105 * ring * delta.x, 0.5 + 0.105 * ring * delta.y, 1.0);
	ROUGHNESS = mix(0.48, 0.09, sheen);
	METALLIC = 0.23;
}

shader_type spatial;
uniform bool street_reflections = false;
uniform sampler2D pavement_grain : hint_default_white, filter_linear_mipmap, repeat_enable;
varying vec2 street;
void vertex() {
	street = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 cell = floor(street * 0.74);
	float seed = fract(sin(dot(cell, vec2(17.13, 91.73))) * 4375.13);
	float t = fract(TIME * 0.81 + seed);
	vec2 delta = fract(street * 0.74) - vec2(0.32 + 0.36 * seed, 0.50);
	float wavefront = length(delta) - t * 0.44;
	float ripple_width = max(0.012, fwidth(wavefront));
	float ring = (1.0 - smoothstep(0.008, 0.022 + ripple_width, abs(wavefront))) * (1.0 - smoothstep(0.025, 0.14, ripple_width));
	float sheen = smoothstep(0.27, 0.93, sin(street.x * 0.8 + sin(street.y * 0.56)) * 0.5 + 0.5);
	ALBEDO = mix(vec3(0.034, 0.058, 0.09), vec3(0.085, 0.18, 0.22), sheen);
	EMISSION = vec3(0.035, 0.09, 0.10) * ring * (1.0 - t) * sheen;
	NORMAL_MAP = vec3(0.5 + 0.105 * ring * delta.x, 0.5 + 0.105 * ring * delta.y, 1.0);
	ROUGHNESS = mix(0.48, 0.09, sheen);
	METALLIC = 0.23;
	if (street_reflections) {
		float grain = texture(pavement_grain, street * 0.63).r;
		ALBEDO *= mix(0.74, 1.15, grain);
		// Project the reflected view ray up to the height of the street fixtures.
		float eye_height = max(0.75, CAMERA_POSITION_WORLD.y + 37.0);
		vec2 reflected_at = street + (street - CAMERA_POSITION_WORLD.xz) * (3.60 / eye_height);
		reflected_at += vec2(sin(street.y * 14.0 + TIME * 2.4), cos(street.x * 13.0 - TIME * 1.8)) * (0.045 + ring * 0.09);
		// This grid matches the Python generator's lamp and curb placements.
		vec2 lamp_cell = round((reflected_at - vec2(-19.3, -29.6)) / 16.0);
		vec2 lamp_delta = reflected_at - (vec2(-19.3, -29.6) + clamp(lamp_cell, vec2(0.0), vec2(3.0)) * 16.0);
		float lamp = exp(-dot(lamp_delta * vec2(1.25, 0.69), lamp_delta * vec2(1.25, 0.69)));
		vec2 curb_cell = abs(mod(street - vec2(-24.0, -18.7) + 8.0, 16.0) - 8.0);
		float curb = (1.0 - smoothstep(2.65, 3.8, curb_cell.x)) * exp(-curb_cell.y * 2.8);
		float distance_fade = 1.0 - smoothstep(11.0, 38.0, length(street - CAMERA_POSITION_WORLD.xz));
		float puddle = mix(0.16, 0.92, sheen) * mix(0.65, 1.1, grain) * distance_fade;
		EMISSION += (vec3(1.0, 0.53, 0.23) * lamp * 0.74 + vec3(0.018, 0.58, 0.49) * curb * 0.23) * puddle;
	}
}

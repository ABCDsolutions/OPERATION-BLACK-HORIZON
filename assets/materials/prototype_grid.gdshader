// World-space measurement grid for greybox geometry (original, project-made).
// Minor lines every 1 m, major lines every 10 m, so distances read in-game.
shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.42, 0.42, 0.40);
uniform vec3 line_color : source_color = vec3(0.22, 0.22, 0.21);
uniform float roughness_value : hint_range(0.0, 1.0) = 0.85;
uniform float minor_width = 0.015;
uniform float major_width = 0.04;
uniform float grime = 0.08;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float grid(vec2 p, float spacing, float width) {
	vec2 g = abs(fract(p / spacing - 0.5) - 0.5) * spacing;
	vec2 fw = fwidth(p);
	vec2 l = 1.0 - smoothstep(vec2(width) - fw, vec2(width) + fw, g);
	return max(l.x, l.y);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 uv = n.y > 0.5 ? world_pos.xz : (n.x > n.z ? world_pos.zy : world_pos.xy);
	float minor = grid(uv, 1.0, minor_width);
	float major = grid(uv, 10.0, major_width);
	float noise = hash(floor(uv * 4.0)) * grime;
	vec3 col = base_color * (1.0 - noise);
	col = mix(col, line_color, max(minor * 0.55, major));
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
}

// Flat ground with a world-space grid: thin lines every meter, thick ones
// every 10 m, so speed and distances can be judged on an empty test area.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.42, 0.44, 0.46);
uniform vec3 line_color : source_color = vec3(0.30, 0.31, 0.33);
uniform vec3 major_color : source_color = vec3(0.92, 0.92, 0.88);

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Antialiased line mask for a grid of the given cell size and line width (m).
float grid(vec2 p, float cell, float width) {
	vec2 d = abs(fract(p / cell - 0.5) - 0.5) * cell;
	vec2 aa = fwidth(p);
	vec2 l = 1.0 - smoothstep(vec2(width * 0.5), vec2(width * 0.5) + aa, d);
	return max(l.x, l.y);
}

void fragment() {
	vec2 p = world_position.xz;
	vec3 color = mix(base_color, line_color, grid(p, 1.0, 0.03));
	color = mix(color, major_color, grid(p, 10.0, 0.12));
	ALBEDO = color;
	ROUGHNESS = 0.95;
}

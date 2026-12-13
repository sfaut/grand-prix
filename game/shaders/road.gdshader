// Track surface. UV.x is the lateral offset from the centerline (m, positive to
// the left), UV.y the distance along the lap (m, 0 on the start line): asphalt
// between the white edge lines, a concrete shoulder outside, and a checkered
// start / finish line.
shader_type spatial;

uniform float road_half_width = 6.0;
uniform float line_width = 0.25;
uniform float start_line_length = 1.5;
uniform float checker_size = 0.5;
uniform vec3 asphalt : source_color = vec3(0.2, 0.205, 0.21);
uniform vec3 shoulder : source_color = vec3(0.55, 0.55, 0.53);
uniform vec3 paint : source_color = vec3(0.92, 0.92, 0.88);

void fragment() {
	float u = abs(UV.x);
	float v = UV.y;
	float aa = fwidth(UV.x);
	vec3 color = asphalt;
	float edge_line = smoothstep(road_half_width - line_width - aa, road_half_width - line_width, u);
	color = mix(color, paint, edge_line);
	color = mix(color, shoulder, smoothstep(road_half_width, road_half_width + aa, u));
	if (v >= 0.0 && v < start_line_length && u < road_half_width - line_width) {
		float k = mod(floor(UV.x / checker_size) + floor(v / checker_size), 2.0);
		color = mix(vec3(0.08), paint, k);
	}
	ALBEDO = color;
	ROUGHNESS = 0.9;
}

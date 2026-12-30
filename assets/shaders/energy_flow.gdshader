shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.369, 0.918, 0.831, 1.0);
uniform float strength = 0.22;

void fragment() {
	vec2 uv = UV;
	float band = sin((uv.x * 3.0 + uv.y * 2.0) * 6.2831 + TIME * 0.8) * 0.5 + 0.5;
	float edge = smoothstep(0.0, 0.25, uv.y) * smoothstep(1.0, 0.55, uv.y);
	float a = band * edge * strength;
	COLOR = vec4(tint.rgb * a, a);
}

shader_type canvas_item;

uniform vec4 tint : source_color = vec4(0.369, 0.918, 0.831, 1.0);
uniform float speed = 1.0;
uniform float strength = 0.55;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float r = length(uv) * 2.0;
	float glow = pow(max(1.0 - r, 0.0), 2.4);
	float swirl = 0.72 + 0.28 * sin(atan(uv.y, uv.x) * 6.0 + TIME * speed * 1.6 + r * 9.0);
	float alpha = glow * swirl * strength;
	COLOR = vec4(tint.rgb * (0.75 + glow * 0.6), alpha);
}

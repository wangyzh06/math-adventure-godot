shader_type canvas_item;
render_mode blend_add;

uniform vec2 u_size = vec2(1280.0, 720.0);
uniform vec2 u_center = vec2(0.5, 0.5);
uniform float u_progress = 0.0;
uniform float u_intensity = 1.0;
uniform vec3 u_color = vec3(0.369, 0.918, 0.831);

void fragment() {
	vec2 uv = UV;
	float aspect = u_size.x / max(u_size.y, 1.0);
	vec2 delta = uv - u_center;
	vec2 p = vec2(delta.x * aspect, delta.y);
	float dist = length(p);

	float radius = mix(0.04, 0.95, pow(u_progress, 0.68));
	float width = mix(0.09, 0.032, u_progress);
	float dRing = dist - radius;
	float mainWave = exp(-pow(dRing / max(width, 0.005), 2.0));
	float rWave = exp(-pow((dRing - 0.022) / max(width * 0.85, 0.005), 2.0));
	float bWave = exp(-pow((dRing + 0.022) / max(width * 0.85, 0.005), 2.0));
	float innerGlow = exp(-dist * 3.8) * (1.0 - u_progress) * 0.55;
	float angle = atan(p.y, p.x);
	float rays = pow(abs(sin(angle * 12.0 + u_progress * 3.0)), 6.0)
		* (1.0 - smoothstep(radius - 0.08, radius + 0.14, dist)) * (1.0 - u_progress * 0.7);

	vec3 col = vec3(
		rWave * (u_color.r * 0.9 + 0.45) + innerGlow * (u_color.r * 0.7 + 0.5),
		mainWave * (u_color.g * 0.95 + 0.40) + innerGlow * (u_color.g * 0.7 + 0.5),
		bWave * (u_color.b * 0.9 + 0.55) + innerGlow * (u_color.b * 0.7 + 0.5)
	);
	col += (u_color + vec3(0.45)) * rays * 0.55;
	float vig = smoothstep(0.45, 1.05, dist) * (1.0 - u_progress) * 0.25;
	float fade = (1.0 - smoothstep(0.65, 1.0, u_progress)) * u_intensity;
	float alpha = clamp((mainWave * 0.72 + (rWave + bWave) * 0.25 + innerGlow + rays * 0.35) * fade + vig * u_intensity, 0.0, 0.92);
	COLOR = vec4(col * alpha, alpha);
}

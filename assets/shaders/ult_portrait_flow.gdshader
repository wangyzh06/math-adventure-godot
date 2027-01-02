shader_type canvas_item;

// 护脸风动流光奥义立绘着色器（OpenGL 3 / Mobile 兼容）：
// - 脸部焦点区（默认 (0.5, 0.30)）通过径向权重保护清晰不扭曲
// - 发梢、衣摆、披风外围施加双频正弦风动摇曳
// - 中下部细微呼吸微胀缩
// - u_glint_pos 驱动斜向流光扫过轮廓与兵器
// - u_aberration / u_flash_strength 在爆发帧触发轻微 RGB 色散与能量提亮

uniform float u_time = 0.0;
uniform float u_glint_pos = -0.6;
uniform vec3 u_glint_color = vec3(0.45, 0.96, 0.88);
uniform float u_flash_strength = 0.0;
uniform float u_aberration = 0.0;
uniform float u_flow_amp = 0.0085;
uniform vec2 u_focus_center = vec2(0.5, 0.30);
uniform float u_breathe_amp = 0.007;

void fragment() {
	vec2 base_uv = UV;
	// 脸部保护径向权重：中心五官稳固，外围发丝与衣摆随灵风翻涌
	float dist_face = distance(base_uv, u_focus_center);
	float flow_mask = smoothstep(0.16, 0.52, dist_face);

	float wave_x = sin(base_uv.y * 10.5 - u_time * 4.6 + base_uv.x * 3.0) * 0.65
		+ sin(base_uv.y * 19.0 - u_time * 7.8) * 0.35;
	float wave_y = cos(base_uv.x * 8.5 + u_time * 3.4) * 0.25;
	vec2 uv = base_uv + vec2(wave_x * u_flow_amp, wave_y * u_flow_amp * 0.45) * flow_mask;

	// 中下部呼吸微胀缩，打破硬图僵死感
	float breathe_mask = smoothstep(0.32, 0.92, base_uv.y);
	float breathe = sin(u_time * 2.8) * u_breathe_amp * breathe_mask;
	uv.y -= breathe * 0.60;
	uv.x = (uv.x - 0.5) * (1.0 - breathe * 0.85) + 0.5;

	float in_bounds = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	vec2 cuv = clamp(uv, vec2(0.0), vec2(1.0));

	vec4 center_col = texture(TEXTURE, cuv);
	float ab = clamp(u_aberration, 0.0, 0.024);
	float r_ch = texture(TEXTURE, clamp(cuv + vec2(ab, 0.0), vec2(0.0), vec2(1.0))).r;
	float b_ch = texture(TEXTURE, clamp(cuv - vec2(ab, 0.0), vec2(0.0), vec2(1.0))).b;
	vec3 rgb = mix(center_col.rgb, vec3(r_ch, center_col.g, b_ch), step(0.0005, ab) * 0.92);

	// 斜向高光扫光（Glint Sweep）
	float diag = base_uv.x * 0.72 + base_uv.y * 0.45;
	float glint = exp(-pow((diag - u_glint_pos) / 0.095, 2.0));
	rgb += u_glint_color * glint * 0.68 * center_col.a;

	// 爆发能量提亮脉冲
	float edge_boost = (0.35 + flow_mask * 0.65) * u_flash_strength;
	rgb += mix(u_glint_color, vec3(1.0), 0.58) * edge_boost * 0.72;

	float out_a = center_col.a * in_bounds;
	COLOR = vec4(rgb, out_a) * COLOR;
}

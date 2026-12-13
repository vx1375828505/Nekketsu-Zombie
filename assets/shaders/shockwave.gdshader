shader_type canvas_item;
// V4.2 屏幕空间冲击波扭曲 Shader（觉醒 / 崩山震 / 爆炸冲击波）
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 center = vec2(0.5, 0.5);
uniform float radius = 0.0;
uniform float thickness = 0.08;
uniform float force = 0.045;
uniform float aspect = 1.7778;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 diff = uv - center;
	diff.x *= aspect;
	float dist = length(diff);
	float ring = smoothstep(radius - thickness, radius, dist) * (1.0 - smoothstep(radius, radius + thickness, dist));
	vec2 dir = normalize(diff + vec2(0.0001));
	vec2 offset = dir * ring * force;
	offset.x /= aspect;
	float r = texture(screen_tex, uv - offset * 1.15).r;
	float g = texture(screen_tex, uv - offset).g;
	float b = texture(screen_tex, uv - offset * 0.85).b;
	vec3 col = vec3(r, g, b) + vec3(0.28, 0.22, 0.12) * ring * (force * 12.0);
	COLOR = vec4(col, ring > 0.002 ? 1.0 : 0.0);
}

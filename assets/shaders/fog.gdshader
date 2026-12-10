shader_type canvas_item;
// V3.1 雾：两层流动的噪声云，靠地面更浓
uniform vec4 fog_color : source_color = vec4(0.75, 0.78, 0.8, 1.0);
uniform float density = 0.5;
uniform float wind = 0.03;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 3; i++) { v += a * noise(p); p *= 2.1; a *= 0.5; }
	return v;
}
void fragment() {
	vec2 uv = UV * vec2(4.0, 2.0);
	float n = fbm(uv + vec2(TIME * wind * 10.0, 0.0)) * 0.6 + fbm(uv * 1.7 - vec2(TIME * wind * 6.0, TIME * 0.01)) * 0.4;
	float ground = smoothstep(0.2, 1.0, UV.y);
	float a = clamp((n - 0.3) * 1.6, 0.0, 1.0) * density * (0.35 + ground * 0.65);
	COLOR = vec4(fog_color.rgb, a);
}

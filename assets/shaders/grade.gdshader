shader_type canvas_item;
// V3.1 整体调色（去塑料感）：压饱和 + 加对比 + 按关卡染色 + 暗部偏色 + 有序抖动色阶（像素机味）
// + 胶片颗粒 + 暗角 + 落雷白闪。只作用在游戏画面上，按键和血条不受影响。
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.65, 1.0);      // 亮部染色
uniform vec4 shadow_tint : source_color = vec4(0.18, 0.1, 0.22, 1.0); // 暗部偏色
uniform float saturation = 0.82;
uniform float contrast = 1.18;
uniform float levels = 32.0;      // 色阶数（越小越像老机器）
uniform float vignette = 0.28;
uniform float grain = 0.018;
uniform float flash = 0.0;        // 落雷闪白 0~1
uniform float darkness = 0.0;     // 夜晚压暗 0~1

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int idx = x + y * 4;
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(m[idx]) / 16.0 - 0.5;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec3 c = texture(screen_texture, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	// 暗部偏色 / 亮部染色
	c = mix(shadow_tint.rgb, c * tint.rgb, smoothstep(0.0, 0.75, l));
	c *= 1.0 - darkness * 0.55;
	// 有序抖动 + 色阶：按 2x2 屏幕像素一格算，和放大后的像素美术对齐
	vec2 cell = floor(FRAGCOORD.xy / 2.0);
	c = floor(c * levels + bayer4(cell) + 0.5) / levels;
	// 颗粒
	c += (hash(cell + vec2(TIME * 37.0, TIME * 11.0)) - 0.5) * grain;
	// V4.0 街机亮部微辉光（保持像素锐利，去闷灰感）
	float hi = smoothstep(0.68, 1.0, l);
	c += c * hi * 0.14;
	// 暗角
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - vignette * smoothstep(0.25, 0.85, length(d * vec2(1.25, 1.0)));
	c = mix(c, vec3(1.0, 1.0, 0.95), flash);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}

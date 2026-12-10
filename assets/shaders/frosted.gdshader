shader_type canvas_item;
// V3.0 磨砂玻璃底：把后面的画面模糊 + 压暗 + 轻微染色（暂停 / 商店 / 成就的背景）
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float blur = 3.0;
uniform vec4 tint : source_color = vec4(0.06, 0.04, 0.12, 0.55);

void fragment() {
	vec3 c = textureLod(screen_texture, SCREEN_UV, blur).rgb;
	c = mix(c, tint.rgb, tint.a);
	COLOR = vec4(c, 1.0);
}

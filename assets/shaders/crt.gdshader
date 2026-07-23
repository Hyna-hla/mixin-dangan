shader_type canvas_item;

// CRT 后处理着色器
// 读取屏幕内容，应用CRT效果
// 必须挂在最上层的ColorRect上

uniform sampler2D screen_tex : hint_screen_texture;
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.25;
uniform float aberration : hint_range(0.0, 3.0) = 0.5;
uniform vec3 tint_color : source_color = vec3(1.0, 0.82, 0.4);
uniform float flicker : hint_range(0.0, 0.1) = 0.015;
uniform float vignette : hint_range(0.0, 1.0) = 0.3;
uniform float brightness : hint_range(0.5, 1.5) = 1.1;

// 色温漂移：模拟CRT开机后温度变化导致的色调偏移
uniform float temp_drift : hint_range(0.0, 1.0) = 0.3;

// 故障强度：控制随机水平位移的幅度
uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.15;

// 静态噪声强度
uniform float static_noise : hint_range(0.0, 1.0) = 0.03;

// 磷光残留：亮区周围有微弱扩散光晕
uniform float phosphor_glow : hint_range(0.0, 1.0) = 0.2;

// 随机数生成
float rand(float x) {
	return fract(sin(x * 12.9898) * 43758.5453);
}

float rand2(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;

	// ── 随机水平故障条 ──
	// 每隔一段时间出现1-2条水平位移带
	float glitch_time = floor(TIME * 3.0);
	float glitch_seed = rand(glitch_time);
	// 用阶梯函数决定是否有故障
	float has_glitch = step(0.7, glitch_seed);
	// 故障带位置
	float band_y = rand(glitch_time + 1.0);
	float band_height = 0.02 + rand(glitch_time + 2.0) * 0.04;
	float in_band = step(band_y, uv.y) * step(uv.y, band_y + band_height);
	// 故障位移量
	float displacement = (rand(glitch_time + 3.0) - 0.5) * 0.05 * glitch_intensity * has_glitch;
	vec2 glitch_uv = uv;
	glitch_uv.x += displacement * in_band;

	// 从屏幕纹理采样（这是之前所有UI渲染的结果）
	vec4 screen_sample = texture(screen_tex, glitch_uv);
	// 防止在GL Compatibility模式下采样到空白缓冲区导致白屏
	if (length(screen_sample.rgb) < 0.001) {
		screen_sample = vec4(0.02, 0.015, 0.008, 1.0);
	}
	vec3 base = screen_sample.rgb;

	// ── 色差（红蓝偏移）── 增加垂直分量模拟偏转线圈老化 ──
	float ab_x = aberration * 0.002;
	float ab_y = aberration * 0.001;
	float r = texture(screen_tex, glitch_uv + vec2(ab_x, ab_y)).r;
	float b = texture(screen_tex, glitch_uv - vec2(ab_x, ab_y)).b;
	vec3 col = vec3(r, base.g, b);

	// 亮度
	col *= brightness;

	// ── 磷光残留：亮像素向周围扩散 ──
	if (phosphor_glow > 0.01) {
		vec3 glow = texture(screen_tex, glitch_uv + vec2(0.002, 0.0)).rgb;
		glow += texture(screen_tex, glitch_uv - vec2(0.002, 0.0)).rgb;
		glow += texture(screen_tex, glitch_uv + vec2(0.0, 0.002)).rgb;
		glow += texture(screen_tex, glitch_uv - vec2(0.0, 0.002)).rgb;
		col += glow * phosphor_glow * 0.06;
	}

	// ── 扫描线 ── 双频扫描线模拟PAL制式 ──
	float scanline = sin(uv.y * 800.0) * 0.5 + 0.5;
	float scanline2 = sin(uv.y * 800.0 + 1.57) * 0.5 + 0.5;
	col *= 1.0 - scanline_strength * (scanline * 0.7 + scanline2 * 0.3);

	// 色温随时间缓慢漂移（周期约90秒）
	float temp_shift = sin(TIME * 0.07) * temp_drift * 0.03;
	col.r *= 1.0 + temp_shift;
	col.b *= 1.0 - temp_shift;

	// 琥珀色调
	col *= tint_color;

	// ── 随机闪烁 ── 低频+高频双层 ──
	float flicker_noise = (fract(sin(TIME * 23.0) * 43758.5453) - 0.5) * flicker;
	float flicker_slow = (fract(sin(TIME * 2.3) * 78921.1337) - 0.5) * flicker * 0.4;
	col *= 1.0 - flicker_noise - flicker_slow;

	// ── 静态噪声 ──
	float noise_val = rand2(uv * 1000.0 + TIME) - 0.5;
	col += noise_val * static_noise;

	// ── 暗角 ── 非对称暗角模拟CRT球面几何 ──
	vec2 center = uv - 0.5;
	float vig = 1.0 - dot(center, center) * vignette * 2.5;
	col *= clamp(vig, 0.4, 1.0);

	// 水平回扫线（极淡）
	float hblank = step(0.998, fract(uv.y * 525.0));
	col += hblank * 0.015;

	// ── 偶发垂直滚动条 ── 模拟CRT场不同步 ──
	float roll_band = fract(TIME * 0.15);
	float roll_dist = abs(uv.y - roll_band);
	float roll_glow = smoothstep(0.08, 0.0, roll_dist) * 0.04;
	col += roll_glow * tint_color;

	COLOR = vec4(col, 1.0);
}

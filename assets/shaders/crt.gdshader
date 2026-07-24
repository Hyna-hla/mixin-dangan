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

// 磷光衰减时间常数：亮区持续微弱发光后渐暗（余辉呼吸强度，0=恒定，1=长余辉）
uniform float phosphor_decay : hint_range(0.0, 1.0) = 0.3;

// 开机进度：0=刚通电，1=完全开启（默认1.0=无开机动画）
uniform float boot_progress : hint_range(0.0, 1.0) = 1.0;

// 关机进度：0=正常运行，1=完全关闭（默认0.0=无关机动画）
uniform float shutdown_progress : hint_range(0.0, 1.0) = 0.0;

// 信号丢失：偶发黑屏闪烁的频率（0=从不，1=频繁）
uniform float signal_loss : hint_range(0.0, 1.0) = 0.3;

// 随机数生成
float rand(float x) {
	return fract(sin(x * 12.9898) * 43758.5453);
}

float rand2(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;

	// ── 开机动画：UV 过扫（画面略微放大后缩回）──
	// boot_progress: 0~0.55 揭示阶段，0.55~0.8 过扫，0.8~1.0 稳定
	float boot_reveal = clamp(boot_progress / 0.55, 0.0, 1.0);
	float boot_overscan_phase = clamp((boot_progress - 0.55) / 0.25, 0.0, 1.0);
	float boot_settle = clamp((boot_progress - 0.8) / 0.2, 0.0, 1.0);
	float overscan_scale = 1.0 + sin(boot_overscan_phase * 3.14159265) * 0.04;
	vec2 boot_uv = (uv - 0.5) / overscan_scale + 0.5;

	// ── 随机水平故障条（改进：1~3 条，有时多有时少） ──
	float glitch_time = floor(TIME * 3.0);
	float glitch_seed = rand(glitch_time);
	float has_glitch = step(0.7, glitch_seed);

	// 主故障带
	float band_y1 = rand(glitch_time + 1.0);
	float band_h1 = 0.015 + rand(glitch_time + 2.0) * 0.04;
	float in_band1 = step(band_y1, uv.y) * step(uv.y, band_y1 + band_h1);
	// 次故障带（概率性出现，位移更大）
	float band_y2 = rand(glitch_time + 7.3);
	float band_h2 = 0.01 + rand(glitch_time + 8.1) * 0.02;
	float in_band2 = step(band_y2, uv.y) * step(uv.y, band_y2 + band_h2) * step(0.5, rand(glitch_time + 9.7));
	// 第三条故障带（更窄、更低概率）
	float band_y3 = rand(glitch_time + 13.4);
	float band_h3 = 0.008 + rand(glitch_time + 14.2) * 0.015;
	float in_band3 = step(band_y3, uv.y) * step(uv.y, band_y3 + band_h3) * step(0.7, rand(glitch_time + 15.9));

	float disp1 = (rand(glitch_time + 3.0) - 0.5) * 0.06 * glitch_intensity * has_glitch;
	float disp2 = (rand(glitch_time + 10.1) - 0.5) * 0.09 * glitch_intensity * has_glitch;
	float disp3 = (rand(glitch_time + 16.7) - 0.5) * 0.04 * glitch_intensity * has_glitch;
	float displacement = disp1 * in_band1 + disp2 * in_band2 + disp3 * in_band3;

	// 采样用 UV：开机过扫 + 故障位移
	vec2 sample_uv = boot_uv;
	sample_uv.x += displacement;

	// 从屏幕纹理采样（这是之前所有UI渲染的结果）
	vec4 screen_sample = texture(screen_tex, sample_uv);
	// 防止在GL Compatibility模式下采样到空白缓冲区导致白屏
	if (length(screen_sample.rgb) < 0.001) {
		screen_sample = vec4(0.02, 0.015, 0.008, 1.0);
	}
	vec3 base = screen_sample.rgb;

	// ── 色差（红蓝偏移）── 增加垂直分量模拟偏转线圈老化 ──
	float ab_x = aberration * 0.002;
	float ab_y = aberration * 0.001;
	float r = texture(screen_tex, sample_uv + vec2(ab_x, ab_y)).r;
	float b = texture(screen_tex, sample_uv - vec2(ab_x, ab_y)).b;
	vec3 col = vec3(r, base.g, b);

	// 亮度
	col *= brightness;

	// ── 磷光残留（改进：距离衰减光晕 + 余辉呼吸） ──
	if (phosphor_glow > 0.01) {
		vec3 glow = vec3(0.0);
		float wsum = 0.0;
		float sx = 0.0025;
		float sy = 0.0025;
		// 近邻 4 方向（权重大）
		glow += texture(screen_tex, sample_uv + vec2(sx, 0.0)).rgb * 1.0; wsum += 1.0;
		glow += texture(screen_tex, sample_uv - vec2(sx, 0.0)).rgb * 1.0; wsum += 1.0;
		glow += texture(screen_tex, sample_uv + vec2(0.0, sy)).rgb * 1.0; wsum += 1.0;
		glow += texture(screen_tex, sample_uv - vec2(0.0, sy)).rgb * 1.0; wsum += 1.0;
		// 对角 4 方向（权重中）
		glow += texture(screen_tex, sample_uv + vec2(sx, sy)).rgb * 0.7; wsum += 0.7;
		glow += texture(screen_tex, sample_uv + vec2(-sx, sy)).rgb * 0.7; wsum += 0.7;
		glow += texture(screen_tex, sample_uv + vec2(sx, -sy)).rgb * 0.7; wsum += 0.7;
		glow += texture(screen_tex, sample_uv + vec2(-sx, -sy)).rgb * 0.7; wsum += 0.7;
		// 远距离 4 方向（权重小，形成自然距离衰减光晕）
		float f = 0.005;
		glow += texture(screen_tex, sample_uv + vec2(f, 0.0)).rgb * 0.4; wsum += 0.4;
		glow += texture(screen_tex, sample_uv - vec2(f, 0.0)).rgb * 0.4; wsum += 0.4;
		glow += texture(screen_tex, sample_uv + vec2(0.0, f)).rgb * 0.4; wsum += 0.4;
		glow += texture(screen_tex, sample_uv - vec2(0.0, f)).rgb * 0.4; wsum += 0.4;
		glow /= wsum;
		// 余辉呼吸：模拟磷光衰减时间常数（亮区持续微弱发光后渐暗）
		float decay_env = sin(TIME * 1.3 + uv.x * 7.0 + uv.y * 5.0) * 0.5 + 0.5;
		float decay_amt = mix(1.0, 0.35 + 0.65 * decay_env, phosphor_decay);
		col += glow * phosphor_glow * 0.12 * decay_amt;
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

	// ── 暗角（改进：非对称 + 边缘色散） ──
	// 非对称中心 + 各向异性衰减，模拟CRT球面几何偏差
	vec2 vig_center = uv - vec2(0.48, 0.53);
	vec2 vig_axis = vec2(1.0, 0.92);
	float vig_dist = length(vig_center * vig_axis);
	float vig = 1.0 - vig_dist * vig_dist * vignette * 2.8;
	float vig_mask = clamp(vig, 0.35, 1.0);
	col *= vig_mask;
	// 暗角边缘色散：在过渡带做轻微红蓝分离
	float vig_edge = smoothstep(0.55, 0.95, vig_dist);
	if (vig_edge > 0.01) {
		float disp_r = texture(screen_tex, sample_uv + vec2(ab_x * 1.5, 0.0)).r;
		float disp_b = texture(screen_tex, sample_uv - vec2(ab_x * 1.5, 0.0)).b;
		float df = vig_edge * vignette * 0.5;
		col.r = mix(col.r, disp_r * tint_color.r * brightness, df);
		col.b = mix(col.b, disp_b * tint_color.b * brightness, df);
	}

	// 水平回扫线（极淡）
	float hblank = step(0.998, fract(uv.y * 525.0));
	col += hblank * 0.015;

	// ── 偶发垂直滚动条 ── 模拟CRT场不同步 ──
	float roll_band = fract(TIME * 0.15);
	float roll_dist = abs(uv.y - roll_band);
	float roll_glow = smoothstep(0.08, 0.0, roll_dist) * 0.04;
	col += roll_glow * tint_color;

	// ── 开机动画：揭示遮罩 + 亮度渐变 + 琥珀扩展线 ──
	if (boot_progress < 1.0) {
		float half_extent = boot_reveal * 0.55; // 略大于0.5确保边缘完全揭示
		float dist_from_center = abs(uv.y - 0.5);
		// 揭示区域：内部亮，外部黑
		float reveal_mask = 1.0 - smoothstep(half_extent - 0.004, half_extent, dist_from_center);
		// 亮度从0渐变到正常
		float boot_brightness = smoothstep(0.0, 0.55, boot_progress);
		col *= reveal_mask * boot_brightness;
		// 扩展边缘的琥珀色辉光线（向上下扩展）
		float edge_glow = 1.0 - smoothstep(0.0, 0.006, abs(dist_from_center - half_extent));
		col += edge_glow * tint_color * 0.8 * (1.0 - boot_settle);
	}

	// ── 关机动画：向中心收缩为亮线 → 停留 → 消失 ──
	if (shutdown_progress > 0.0) {
		// 0~0.7 收缩，0.7~0.85 停留，0.85~1.0 淡出
		float sd_collapse = clamp(shutdown_progress / 0.7, 0.0, 1.0);
		float sd_fade = clamp((shutdown_progress - 0.85) / 0.15, 0.0, 1.0);
		float half_extent = max((1.0 - sd_collapse) * 0.55, 0.004);
		float dist_from_center = abs(uv.y - 0.5);
		float sd_mask = 1.0 - smoothstep(half_extent - 0.003, half_extent, dist_from_center);
		// 亮度骤降
		float sd_brightness = 1.0 - smoothstep(0.0, 0.35, shutdown_progress) * 0.65;
		sd_brightness *= (1.0 - sd_fade);
		col *= sd_mask * sd_brightness;
		// 收缩后的中心亮线辉光（停留期间可见，淡出时消失）
		float line_glow = 1.0 - smoothstep(0.0, 0.008, dist_from_center);
		col += line_glow * tint_color * 0.6 * (1.0 - sd_fade);
	}

	// ── 偶发信号丢失：短暂黑屏闪烁 ──
	float loss_time = floor(TIME * 1.5);
	float loss_roll = fract(TIME * 1.5);
	float loss_prob = signal_loss * 0.08;
	float loss_event = step(1.0 - loss_prob, rand(loss_time)) * step(loss_roll, 0.1);
	if (loss_event > 0.5) {
		col = mix(col, vec3(0.0), 0.9);
	}

	COLOR = vec4(col, 1.0);
}

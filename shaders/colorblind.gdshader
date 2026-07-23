shader_type canvas_item;

// 色弱模式：增强红绿对比度
// 0=关闭, 1=绿色弱视(deuteranopia), 2=红色弱视(protanopia), 3=蓝色弱视(tritanopia)
uniform int mode = 0;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (mode == 0) {
		COLOR = vec4(0.0, 0.0, 0.0, 0.0);
	} else {
		float r = col.r;
		float g = col.g;
		float b = col.b;
		// 转换到LMS空间
		float l = 17.8824 * col.r + 43.5161 * col.g + 4.11935 * col.b;
		float m = 3.45565 * col.r + 27.1554 * col.g + 3.86714 * col.b;
		float s = 0.0299566 * col.r + 0.184309 * col.g + 1.46709 * col.b;
		
		if (mode == 1) {
			float new_m = m * 0.7 + (l + s) * 0.15;
			m = new_m;
		} else if (mode == 2) {
			float new_l = 2.02344 * m - 2.52581 * s;
			l = new_l;
		} else if (mode == 3) {
			float new_s = -0.395913 * l + 0.801109 * m;
			s = new_s;
		}
		
		// 转回RGB
		r = 0.080944 * l - 0.130504 * m + 0.116721 * s;
		g = -0.0102485 * l + 0.0540194 * m - 0.113615 * s;
		b = -0.000365294 * l - 0.00412163 * m + 0.693513 * s;
		
		r = clamp(r * 1.2, 0.0, 1.0);
		g = clamp(g * 1.2, 0.0, 1.0);
		b = clamp(b * 1.2, 0.0, 1.0);
		
		COLOR = vec4(r, g, b, col.a);
	}
}

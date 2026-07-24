extends Control
## 主菜单 — 机械编码式风格

@onready var start_btn: Button = $LeftPanel/VBox/StartBtn
@onready var load_btn: Button = $LeftPanel/VBox/LoadBtn
@onready var settings_btn: Button = $LeftPanel/VBox/SettingsBtn
@onready var gallery_btn: Button = $LeftPanel/VBox/GalleryBtn
@onready var quit_btn: Button = $LeftPanel/VBox/QuitBtn
@onready var title_label: Label = $LeftPanel/TitleLabel
@onready var subtitle_label: Label = $LeftPanel/SubtitleLabel
@onready var decor_label: RichTextLabel = $DecorPanel/DecorLabel
@onready var crt_overlay: ColorRect = $CRTOverlay

const DECOR_X = 460.0
const DECOR_Y = 50.0
const DECOR_RIGHT_MARGIN = 24.0
const DECOR_BOTTOM_MARGIN = 40.0

# box内容宽度（两个|之间的可见字符数）
const BW = 32

# 颜色常量
var CB  = "[color=#8a6c30]"
var CH1 = "[color=#d4a050]"
var CH2 = "[color=#b08838]"
var CD1 = "[color=#7a5c28]"
var CD2 = "[color=#5a4220]"
var CR  = "[/color]"


func _ready() -> void:
	_add_background()
	_apply_theme()
	_apply_crt_effect()
	_apply_i18n()
	_generate_decor_panel()
	_add_credits_button()
	if I18nSystem:
		if not I18nSystem.language_changed.is_connected(_on_language_changed):
			I18nSystem.language_changed.connect(_on_language_changed)
	if start_btn:
		start_btn.pressed.connect(_on_start)
	if load_btn:
		load_btn.pressed.connect(_on_load)
	if settings_btn:
		settings_btn.pressed.connect(_on_settings)
	if gallery_btn:
		gallery_btn.pressed.connect(_on_gallery)
	if quit_btn:
		quit_btn.pressed.connect(_on_quit)
	if load_btn:
		load_btn.disabled = not SaveSystem.has_save()
	queue_redraw()


func _add_background() -> void:
	# 主视觉图（带标题的CRT电脑图）作为主背景
	var banner_path = "res://assets/images/1784805199734_edit_2297516545924657..png"
	if FileAccess.file_exists(banner_path):
		var banner_tex = load(banner_path)
		if banner_tex:
			var banner_rect = TextureRect.new()
			banner_rect.texture = banner_tex
			banner_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			banner_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			banner_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			banner_rect.modulate = Color(0.5, 0.5, 0.5, 0.35)
			banner_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			banner_rect.z_index = -1
			add_child(banner_rect)
			move_child(banner_rect, 0)
	# title_bg作为叠加纹理增加层次感
	var bg_tex = load("res://assets/images/title_bg.jpg")
	if bg_tex:
		var tex_rect = TextureRect.new()
		tex_rect.texture = bg_tex
		tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.modulate = Color(0.35, 0.35, 0.35, 0.3)
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.z_index = -1
		add_child(tex_rect)
		move_child(tex_rect, 1)


func _apply_i18n() -> void:
	if not I18nSystem:
		return
	if title_label:
		title_label.text = I18nSystem.t("main_menu.title")
	if subtitle_label:
		subtitle_label.text = I18nSystem.t("main_menu.subtitle")
	if start_btn:
		var ng_available = GameState.true_ending_seen or GameState.easter_egg_seen or GameState.b1_unlocked
		if ng_available:
			start_btn.text = "▶ " + (I18nSystem.t("main_menu.start") if I18nSystem else "开始游戏") + "  [二周目]"
			# NG+模式视觉区分：使用更亮的金色高亮
			start_btn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
			start_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.6))
		else:
			start_btn.text = I18nSystem.t("main_menu.start")
			# 恢复默认颜色
			start_btn.remove_theme_color_override("font_color")
			start_btn.remove_theme_color_override("font_hover_color")
	if load_btn:
		load_btn.text = I18nSystem.t("main_menu.continue")
	if settings_btn:
		settings_btn.text = I18nSystem.t("main_menu.settings")
	if gallery_btn:
		gallery_btn.text = I18nSystem.t("main_menu.gallery")
	if quit_btn:
		quit_btn.text = I18nSystem.t("main_menu.quit")
	var version_label = get_node_or_null("LeftPanel/VersionLabel")
	if version_label:
		version_label.text = "v50.0  CIPHER.EXE"


func _on_language_changed(_lang: String) -> void:
	_apply_i18n()


func _draw() -> void:
	var w = size.x
	var h = size.y
	var dot_color = Color(0.18, 0.14, 0.07, 0.5)
	var spacing = 28.0
	var x = spacing
	while x < w:
		var y = spacing
		while y < h:
			draw_rect(Rect2(x, y, 2, 2), dot_color)
			y += spacing
		x += spacing
	var dx = DECOR_X
	var dy = DECOR_Y
	var dw = w - dx - DECOR_RIGHT_MARGIN
	var dh = h - dy - DECOR_BOTTOM_MARGIN
	var bc = Color(0.5, 0.4, 0.18, 0.9)
	var bc2 = Color(0.35, 0.28, 0.12, 0.7)
	draw_rect(Rect2(dx, dy, dw, dh), bc, false, 2.0)
	draw_rect(Rect2(dx + 4, dy + 4, dw - 8, dh - 8), bc2, false, 1.0)
	draw_line(Vector2(dx + 8, dy + 28), Vector2(dx + dw - 8, dy + 28), bc2, 1.0)
	draw_line(Vector2(60, 158), Vector2(380, 158), Color(0.35, 0.28, 0.12, 0.6), 1.0)
	var cl = 14.0
	var cc = Color(0.6, 0.48, 0.22, 0.9)
	draw_line(Vector2(8, 8), Vector2(8 + cl, 8), cc, 2.0)
	draw_line(Vector2(8, 8), Vector2(8, 8 + cl), cc, 2.0)
	draw_line(Vector2(w - 8, 8), Vector2(w - 8 - cl, 8), cc, 2.0)
	draw_line(Vector2(w - 8, 8), Vector2(w - 8, 8 + cl), cc, 2.0)
	draw_line(Vector2(8, h - 8), Vector2(8 + cl, h - 8), cc, 2.0)
	draw_line(Vector2(8, h - 8), Vector2(8, h - 8 - cl), cc, 2.0)
	draw_line(Vector2(w - 8, h - 8), Vector2(w - 8 - cl, h - 8), cc, 2.0)
	draw_line(Vector2(w - 8, h - 8), Vector2(w - 8, h - 8 - cl), cc, 2.0)


func _apply_theme() -> void:
	var theme = Theme.new()
	var sys_font = _load_font()
	if sys_font:
		theme.default_font = sys_font
		theme.set_font_size("font_size", "Label", 18)
		theme.set_font_size("font_size", "Button", 18)
		theme.set_font_size("font_size", "RichTextLabel", 14)

	var amber = Color(1.0, 0.78, 0.35)
	var amber_dim = Color(0.75, 0.6, 0.3)
	var outline_col = Color(0.12, 0.10, 0.04, 1)

	theme.set_color("font_color", "Label", amber)
	theme.set_color("font_color", "Button", amber)
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.9, 0.5))
	theme.set_color("font_disabled_color", "Button", Color(0.3, 0.25, 0.12))
	theme.set_color("font_color", "RichTextLabel", amber_dim)

	theme.set_constant("outline_size", "Label", 1)
	theme.set_color("font_outline_color", "Label", outline_col)
	theme.set_constant("outline_size", "Button", 1)
	theme.set_color("font_outline_color", "Button", outline_col)

	var sb = StyleBoxFlat.new()
	# 与Desktop.gd统一：不透明暗色背景 + 细暗边框
	sb.bg_color = Color(0.1, 0.08, 0.05)
	sb.border_color = Color(0.35, 0.28, 0.12)
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	theme.set_stylebox("normal", "Button", sb)

	var sb_hover = sb.duplicate()
	# hover微亮：背景稍亮 + 琥珀色边框
	sb_hover.bg_color = Color(0.15, 0.12, 0.07)
	sb_hover.border_color = amber
	theme.set_stylebox("hover", "Button", sb_hover)

	var sb_pressed = sb.duplicate()
	sb_pressed.bg_color = Color(0.15, 0.12, 0.06)
	sb_pressed.border_color = amber
	theme.set_stylebox("pressed", "Button", sb_pressed)

	var sb_disabled = sb.duplicate()
	sb_disabled.bg_color = Color(0.05, 0.04, 0.02)
	sb_disabled.border_color = Color(0.2, 0.15, 0.08)
	theme.set_stylebox("disabled", "Button", sb_disabled)

	theme.set_constant("alignment", "Button", 0)

	set_theme_to_all(self, theme)

	if title_label:
		title_label.add_theme_font_size_override("font_size", 36)
		title_label.add_theme_constant_override("outline_size", 2)
		title_label.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.03, 1))
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if subtitle_label:
		subtitle_label.add_theme_font_size_override("font_size", 16)


func set_theme_to_all(node: Node, theme: Theme) -> void:
	if node is Control:
		(node as Control).theme = theme
	for child in node.get_children():
		set_theme_to_all(child, theme)


func _load_font() -> Font:
	var f = SystemFont.new()
	f.font_names = PackedStringArray([
		"Cascadia Mono", "Consolas", "DejaVu Sans Mono",
		"NSimSun", "SimSun", "Courier New", "monospace",
	])
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	return f


func _apply_crt_effect() -> void:
	if crt_overlay:
		var shader_mat = ShaderMaterial.new()
		shader_mat.shader = load("res://assets/shaders/crt.gdshader")
		crt_overlay.material = shader_mat
		crt_overlay.z_index = 200
		crt_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE


## ── box 辅助函数 ──
func _box_border(title: String) -> String:
	var title_part = "- " + title + " "
	var dash_count = BW - title_part.length()
	if dash_count < 0:
		dash_count = 0
	var dashes = ""
	for i in range(dash_count):
		dashes += "-"
	return CB + "+-" + title_part + dashes + "+" + CR


func _box_bottom() -> String:
	var dashes = ""
	for i in range(BW + 2):
		dashes += "-"
	return CB + "+" + dashes + "+" + CR


## 生成box内容行，自动补齐到BW宽度
## segments: Array of [text, color_tag] — text必须是纯ASCII
func _box_line(segments: Array) -> String:
	var visible_len = 0
	for seg in segments:
		visible_len += seg[0].length()
	var pad = BW - visible_len
	if pad < 0:
		pad = 0
	var padding = ""
	for i in range(pad):
		padding += " "
	var result = CB + "|" + CR
	for seg in segments:
		if seg[1] == "":
			result += seg[0]
		else:
			result += seg[1] + seg[0] + CR
	result += padding
	result += CB + "|" + CR
	return result


func _box_empty() -> String:
	var padding = ""
	for i in range(BW):
		padding += " "
	return CB + "|" + CR + padding + CB + "|" + CR


## ── 装饰面板 ──
func _generate_decor_panel() -> void:
	if not decor_label:
		return
	# 项目约束：所有RichTextLabel需margin_top: 6
	decor_label.add_theme_constant_override("margin_top", 6)
	decor_label.add_theme_constant_override("margin_left", 4)
	decor_label.add_theme_constant_override("margin_right", 4)
	decor_label.add_theme_constant_override("margin_bottom", 4)

	var L = []

	# 标题
	L.append(CH2 + "  CIPHER.SYS  v4.86          ARCHIVE.B2" + CR)
	L.append(CB + "  ====================================" + CR)
	L.append("")

	# ── CAESAR WHEEL ──
	L.append(_box_border("CAESAR WHEEL"))
	L.append(_box_empty())
	L.append(_box_line([["    ", ""], ["A B C D E F G H I J K L M", CH1]]))
	L.append(_box_line([["    ", ""], ["+-+-+-+-+-+-+-+-+-+-+", CD1]]))
	L.append(_box_line([[" ", ""], ["3", CH2], [" ", ""], ["D E F G H I J K L M N O", CH1], [" ", ""], ["3", CH2]]))
	L.append(_box_line([["    ", ""], ["+-+-+-+-+-+-+-+-+-+-+", CD1]]))
	L.append(_box_line([["    ", ""], ["X Y Z . , ; : ? ! ' \" - _", CD2]]))
	L.append(_box_empty())
	L.append(_box_bottom())
	L.append("")

	# ── BINARY STREAM ──
	L.append(_box_border("BINARY STREAM"))
	L.append(_box_line([["  ", ""], ["01001100 01001001 01001110", CD1]]))
	L.append(_box_line([["  ", ""], ["01000101 00110011 00110011", CD1]]))
	L.append(_box_line([["  ", ""], ["00110011 00110100 00110101", CD1]]))
	L.append(_box_line([["  ", ""], ["01000001 01000100 01011001", CD1]]))
	L.append(_box_line([["  ", ""], ["01010100 01010101 01001101", CD1]]))
	L.append(_box_bottom())
	L.append("")

	# ── HEX DUMP ──
	L.append(_box_border("HEX DUMP"))
	L.append(_box_line([["  ", ""], ["41 44 59 54 55 4D", CH2]]))
	L.append(_box_line([["  ", ""], ["45 4E 31 39 39 37", CH2]]))
	L.append(_box_line([["  ", ""], ["43 54 4C 30 30 34", CH2]]))
	if GameState.b1_unlocked:
		L.append(_box_line([["  ", ""], ["42 31 2E 45 58 45", CH1]]))
	else:
		L.append(_box_line([["  ", ""], ["?? ?? ?? ?? ?? ??", CD2]]))
	L.append(_box_bottom())
	L.append("")
	# 动态状态行
	var frag_count = 0
	for key in GameState.fragments:
		if GameState.fragments[key]:
			frag_count += 1
	L.append(CD2 + "  // FRAGMENTS: %d/6" % frag_count + CR)
	var endings = []
	if GameState.true_ending_seen:
		endings.append("TRUE")
	if GameState.easter_egg_seen:
		endings.append("EASTER")
	if endings.size() > 0:
		L.append(CD2 + "  // ENDINGS: %s" % " + ".join(endings) + CR)
	if GameState.b1_unlocked:
		L.append(CH1 + "  // B1: UNLOCKED" + CR)
	elif GameState.true_ending_seen and GameState.easter_egg_seen:
		L.append(CD1 + "  // B1: AVAILABLE" + CR)
	else:
		L.append(CD2 + "  // STATUS: WAITING..." + CR)
	# 二周目可用提示
	if GameState.true_ending_seen or GameState.easter_egg_seen or GameState.b1_unlocked:
		L.append(CH1 + "  // NG+: AVAILABLE" + CR)
	L.append(CD2 + "  // ARCHIVE.B2 - LOCKED" + CR)
	L.append("")

	# ── RSA CRYPTOSYSTEM ──
	L.append(_box_border("RSA CRYPTOSYSTEM"))
	L.append(_box_empty())
	L.append(_box_line([["  ", ""], ["N = p * q", CH2]]))
	L.append(_box_line([["  ", ""], ["PHI = (p-1)(q-1)", CH2]]))
	L.append(_box_line([["  ", ""], ["e * d == 1 (mod PHI)", CH2]]))
	L.append(_box_line([["  ", ""], ["c = m^e mod N", CH2]]))
	L.append(_box_line([["  ", ""], ["m = c^d mod N", CH2]]))
	L.append(_box_empty())
	L.append(_box_line([["  ", ""], ["Example:", CD1]]))
	L.append(_box_line([["  ", ""], ["p=61, q=53", CD1]]))
	L.append(_box_line([["  ", ""], ["N=3233", CD1]]))
	L.append(_box_line([["  ", ""], ["e=17", CD1]]))
	L.append(_box_line([["  ", ""], ["d=2753", CD1]]))
	L.append(_box_bottom())
	L.append("")

	# ── ENIGMA ROTORS ──
	L.append(_box_border("ENIGMA ROTORS"))
	L.append(_box_empty())
	L.append(_box_line([["      ", ""], ["+---+ +---+ +---+", CD1]]))
	L.append(_box_line([["      ", ""], ["| I ||II ||III|", CH2]]))
	L.append(_box_line([["      ", ""], ["+-+-+ +-+-+ +-+-+", CD1]]))
	L.append(_box_line([["        ", ""], ["|     |     |", CD2]]))
	L.append(_box_line([["      ", ""], ["A->B   B->C   C->A", CD1]]))
	L.append(_box_empty())
	L.append(_box_line([["  ", ""], ["REFLECTOR: B", CD1]]))
	L.append(_box_line([["  ", ""], ["PLUGBOARD: AM, BN, CL", CD1]]))
	L.append(_box_bottom())
	L.append("")

	# ── KERBEROS AUTH ──
	L.append(_box_border("KERBEROS AUTH"))
	L.append(_box_line([["  ", ""], ["AS --> TGS --> SVR", CD1]]))
	L.append(_box_line([["  ", ""], ["|         |        |", CD2]]))
	L.append(_box_line([["  ", ""], ["v         v        v", CD2]]))
	L.append(_box_line([["  ", ""], ["TGT       ST       AUTH", CD1]]))
	L.append(_box_bottom())
	L.append("")

	# ── SHAMIR SECRET ──
	L.append(_box_border("SHAMIR SECRET"))
	L.append(_box_line([["  ", ""], ["(t, n) = (3, 6)", CH2]]))
	L.append(_box_line([["  ", ""], ["Fragments:", CD1]]))
	L.append(_box_line([["  ", ""], ["2, 7, 11, 13, 17, 19", CD1]]))
	L.append(_box_line([["  ", ""], ["^ ^ ^ ^ ^ ^", CD2]]))
	L.append(_box_bottom())
	L.append("")
	L.append(CB + "  ====================================" + CR)
	L.append(CD2 + "  // READY FOR INPUT..." + CR)
	L.append(CD2 + "  // AWAITING OPERATOR" + CR)

	decor_label.text = "\n".join(L)


func _on_start() -> void:
	SoundManager.play_click()
	GameState.reset()
	if GameState.is_new_game_plus:
		print("[NG+] New Game Plus mode activated")
	get_tree().change_scene_to_file("res://scenes/Desktop.tscn")


## 动态添加"制作人员"按钮
func _add_credits_button() -> void:
	var vbox = get_node_or_null("LeftPanel/VBox")
	if not vbox:
		return
	var credits_btn = Button.new()
	credits_btn.name = "CreditsBtn"
	credits_btn.text = "制作人员"
	credits_btn.add_theme_font_size_override("font_size", 18)
	credits_btn.pressed.connect(_on_credits)
	# 插入到退出按钮之前
	var quit_idx = vbox.get_child_count() - 1
	vbox.add_child(credits_btn)
	vbox.move_child(credits_btn, quit_idx)


## 制作人员 + 统计信息弹窗
func _on_credits() -> void:
	SoundManager.play_click()
	var popup = AcceptDialog.new()
	popup.title = "关于密信档案"
	popup.ok_button_text = "关闭"
	popup.add_theme_font_size_override("font_size", 13)
	var lines: Array[String] = []
	lines.append("═══════════════════════════════════════\n")
	lines.append("        密 信 档 案  CIPHER.EXE\n")
	lines.append("        v50.0  —  486密码学解谜冒险\n")
	lines.append("═══════════════════════════════════════\n\n")
	# 统计信息
	lines.append("【游戏统计】\n")
	if StatsSystem:
		lines.append(StatsSystem.get_stats_summary() + "\n")
	else:
		lines.append("统计系统未加载\n")
	lines.append("\n═══════════════════════════════════════\n\n")
	# 制作人员
	lines.append("【设计与开发】\n")
	lines.append("  游戏设计 · 剧情编写 · 程序开发\n")
	lines.append("  AI辅助开发 (TRAE)\n\n")
	lines.append("【技术栈】\n")
	lines.append("  Godot Engine 4.7.1 (GL Compatibility)\n")
	lines.append("  GDScript · JSON数据驱动 · CRT Shader\n\n")
	lines.append("【密码学顾问】\n")
	lines.append("  Caesar · Vigenère · Enigma\n")
	lines.append("  Kerberos · RSA · Shamir\n\n")
	lines.append("【特别鸣谢】\n")
	lines.append("  所有在档案深处寻找真相的人\n")
	lines.append("  E.N. · L. · CTL-001 ~ CTL-006\n")
	lines.append("  以及 — 你\n\n")
	lines.append("═══════════════════════════════════════\n")
	lines.append("  \"你又忘了。记住，下次输入ADYTUM。\"\n")
	lines.append("═══════════════════════════════════════\n")
	popup.dialog_text = "".join(lines)
	popup.min_size = Vector2(520, 520)
	add_child(popup)
	popup.popup_centered()
	popup.confirmed.connect(popup.queue_free)
	popup.canceled.connect(popup.queue_free)


func _on_load() -> void:
	SoundManager.play_click()
	SaveSystem.load_game()
	get_tree().change_scene_to_file("res://scenes/Desktop.tscn")


func _on_settings() -> void:
	SoundManager.play_click()
	var popup = SettingsSystem.create_settings_panel()
	add_child(popup)
	popup.popup_centered(Vector2i(420, 360))


func _on_gallery() -> void:
	SoundManager.play_click()
	var popup = AcceptDialog.new()
	popup.title = "结局回廊"
	popup.ok_button_text = "关闭"
	popup.add_theme_font_size_override("font_size", 14)
	var lines: Array[String] = []
	lines.append("═══════════════════════════════════════\n")
	# 真结局
	if GameState.true_ending_seen:
		lines.append("【真结局 — 通关】  ✓ 已解锁\n")
		lines.append("  第六章Shamir碎片重组后触发。\n")
		lines.append("  你推开了走廊尽头那扇门。\n")
		lines.append("  1997年的信。E.N.写给E.N.。\n")
		lines.append("  \"你又忘了。\"\n\n")
	else:
		lines.append("【真结局 — 通关】  ✗ 未解锁\n")
		lines.append("  ???\n\n")
	# 彩蛋结局
	if GameState.easter_egg_seen:
		lines.append("【隐藏结局 — ADYTUM】  ✓ 已解锁\n")
		lines.append("  在写信页面输入ADYTUM，用RSA加密发送给ME。\n")
		lines.append("  ME回信了。他告诉你，你是CTL-004。\n")
		lines.append("  第四个周期。你又忘了。\n\n")
	else:
		lines.append("【隐藏结局 — ADYTUM】  ✗ 未解锁\n")
		lines.append("  ???\n\n")
	# 第三结局
	if GameState.b1_unlocked:
		lines.append("【B1圣殿之钥】  ✓ 已解锁\n")
		lines.append("  在B1.EXE终端输入正确的RSA公钥。\n")
		lines.append("  B1层的门开了。里面有什么在等你。\n\n")
	else:
		lines.append("【B1圣殿之钥】  ✗ 未解锁\n")
		if GameState.true_ending_seen and GameState.easter_egg_seen:
			lines.append("  线索已全部浮现。两个素数年。\n")
			lines.append("  一个刻在门上，一个在你名字旁边。\n")
			lines.append("  e=5。去问林。\n\n")
		else:
			lines.append("  需要先完成真结局和隐藏结局。\n\n")
	lines.append("═══════════════════════════════════════\n")
	var ending_count = 0
	if GameState.true_ending_seen:
		ending_count += 1
	if GameState.easter_egg_seen:
		ending_count += 1
	if GameState.b1_unlocked:
		ending_count += 1
	lines.append("结局进度: %d / 3" % ending_count)
	# 统计信息
	if StatsSystem:
		lines.append("\n\n【本局统计】\n")
		lines.append(StatsSystem.get_stats_summary())
	popup.dialog_text = "".join(lines)
	popup.min_size = Vector2(520, 400)
	add_child(popup)
	popup.popup_centered()
	popup.confirmed.connect(popup.queue_free)
	popup.canceled.connect(popup.queue_free)


func _on_quit() -> void:
	SoundManager.play_click()
	get_tree().quit()

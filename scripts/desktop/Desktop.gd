extends Control
## 486 桌面控制器
## 管理开机动画、窗口布局、CRT效果、主题字体、CG动画

@onready var crt_overlay: ColorRect = $CRTEffect
@onready var boot_screen: Control = $BootScreen
@onready var boot_label: Label = $BootScreen/BootLabel
@onready var bios_text: Label = $BootScreen/BiosText
@onready var cipher_app: Control = $WindowManager/CipherApp
@onready var terminal: Control = $WindowManager/Terminal
@onready var status_bar: Label = $StatusBar
@onready var cg_overlay: Control = $CGOverlay
@onready var archive_explorer: Control = $ArchiveExplorer
@onready var mail_popup: Panel = $MailPopup
@onready var mail_header: Label = $MailPopup/MailHeader
@onready var mail_body: RichTextLabel = $MailPopup/MailBody
@onready var mail_close_btn: Button = $MailPopup/MailCloseBtn
@onready var mail_decrypt_btn: Button = $MailPopup/MailDecryptBtn

var booting: bool = true
var _powering_off: bool = false
var mail_content: String = ""
var mail_button: Button = null
var menu_popup: ConfirmationDialog = null

# B1终端
var b1_icon: Button = null
var b1_terminal: Panel = null
var b1_input: LineEdit = null
var b1_verify_btn: Button = null
var b1_output: RichTextLabel = null
var b1_close_btn: Button = null
var b1_fail_count: int = 0
var _cg_skipped: bool = false

# B1正确公钥: p=1997, q=1951, N=1997×1951=3896147, e=5
const B1_N: int = 3896147
const B1_E: int = 5

# 真结局文本（第六章Shamir通关后触发）
var true_ending_lines: Array[String] = [
	"> 所有碎片已重组。",
	"> 6块档案碎片：2, 7, 11, 13, 17, 19",
	"> 它们是公元前58年、1467年、1941年、1973年、2004年、现在。",
	"> 每一年，都有一封信从档案馆B2层寄出。",
	"> 每一封信都用更复杂的密码加密。",
	"> 每一封信的收件人都是ME。",
	"",
	"> 但ME是谁？",
	"",
	"> 你关掉CIPHER.EXE，屏幕上只剩下闪烁的光标。",
	"> 486的风扇还在转。它不知道游戏结束了。",
	"> 档案馆的灯还亮着。",
	"> 走廊尽头的那扇门，你从来没注意过。",
	"> 门上没有编号，只有一行刻字：",
	"",
	"> ADYTUM",
	"",
	"> 你推开门。",
	"> 里面是一张桌子，桌上有六封信，按年份排列。",
	"> 每封信的火漆封口都已被打开——除了最后一封。",
	"> 1997年那封。",
	"> 信封上写着收件人：E.N.",
	"> 寄件人：E.N.",
	"",
	"> 你拆开信。",
	"> 里面只有一行字：",
	"",
	"> \"如果你读到这封信，说明你又忘了。\"",
	"> \"下一次，记得给\"他\"写信。\"",
	"> \"他一直在等你。\"",
	"",
	"> 桌上还有一支笔。墨水没干。",
	"> 像是刚刚有人用过。",
	"",
	"",
	"          [ 密信档案 — 通关 ]",
]

# 彩蛋结局文本（给ME发ADYTUM后触发）
var easter_egg_lines: Array[String] = [
	"> 正在向 ME 发送加密信件...",
	"> 信件已用 RSA-3233 加密",
	"> 发送中...",
	"> ...",
	"> 已送达。",
	"",
	"> ME 已读。",
	"",
	"> ME: 你终于写信了。",
	"",
	"> ME: 每次你都走到这里。",
	"> ME: 每次你都忘了自己是谁。",
	"> ME: 然后你给自己留一封信，希望下一次能想起来。",
	"> ME: 你从来没有成功过。",
	"",
	"> ME: 1997年，你叫埃里克·诺伊曼。",
	"> ME: 档案馆的夜班管理员。",
	"> ME: 你发现了不该发现的东西——地下三层有个房间，不属于任何索引。",
	"> ME: 你试图报告。没人听。你试图带人去看。门不见了。",
	"",
	"> ME: 2004年，你叫林。",
	"> ME: 退休了，但你没停下来。",
	"> ME: 你把所有发现加密后寄回给自己。",
	"> ME: 你以为下一次会不一样。",
	"",
	"> ME: 现在，你是CTL-004。",
	"> ME: 第四个周期。",
	"> ME: 你又走到了这里。你又拆开了那封信。",
	"> ME: 你又忘了。",
	"",
	"> ME: ADYTUM。",
	"> ME: 你知道这个词的意思吗？",
	"> ME: 圣殿最深处。",
	"> ME: 圣殿最深处就是你自己。",
	"> ME: 你一直在这里。你一直都是这里。",
	"",
	"> ME: 下一个周期，你会找到这封信吗？",
	"> ME: 会吗？",
	"",
	"> ME: 再见，E.N。",
	"> ME: 再见，林。",
	"> ME: 再见，我自己。",
	"",
	"> 486屏幕上最后闪过一行字：",
	"> \"信已存档。编号：ADYTUM-04。\"",
	"> \"等待CTL-005查阅。\"",
	"",
	"",
	"          [ 密信档案 — 隐藏结局 ]",
	"          [ 你记起了所有事 ]",
]

# BIOS自检文本行
var bios_lines: Array[String] = [
	"PhoenixBIOS 4.0 Release 6.0",
	"Copyright 1985-1994 Phoenix Technologies Ltd.",
	"",
	"CPU: i486DX2 66MHz",
	"Memory Test: 640K OK",
	"Extended Memory: 7168K OK",
	"",
	"Detecting IDE drives...",
	"  Drive A: 3.5\" 1.44MB Floppy",
	"  Drive C: 540MB Hard Disk",
	"  Drive D: CD-ROM (MSCD001)",
	"",
	"Detecting peripherals...",
	"  Keyboard: PS/2 OK",
	"  Mouse: PS/2 OK (2 buttons)",
	"  COM1: None",
	"  LPT1: None",
	"",
	"Verifying DMI data...",
	"  DMI pool data verified.",
	"",
	"Booting from C:...",
]

# DOS启动文本行（ADYTUM之后、CIPHER.EXE之前）
var dos_boot_lines: Array[String] = [
	"Starting MS-DOS...",
	"",
	"HIMEM: DOS XMS Driver v3.09",
	"EMM386: 7168K EMS memory available",
	"",
	"CONFIG.SYS:",
	"  FILES=40",
	"  BUFFERS=20",
	"  DEVICE=C:\\DOS\\HIMEM.SYS",
	"  DEVICE=C:\\DOS\\EMM386.EXE NOEMS",
	"",
	"AUTOEXEC.BAT:",
	"  @ECHO OFF",
	"  SET PATH=C:\\DOS;C:\\ADYTUM",
	"  SET TEMP=C:\\TEMP",
	"  PROMPT $P$G",
	"  C:\\DOS\\SMARTDRV 2048",
	"  C:\\DOS\\MSCDEX /D:MSCD001 /M:8",
	"  C:\\DOS\\MOUSE",
	"  CD \\ADYTUM",
	"",
	"C:\\ADYTUM> CIPHER.EXE",
	"",
	"Loading CIPHER.EXE...",
	"  Decompressing...",
	"  Verifying integrity...",
	"  [####################] 100%",
	"",
]

func _ready() -> void:
	_apply_theme()
	_apply_crt_effect()
	# CRT显示器背景图（桌面深处的暗色叠加）
	var crt_path = "res://assets/images/crt_monitor.jpg"
	if FileAccess.file_exists(crt_path):
		var crt_tex = load(crt_path)
		if crt_tex:
			var crt_bg = TextureRect.new()
			crt_bg.texture = crt_tex
			crt_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
			crt_bg.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			crt_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			crt_bg.modulate = Color(0.15, 0.12, 0.08, 0.3)
			crt_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			crt_bg.z_index = -1
			add_child(crt_bg)
			move_child(crt_bg, 0)
	cipher_app.visible = false
	terminal.visible = false
	boot_screen.visible = true
	boot_screen.z_index = 100
	cg_overlay.visible = false
	archive_explorer.visible = false
	_start_boot_sequence()
	if not GameState.tool_unlocked.is_connected(_on_tool_unlocked):
		GameState.tool_unlocked.connect(_on_tool_unlocked)
	if not GameState.fragment_collected.is_connected(_on_fragment_collected):
		GameState.fragment_collected.connect(_on_fragment_collected)
	if not GameState.chapter_changed.is_connected(_on_desktop_chapter_changed):
		GameState.chapter_changed.connect(_on_desktop_chapter_changed)
	# 连接CRT闪烁信号
	if cipher_app.has_signal("crt_flicker_requested"):
		cipher_app.crt_flicker_requested.connect(_crt_flicker)
	# 连接彩蛋信号（隐藏结局）
	if cipher_app.has_signal("final_easter_egg_triggered"):
		cipher_app.final_easter_egg_triggered.connect(_start_easter_egg_cg)
	# 连接真结局信号
	if cipher_app.has_signal("true_ending_triggered"):
		cipher_app.true_ending_triggered.connect(_start_true_ending)
	# 连接NG+结局信号（打破循环）
	if cipher_app.has_signal("ng_plus_ending_triggered"):
		cipher_app.ng_plus_ending_triggered.connect(_start_ng_plus_ending)
	# 连接档案探索信号
	if cipher_app.has_signal("archive_requested"):
		cipher_app.archive_requested.connect(_on_archive_requested)
	if archive_explorer.has_signal("closed"):
		archive_explorer.closed.connect(_on_archive_closed)
	# 邮件弹窗初始化
	mail_popup.visible = false
	mail_popup.z_index = 150
	# 项目约束：所有RichTextLabel需margin_top: 6
	if mail_body:
		mail_body.add_theme_constant_override("margin_top", 6)
		mail_body.add_theme_constant_override("margin_left", 4)
		mail_body.add_theme_constant_override("margin_right", 4)
		mail_body.add_theme_constant_override("margin_bottom", 4)
	# 连接邮件信号
	if cipher_app.has_signal("mail_received"):
		cipher_app.mail_received.connect(_on_mail_received)
	# 连接WW隐藏彩蛋信号
	if cipher_app.has_signal("ww_easter_egg_triggered"):
		cipher_app.ww_easter_egg_triggered.connect(_play_ww_easter_egg)
	# 连接Steam成就通知信号
	if Steamworks.has_signal("achievement_unlocked"):
		Steamworks.achievement_unlocked.connect(_show_achievement_notification)
	# 连接传说碎片发现信号
	if LoreSystem and LoreSystem.has_signal("fragment_found"):
		LoreSystem.fragment_found.connect(_show_lore_notification)
	# 连接谜题失败信号（屏幕震动）
	if cipher_app.has_signal("puzzle_failed"):
		cipher_app.puzzle_failed.connect(func(): _shake_screen(4.0, 0.2))
	if mail_close_btn:
		mail_close_btn.pressed.connect(_on_mail_close)
	if mail_decrypt_btn:
		mail_decrypt_btn.pressed.connect(_on_mail_decrypt)
	# 创建右下角"新邮件"按钮（收到邮件后显示，关闭弹窗后可重新打开）
	mail_button = Button.new()
	mail_button.text = "新邮件"
	mail_button.visible = false
	mail_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	mail_button.offset_left = -90
	mail_button.offset_top = -52
	mail_button.offset_right = -12
	mail_button.offset_bottom = -28
	mail_button.pressed.connect(_on_mail_button_pressed)
	add_child(mail_button)
	# 创建ESC菜单
	_create_menu_popup()


func _create_menu_popup() -> void:
	menu_popup = ConfirmationDialog.new()
	menu_popup.title = I18nSystem.t("pause.title") if I18nSystem else "暂停"
	menu_popup.dialog_text = I18nSystem.t("pause.info") if I18nSystem else "ESC: 返回主菜单（进度已自动保存）\n\nF5: 快速保存\nF6: 快速读取\nF9: 退出游戏\nM: 静音切换\n\n点击「取消」可打开设置面板"
	menu_popup.ok_button_text = I18nSystem.t("pause.return_menu") if I18nSystem else "返回主菜单"
	menu_popup.cancel_button_text = I18nSystem.t("pause.continue_settings") if I18nSystem else "继续游戏 / 设置"
	menu_popup.confirmed.connect(_on_return_to_menu)
	menu_popup.canceled.connect(_on_pause_settings)
	add_child(menu_popup)

func _on_pause_settings() -> void:
	# 先隐藏暂停菜单，避免两个独占子窗口冲突
	if menu_popup and menu_popup.visible:
		menu_popup.hide()
	var popup = SettingsSystem.create_settings_panel()
	add_child(popup)
	popup.popup_centered(Vector2i(420, 360))


func _unhandled_input(event: InputEvent) -> void:
	if booting:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if menu_popup and not menu_popup.visible:
					menu_popup.popup_centered()
				get_viewport().set_input_as_handled()
			KEY_F5:
				SaveSystem.save_game()
				SoundManager.play_save()
				_flash_status_bar("C:\\ADYTUM> ■ %s ■" % (I18nSystem.t("msg.save_written") if I18nSystem else "存档已写入"))
				_enqueue_notification(I18nSystem.t("notify.save") if I18nSystem else "存档", I18nSystem.t("notify.save_desc") if I18nSystem else "进度已保存到磁盘")
				get_viewport().set_input_as_handled()
			KEY_F6:
				if SaveSystem.has_save():
					SaveSystem.load_game()
					_flash_status_bar("C:\\ADYTUM> ■ %s ■" % (I18nSystem.t("msg.save_loaded") if I18nSystem else "存档已读取"))
					_enqueue_notification(I18nSystem.t("notify.load") if I18nSystem else "读档", I18nSystem.t("notify.load_desc") if I18nSystem else "进度已从磁盘恢复")
				else:
					_flash_status_bar("C:\\ADYTUM> %s" % (I18nSystem.t("msg.no_save") if I18nSystem else "没有存档文件"))
				get_viewport().set_input_as_handled()
			KEY_F9:
				if _powering_off:
					get_viewport().set_input_as_handled()
					return
				_powering_off = true
				get_viewport().set_input_as_handled()
				await _play_crt_power_off()
				get_tree().quit()
			KEY_M:
				SoundManager.toggle_mute()
				if SoundManager.is_muted():
					_flash_status_bar("C:\\ADYTUM> ■ %s ■" % (I18nSystem.t("status.muted") if I18nSystem else "静音"))
				else:
					_flash_status_bar("C:\\ADYTUM> ■ %s ■" % (I18nSystem.t("status.sound_on") if I18nSystem else "音效已开启"))
				get_viewport().set_input_as_handled()
			KEY_H:
				_show_context_hint()
				get_viewport().set_input_as_handled()


func _on_return_to_menu() -> void:
	SoundManager.stop_bgm_instant()
	SoundManager.play_ambient_stop()
	SaveSystem.save_game()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _apply_theme() -> void:
	var theme = Theme.new()
	var mono_font = _load_system_mono_font()
	if mono_font:
		theme.default_font = mono_font
		theme.set_font_size("font_size", "Label", 14)
		theme.set_font_size("font_size", "Button", 14)
		theme.set_font_size("font_size", "TextEdit", 13)
		theme.set_font_size("font_size", "RichTextLabel", 14)
		theme.set_font_size("font_size", "OptionButton", 14)
		theme.set_font_size("font_size", "TabBar", 14)

	# 文本可读性：行间距
	theme.set_constant("line_separation", "RichTextLabel", 4)
	theme.set_constant("line_separation", "Label", 2)

	var amber = Color(1.0, 0.78, 0.35)
	var amber_dim = Color(0.7, 0.55, 0.25)
	var bg_dark = Color(0.06, 0.05, 0.03)
	var bg_panel = Color(0.1, 0.08, 0.05)
	var border_color = Color(0.35, 0.28, 0.12)

	theme.set_color("font_color", "Label", amber)
	theme.set_color("font_color", "Button", amber)
	theme.set_color("font_color", "TextEdit", amber)
	theme.set_color("font_color", "OptionButton", amber)
	theme.set_color("font_color", "RichTextLabel", amber)
	theme.set_color("font_color", "TabBar", amber)

	theme.set_color("font_hover_color", "Button", Color(1.0, 0.9, 0.5))
	theme.set_color("font_hover_color", "OptionButton", Color(1.0, 0.9, 0.5))

	theme.set_color("font_selected_color", "TabBar", amber)
	theme.set_color("font_unselected_color", "TabBar", amber_dim)
	theme.set_color("font_hovered_color", "TabBar", Color(1.0, 0.9, 0.5))

	var tab_selected_sb = StyleBoxFlat.new()
	tab_selected_sb.bg_color = Color(0.15, 0.12, 0.06)
	tab_selected_sb.border_color = amber
	tab_selected_sb.border_width_bottom = 2
	tab_selected_sb.content_margin_left = 12
	tab_selected_sb.content_margin_right = 12
	tab_selected_sb.content_margin_top = 4
	tab_selected_sb.content_margin_bottom = 4
	theme.set_stylebox("tab_selected", "TabBar", tab_selected_sb)

	var tab_unselected_sb = StyleBoxFlat.new()
	tab_unselected_sb.bg_color = bg_panel
	tab_unselected_sb.border_color = border_color
	tab_unselected_sb.border_width_bottom = 1
	tab_unselected_sb.content_margin_left = 12
	tab_unselected_sb.content_margin_right = 12
	tab_unselected_sb.content_margin_top = 4
	tab_unselected_sb.content_margin_bottom = 4
	theme.set_stylebox("tab_unselected", "TabBar", tab_unselected_sb)

	var tab_hovered_sb = tab_unselected_sb.duplicate()
	tab_hovered_sb.bg_color = Color(0.12, 0.10, 0.05)
	theme.set_stylebox("tab_hovered", "TabBar", tab_hovered_sb)

	var tabbar_bg_sb = StyleBoxFlat.new()
	tabbar_bg_sb.bg_color = bg_dark
	theme.set_stylebox("tabbar_background", "TabBar", tabbar_bg_sb)

	theme.set_color("background_color", "TextEdit", bg_dark)
	theme.set_color("background_color", "RichTextLabel", bg_dark)

	var btn_stylebox = StyleBoxFlat.new()
	btn_stylebox.bg_color = bg_panel
	btn_stylebox.border_color = border_color
	btn_stylebox.border_width_left = 1
	btn_stylebox.border_width_right = 1
	btn_stylebox.border_width_top = 1
	btn_stylebox.border_width_bottom = 1
	btn_stylebox.content_margin_left = 8
	btn_stylebox.content_margin_right = 8
	btn_stylebox.content_margin_top = 4
	btn_stylebox.content_margin_bottom = 4
	theme.set_stylebox("normal", "Button", btn_stylebox)
	theme.set_stylebox("normal", "OptionButton", btn_stylebox)

	var btn_hover = btn_stylebox.duplicate()
	btn_hover.bg_color = Color(0.15, 0.12, 0.07)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("hover", "OptionButton", btn_hover)

	var panel_stylebox = StyleBoxFlat.new()
	panel_stylebox.bg_color = bg_panel
	panel_stylebox.border_color = border_color
	panel_stylebox.border_width_left = 2
	panel_stylebox.border_width_right = 2
	panel_stylebox.border_width_top = 2
	panel_stylebox.border_width_bottom = 2
	theme.set_stylebox("panel", "Panel", panel_stylebox)

	set_theme_to_all(self, theme)


func set_theme_to_all(node: Node, theme: Theme) -> void:
	if node is Control:
		(node as Control).theme = theme
	for child in node.get_children():
		set_theme_to_all(child, theme)


func _load_system_mono_font() -> Font:
	var sys_font = SystemFont.new()
	sys_font.font_names = PackedStringArray([
		"Consolas",
		"NSimSun",
		"SimSun",
		"Courier New",
		"monospace",
	])
	sys_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	return sys_font


func _apply_crt_effect() -> void:
	if crt_overlay:
		var shader_mat = ShaderMaterial.new()
		shader_mat.shader = load("res://assets/shaders/crt.gdshader")
		crt_overlay.material = shader_mat
		crt_overlay.z_index = 200
		crt_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 色弱模式覆盖层
	_setup_colorblind_overlay()


func _setup_colorblind_overlay() -> void:
	var cb_overlay = ColorRect.new()
	cb_overlay.name = "ColorBlindOverlay"
	cb_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	cb_overlay.z_index = 201
	cb_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cb_mat = ShaderMaterial.new()
	cb_mat.shader = load("res://shaders/colorblind.gdshader")
	if SettingsSystem and SettingsSystem.colorblind_mode:
		cb_mat.set_shader_parameter("mode", 1)
	else:
		cb_mat.set_shader_parameter("mode", 0)
	cb_overlay.material = cb_mat
	add_child(cb_overlay)
	# 连接所有按钮的悬停音效
	_connect_hover_sounds()


func _connect_hover_sounds() -> void:
	var buttons = find_children("*", "Button", true, false)
	for btn in buttons:
		if btn is Button and not btn.mouse_entered.is_connected(_on_btn_hover):
			btn.mouse_entered.connect(_on_btn_hover)


func _on_btn_hover() -> void:
	SoundManager.play_hover()


## 屏幕震动效果
func _shake_screen(intensity: float = 6.0, duration: float = 0.3) -> void:
	var target = cipher_app if cipher_app else self
	var orig_pos = target.position
	var tween = create_tween()
	var steps = 5
	for i in range(steps):
		var decay = 1.0 - float(i) / steps
		var offset = Vector2(
			randf_range(-intensity, intensity) * decay,
			randf_range(-intensity, intensity) * decay
		)
		tween.tween_property(target, "position", orig_pos + offset, duration / steps)
	tween.tween_property(target, "position", orig_pos, 0.1)


## CRT开机扫描线效果：中心水平线向上下展开
func _play_crt_power_on() -> void:
	var line = ColorRect.new()
	line.color = Color(1.0, 0.78, 0.35, 0.0)
	line.set_anchors_preset(Control.PRESET_CENTER)
	line.offset_left = -512
	line.offset_right = 512
	line.offset_top = -1
	line.offset_bottom = 1
	line.z_index = 250
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	var tween = create_tween()
	# 水平线亮起
	tween.tween_property(line, "color:a", 0.9, 0.15)
	# 向上下展开
	tween.tween_property(line, "offset_top", -384, 0.4)
	tween.parallel().tween_property(line, "offset_bottom", 384, 0.4)
	# 全屏闪一下后淡出
	tween.tween_property(line, "color:a", 0.0, 0.3)
	tween.tween_callback(line.queue_free)


## CRT关机效果：白闪 + 水平线收缩 + 黑屏
func _play_crt_power_off() -> void:
	# 白闪层
	var flash = ColorRect.new()
	flash.color = Color(1, 1, 1, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.z_index = 300
	add_child(flash)
	# 收缩层（从全屏收缩到中心水平线）
	var line = ColorRect.new()
	line.color = Color(1.0, 0.78, 0.35, 1.0)
	line.set_anchors_preset(Control.PRESET_CENTER)
	line.offset_left = -512
	line.offset_right = 512
	line.offset_top = -384
	line.offset_bottom = 384
	line.z_index = 299
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	# 黑屏层
	var black = ColorRect.new()
	black.color = Color(0, 0, 0, 0.0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.z_index = 301
	add_child(black)
	var tween = create_tween()
	# 1. 白闪0.1秒
	tween.tween_property(flash, "color:a", 1.0, 0.05)
	tween.tween_property(flash, "color:a", 0.0, 0.05)
	# 2. 水平线从全屏收缩到中心一条线（0.4秒）
	tween.tween_property(line, "offset_top", -1, 0.4)
	tween.parallel().tween_property(line, "offset_bottom", 1, 0.4)
	# 3. 中心线淡出 + 黑屏淡入
	tween.tween_property(line, "color:a", 0.0, 0.15)
	tween.parallel().tween_property(black, "color:a", 1.0, 0.15)
	# 等待动画完成
	await tween.finished
	# 清理临时节点（保留黑屏）
	flash.queue_free()
	line.queue_free()


## 档案切换扫掠效果
func _play_archive_wipe(reverse: bool = false) -> void:
	var wipe = ColorRect.new()
	wipe.color = Color(1.0, 0.78, 0.35, 0.0)
	wipe.set_anchors_preset(Control.PRESET_FULL_RECT)
	wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wipe.z_index = 180
	add_child(wipe)
	var tween = create_tween()
	if not reverse:
		tween.tween_property(wipe, "color:a", 0.6, 0.15)
		tween.tween_interval(0.1)
		tween.tween_property(wipe, "color:a", 0.0, 0.25)
	else:
		tween.tween_property(wipe, "color:a", 0.6, 0.15)
		tween.tween_interval(0.1)
		tween.tween_property(wipe, "color:a", 0.0, 0.25)
	tween.tween_callback(wipe.queue_free)


## 状态栏闪烁确认
func _get_status_default() -> String:
	var ch = GameState.current_chapter
	if ch >= 1 and ch <= 6:
		return "C:\\ADYTUM> [CH %d/6] _" % ch
	return "C:\\ADYTUM> _"


func _flash_status_bar(msg: String) -> void:
	if not status_bar:
		return
	status_bar.text = msg
	var orig_color = status_bar.get_theme_color("font_color")
	var flash_color = Color(0.4, 1.0, 0.4)
	var tween = create_tween()
	tween.tween_property(status_bar, "theme_override_colors/font_color", flash_color, 0.08)
	tween.tween_interval(0.15)
	tween.tween_property(status_bar, "theme_override_colors/font_color", orig_color, 0.3)
	# 闪烁结束后恢复含章节进度的默认文本
	tween.tween_callback(func(): status_bar.text = _get_status_default())


## 生成DOS风格面板样式
func _make_dos_panel_style() -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.03)
	sb.border_color = Color(0.35, 0.28, 0.12)
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.content_margin_left = 2
	sb.content_margin_right = 2
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb


## CRT闪烁特效（解谜成功时触发）
func _crt_flicker() -> void:
	if not crt_overlay or not crt_overlay.material:
		return
	var mat = crt_overlay.material as ShaderMaterial
	if not mat:
		return
	# shader参数可能返回null，用Variant接收后再转float
	var orig_flicker = mat.get_shader_parameter("flicker")
	if orig_flicker == null: orig_flicker = 0.015
	var orig_scanline = mat.get_shader_parameter("scanline_strength")
	if orig_scanline == null: orig_scanline = 0.25
	var orig_glitch = mat.get_shader_parameter("glitch_intensity")
	if orig_glitch == null: orig_glitch = 0.15
	var orig_static = mat.get_shader_parameter("static_noise")
	if orig_static == null: orig_static = 0.03
	mat.set_shader_parameter("flicker", 0.08)
	mat.set_shader_parameter("scanline_strength", 0.5)
	mat.set_shader_parameter("glitch_intensity", 0.8)
	mat.set_shader_parameter("static_noise", 0.15)
	await get_tree().create_timer(0.15).timeout
	var tween = create_tween()
	tween.tween_method(
		func(val): mat.set_shader_parameter("scanline_strength", val),
		0.5, float(orig_scanline), 0.4
	)
	tween.parallel().tween_method(
		func(val): mat.set_shader_parameter("flicker", val),
		0.08, float(orig_flicker), 0.4
	)
	tween.parallel().tween_method(
		func(val): mat.set_shader_parameter("glitch_intensity", val),
		0.8, float(orig_glitch), 0.5
	)
	tween.parallel().tween_method(
		func(val): mat.set_shader_parameter("static_noise", val),
		0.15, float(orig_static), 0.4
	)


## 错误震屏效果
func _play_screen_shake(intensity: float = 8.0, duration: float = 0.3) -> void:
	if not cipher_app:
		return
	var orig_pos = cipher_app.position
	var step_time = 0.03
	var steps = max(int(duration / step_time), 4)
	var tween = create_tween()
	for i in range(steps):
		var offset = Vector2(
			randf_range(-intensity, intensity),
			randf_range(-intensity, intensity)
		)
		tween.tween_property(cipher_app, "position", orig_pos + offset, step_time)
	tween.tween_property(cipher_app, "position", orig_pos, step_time)


## 开机时软盘读取画面（短暂浮现后淡出）
var _floppy_rect: TextureRect = null

func _show_floppy_flash() -> void:
	var floppy_path = "res://assets/images/floppy_disk.jpg"
	if not FileAccess.file_exists(floppy_path):
		return
	var tex = load(floppy_path)
	if not tex:
		return
	if _floppy_rect and is_instance_valid(_floppy_rect):
		_floppy_rect.queue_free()
	_floppy_rect = TextureRect.new()
	_floppy_rect.texture = tex
	_floppy_rect.set_anchors_preset(Control.PRESET_CENTER)
	_floppy_rect.offset_left = -80
	_floppy_rect.offset_top = -80
	_floppy_rect.offset_right = 80
	_floppy_rect.offset_bottom = 80
	_floppy_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_floppy_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_floppy_rect.modulate = Color(0.8, 0.7, 0.4, 0.0)
	_floppy_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floppy_rect.z_index = 105
	boot_screen.add_child(_floppy_rect)
	var tween = create_tween()
	tween.tween_property(_floppy_rect, "modulate:a", 0.5, 0.2)
	tween.tween_interval(0.5)
	tween.tween_property(_floppy_rect, "modulate:a", 0.0, 0.5)
	tween.tween_callback(_floppy_rect.queue_free)


func _start_boot_sequence() -> void:
	booting = true
	boot_label.visible = false
	bios_text.visible = false
	# CRT通电：高压建立声 + 屏幕中心水平线展开
	SoundManager.play_power_on()
	_play_crt_power_on()
	await get_tree().create_timer(1.0).timeout

	# 第一幕：BIOS自检
	bios_text.visible = true
	for line in bios_lines:
		bios_text.text += line + "\n"
		# POST完成时播放哔声
		if line.begins_with("Booting"):
			SoundManager.play_boot_beep()
		await get_tree().create_timer(0.35).timeout

	await get_tree().create_timer(3.0).timeout

	# BIOS淡出
	var tween = create_tween()
	tween.tween_property(bios_text, "modulate:a", 0.0, 3.0)
	await tween.finished

	# 第二幕：ADYTUM
	boot_label.visible = true
	boot_label.modulate.a = 0.0
	var tween2 = create_tween()
	tween2.tween_property(boot_label, "modulate:a", 1.0, 3.0)
	await tween2.finished

	await get_tree().create_timer(3.0).timeout

	# ADYTUM淡出
	var tween3 = create_tween()
	tween3.tween_property(boot_label, "modulate:a", 0.0, 3.0)
	await tween3.finished
	boot_label.visible = false

	# 第三幕：DOS启动序列
	bios_text.modulate.a = 1.0
	bios_text.text = ""
	bios_text.visible = true
	for line in dos_boot_lines:
		bios_text.text += line + "\n"
		# CIPHER.EXE加载时播放软驱声 + 显示软盘图
		if line.begins_with("Loading CIPHER"):
			SoundManager.play_floppy()
			_show_floppy_flash()
		# 加载进度条行稍快，其他行正常速度
		var wait = 0.15 if line.begins_with("  [") else 0.3
		await get_tree().create_timer(wait).timeout

	await get_tree().create_timer(3.0).timeout

	# DOS启动画面淡出 + CRT暖机
	var tween4 = create_tween()
	tween4.tween_property(bios_text, "modulate:a", 0.0, 3.0)
	tween4.parallel().tween_property(boot_screen, "modulate:a", 0.0, 3.0)
	await tween4.finished

	boot_screen.visible = false
	booting = false
	# 先隐藏工具UI，防止暖机期间显示
	cipher_app._hide_tool_ui()
	cipher_app.visible = true
	cipher_app.modulate.a = 0.0
	# CRT暖机：从暗到亮渐进（总时长3秒）
	var warmup = create_tween()
	warmup.tween_property(cipher_app, "modulate:a", 0.3, 1.0)
	warmup.tween_property(cipher_app, "modulate:a", 0.7, 1.0)
	warmup.tween_property(cipher_app, "modulate:a", 1.0, 1.0)
	await warmup.finished
	# 暖机完成后，开始章节设置（包含标题卡过场动画 + 剧情文本）
	if GameState.current_chapter < 1:
		GameState.set_chapter(1)
	else:
		# 恢复到存档章节
		await cipher_app._setup_chapter(GameState.current_chapter)
	# 状态栏背景图
	var sbg_path = "res://assets/images/status_bar_bg.jpg"
	if FileAccess.file_exists(sbg_path):
		var sbg_tex = load(sbg_path)
		if sbg_tex and status_bar:
			var sbg_rect = TextureRect.new()
			sbg_rect.texture = sbg_tex
			sbg_rect.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			sbg_rect.offset_top = -24
			sbg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sbg_rect.modulate = Color(0.3, 0.25, 0.12, 0.5)
			sbg_rect.z_index = -1
			status_bar.add_child(sbg_rect)
	# 启动环境嗡鸣
	SoundManager.play_ambient_start()
	if status_bar:
		status_bar.text = _get_status_default()
	# 检查是否解锁B1终端
	_check_b1_availability()


## 检查B1终端是否可用，如果可用则在桌面显示图标
func _check_b1_availability() -> void:
	if GameState.is_b1_available() or GameState.b1_unlocked:
		_show_b1_icon()


## 在桌面显示B1.EXE图标
func _show_b1_icon() -> void:
	if b1_icon:
		b1_icon.visible = true
		return
	b1_icon = Button.new()
	b1_icon.text = "B1.EXE"
	# 使用锚点定位到右上角，确保不同分辨率下位置正确
	b1_icon.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b1_icon.offset_left = -120
	b1_icon.offset_top = 44
	b1_icon.offset_right = -12
	b1_icon.offset_bottom = 84
	b1_icon.z_index = 50
	b1_icon.add_theme_font_size_override("font_size", 14)
	if not b1_icon.pressed.is_connected(_open_b1_terminal):
		b1_icon.pressed.connect(_open_b1_terminal)
	add_child(b1_icon)


## 打开B1访问终端
func _open_b1_terminal() -> void:
	if b1_terminal:
		b1_terminal.visible = true
		return
	# 创建B1终端面板
	b1_terminal = Panel.new()
	b1_terminal.set_anchors_preset(Control.PRESET_CENTER)
	b1_terminal.size = Vector2(480, 360)
	b1_terminal.position = Vector2(-240, -180)
	b1_terminal.z_index = 250
	b1_terminal.add_theme_stylebox_override("panel", _make_dos_panel_style())
	add_child(b1_terminal)

	# 标题栏
	var title = Label.new()
	title.text = " B1ACCESS.EXE"
	title.position = Vector2(8, 6)
	title.size = Vector2(460, 24)
	title.add_theme_color_override("font_color", Color(0.9, 0.85, 0.4))
	title.add_theme_font_size_override("font_size", 14)
	b1_terminal.add_child(title)

	# 分隔线
	var sep = HSeparator.new()
	sep.position = Vector2(8, 30)
	sep.size = Vector2(460, 2)
	b1_terminal.add_child(sep)

	# 状态行
	var status = Label.new()
	status.text = "状态：已封存"
	if GameState.b1_unlocked:
		status.text = "状态：已解锁"
	status.position = Vector2(16, 40)
	status.size = Vector2(440, 20)
	status.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	status.add_theme_font_size_override("font_size", 13)
	b1_terminal.add_child(status)

	# 输入标签
	var input_label = Label.new()
	input_label.text = "输入RSA公钥 (格式: N,e):"
	input_label.position = Vector2(16, 70)
	input_label.size = Vector2(440, 20)
	input_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	input_label.add_theme_font_size_override("font_size", 13)
	b1_terminal.add_child(input_label)

	# 输入框
	b1_input = LineEdit.new()
	b1_input.position = Vector2(16, 95)
	b1_input.size = Vector2(300, 28)
	b1_input.placeholder_text = "例如: 3896147,5"
	b1_input.add_theme_font_size_override("font_size", 14)
	b1_terminal.add_child(b1_input)

	# 验证按钮
	b1_verify_btn = Button.new()
	b1_verify_btn.text = "验证"
	b1_verify_btn.position = Vector2(326, 95)
	b1_verify_btn.size = Vector2(60, 28)
	b1_verify_btn.add_theme_font_size_override("font_size", 13)
	if not b1_verify_btn.pressed.is_connected(_on_b1_verify):
		b1_verify_btn.pressed.connect(_on_b1_verify)
	b1_terminal.add_child(b1_verify_btn)

	# 关闭按钮
	b1_close_btn = Button.new()
	b1_close_btn.text = "×"
	b1_close_btn.position = Vector2(440, 6)
	b1_close_btn.size = Vector2(28, 22)
	b1_close_btn.add_theme_font_size_override("font_size", 14)
	if not b1_close_btn.pressed.is_connected(_close_b1_terminal):
		b1_close_btn.pressed.connect(_close_b1_terminal)
	b1_terminal.add_child(b1_close_btn)

	# 输出区
	b1_output = RichTextLabel.new()
	b1_output.position = Vector2(16, 135)
	b1_output.size = Vector2(440, 180)
	b1_output.bbcode_enabled = true
	b1_output.add_theme_color_override("default_color", Color(0.7, 0.8, 0.7))
	b1_output.add_theme_font_size_override("font_size", 13)
	b1_output.add_theme_constant_override("margin_top", 6)
	b1_output.text = "[color=#888888]提示：钥匙不在一个地方。埃里克把它拆碎了。[/color]"
	if GameState.b1_unlocked:
		b1_output.text = "[color=green]B1层已解锁。[/color]"
		b1_input.editable = false
		b1_verify_btn.disabled = true
	b1_terminal.add_child(b1_output)


## 关闭B1终端
func _close_b1_terminal() -> void:
	SoundManager.play_click()
	if b1_terminal:
		b1_terminal.visible = false


## B1公钥验证
func _on_b1_verify() -> void:
	SoundManager.play_click()
	if not b1_input or not b1_output:
		return
	if GameState.b1_unlocked:
		return
	var raw = b1_input.text.strip_edges()
	if raw == "":
		b1_output.text = "[color=#ff6644]请输入公钥。格式: N,e[/color]"
		return

	# 解析输入：支持 "N,e" / "N, e" / "N，e" / "n=N, e=e" 等格式
	var cleaned = raw.to_lower().replace("n=", "").replace("e=", "").replace(" ", "")
	cleaned = cleaned.replace("，", ",")  # 中文逗号转英文
	var parts = cleaned.split(",", false)
	if parts.size() < 2:
		b1_output.text = "[color=#ff6644]格式错误。请输入 N,e（用逗号分隔）[/color]"
		return

	var input_n = parts[0].to_int()
	var input_e = parts[1].to_int()

	if input_n == B1_N and input_e == B1_E:
		# 验证通过
		b1_output.text = "[color=green]验证中...[/color]\n"
		b1_output.append_text("N = %d\n" % B1_N)
		b1_output.append_text("e = %d\n" % B1_E)
		b1_output.append_text("分解: p = 1997, q = 1951\n")
		b1_output.append_text("[color=green]验证通过。B1层大门正在打开...[/color]")
		b1_input.editable = false
		b1_verify_btn.disabled = true
		await get_tree().create_timer(3.0).timeout
		# V23增强：白屏淡入淡出 + 开门声 + "B1层的门开了。"
		await _play_b1_door_sequence()
		_start_third_ending()
	else:
		b1_fail_count += 1
		SoundManager.play_error()
		_play_screen_shake()
		var msg = "[color=#ff6644]验证失败。公钥不正确。[/color]\n"
		msg += "尝试次数: %d\n\n" % b1_fail_count
		# 渐进式提示
		if b1_fail_count >= 3 and b1_fail_count < 6:
			msg += "[color=#888888]提示：两个素数年。一个刻在走廊墙上，一个在埃里克签名里。[/color]"
		elif b1_fail_count >= 6 and b1_fail_count < 9:
			msg += "[color=#888888]提示：去休息室找林。她留了e的值。[/color]"
		elif b1_fail_count >= 9 and b1_fail_count < 12:
			msg += "[color=#888888]提示：1997和1951。都是素数。相乘得到N。[/color]"
		elif b1_fail_count >= 12:
			msg += "[color=#888888]提示：N = 1997 × 1951 = 3896147, e = 5[/color]"
		b1_output.text = msg





## B1结局增强：白屏闪光 + 开门声 + "B1层的门开了。"停顿
func _play_b1_door_sequence() -> void:
	# a) 3秒白屏淡入淡出
	var white = ColorRect.new()
	white.color = Color(1, 1, 1, 0)
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	white.z_index = 400
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(white)
	# b) 开门声
	SoundManager.play_door()
	var wt = create_tween()
	wt.tween_property(white, "color:a", 1.0, 1.5)  # 淡入到白
	wt.tween_interval(0.5)  # 保持
	wt.tween_property(white, "color:a", 0.0, 1.0)  # 淡出
	await wt.finished
	white.queue_free()
	# B1结局插图背景
	var b1_bg = ColorRect.new()
	b1_bg.color = Color(0.02, 0.02, 0.02, 1)
	b1_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	b1_bg.z_index = 399
	b1_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b1_bg)
	var b1_tex = load("res://assets/images/ending_b1.jpg")
	if b1_tex:
		var b1_rect = TextureRect.new()
		b1_rect.texture = b1_tex
		b1_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		b1_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		b1_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		b1_rect.modulate = Color(0.4, 0.4, 0.4, 0.6)
		b1_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b1_bg.add_child(b1_rect)
	# c) 显示"B1层的门开了。" + 5秒停顿
	var msg_label = Label.new()
	msg_label.text = "B1层的门开了。"
	msg_label.set_anchors_preset(Control.PRESET_CENTER)
	msg_label.offset_left = -240
	msg_label.offset_right = 240
	msg_label.offset_top = -24
	msg_label.offset_bottom = 24
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	msg_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	msg_label.add_theme_font_size_override("font_size", 22)
	msg_label.z_index = 400
	add_child(msg_label)
	await get_tree().create_timer(5.0).timeout
	msg_label.queue_free()
	if b1_bg:
		b1_bg.queue_free()


## 第三结局：圣殿之门
func _start_third_ending() -> void:
	GameState.mark_b1_unlocked()
	Steamworks.unlock_achievement(Steamworks.ACH_B1_UNLOCK)
	var third_ending_lines: Array[String] = [
		"> 水泥墙后面传来沉闷的机械声。",
		"> 螺栓在锈蚀中转动。三十多年没有动过。",
		"> 一扇从未见过的门缓缓打开。",
		"> 门后是一段向下的楼梯。",
		"> 楼梯的灯没有亮。但下方有微弱的光线透上来。",
		"",
		"> B1层。",
		"",
		"> 你站在入口处。",
		"> 空气中有旧纸张和消毒水的味道。",
		"> 楼梯向下延伸，消失在黑暗中。",
		"> 你能听到下面有声音。像呼吸声。",
		"> 像有人在下面等着。",
		"> 等了很久。",
		"",
		"> 墙上有手写字迹，是埃里克的笔迹：",
		"",
		"> \"我走了很远。比我该走的更远。\"",
		"> \"这扇门后面是什么，我不知道。\"",
		"> \"也许是我们一直找的答案。\"",
		"> \"也许只是另一扇门。\"",
		"> \"如果你读到这里，替我走下去。\"",
		"> \"我走不动了。但你还来得及。\"",
		"",
		"> 486屏幕上闪过最后一行字：",
		"> \"B1层已解锁。\"",
		"> \"更多内容将在后续更新中开放。\"",
		"> \"——CTL-004，你的旅程还没结束。\"",
		"",
		"",
		"          [ 密信档案 — 第三结局：圣殿之门 ]",
		"          [ B1层已开启 — 待续 ]",
	]
	_play_cg_sequence(third_ending_lines)


## 真结局
func _start_true_ending() -> void:
	GameState.mark_ending_seen("true")
	SoundManager.stop_bgm_instant()
	SoundManager.play_door()
	SoundManager.play_ambient_stop()
	var lines = true_ending_lines.duplicate()
	# 如果已经看过彩蛋结局，在真结局末尾添加B1线索
	if GameState.easter_egg_seen:
		lines.insert(lines.size() - 2, "")
		lines.insert(lines.size() - 2, "> 信封背面还有一行小字，你之前没注意到：")
		lines.insert(lines.size() - 2, "> \"B1。两个素数年。一个刻在门上，一个在我名字旁边。\"")
		lines.insert(lines.size() - 2, "> \"e去问林。她会告诉你的。\"")
	else:
		# 未看过彩蛋结局，提示隐藏结局的存在
		lines.insert(lines.size() - 2, "")
		lines.insert(lines.size() - 2, "> 门上的刻字还在。ADYTUM。")
		lines.insert(lines.size() - 2, "> 你还没有给ME写过信。")
		lines.insert(lines.size() - 2, "> 在写信页面输入ADYTUM，用RSA加密发送给ME。")
		lines.insert(lines.size() - 2, "> ME一直在等你。")
	_play_true_ending_cg(lines)


## NG+结局（打破循环 → 亲手关闭CIPHER.EXE → B1层 → 笑脸）
func _start_ng_plus_ending() -> void:
	GameState.mark_ending_seen("true")
	SoundManager.stop_bgm_instant()
	SoundManager.play_door()
	SoundManager.play_ambient_stop()
	_play_ng_plus_ending_cg()


func _play_ng_plus_ending_cg() -> void:
	_cg_skipped = false
	Steamworks.unlock_achievement(Steamworks.ACH_TRUE_ENDING)
	# ── CG overlay setup ──
	var cg_bg = ColorRect.new()
	cg_bg.color = Color(0.02, 0.02, 0.02, 1)
	cg_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cg_overlay.add_child(cg_bg)
	var cg_label = RichTextLabel.new()
	cg_label.bbcode_enabled = true
	cg_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	cg_label.offset_left = 60
	cg_label.offset_top = 60
	cg_label.offset_right = -60
	cg_label.offset_bottom = -100
	cg_label.add_theme_color_override("default_color", Color(1.0, 0.78, 0.35))
	cg_label.add_theme_font_size_override("normal_font_size", 16)
	cg_label.scroll_following = true
	cg_label.add_theme_constant_override("margin_top", 6)
	cg_label.add_theme_constant_override("margin_left", 4)
	cg_label.add_theme_constant_override("margin_right", 4)
	cg_label.add_theme_constant_override("margin_bottom", 4)
	_c_label_setup(cg_label)
	cg_overlay.add_child(cg_label)
	# 跳过按钮
	var skip_btn = Button.new()
	skip_btn.text = "跳过 ▶▶"
	skip_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_btn.offset_left = -120
	skip_btn.offset_top = -50
	skip_btn.offset_right = -20
	skip_btn.offset_bottom = -20
	skip_btn.add_theme_font_size_override("font_size", 14)
	skip_btn.z_index = 310
	if not skip_btn.pressed.is_connected(_on_cg_skip):
		skip_btn.pressed.connect(_on_cg_skip)
	cg_overlay.add_child(skip_btn)
	cg_overlay.visible = true
	cg_overlay.z_index = 300
	cg_overlay.modulate.a = 1.0
	var current_label = cg_label

	# ── Phase 1: 打破循环 (ch6_final) ──
	var final_text = NarrativeSystem.get_text("ch6_final")
	if not final_text.is_empty() and not final_text.begins_with("[文本缺失"):
		for paragraph in final_text.split("\n"):
			if _cg_skipped:
				break
			if paragraph.is_empty():
				cg_label.append_text("\n")
				await get_tree().create_timer(0.4).timeout
			else:
				SoundManager.play_text_line()
				cg_label.append_text("[color=#aaaabb]> %s[/color]\n" % paragraph)
				var wait = 1.5 if paragraph.length() > 30 else 1.0
				await get_tree().create_timer(wait).timeout
	else:
		cg_label.append_text("[color=#aaaabb]> 你放下了笔。你转身走了。[/color]\n")
		await get_tree().create_timer(1.5).timeout

	# ── Phase 2: 亲手关闭 CIPHER.EXE（神圣时刻）──
	if not _cg_skipped:
		cg_label.append_text("\n")
		await get_tree().create_timer(3.0).timeout
		var sacred_lines: Array[String] = [
			"> 你走了。你推开档案馆大门。外面的空气涌进来。湿的。暖的。天快亮了。",
			"> 你站在门外。你走了三步。",
			"> 你停了。",
			"",
			"> 你转身。你走了回去。门在身后关上。走廊又暗了。",
			"> 四十七步。你走回地下室。",
			"> 486的屏幕亮着。",
			"> 你关过它。它又亮了。",
			"> CIPHER.EXE的光标在闪。右上角的叉亮了。",
			"> 你看着那个叉。站了很久。",
			"> 然后你走过去。",
		]
		for line in sacred_lines:
			if _cg_skipped:
				break
			if line.is_empty():
				cg_label.append_text("\n")
				await get_tree().create_timer(0.8).timeout
			else:
				SoundManager.play_text_line()
				var is_highlight = line == "> 然后你走过去。"
				if is_highlight:
					cg_label.append_text("[color=#ffe680]%s[/color]\n" % line)
				else:
					cg_label.append_text("[color=#aaaabb]%s[/color]\n" % line)
				var wait_time = 1.8 if line.length() > 20 else 1.2
				await get_tree().create_timer(wait_time).timeout
		# 神圣停顿
		if not _cg_skipped:
			await get_tree().create_timer(2.0).timeout
		# 交互式关闭按钮 — 带脉冲发光
		if not _cg_skipped:
			var close_btn = Button.new()
			close_btn.text = "×  关闭 CIPHER.EXE  ×"
			close_btn.set_anchors_preset(Control.PRESET_CENTER)
			close_btn.offset_left = -140
			close_btn.offset_right = 140
			close_btn.offset_top = -24
			close_btn.offset_bottom = 28
			close_btn.add_theme_font_size_override("font_size", 17)
			close_btn.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
			close_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.9, 0.55))
			close_btn.add_theme_color_override("font_pressed_color", Color(0.85, 0.55, 0.15))
			close_btn.z_index = 310
			cg_overlay.add_child(close_btn)
			# 脉冲发光
			var pulse_tween = create_tween()
			pulse_tween.set_loops()
			pulse_tween.tween_property(close_btn, "modulate:a", 0.55, 0.9)
			pulse_tween.tween_property(close_btn, "modulate:a", 1.0, 0.9)
			# 等待玩家点击
			var close_clicked = false
			close_btn.pressed.connect(func(): close_clicked = true)
			while not close_clicked and not _cg_skipped:
				await get_tree().create_timer(0.1).timeout
			# 点击后：停止脉冲，播放关机音，按钮淡出
			if is_instance_valid(pulse_tween):
				pulse_tween.kill()
			if is_instance_valid(close_btn):
				SoundManager.play_power_off()
				var fade_tween = create_tween()
				fade_tween.tween_property(close_btn, "modulate:a", 0.0, 0.6)
				await fade_tween.finished
				close_btn.queue_free()
			# 神圣沉默 — 关闭后的寂静
			if not _cg_skipped:
				cg_label.append_text("\n[color=#aaaabb]> CIPHER.EXE 已关闭。[/color]\n")
				await get_tree().create_timer(3.0).timeout

	# ── Phase 3: CRT关机动画 → 切换到B1文本层 ──
	if not _cg_skipped:
		skip_btn.visible = false
		# CRT关机效果
		var flash = ColorRect.new()
		flash.color = Color(1, 1, 1, 0.0)
		flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flash.z_index = 400
		cg_overlay.add_child(flash)
		var crt_line = ColorRect.new()
		crt_line.color = Color(1.0, 0.78, 0.35, 1.0)
		crt_line.set_anchors_preset(Control.PRESET_CENTER)
		crt_line.offset_left = -512
		crt_line.offset_right = 512
		crt_line.offset_top = -384
		crt_line.offset_bottom = 384
		crt_line.z_index = 399
		crt_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cg_overlay.add_child(crt_line)
		var black_screen = ColorRect.new()
		black_screen.color = Color(0, 0, 0, 0.0)
		black_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
		black_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		black_screen.z_index = 401
		cg_overlay.add_child(black_screen)
		var pw = create_tween()
		pw.tween_property(flash, "color:a", 1.0, 0.05)
		pw.tween_property(flash, "color:a", 0.0, 0.05)
		pw.tween_property(crt_line, "offset_top", -1, 0.4)
		pw.parallel().tween_property(crt_line, "offset_bottom", 1, 0.4)
		pw.tween_property(crt_line, "color:a", 0.0, 0.15)
		pw.parallel().tween_property(black_screen, "color:a", 1.0, 0.15)
		await pw.finished
		flash.queue_free()
		crt_line.queue_free()
		cg_label.visible = false
		skip_btn.visible = true
		# B1文本层
		var b1_label = RichTextLabel.new()
		b1_label.bbcode_enabled = true
		b1_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		b1_label.offset_left = 60
		b1_label.offset_top = 60
		b1_label.offset_right = -60
		b1_label.offset_bottom = -100
		b1_label.add_theme_color_override("default_color", Color(1.0, 0.78, 0.35))
		b1_label.add_theme_font_size_override("normal_font_size", 16)
		b1_label.scroll_following = true
		b1_label.add_theme_constant_override("margin_top", 6)
		b1_label.add_theme_constant_override("margin_left", 4)
		b1_label.add_theme_constant_override("margin_right", 4)
		b1_label.add_theme_constant_override("margin_bottom", 4)
		_c_label_setup(b1_label)
		b1_label.z_index = 410
		cg_overlay.add_child(b1_label)
		current_label = b1_label

	# ── Phase 4: 前往B1 ──
	if not _cg_skipped:
		var b1_lines: Array[String] = [
			"> 屏幕暗了。风扇停了。嗡嗡声消失了。",
			"> 安静。",
			"> 你从未听过这种安静。整个游戏，486的风扇一直在响。",
			"> 现在什么都没有了。",
			"",
			"> 你站起来。走廊很暗。应急灯发出微弱的光。",
			"> 你的脚步声在空楼里回响。",
			"> 你走向楼梯。向上。",
			"> 数据流构成的背影缓缓向上走楼梯。从B2到B1。",
			"> 你的身体在黑暗中发出微光。像素化的光。你由数据构成。你一直由数据构成。",
			"",
			"> B1。前往。",
			"",
			"> 楼梯尽头是一扇门。金属的。没有编号。",
			"> 门上刻着一行字：B1。",
			"> 门已经解锁了。你不需要钥匙。不需要密码。不需要碎片。",
			"> 你打破了循环。门为你打开了。",
			"",
			"> 你站在门前。站了很久。",
			"> 空气从门缝里渗出来。冷的。干的。旧纸和金属锈的味道。",
			"> 和B2一样。和所有档案室一样。",
			"> 你不知道门后面是什么。",
			"> 你推开了门。",
		]
		for line in b1_lines:
			if _cg_skipped:
				break
			if line.is_empty():
				current_label.append_text("\n")
				await get_tree().create_timer(0.5).timeout
			else:
				SoundManager.play_text_line()
				current_label.append_text("[color=#aaaabb]%s[/color]\n" % line)
				var w = 1.5 if line.length() > 25 else 1.0
				await get_tree().create_timer(w).timeout

	# ── Phase 5: 六个省略号逐个打出 ──
	if not _cg_skipped:
		current_label.append_text("\n")
		await get_tree().create_timer(2.0).timeout
		var dots = ""
		for i in range(6):
			if _cg_skipped:
				break
			dots += "·"
			SoundManager.play_text_line()
			current_label.append_text("[color=#ffe680]  %s[/color]\n" % dots)
			await get_tree().create_timer(0.9).timeout
		if not _cg_skipped:
			current_label.append_text("\n")
			await get_tree().create_timer(1.5).timeout

	# ── Phase 6: 电脑开机 + b1.doc ──
	if not _cg_skipped:
		SoundManager.play_text_line()
		current_label.append_text("[color=#aaaabb]> 门后面是一间房间。比你想的小。[/color]\n")
		await get_tree().create_timer(1.2).timeout
		SoundManager.play_text_line()
		current_label.append_text("[color=#aaaabb]> 一张桌子。一把椅子。桌上一台电脑。[/color]\n")
		await get_tree().create_timer(1.2).timeout
		SoundManager.play_text_line()
		current_label.append_text("[color=#aaaabb]> 不是486。更旧。外壳发黄。屏幕是黑的。[/color]\n")
		await get_tree().create_timer(1.5).timeout
		SoundManager.play_text_line()
		current_label.append_text("[color=#aaaabb]> 你走过去。你的手碰到键盘的瞬间——[/color]\n")
		await get_tree().create_timer(1.0).timeout
		SoundManager.play_crack()
		current_label.append_text("[color=#88ff88]> 屏幕亮了。[/color]\n")
		await get_tree().create_timer(1.5).timeout
		# DOS开机 + b1.doc内容
		var boot_lines: Array[String] = [
			"C:\\> type b1.doc",
			"",
			"\"你以为你打破了循环。\"",
			"\"但你有没有想过——\"",
			"\"是谁让你走到B1的？\"",
			"\"是谁让你推开了这扇门？\"",
			"\"是谁让你坐在了这台电脑前？\"",
			"\"你。每次都是你。\"",
			"\"但'你'是谁决定的？\"",
		]
		for line in boot_lines:
			if _cg_skipped:
				break
			if line.is_empty():
				current_label.append_text("\n")
				await get_tree().create_timer(0.5).timeout
			else:
				SoundManager.play_text_line()
				current_label.append_text("[color=#88cc88]%s[/color]\n" % line)
				await get_tree().create_timer(1.2).timeout

	# ── Phase 7: 笑脸 ──
	if not _cg_skipped:
		await get_tree().create_timer(1.5).timeout
		SoundManager.play_success()
		current_label.append_text("\n[color=#ffe680]     .-------.[/color]\n")
		await get_tree().create_timer(0.3).timeout
		current_label.append_text("[color=#ffe680]    |  o   o  |[/color]\n")
		await get_tree().create_timer(0.3).timeout
		current_label.append_text("[color=#ffe680]    |    _    |[/color]\n")
		await get_tree().create_timer(0.3).timeout
		current_label.append_text("[color=#ffe680]    |   \\_/   |[/color]\n")
		await get_tree().create_timer(0.3).timeout
		current_label.append_text("[color=#ffe680]     '-------'[/color]\n")
		await get_tree().create_timer(2.5).timeout
		# 最终反思
		var reflect_lines: Array[String] = [
			"",
			"> 屏幕上的笑脸盯着你。",
			"> 它在笑。你不知道它在笑什么。",
			"> 你不知道它笑了多久。",
			"> 也许从1997年就开始了。",
			"> 也许从你第一次走进档案馆就开始了。",
			"> 你打破了循环。但你还在档案馆里。",
			"> 你一直在档案馆里。",
			"> 你将一直在档案馆里。",
		]
		for line in reflect_lines:
			if _cg_skipped:
				break
			if line.is_empty():
				current_label.append_text("\n")
				await get_tree().create_timer(0.5).timeout
			else:
				SoundManager.play_text_line()
				current_label.append_text("[color=#aaaabb]%s[/color]\n" % line)
				await get_tree().create_timer(1.5).timeout

	# ── Phase 8: 结局卡 ──
	if not _cg_skipped:
		current_label.append_text("\n\n")
		await get_tree().create_timer(2.0).timeout
	current_label.append_text("\n[color=#88ff88]          [ 密信档案 — NG+结局：打破循环 ][/color]\n")
	current_label.append_text("[color=#88ff88]          [ B1层 — 待续 ][/color]\n")
	# 未看彩蛋时添加提示
	if not GameState.easter_egg_seen:
		current_label.append_text("\n[color=#888888]          你还没给ME写过信。在写信页面输入ADYTUM。[/color]\n")

	skip_btn.visible = false
	# 返回按钮
	var return_btn = Button.new()
	return_btn.text = "返回主菜单"
	return_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	return_btn.offset_left = -140
	return_btn.offset_top = -50
	return_btn.offset_right = -20
	return_btn.offset_bottom = -20
	return_btn.add_theme_font_size_override("font_size", 14)
	return_btn.z_index = 310
	return_btn.pressed.connect(func():
		SoundManager.play_click()
		SoundManager.play_ambient_stop()
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	cg_overlay.add_child(return_btn)


## 彩蛋结局（隐藏）
func _start_easter_egg_cg() -> void:
	GameState.mark_ending_seen("easter_egg")
	SoundManager.stop_bgm_instant()
	SoundManager.play_modem()
	SoundManager.play_ambient_stop()
	var lines = easter_egg_lines.duplicate()
	# 如果已经看过真结局，在彩蛋末尾添加B1线索
	if GameState.true_ending_seen:
		lines.insert(lines.size() - 3, "")
		lines.insert(lines.size() - 3, "> ME: 还有一件事。")
		lines.insert(lines.size() - 3, "> ME: B1层。你还没去过。")
		lines.insert(lines.size() - 3, "> ME: 埃里克找了三年，没找到钥匙。")
		lines.insert(lines.size() - 3, "> ME: 钥匙在时间里。两个素数年。")
	_play_easter_egg_cg(lines)


## 真结局CG播放器（V23增强：黑屏淡入/关键行高亮/背景缓缩/结尾沉默）
func _play_true_ending_cg(lines: Array[String]) -> void:
	_cg_skipped = false
	Steamworks.unlock_achievement(Steamworks.ACH_TRUE_ENDING)
	# a) 全屏黑屏淡入（3秒）：从明到暗的过渡
	var black_fade = ColorRect.new()
	black_fade.color = Color(0, 0, 0, 0)
	black_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	black_fade.z_index = 400
	black_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black_fade)
	var black_tween = create_tween()
	black_tween.tween_property(black_fade, "color:a", 1.0, 3.0)
	await black_tween.finished

	# 创建CG黑色背景
	var cg_bg = ColorRect.new()
	cg_bg.color = Color(0.02, 0.02, 0.02, 1)
	cg_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cg_overlay.add_child(cg_bg)
	# 结局插图
	var ending_tex = load("res://assets/images/ending_true.jpg")
	if ending_tex:
		var ending_rect = TextureRect.new()
		ending_rect.texture = ending_tex
		ending_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		ending_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		ending_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ending_rect.modulate = Color(0.4, 0.4, 0.4, 0.6)
		ending_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cg_bg.add_child(ending_rect)
	# d) 背景缓慢缩放 1.0 -> 1.05，持续整个CG时长
	var vp_size = get_viewport().get_visible_rect().size
	cg_bg.pivot_offset = Vector2(vp_size.x * 0.5, vp_size.y * 0.5)
	var zoom_duration = max(20.0, float(lines.size()) * 0.8)
	var zoom_tween = create_tween()
	zoom_tween.tween_property(cg_bg, "scale", Vector2(1.05, 1.05), zoom_duration)

	# 创建文本标签
	var cg_label = RichTextLabel.new()
	cg_label.bbcode_enabled = true
	cg_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	cg_label.offset_left = 60
	cg_label.offset_top = 60
	cg_label.offset_right = -60
	cg_label.offset_bottom = -100
	cg_label.add_theme_color_override("default_color", Color(1.0, 0.78, 0.35))
	cg_label.add_theme_font_size_override("normal_font_size", 16)
	cg_label.scroll_following = true
	cg_label.add_theme_constant_override("margin_top", 6)
	cg_label.add_theme_constant_override("margin_left", 4)
	cg_label.add_theme_constant_override("margin_right", 4)
	cg_label.add_theme_constant_override("margin_bottom", 4)
	_c_label_setup(cg_label)
	cg_overlay.add_child(cg_label)

	# 跳过按钮
	var skip_btn = Button.new()
	skip_btn.text = "跳过 ▶▶"
	skip_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_btn.offset_left = -120
	skip_btn.offset_top = -50
	skip_btn.offset_right = -20
	skip_btn.offset_bottom = -20
	skip_btn.add_theme_font_size_override("font_size", 14)
	skip_btn.z_index = 310
	if not skip_btn.pressed.is_connected(_on_cg_skip):
		skip_btn.pressed.connect(_on_cg_skip)
	cg_overlay.add_child(skip_btn)

	cg_overlay.visible = true
	cg_overlay.z_index = 300
	cg_overlay.modulate.a = 1.0
	# 移除黑屏（CG背景已为深色，过渡无缝）
	black_fade.queue_free()

	# b) 关键行关键词：高亮 + 音效 + 额外停顿
	var key_keywords = ["ADYTUM", "1997", "你又忘了"]
	# 逐行显示CG文本
	for line in lines:
		if _cg_skipped:
			break
		var is_key := false
		if not line.is_empty():
			for kw in key_keywords:
				if line.find(kw) != -1:
					is_key = true
					break
		if line.is_empty():
			cg_label.append_text("\n")
			await get_tree().create_timer(0.6).timeout
			continue
		SoundManager.play_text_line()
		if is_key:
			# 关键行：更亮琥珀色 Color(1.0,0.9,0.5)=#ffe680 + 总间隔1.1秒
			cg_label.append_text("[color=#ffe680]%s[/color]\n" % line)
			await get_tree().create_timer(1.1).timeout
		elif line.begins_with("["):
			cg_label.append_text("\n[color=#88ff88]%s[/color]\n" % line)
			await get_tree().create_timer(0.6).timeout
		else:
			cg_label.append_text("[color=#aaaabb]%s[/color]\n" % line)
			await get_tree().create_timer(0.6).timeout

	# 跳过时立即显示全部文本
	if _cg_skipped:
		cg_label.text = ""
		for line in lines:
			if line.is_empty():
				cg_label.append_text("\n")
			elif line.begins_with("["):
				cg_label.append_text("\n[color=#88ff88]%s[/color]\n" % line)
			else:
				cg_label.append_text("[color=#aaaabb]%s[/color]\n" % line)

	skip_btn.visible = false
	# c) 3秒沉默停顿（只有CRT环境音），然后显示返回按钮
	if not _cg_skipped:
		await get_tree().create_timer(3.0).timeout
	# 显示返回按钮
	var return_btn = Button.new()
	return_btn.text = "返回主菜单"
	return_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	return_btn.offset_left = -140
	return_btn.offset_top = -50
	return_btn.offset_right = -20
	return_btn.offset_bottom = -20
	return_btn.add_theme_font_size_override("font_size", 14)
	return_btn.z_index = 310
	return_btn.pressed.connect(func():
		SoundManager.play_click()
		SoundManager.play_ambient_stop()
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	cg_overlay.add_child(return_btn)


## 彩蛋结局CG播放器（V23增强：ME行节奏/揭示行闪烁/告别行慢节奏+沉默）
func _play_easter_egg_cg(lines: Array[String]) -> void:
	_cg_skipped = false
	Steamworks.unlock_achievement(Steamworks.ACH_EASTER_EGG)
	# 创建黑色背景
	var cg_bg = ColorRect.new()
	cg_bg.color = Color(0.02, 0.02, 0.02, 1)
	cg_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cg_overlay.add_child(cg_bg)
	# 结局插图
	var ending_tex = load("res://assets/images/ending_easter.jpg")
	if ending_tex:
		var ending_rect = TextureRect.new()
		ending_rect.texture = ending_tex
		ending_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		ending_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		ending_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ending_rect.modulate = Color(0.4, 0.4, 0.4, 0.6)
		ending_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cg_bg.add_child(ending_rect)

	# 创建文本标签
	var cg_label = RichTextLabel.new()
	cg_label.bbcode_enabled = true
	cg_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	cg_label.offset_left = 60
	cg_label.offset_top = 60
	cg_label.offset_right = -60
	cg_label.offset_bottom = -100
	cg_label.add_theme_color_override("default_color", Color(1.0, 0.78, 0.35))
	cg_label.add_theme_font_size_override("normal_font_size", 16)
	cg_label.scroll_following = true
	cg_label.add_theme_constant_override("margin_top", 6)
	cg_label.add_theme_constant_override("margin_left", 4)
	cg_label.add_theme_constant_override("margin_right", 4)
	cg_label.add_theme_constant_override("margin_bottom", 4)
	_c_label_setup(cg_label)
	cg_overlay.add_child(cg_label)

	# 跳过按钮
	var skip_btn = Button.new()
	skip_btn.text = "跳过 ▶▶"
	skip_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_btn.offset_left = -120
	skip_btn.offset_top = -50
	skip_btn.offset_right = -20
	skip_btn.offset_bottom = -20
	skip_btn.add_theme_font_size_override("font_size", 14)
	skip_btn.z_index = 310
	if not skip_btn.pressed.is_connected(_on_cg_skip):
		skip_btn.pressed.connect(_on_cg_skip)
	cg_overlay.add_child(skip_btn)

	cg_overlay.visible = true
	cg_overlay.z_index = 300
	cg_overlay.modulate.a = 0.0
	var fade_in = create_tween()
	fade_in.tween_property(cg_overlay, "modulate:a", 1.0, 3.0)
	await fade_in.finished

	# b) 揭示身份关键词：触发CRT闪烁
	var flicker_keywords = ["CTL-004", "第四个周期", "埃里克·诺伊曼", "林"]
	# c) 告别三行：1.5秒间隔
	var farewell_lines = [
		"> ME: 再见，E.N。",
		"> ME: 再见，林。",
		"> ME: 再见，我自己。",
	]

	# 逐行显示CG文本
	for line in lines:
		if _cg_skipped:
			break
		var is_flicker := false
		if not line.is_empty():
			for kw in flicker_keywords:
				if line.find(kw) != -1:
					is_flicker = true
					break
		var is_farewell := false
		for fl in farewell_lines:
			if line == fl:
				is_farewell = true
				break
		if line.is_empty():
			cg_label.append_text("\n")
			await get_tree().create_timer(0.6).timeout
			continue
		SoundManager.play_text_line()
		# 行着色（保持原逻辑）
		if line.begins_with("> ME:"):
			cg_label.append_text("[color=#ffcc88]%s[/color]\n" % line)
		elif line.begins_with("["):
			cg_label.append_text("\n[color=#88ff88]%s[/color]\n" % line)
		else:
			cg_label.append_text("[color=#aaaabb]%s[/color]\n" % line)
		# b) 揭示行：CRT闪烁一下
		if is_flicker and cipher_app.has_signal("crt_flicker_requested"):
			cipher_app.crt_flicker_requested.emit()
		# a/c) 间隔：告别行1.5秒 / ME行0.9秒 / 普通行0.6秒
		if is_farewell:
			await get_tree().create_timer(1.5).timeout
		elif line.begins_with("> ME:"):
			await get_tree().create_timer(0.9).timeout
		else:
			await get_tree().create_timer(0.6).timeout

	# 跳过时立即显示全部文本
	if _cg_skipped:
		cg_label.text = ""
		for line in lines:
			if line.is_empty():
				cg_label.append_text("\n")
			elif line.begins_with("> ME:"):
				cg_label.append_text("[color=#ffcc88]%s[/color]\n" % line)
			elif line.begins_with("["):
				cg_label.append_text("\n[color=#88ff88]%s[/color]\n" % line)
			else:
				cg_label.append_text("[color=#aaaabb]%s[/color]\n" % line)

	skip_btn.visible = false
	# c) 5秒沉默，然后显示返回按钮
	if not _cg_skipped:
		await get_tree().create_timer(5.0).timeout
	# 显示返回按钮
	var return_btn = Button.new()
	return_btn.text = "返回主菜单"
	return_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	return_btn.offset_left = -140
	return_btn.offset_top = -50
	return_btn.offset_right = -20
	return_btn.offset_bottom = -20
	return_btn.add_theme_font_size_override("font_size", 14)
	return_btn.z_index = 310
	return_btn.pressed.connect(func():
		SoundManager.play_click()
		SoundManager.play_ambient_stop()
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	cg_overlay.add_child(return_btn)


## CG动画播放器（通用，支持跳过）
func _play_cg_sequence(lines: Array[String]) -> void:
	_cg_skipped = false
	# 创建黑色背景
	var cg_bg = ColorRect.new()
	cg_bg.color = Color(0.02, 0.02, 0.02, 1)
	cg_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	cg_overlay.add_child(cg_bg)

	# 创建文本标签
	var cg_label = RichTextLabel.new()
	cg_label.bbcode_enabled = true
	cg_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	cg_label.offset_left = 60
	cg_label.offset_top = 60
	cg_label.offset_right = -60
	cg_label.offset_bottom = -100
	cg_label.add_theme_color_override("default_color", Color(1.0, 0.78, 0.35))
	cg_label.add_theme_font_size_override("normal_font_size", 16)
	cg_label.scroll_following = true
	cg_label.add_theme_constant_override("margin_top", 6)
	cg_label.add_theme_constant_override("margin_left", 4)
	cg_label.add_theme_constant_override("margin_right", 4)
	cg_label.add_theme_constant_override("margin_bottom", 4)
	_c_label_setup(cg_label)
	cg_overlay.add_child(cg_label)

	# 跳过按钮
	var skip_btn = Button.new()
	skip_btn.text = "跳过 ▶▶"
	skip_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_btn.offset_left = -120
	skip_btn.offset_top = -50
	skip_btn.offset_right = -20
	skip_btn.offset_bottom = -20
	skip_btn.add_theme_font_size_override("font_size", 14)
	skip_btn.z_index = 310
	if not skip_btn.pressed.is_connected(_on_cg_skip):
		skip_btn.pressed.connect(_on_cg_skip)
	cg_overlay.add_child(skip_btn)

	cg_overlay.visible = true
	cg_overlay.z_index = 300
	cg_overlay.modulate.a = 0.0
	var fade_in = create_tween()
	fade_in.tween_property(cg_overlay, "modulate:a", 1.0, 3.0)
	await fade_in.finished

	# 逐行显示CG文本
	for line in lines:
		if _cg_skipped:
			break
		if not line.is_empty():
			SoundManager.play_text_line()
		if line.is_empty():
			cg_label.append_text("\n")
		elif line.begins_with("> ME:"):
			cg_label.append_text("[color=#ffcc88]%s[/color]\n" % line)
		elif line.begins_with("["):
			cg_label.append_text("\n[color=#88ff88]%s[/color]\n" % line)
		else:
			cg_label.append_text("[color=#aaaabb]%s[/color]\n" % line)
		# 根据行长度调整等待时间
		var wait = 1.2 if line.length() > 20 else 0.8
		if line.begins_with("> ME:"):
			wait = 2.0
		await get_tree().create_timer(wait).timeout

	# 如果跳过了，立即显示全部文本
	if _cg_skipped:
		cg_label.text = ""
		for line in lines:
			if line.is_empty():
				cg_label.append_text("\n")
			elif line.begins_with("> ME:"):
				cg_label.append_text("[color=#ffcc88]%s[/color]\n" % line)
			elif line.begins_with("["):
				cg_label.append_text("\n[color=#88ff88]%s[/color]\n" % line)
			else:
				cg_label.append_text("[color=#aaaabb]%s[/color]\n" % line)

	skip_btn.visible = false
	# 显示返回按钮（玩家可自行决定何时离开）
	var return_btn = Button.new()
	return_btn.text = "返回主菜单"
	return_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	return_btn.offset_left = -140
	return_btn.offset_top = -50
	return_btn.offset_right = -20
	return_btn.offset_bottom = -20
	return_btn.add_theme_font_size_override("font_size", 14)
	return_btn.z_index = 310
	return_btn.pressed.connect(func():
		SoundManager.play_click()
		SoundManager.play_ambient_stop()
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	cg_overlay.add_child(return_btn)


func _on_cg_skip() -> void:
	SoundManager.play_click()
	_cg_skipped = true


## WW隐藏彩蛋演出


## 成就解锁通知


## 传说碎片发现通知
func _show_lore_notification(_id: String, title: String, _text: String) -> void:
	var notif = Panel.new()
	notif.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	notif.offset_left = -320
	notif.offset_top = 70
	notif.offset_right = -12
	notif.offset_bottom = 122
	notif.z_index = 250
	notif.modulate.a = 0.0
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.08, 0.95)
	style.border_color = Color(0.6, 0.8, 1.0)
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	notif.add_theme_stylebox_override("panel", style)
	add_child(notif)
	var label = Label.new()
	var count = LoreSystem.get_found_count() if LoreSystem else 0
	var total = LoreSystem.get_total_count() if LoreSystem else 0
	label.text = "📜 %s  (%d/%d)" % [title, count, total]
	label.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	label.add_theme_font_size_override("font_size", 13)
	notif.add_child(label)
	SoundManager.play_text_line()
	var slide_in = create_tween()
	slide_in.tween_property(notif, "modulate:a", 1.0, 0.3)
	slide_in.tween_interval(4.0)
	slide_in.tween_property(notif, "modulate:a", 0.0, 0.5)
	slide_in.tween_callback(notif.queue_free)


## 成就解锁通知
func _show_achievement_notification(api_name: String) -> void:
	var ach_names = {
		Steamworks.ACH_TRUE_ENDING: "真结局 — 通关",
		Steamworks.ACH_EASTER_EGG: "隐藏结局 — ADYTUM",
		Steamworks.ACH_B1_UNLOCK: "B1圣殿之钥",
		Steamworks.ACH_WW_HIDDEN: "???",
	}
	var display_name = ach_names.get(api_name, api_name)
	var notif = Panel.new()
	notif.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	notif.offset_left = -280
	notif.offset_top = 8
	notif.offset_right = -12
	notif.offset_bottom = 60
	notif.z_index = 250
	notif.modulate.a = 0.0
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.03, 0.95)
	style.border_color = Color(1.0, 0.78, 0.35)
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	notif.add_theme_stylebox_override("panel", style)
	add_child(notif)
	var label = Label.new()
	label.text = "🏆 " + display_name
	label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
	label.add_theme_font_size_override("font_size", 14)
	notif.add_child(label)
	# 滑入动画
	var slide_in = create_tween()
	slide_in.tween_property(notif, "modulate:a", 1.0, 0.3)
	slide_in.tween_interval(3.5)
	slide_in.tween_property(notif, "modulate:a", 0.0, 0.5)
	slide_in.tween_callback(notif.queue_free)


## 上下文帮助系统（按H触发）
func _show_context_hint() -> void:
	var hint = ""
	if not cipher_app:
		return
	var chapter = GameState.current_chapter
	if cipher_app.current_tool_id.is_empty() and not cipher_app.chapter_decrypted:
		hint = "选择一个解密工具开始"
	elif not cipher_app.chapter_decrypted:
		match cipher_app.current_tool_id:
			"caesar_wheel":
				hint = "输入移位量（1-25），点击解密"
			"frequency":
				hint = "直接点解密查看频率分析结果"
			"vigenere":
				hint = "先用频率分析找密钥长度，再输入密钥"
			"enigma":
				hint = "输入三个小写字母作为转子起始位置"
			"kerberos":
				hint = "命令格式：缩写-动作"
			"rsa_browser":
				hint = "输入一个数开始搜索，N的平方根附近"
			"shamir":
				hint = "输入六块碎片的数值，逗号分隔"
			_:
				hint = "查看档案室中的线索"
	elif cipher_app.chapter_decrypted and not cipher_app.letter_sent:
		hint = "切换到写信标签，写一封信继续"
	elif cipher_app.letter_sent and chapter < 6:
		hint = "点击▼继续下一章"
	elif chapter == 6:
		hint = "最终章。所有工具已解锁。"
	else:
		hint = "探索档案室寻找线索"
	if not hint.is_empty():
		_flash_status_bar("C:\\ADYTUM> [H] %s" % hint)
		SoundManager.play_text_line()


func _play_ww_easter_egg() -> void:
	Steamworks.unlock_achievement(Steamworks.ACH_WW_HIDDEN)
	# 停止BGM和环境音
	SoundManager.stop_bgm_instant()
	SoundManager.play_ambient_stop()
	# CRT全屏故障
	var mat: ShaderMaterial = null
	if crt_overlay and crt_overlay.material:
		mat = crt_overlay.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("flicker", 0.15)
		mat.set_shader_parameter("scanline_strength", 0.8)
		mat.set_shader_parameter("glitch_intensity", 1.0)
		mat.set_shader_parameter("static_noise", 0.3)
	# 白闪
	var flash = ColorRect.new()
	flash.color = Color.WHITE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.z_index = 200
	flash.modulate.a = 0.0
	add_child(flash)
	var flash_tween = create_tween()
	flash_tween.tween_property(flash, "modulate:a", 1.0, 0.15)
	await flash_tween.finished
	# 黑屏覆盖
	var black = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.z_index = 199
	black.modulate.a = 0.0
	add_child(black)
	var black_tween = create_tween()
	black_tween.tween_property(black, "modulate:a", 1.0, 0.5)
	await black_tween.finished
	# 移除白闪
	flash.queue_free()
	# 播放彩蛋音效
	SoundManager.play_ww_secret()
	# 显示文字
	var label = Label.new()
	label.text = "鸣潮往复"
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.offset_left = -200
	label.offset_top = -80
	label.offset_right = 200
	label.offset_bottom = -20
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
	label.add_theme_font_size_override("font_size", 36)
	label.modulate.a = 0.0
	black.add_child(label)
	var label_tween = create_tween()
	label_tween.tween_property(label, "modulate:a", 1.0, 2.0)
	await label_tween.finished
	# 第二行
	var label2 = Label.new()
	label2.text = "文明不屈"
	label2.set_anchors_preset(Control.PRESET_CENTER)
	label2.offset_left = -200
	label2.offset_top = -10
	label2.offset_right = 200
	label2.offset_bottom = 50
	label2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label2.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
	label2.add_theme_font_size_override("font_size", 36)
	label2.modulate.a = 0.0
	black.add_child(label2)
	var label2_tween = create_tween()
	label2_tween.tween_property(label2, "modulate:a", 1.0, 2.0)
	await label2_tween.finished
	# 停留5秒
	await get_tree().create_timer(5.0).timeout
	# 淡出
	var fade_tween = create_tween()
	fade_tween.tween_property(label, "modulate:a", 0.0, 2.0)
	fade_tween.parallel().tween_property(label2, "modulate:a", 0.0, 2.0)
	fade_tween.parallel().tween_property(black, "modulate:a", 0.0, 2.5)
	await fade_tween.finished
	# 恢复CRT
	if mat:
		var settings_intensity = 1
		if SettingsSystem:
			settings_intensity = SettingsSystem.crt_intensity
		match settings_intensity:
			0:
				mat.set_shader_parameter("flicker", 0.0)
				mat.set_shader_parameter("scanline_strength", 0.0)
				mat.set_shader_parameter("glitch_intensity", 0.0)
				mat.set_shader_parameter("static_noise", 0.0)
			1:
				mat.set_shader_parameter("flicker", 0.015)
				mat.set_shader_parameter("scanline_strength", 0.25)
				mat.set_shader_parameter("glitch_intensity", 0.15)
				mat.set_shader_parameter("static_noise", 0.03)
			2:
				mat.set_shader_parameter("flicker", 0.03)
				mat.set_shader_parameter("scanline_strength", 0.4)
				mat.set_shader_parameter("glitch_intensity", 0.3)
				mat.set_shader_parameter("static_noise", 0.06)
	# 恢复环境音
	SoundManager.play_ambient_start()
	if GameState.current_chapter >= 1 and GameState.current_chapter <= 6:
		SoundManager.play_bgm(GameState.current_chapter)
	# 清理
	label.queue_free()
	label2.queue_free()
	black.queue_free()


func _c_label_setup(label: RichTextLabel) -> void:
	# 加载系统字体
	var sys_font = _load_system_mono_font()
	if sys_font:
		label.add_theme_font_override("normal_font", sys_font)
		label.add_theme_font_override("mono_font", sys_font)


var _notify_queue: Array[Dictionary] = []
var _notify_active: bool = false

func _on_tool_unlocked(tool_id: String) -> void:
	var display_name = _get_tool_display_name(tool_id)
	_enqueue_notification("新工具已挂载", display_name)
	if status_bar:
		status_bar.text = "C:\\ADYTUM> " + display_name + " 已挂载"


func _on_fragment_collected(fragment_id: int) -> void:
	_enqueue_notification("档案碎片已收集", "碎片 %d / 6" % fragment_id)


## 章节变更时更新状态栏进度指示
func _on_desktop_chapter_changed(_chapter: int) -> void:
	if status_bar:
		status_bar.text = _get_status_default()


func _get_tool_display_name(tool_id: String) -> String:
	var names = {
		"caesar_wheel": "字母转盘",
		"frequency": "频率统计",
		"vigenere": "维吉尼亚解密",
		"enigma": "Enigma模拟器",
		"kerberos": "Kerberos终端",
		"rsa_browser": "密钥空间浏览器",
		"shamir": "SHAMIR.EXE",
	}
	return names.get(tool_id, tool_id)


func _enqueue_notification(title: String, body: String) -> void:
	_notify_queue.append({"title": title, "body": body})
	SoundManager.play_notify()
	if not _notify_active:
		_process_notification_queue()


func _process_notification_queue() -> void:
	if _notify_queue.is_empty():
		_notify_active = false
		return
	_notify_active = true
	var notif = _notify_queue.pop_front()
	_show_notification(notif["title"], notif["body"])


func _show_notification(title: String, body: String) -> void:
	var notif_panel = Panel.new()
	notif_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	notif_panel.offset_left = -260
	notif_panel.offset_top = 40
	notif_panel.offset_right = -12
	notif_panel.offset_bottom = 95
	notif_panel.z_index = 180
	notif_panel.modulate.a = 0.0
	notif_panel.add_theme_stylebox_override("panel", _make_dos_panel_style())
	add_child(notif_panel)

	var title_label = Label.new()
	title_label.text = " " + title
	title_label.position = Vector2(6, 4)
	title_label.size = Vector2(240, 20)
	title_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
	title_label.add_theme_font_size_override("font_size", 13)
	notif_panel.add_child(title_label)

	var body_label = Label.new()
	body_label.text = " " + body
	body_label.position = Vector2(6, 26)
	body_label.size = Vector2(240, 20)
	body_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	body_label.add_theme_font_size_override("font_size", 14)
	notif_panel.add_child(body_label)

	# 滑入动画
	var slide_in = create_tween()
	slide_in.tween_property(notif_panel, "modulate:a", 1.0, 0.2)
	slide_in.tween_interval(2.5)
	slide_in.tween_property(notif_panel, "modulate:a", 0.0, 0.4)
	slide_in.tween_callback(notif_panel.queue_free)
	slide_in.tween_callback(_process_notification_queue)


## 档案探索器
func _on_archive_requested() -> void:
	_play_archive_wipe(false)
	archive_explorer.visible = true
	archive_explorer.z_index = 50


func _on_archive_closed() -> void:
	_play_archive_wipe(true)
	archive_explorer.visible = false


## 收到ME的回信 — 右下角弹出邮件通知
func _on_mail_received(encrypted_content: String) -> void:
	mail_content = encrypted_content
	mail_popup.visible = true
	mail_header.text = "新邮件 — 发件人: ME"
	mail_body.text = "[color=yellow]%s[/color]" % encrypted_content
	mail_button.visible = true
	if status_bar:
		status_bar.text = "C:\\ADYTUM> 收到新邮件 — 发件人: ME"


## 关闭邮件弹窗（邮件仍在，可点"新邮件"重新打开）
func _on_mail_close() -> void:
	SoundManager.play_click()
	mail_popup.visible = false
	if status_bar:
		status_bar.text = "C:\\ADYTUM> 新邮件未读"


## 点击"解密" — 将邮件内容加载到CIPHER.EXE解密界面
func _on_mail_decrypt() -> void:
	SoundManager.play_click()
	mail_popup.visible = false
	mail_button.visible = false
	cipher_app.visible = true
	cipher_app.call("load_mail_content", mail_content)
	if status_bar:
		status_bar.text = _get_status_default()


## 点击"新邮件"按钮重新打开弹窗
func _on_mail_button_pressed() -> void:
	SoundManager.play_click()
	mail_popup.visible = true


var active_window: Control = null


func activate_window(window: Control) -> void:
	if active_window and active_window != window:
		active_window.z_index = 0
	active_window = window
	window.z_index = 10

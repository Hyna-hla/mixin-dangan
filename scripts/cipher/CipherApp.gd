extends Control
## CIPHER.EXE 主程序
## 解密 + 写信双标签页，章节流程集成

signal tool_selected(tool_id: String)
signal chapter_completed(chapter: int)
signal final_easter_egg_triggered()
signal true_ending_triggered()
signal ng_plus_ending_triggered()
signal archive_requested()
signal mail_received(encrypted_content: String)
signal b1_access_triggered()
signal crt_flicker_requested()
signal ww_easter_egg_triggered()
signal puzzle_failed()

@onready var tab_bar: TabBar = $TabBar
@onready var decrypt_panel: Control = $DecryptPanel
@onready var write_panel: Control = $WritePanel
@onready var tool_selector: OptionButton = $DecryptPanel/ToolSelector
@onready var cipher_input: TextEdit = $DecryptPanel/CipherInput
@onready var shift_input: LineEdit = $DecryptPanel/ShiftInput
@onready var decrypt_output: RichTextLabel = $DecryptPanel/DecryptOutput
@onready var decrypt_button: Button = $DecryptPanel/DecryptButton
@onready var next_chapter_btn: Button = $DecryptPanel/NextChapterBtn
@onready var archive_button: Button = $DecryptPanel/ArchiveButton
@onready var win_btn_close: Button = $WinBtnClose

# 写信面板
@onready var write_prompt_label: Label = $WritePanel/WritePromptLabel
@onready var write_input: TextEdit = $WritePanel/WriteInput
@onready var write_key_input: LineEdit = $WritePanel/WriteKeyInput
@onready var encrypt_button: Button = $WritePanel/EncryptButton
@onready var write_output: RichTextLabel = $WritePanel/WriteOutput
@onready var write_key_label: Label = $WritePanel/WriteKeyLabel
@onready var recipient_input: LineEdit = $WritePanel/RecipientInput
@onready var write_tool_selector: OptionButton = $WritePanel/WriteToolSelector
@onready var recipient_label: Label = $WritePanel/RecipientLabel
@onready var write_input_label: Label = $WritePanel/WriteInputLabel
@onready var write_tool_label: Label = $WritePanel/WriteToolLabel
@onready var tool_label: Label = $DecryptPanel/ToolLabel
@onready var cipher_label: Label = $DecryptPanel/CipherLabel

var current_tool_id: String = ""
var current_tab: int = 0
var chapter_decrypted: bool = false
var letter_sent: bool = false
var me_reply_cipher: String = ""  # ME回信的加密内容，玩家需要自行解密
var story_phase: bool = false  # true=正在展示剧情，false=工具界面
var _puzzle_success_handled: bool = false  # 防止_on_puzzle_success重复执行
var _typing_active: bool = false  # 打字机效果进行中
var _typing_tween: Tween = null
var _key_timer: Timer = null  # 键击音计时器（需在tween被kill时手动清理）
var _fail_counts: Dictionary = {}  # 谜题失败计数
var _archive_opened_chapters: Dictionary = {}  # 记录已首次打开档案的章节
var hint_btn: Button = null
var _flash_rect: ColorRect = null
var _write_char_count: Label = null
var _write_status: Label = null
var _tool_image: TextureRect = null  # 工具图片显示

# 工具对应的图片路径
var tool_image_paths: Dictionary = {
	"caesar_wheel": "res://assets/images/caesar_wheel.jpg",
	"enigma": "res://assets/images/enigma_machine.jpg",
}


var tool_modules: Dictionary = {
	"caesar_wheel": { "name": "字母转盘", "puzzle_type": "caesar", "chapter": 1 },
	"frequency": { "name": "频率统计", "puzzle_type": "vigenere", "chapter": 2 },
	"vigenere": { "name": "维吉尼亚解密", "puzzle_type": "vigenere", "chapter": 2 },
	"enigma": { "name": "Enigma模拟器", "puzzle_type": "enigma", "chapter": 3 },
	"kerberos": { "name": "Kerberos终端", "puzzle_type": "kerberos", "chapter": 4 },
	"rsa_browser": { "name": "密钥空间浏览器", "puzzle_type": "rsa", "chapter": 5 },
	"shamir": { "name": "SHAMIR.EXE", "puzzle_type": "shamir", "chapter": 6 },
}

var write_prompts: Dictionary = {
	1: "解密成功。现在用刚学会的密码写一封信，寄给下一个人。",
	2: "回信给寄信人。",
	3: "记录你的发现。",
	4: "给可信第三方写一份委托书。",
	5: "给埃里克回信。",
	6: "写一封信。收件人可以填任何人。",
}


func _ready() -> void:
	GameState.unlock_tool("caesar_wheel")
	_switch_tab(0)
	_refresh_tool_selector()
	_refresh_write_tool_selector()
	# _setup_chapter 由 Desktop._start_boot_sequence 统一负责调用
	# 此处仅做初始UI隐藏
	# 文本可读性优化
	if cipher_input:
		cipher_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	if decrypt_output:
		decrypt_output.scroll_following = true
		# 修复首行文字被顶部裁剪的问题
		decrypt_output.add_theme_constant_override("margin_top", 6)
		decrypt_output.add_theme_constant_override("margin_left", 4)
		decrypt_output.add_theme_constant_override("margin_right", 4)
		decrypt_output.add_theme_constant_override("margin_bottom", 4)
	if write_input:
		write_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	if write_output:
		write_output.scroll_following = false
		write_output.add_theme_constant_override("margin_top", 6)
		write_output.add_theme_constant_override("margin_left", 4)
		write_output.add_theme_constant_override("margin_right", 4)
		write_output.add_theme_constant_override("margin_bottom", 4)
	if next_chapter_btn:
		next_chapter_btn.visible = false
		if not next_chapter_btn.pressed.is_connected(_on_next_chapter_pressed):
			next_chapter_btn.pressed.connect(_on_next_chapter_pressed)
	# 连接信号
	if not GameState.tool_unlocked.is_connected(_on_tool_unlocked):
		GameState.tool_unlocked.connect(_on_tool_unlocked)
	if not GameState.chapter_changed.is_connected(_on_chapter_changed):
		GameState.chapter_changed.connect(_on_chapter_changed)
	if not PuzzleEngine.puzzle_solved.is_connected(_on_puzzle_solved):
		PuzzleEngine.puzzle_solved.connect(_on_puzzle_solved)
	if not PuzzleEngine.puzzle_attempt.is_connected(_on_puzzle_attempt):
		PuzzleEngine.puzzle_attempt.connect(_on_puzzle_attempt)
	if tab_bar:
		if not tab_bar.tab_changed.is_connected(_switch_tab):
			tab_bar.tab_changed.connect(_switch_tab)
	if decrypt_button:
		if not decrypt_button.pressed.is_connected(_on_decrypt_pressed):
			decrypt_button.pressed.connect(_on_decrypt_pressed)
	if tool_selector:
		if not tool_selector.item_selected.is_connected(_on_tool_selected):
			tool_selector.item_selected.connect(_on_tool_selected)
	if cipher_input:
		if not cipher_input.text_changed.is_connected(_on_cipher_input_changed):
			cipher_input.text_changed.connect(_on_cipher_input_changed)
	if archive_button:
		if not archive_button.pressed.is_connected(_on_archive_pressed):
			archive_button.pressed.connect(_on_archive_pressed)
	if encrypt_button:
		if not encrypt_button.pressed.is_connected(_on_encrypt_pressed):
			encrypt_button.pressed.connect(_on_encrypt_pressed)
	if write_tool_selector:
		if not write_tool_selector.item_selected.is_connected(_on_write_tool_selected):
			write_tool_selector.item_selected.connect(_on_write_tool_selected)
	if win_btn_close:
		if not win_btn_close.pressed.is_connected(_on_close_pressed):
			win_btn_close.pressed.connect(_on_close_pressed)
	# 写信面板增强：字数统计 + 状态提示
	if write_input:
		if not write_input.text_changed.is_connected(_update_write_char_count):
			write_input.text_changed.connect(_update_write_char_count)
	_write_char_count = Label.new()
	_write_char_count.text = "0 " + (I18nSystem.t("label.char_count") if I18nSystem else "字")
	_write_char_count.add_theme_color_override("font_color", Color(0.5, 0.45, 0.2))
	_write_char_count.add_theme_font_size_override("font_size", 12)
	_write_char_count.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_write_char_count.offset_left = -80
	_write_char_count.offset_top = -20
	_write_char_count.offset_right = -12
	_write_char_count.offset_bottom = -2
	if write_panel:
		write_panel.add_child(_write_char_count)
	_write_status = Label.new()
	_write_status.text = ""
	_write_status.add_theme_color_override("font_color", Color(0.6, 0.55, 0.25))
	_write_status.add_theme_font_size_override("font_size", 12)
	_write_status.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_write_status.offset_left = 12
	_write_status.offset_top = -20
	_write_status.offset_right = 200
	_write_status.offset_bottom = -2
	if write_panel:
		write_panel.add_child(_write_status)

	# 工具图片（右上角小图，工具选择时显示）
	_tool_image = TextureRect.new()
	_tool_image.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_tool_image.offset_left = -110
	_tool_image.offset_top = 38
	_tool_image.offset_right = -12
	_tool_image.offset_bottom = 138
	_tool_image.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_tool_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tool_image.modulate = Color(0.7, 0.6, 0.35, 0.4)
	_tool_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tool_image.visible = false
	decrypt_panel.add_child(_tool_image)

	_apply_i18n()


## 国际化：应用翻译文本
func _apply_i18n() -> void:
	if not I18nSystem:
		return
	# Tab标签
	if tab_bar:
		tab_bar.set_tab_title(0, I18nSystem.t("tab.decrypt"))
		tab_bar.set_tab_title(1, I18nSystem.t("tab.write"))
	# 按钮
	if decrypt_button:
		decrypt_button.text = I18nSystem.t("button.decrypt")
	if encrypt_button:
		encrypt_button.text = I18nSystem.t("button.encrypt_send")
	if archive_button:
		archive_button.text = I18nSystem.t("button.archive")
	# 标签
	if recipient_label:
		recipient_label.text = I18nSystem.t("label.recipient") + ":"
	if write_input_label:
		write_input_label.text = I18nSystem.t("label.plaintext") + ":"
	if write_tool_label:
		write_tool_label.text = I18nSystem.t("label.encrypt_method") + ":"
	if tool_label:
		tool_label.text = I18nSystem.t("label.tool") + ":"
	if cipher_label:
		cipher_label.text = I18nSystem.t("label.cipher") + ":"
	# 连接语言切换信号
	if I18nSystem.has_signal("language_changed"):
		if not I18nSystem.language_changed.is_connected(_on_language_changed):
			I18nSystem.language_changed.connect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	_apply_i18n()


## 章节设置 — 先展示剧情，再显示工具
func _setup_chapter(chapter: int) -> void:
	print("[DEBUG] _setup_chapter START: chapter=", chapter)
	# 确保解密面板可见（防止从写信面板切换时面板不可见）
	if current_tab != 0:
		current_tab = 0
		if tab_bar:
			_switching_tab = true
			tab_bar.current_tab = 0
			_switching_tab = false
	if decrypt_panel:
		decrypt_panel.visible = true
		decrypt_panel.modulate.a = 1.0
	if write_panel:
		write_panel.visible = false
		write_panel.modulate.a = 1.0
	chapter_decrypted = false
	letter_sent = false
	_puzzle_success_handled = false
	# 切换章节BGM
	if chapter >= 1 and chapter <= 6:
		SoundManager.play_bgm(chapter)
	# 读档恢复：如果当前章节碎片已收集，说明已经解密过
	if chapter >= 1 and chapter <= 6 and GameState.has_fragment(chapter):
		chapter_decrypted = true
		_puzzle_success_handled = true
	if cipher_input:
		cipher_input.text = ""
	if next_chapter_btn:
		next_chapter_btn.visible = false
	# 设置写信提示（优先从叙事系统加载，回退到硬编码）
	if write_prompt_label:
		var wc_text = NarrativeSystem.get_text("write_context_ch" + str(chapter))
		if not wc_text.is_empty() and not wc_text.begins_with("[文本缺失"):
			write_prompt_label.text = wc_text
		else:
			write_prompt_label.text = write_prompts.get(chapter, "")
	# 设置写信密钥标签
	_update_write_key_label_for_tool(_get_tool_for_chapter(chapter))

	# ── 剧情展示阶段 ──
	story_phase = true
	_hide_tool_ui()
	# 重置提示系统
	if hint_btn:
		hint_btn.visible = false
	var story_text = _get_chapter_story(chapter)
	print("[DEBUG] story_text length=", story_text.length(), " for chapter=", chapter)
	if not story_text.is_empty():
		# 章节标题卡（全屏淡入淡出）
		print("[DEBUG] Showing title card for chapter ", chapter)
		_show_chapter_title_card(chapter)
		SoundManager.play_chapter()
		print("[DEBUG] Before 3s wait")
		await get_tree().create_timer(3.0).timeout
		print("[DEBUG] After 3s wait, showing story text + ▼ button")
		# 章节切换闪光特效
		_play_chapter_flash()
		# 先显示▼按钮（不等打字结束）
		if next_chapter_btn:
			next_chapter_btn.visible = true
			next_chapter_btn.text = "▼"
			if next_chapter_btn.pressed.is_connected(_on_next_chapter_pressed):
				next_chapter_btn.pressed.disconnect(_on_next_chapter_pressed)
			if not next_chapter_btn.pressed.is_connected(_on_story_continue):
				next_chapter_btn.pressed.connect(_on_story_continue)
		# 逐字显示剧情文本（后台运行，不阻塞）
		_typewriter_display(story_text)
		return

	# 如果没有剧情文本，直接进入工具界面
	_enter_tool_phase(chapter)


## 获取章节剧情文本
func _get_chapter_story(chapter: int) -> String:
	var texts = _load_chapter_texts(chapter)
	if texts.is_empty():
		return ""
	var parts: Array[String] = []
	var ch = str(chapter)
	# 主题问句（二周目/彩蛋后显示觉醒版）
	if GameState.is_new_game_plus or GameState.easter_egg_seen:
		parts.append("[color=green]你想起了什么[/color]\n\n")
	else:
		parts.append("[color=green]你忘记了什么？[/color]\n\n")
	# chapter_intro（章节内心独白）
	_append_story_text(texts, "chapter_intro_ch" + ch, "#bbbbbb", parts)
	# boot_prompt（仅第一章有）
	if chapter == 1:
		_append_story_text(texts, "boot_prompt", "#88cc88", parts)
	# chapter_transition（第二章起）
	if chapter > 1:
		_append_story_text(texts, "chapter_transition", "#999999", parts)
	# 场景描写
	for i in range(1, 4):
		_append_story_text(texts, "ch" + ch + "_scene_" + str(i), "#aaaaaa", parts)
	# 感官细节
	for i in range(1, 3):
		_append_story_text(texts, "ch" + ch + "_sensory_" + str(i), "#aa9988", parts)
	# 机器细节
	for i in range(1, 3):
		_append_story_text(texts, "ch" + ch + "_machine_detail_" + str(i), "#889988", parts)
	# 记忆碎片
	for i in range(1, 4):
		_append_story_text(texts, "ch" + ch + "_memory_" + str(i), "#7788aa", parts)
	# 内心独白
	for i in range(1, 4):
		_append_story_text(texts, "ch" + ch + "_inner_voice_" + str(i), "#888899", parts)
	# 历史背景
	for i in range(1, 3):
		_append_story_text(texts, "ch" + ch + "_historical_context_" + str(i), "#888888", parts)
	# E.的笔记
	for i in range(1, 3):
		_append_story_text(texts, "ch" + ch + "_e_note_" + str(i), "#aabb44", parts)
	# 线索面包屑
	for i in range(1, 3):
		_append_story_text(texts, "ch" + ch + "_breadcrumb_" + str(i), "#88aa88", parts)
	# 档案细节
	for i in range(1, 3):
		_append_story_text(texts, "ch" + ch + "_archive_detail_" + str(i), "#999999", parts)
	# 信件碎片
	for i in range(1, 3):
		_append_story_text(texts, "ch" + ch + "_letter_fragment_" + str(i), "#ccaa66", parts)
	# 误导线索
	_append_story_text(texts, "ch" + ch + "_false_lead_1", "#886655", parts)
	# floppy_chX（收尾）
	_append_story_text(texts, "floppy_ch" + ch, "#ddcc44", parts)
	return "\n".join(parts)


## 辅助函数：从文本库提取指定key的文本并追加到parts
func _append_story_text(texts: Dictionary, key: String, color: String, parts: Array) -> void:
	var text_data = texts.get(key, {})
	if text_data.is_empty():
		return
	var text_content = text_data.get("text", "")
	if GameState.easter_egg_seen and text_data.has("after_easter_egg"):
		text_content = text_data.get("after_easter_egg", text_content)
	if text_content.is_empty():
		return
	parts.append("[color=" + color + "]" + text_content + "[/color]\n\n")


## 加载章节剧情文本
func _load_chapter_texts(chapter: int) -> Dictionary:
	# 二周目加载 _ng_ 版本，回退到普通版本
	var path = ""
	if GameState.is_new_game_plus:
		path = "res://data/narrative/ch" + str(chapter) + "_ng_texts.json"
		if not FileAccess.file_exists(path):
			path = ""
	if path.is_empty():
		path = "res://data/narrative/ch" + str(chapter) + "_texts.json"
	if not FileAccess.file_exists(path):
		return {}
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var text = file.get_as_text()
	file.close()
	return JSON.parse_string(text)


## 隐藏工具相关UI（剧情展示时）
func _hide_tool_ui() -> void:
	if tool_selector:
		tool_selector.visible = false
	if archive_button:
		archive_button.visible = false
	if cipher_input:
		cipher_input.visible = false
	if shift_input:
		shift_input.visible = false
	if decrypt_button:
		decrypt_button.visible = false
	var shift_label = get_node_or_null("DecryptPanel/ShiftLabel")
	if shift_label:
		shift_label.visible = false
	if cipher_label:
		cipher_label.visible = false
	if tool_label:
		tool_label.visible = false
	# 剧情阶段：DecryptOutput 上移到面板顶部，充分利用空间
	if decrypt_output:
		decrypt_output.offset_top = 5.0
	# 隐藏工具图片
	if _tool_image:
		_tool_image.visible = false


## 显示工具相关UI
func _show_tool_ui() -> void:
	if tool_selector:
		tool_selector.visible = true
	if archive_button:
		archive_button.visible = true
	if cipher_input:
		cipher_input.visible = true
	if shift_input:
		shift_input.visible = true
	if decrypt_button:
		decrypt_button.visible = true
	var shift_label = get_node_or_null("DecryptPanel/ShiftLabel")
	if shift_label:
		shift_label.visible = true
	if cipher_label:
		cipher_label.visible = true
	if tool_label:
		tool_label.visible = true
	# 工具阶段：DecryptOutput 恢复原位，给输入区留空间
	if decrypt_output:
		decrypt_output.offset_top = 200.0


## 剧情点击继续 — 跳过打字或进入工具界面
func _on_story_continue() -> void:
	print("[DEBUG] _on_story_continue: typing_active=", _typing_active)
	# 如果正在打字，第一次点击跳过打字效果
	if _typing_active:
		_typing_active = false
		if _typing_tween:
			_typing_tween.kill()
		# tween被kill后await my_tween.finished不会触发，手动清理键击计时器防止泄漏
		if _key_timer:
			_key_timer.stop()
			_key_timer.queue_free()
			_key_timer = null
		if decrypt_output:
			decrypt_output.visible_ratio = 1.0
		return
	print("[DEBUG] Entering tool phase for chapter ", GameState.current_chapter)
	_enter_tool_phase(GameState.current_chapter)


## 逐字显示剧情文本（终端打字机效果）
func _typewriter_display(text: String) -> void:
	if not decrypt_output:
		return
	_typing_active = true
	# 剧情展示时关闭自动跟随，防止文本推到底部
	decrypt_output.scroll_following = false
	decrypt_output.text = text
	decrypt_output.visible_ratio = 0.0
	# 确保从顶部开始显示（延迟调用以确保布局已更新）
	decrypt_output.call_deferred("scroll_to_line", 0)
	var speed_mult = SettingsSystem.text_speed if SettingsSystem else 1.0
	var duration = min(float(text.length()) * 0.025 / speed_mult, 5.0)
	if _typing_tween:
		_typing_tween.kill()
	# 清理上一次遗留的键击计时器（防止跨章节累积）
	if _key_timer:
		_key_timer.stop()
		_key_timer.queue_free()
		_key_timer = null
	var my_tween = create_tween()
	_typing_tween = my_tween
	# 键击音：每0.15秒播放一次
	_key_timer = Timer.new()
	_key_timer.wait_time = 0.15
	_key_timer.autostart = true
	var key_count = 0
	_key_timer.timeout.connect(func():
		if _typing_active:
			SoundManager.play_key()
			key_count += 1
	)
	add_child(_key_timer)
	my_tween.tween_property(decrypt_output, "visible_ratio", 1.0, duration)
	await my_tween.finished
	# tween正常结束后清理键击计时器
	if _key_timer:
		_key_timer.stop()
		_key_timer.queue_free()
		_key_timer = null
	# 仅当本次tween仍是当前tween时才取消激活（防止并发覆盖）
	if _typing_tween == my_tween:
		_typing_active = false


## 章节切换闪光特效
func _play_chapter_flash() -> void:
	if not _flash_rect:
		_flash_rect = ColorRect.new()
		_flash_rect.color = Color(0.9, 0.8, 0.4, 0.0)
		_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash_rect.z_index = 90
		add_child(_flash_rect)
	_flash_rect.color.a = 0.0
	var tween = create_tween()
	tween.tween_property(_flash_rect, "color:a", 0.35, 0.5)
	tween.tween_property(_flash_rect, "color:a", 0.0, 2.5)


## 解密成功绿色脉冲
var _success_pulse: ColorRect = null

func _play_success_pulse() -> void:
	if not _success_pulse:
		_success_pulse = ColorRect.new()
		_success_pulse.color = Color(0.2, 1.0, 0.2, 0.0)
		_success_pulse.set_anchors_preset(Control.PRESET_FULL_RECT)
		_success_pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_success_pulse.z_index = 85
		add_child(_success_pulse)
	_success_pulse.color = Color(0.2, 1.0, 0.2, 0.0)
	var pulse = create_tween()
	pulse.tween_property(_success_pulse, "color:a", 0.25, 0.08)
	pulse.tween_property(_success_pulse, "color:a", 0.0, 0.5)
	# 解密成功粒子爆发：从屏幕中心向外发射琥珀色粒子
	var burst = CPUParticles2D.new()
	burst.amount = 25
	burst.lifetime = 0.8
	burst.one_shot = true
	burst.emitting = true
	burst.color = Color(1.0, 0.78, 0.35, 1.0)
	burst.gravity = Vector2.ZERO
	burst.initial_velocity_min = 100.0
	burst.initial_velocity_max = 200.0
	burst.direction = Vector2(1, 0)
	burst.spread = 180.0
	burst.scale_amount_min = 2.0
	burst.scale_amount_max = 3.0
	burst.position = size / 2.0
	burst.z_index = 88
	burst.z_as_relative = false
	# 颜色渐变：粒子逐渐淡出
	var ramp = Gradient.new()
	ramp.add_point(0.0, Color(1.0, 0.78, 0.35, 1.0))
	ramp.add_point(1.0, Color(1.0, 0.78, 0.35, 0.0))
	var ramp_tex = GradientTexture1D.new()
	ramp_tex.gradient = ramp
	burst.color_ramp = ramp_tex
	add_child(burst)
	# 粒子结束后自动释放
	get_tree().create_timer(1.0).timeout.connect(burst.queue_free)


## 解密成功时显示火漆信封图（淡入→停留→淡出）
var _envelope_rect: TextureRect = null

func _show_envelope_flash() -> void:
	var env_path = "res://assets/images/sealed_envelope.jpg"
	if not FileAccess.file_exists(env_path):
		return
	var env_tex = load(env_path)
	if not env_tex:
		return
	if _envelope_rect and is_instance_valid(_envelope_rect):
		_envelope_rect.queue_free()
	_envelope_rect = TextureRect.new()
	_envelope_rect.texture = env_tex
	_envelope_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_envelope_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_envelope_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_envelope_rect.modulate = Color(1.0, 0.9, 0.6, 0.0)
	_envelope_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_envelope_rect.z_index = 87
	add_child(_envelope_rect)
	var tween = create_tween()
	tween.tween_property(_envelope_rect, "modulate:a", 0.6, 0.3)
	tween.tween_interval(0.8)
	tween.tween_property(_envelope_rect, "modulate:a", 0.0, 0.8)
	tween.tween_callback(_envelope_rect.queue_free)


## 章节标题卡（全屏淡入淡出）
var _title_card: Control = null

var chapter_titles: Dictionary = {
	1: "第一章 — 凯撒的便条",
	2: "第二章 — 美第奇的火漆",
	3: "第三章 — Enigma的回声",
	4: "第四章 — 三头犬的信任",
	5: "第五章 — 林的祁门红",
	6: "第六章 — 碎片重组",
}

# 二周目章节标题
var chapter_titles_ng: Dictionary = {
	1: "第一章 — 凯撒的回信",
	2: "第二章 — 封信人的路径",
	3: "第三章 — 旧机器的新密",
	4: "第四章 — 可信的旧友",
	5: "第五章 — 林的遗言",
	6: "第六章 — 重新封印",
}

func _show_chapter_title_card(chapter: int) -> void:
	if _title_card and is_instance_valid(_title_card):
		_title_card.queue_free()
	var card = Control.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.z_index = 95
	add_child(card)
	_title_card = card

	var bg = ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.01, 0.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(bg)

	var label = Label.new()
	label.text = (chapter_titles_ng if GameState.is_new_game_plus else chapter_titles).get(chapter, "")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.35))
	label.add_theme_font_size_override("font_size", 28)
	label.modulate.a = 0.0
	card.add_child(label)

	var sub_label = Label.new()
	var puzzle_name = ""
	var puzzle = PuzzleEngine.get_puzzle("ch" + str(chapter) + "_" + _get_puzzle_type_short(chapter))
	if not puzzle.is_empty():
		puzzle_name = puzzle.get("name", "")
	sub_label.text = puzzle_name
	# 章节图标：在标题卡中显示对应章节的图片
	var icon_path = "res://assets/images/chapter_icon_%d.jpg" % chapter
	if FileAccess.file_exists(icon_path):
		var icon_tex = load(icon_path)
		if icon_tex:
			var icon_rect = TextureRect.new()
			icon_rect.texture = icon_tex
			icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			icon_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.modulate = Color(0.6, 0.55, 0.3, 0.25)
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(icon_rect)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	sub_label.offset_top = 50
	sub_label.add_theme_color_override("font_color", Color(0.6, 0.5, 0.25))
	sub_label.add_theme_font_size_override("font_size", 16)
	sub_label.modulate.a = 0.0
	card.add_child(sub_label)

	# 淡入 → 停留 → 淡出（总时长3秒）
	var tween = create_tween()
	tween.tween_property(bg, "color:a", 0.92, 0.6)
	tween.parallel().tween_property(label, "modulate:a", 1.0, 0.9)
	tween.tween_interval(0.5)
	tween.parallel().tween_property(sub_label, "modulate:a", 0.8, 0.6)
	tween.tween_interval(1.0)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.8)
	tween.parallel().tween_property(sub_label, "modulate:a", 0.0, 0.6)
	tween.tween_property(bg, "color:a", 0.0, 0.5)
	tween.tween_callback(card.queue_free)


func _get_puzzle_type_short(chapter: int) -> String:
	match chapter:
		1: return "caesar"
		2: return "vigenere"
		3: return "enigma"
		4: return "kerberos"
		5: return "rsa"
		6: return "shamir"
		_: return ""


## 进入工具阶段
func _enter_tool_phase(chapter: int) -> void:
	story_phase = false
	# 工具阶段默认关闭自动跟随，避免短文本被推到底部
	if decrypt_output:
		decrypt_output.scroll_following = false
	_show_tool_ui()
	if next_chapter_btn:
		next_chapter_btn.visible = false
		# 恢复"进入下一章"的连接
		if next_chapter_btn.pressed.is_connected(_on_story_continue):
			next_chapter_btn.pressed.disconnect(_on_story_continue)
		if not next_chapter_btn.pressed.is_connected(_on_next_chapter_pressed):
			next_chapter_btn.pressed.connect(_on_next_chapter_pressed)
	# 选中当前章节工具
	var tool_id = _get_tool_for_chapter(chapter)
	# 安全网：确保当前章节工具已解锁（处理存档加载边界情况）
	if not tool_id.is_empty() and not GameState.is_tool_unlocked(tool_id):
		GameState.unlock_tool(tool_id)
	if not tool_id.is_empty() and GameState.is_tool_unlocked(tool_id):
		current_tool_id = tool_id
		_select_tool_in_dropdown(tool_id)
		_show_tool_hint(tool_id)
		_update_input_for_tool(tool_id)
	else:
		if shift_input:
			shift_input.text = ""
		if decrypt_output:
			var puzzle_id = _get_current_puzzle_id()
			var desc = ""
			if not puzzle_id.is_empty():
				var puzzle = PuzzleEngine.get_puzzle(puzzle_id)
				if not puzzle.is_empty():
					desc = puzzle.get("description", "")
			decrypt_output.scroll_following = false
			decrypt_output.text = "[color=gray]谜题：%s[/color]\n\n[color=yellow]需要先解锁对应工具。[/color]" % desc
			decrypt_output.scroll_to_line(0)


## 密文输入变化（预留回调，当前无处理逻辑，连接到 cipher_input.text_changed 信号）
func _on_cipher_input_changed() -> void:
	pass


## 刷新写信工具选择器
func _refresh_write_tool_selector() -> void:
	if not write_tool_selector:
		return
	write_tool_selector.clear()
	for tool_id in tool_modules:
		if GameState.is_tool_unlocked(tool_id):
			write_tool_selector.add_item(tool_modules[tool_id]["name"])
			write_tool_selector.set_item_metadata(write_tool_selector.item_count - 1, tool_id)
	# 默认选最后一个（最新解锁的）
	if write_tool_selector.item_count > 0:
		write_tool_selector.select(write_tool_selector.item_count - 1)
		_on_write_tool_selected(write_tool_selector.item_count - 1)


## 写信工具切换
func _on_write_tool_selected(index: int) -> void:
	if index < 0 or index >= write_tool_selector.item_count:
		return
	var tool_id = write_tool_selector.get_item_metadata(index)
	_update_write_key_label_for_tool(tool_id)


## 根据工具更新写信密钥标签
func _update_write_key_label_for_tool(tool_id: String) -> void:
	if not write_key_label:
		return
	match tool_id:
		"caesar_wheel": write_key_label.text = "移位量:"
		"vigenere": write_key_label.text = "密钥:"
		"enigma": write_key_label.text = "转子位置:"
		"kerberos": write_key_label.text = "命令:"
		"rsa_browser": write_key_label.text = "公钥N:"
		"shamir": write_key_label.text = "碎片:"
		"frequency": write_key_label.text = "（不需要密钥）"
		_: write_key_label.text = "密钥:"


func _get_tool_for_chapter(chapter: int) -> String:
	match chapter:
		1: return "caesar_wheel"
		2: return "vigenere"
		3: return "enigma"
		4: return "kerberos"
		5: return "rsa_browser"
		6: return "shamir"
		_: return ""


## 根据工具ID反查章节号（用于提示系统）
func _get_chapter_from_tool(tool_id: String) -> int:
	match tool_id:
		"caesar_wheel": return 1
		"vigenere": return 2
		"enigma": return 3
		"kerberos": return 4
		"rsa_browser": return 5
		"shamir": return 6
		_: return 0


func _select_tool_in_dropdown(tool_id: String) -> void:
	if not tool_selector:
		return
	for i in range(tool_selector.item_count):
		if tool_selector.get_item_metadata(i) == tool_id:
			tool_selector.select(i)
			return


func _refresh_tool_selector(silent: bool = false) -> void:
	if not tool_selector:
		return
	var saved_tool = current_tool_id
	# silent模式下阻止select()触发item_selected信号，避免_show_tool_hint覆盖输出
	if silent:
		tool_selector.set_block_signals(true)
	tool_selector.clear()
	for tool_id in tool_modules:
		if GameState.is_tool_unlocked(tool_id):
			tool_selector.add_item(tool_modules[tool_id]["name"])
			tool_selector.set_item_metadata(tool_selector.item_count - 1, tool_id)
	var found = false
	for i in range(tool_selector.item_count):
		if tool_selector.get_item_metadata(i) == saved_tool:
			tool_selector.select(i)
			found = true
			break
	if not found and tool_selector.item_count > 0:
		var last = tool_selector.item_count - 1
		tool_selector.select(last)
	if silent:
		tool_selector.set_block_signals(false)
	else:
		# 非静默模式：手动触发一次工具选中回调
		var sel = tool_selector.selected
		if sel >= 0:
			_on_tool_selected(sel)


func _on_tool_selected(index: int) -> void:
	if index < 0 or index >= tool_selector.item_count:
		return
	current_tool_id = tool_selector.get_item_metadata(index)
	tool_selected.emit(current_tool_id)
	_show_tool_hint(current_tool_id)
	SoundManager.play_switch()


func _show_tool_hint(tool_id: String) -> void:
	if not decrypt_output:
		return
	_update_input_for_tool(tool_id)
	# 更新工具图片
	if _tool_image:
		var img_path = tool_image_paths.get(tool_id, "")
		if not img_path.is_empty() and FileAccess.file_exists(img_path):
			_tool_image.texture = load(img_path)
			_tool_image.visible = true
		else:
			_tool_image.visible = false
	var hint = ""
	match tool_id:
		"caesar_wheel":
			hint = "[color=yellow]字母转盘已就绪。\n在上方输入找到的密文，在下方输入移位量，点击「解密」。[/color]"
		"frequency":
			hint = "[color=yellow]频率统计工具已就绪。\n在上方输入密文，直接点「解密」开始分析。\n工具会显示字母频率分布和重合指数，帮你推断密钥长度。[/color]"
		"vigenere":
			hint = "[color=yellow]维吉尼亚解密已就绪。\n在上方输入密文，在下方输入密钥。[/color]"
		"enigma":
			hint = "[color=yellow]Enigma模拟器已就绪。\nGHOST目录下有BLEX.NOTE——埃里克的笔记。先读它。[/color]"
		"kerberos":
			hint = "[color=yellow]Kerberos终端已就绪。\n备忘录暗示：不安全的信道需要可信第三方。[/color]"
		"rsa_browser":
			hint = "[color=yellow]密钥空间浏览器已就绪。\n埃里克提到\"素数太近会有漏洞\"。[/color]"
		"shamir":
			hint = "[color=yellow]SHAMIR.EXE已就绪。\n收集所有碎片后，在此输入。[/color]"
	if not hint.is_empty():
		# 工具切换环境描写（每次切换随机一句）
		var ambient = _get_tool_ambient(tool_id)
		if not ambient.is_empty():
			hint = "[color=#888888]" + ambient + "[/color]\n\n" + hint
		decrypt_output.scroll_following = false
		decrypt_output.text = hint
		decrypt_output.scroll_to_line(0)


## 工具切换时的环境描写
var _ambient_lines: Dictionary = {
	"caesar_wheel": [
		"软驱发出轻微的咔嗒声。磁盘开始转动。",
		"屏幕右上角的时间闪了一下。你没看到数字。",
		"机箱风扇的转速变了。像是叹了口气。",
	],
	"frequency": [
		"频率表在屏幕上展开。密文字母的分布像心电图。",
		"你听到走廊尽头的灯管嗡了一声。频率不均匀。",
		"磁盘读取灯闪了三下。停了。又闪了两下。",
	],
	"vigenere": [
		"维吉尼亚方阵在屏幕上铺开。26×26的格子像棋盘。",
		"你闻到一股旧纸张的味道。不来自这台电脑。",
		"键盘空格键下面有什么东西硌了一下。像是一粒茶叶。",
	],
	"enigma": [
		"三个转子在屏幕上缓慢旋转。金属齿轮的声音只在想象中存在。",
		"GHOST目录的图标闪了一下。像是有人远程访问。",
		"你感觉有人在你身后看屏幕。你回头。没有。",
	],
	"kerberos": [
		"终端光标闪烁。每秒一次。它不急。",
		"网络连接图标亮了又灭了。这栋楼不应该有网。",
		"你听到楼下有什么东西在动。像椅子被推开的声音。",
	],
	"rsa_browser": [
		"素数空间在屏幕上展开。无数的小点像星空。",
		"硬盘发出尖锐的读写声。它很老了。",
		"屏幕角落弹出一条系统消息，闪了半秒就消失了。你没看清内容。",
	],
	"shamir": [
		"六块碎片的轮廓在屏幕上浮现。像拼图。像遗骨。",
		"风扇突然加速了三秒。然后恢复正常。像打了个寒颤。",
		"你看到屏幕上映出自己的脸。你不认识那个人。",
	],
}

func _get_tool_ambient(tool_id: String) -> String:
	var lines = _ambient_lines.get(tool_id, [])
	if lines.is_empty():
		return ""
	# 基于章节+工具名的固定种子，避免每次切换都变
	var seed_val = (GameState.current_chapter * 17 + tool_id.hash()) % lines.size()
	if seed_val < 0:
		seed_val = -seed_val
	return lines[seed_val % lines.size()]


func _update_input_for_tool(tool_id: String) -> void:
	var shift_label = get_node_or_null("DecryptPanel/ShiftLabel")
	var shift_input_node = get_node_or_null("DecryptPanel/ShiftInput")
	if not shift_label or not shift_input_node:
		return
	# 默认可编辑，frequency 工具单独禁用
	shift_input_node.editable = true
	match tool_id:
		"caesar_wheel":
			shift_label.text = "输入移位量:"
			shift_input_node.placeholder_text = "?"
			shift_input_node.text = ""
		"vigenere":
			shift_label.text = "输入密钥:"
			shift_input_node.placeholder_text = "?"
			shift_input_node.text = ""
		"frequency":
			shift_label.text = "（不需要输入，直接点「解密」分析）"
			shift_input_node.placeholder_text = ""
			shift_input_node.text = ""
			shift_input_node.editable = false
		"enigma":
			shift_label.text = "转子初始位置:"
			shift_input_node.placeholder_text = "???"
			shift_input_node.text = ""
		"kerberos":
			shift_label.text = "输入命令:"
			shift_input_node.placeholder_text = ">"
			shift_input_node.text = ""
		"rsa_browser":
			shift_label.text = "搜索起始值:"
			shift_input_node.placeholder_text = "?"
			shift_input_node.text = ""
		"shamir":
			shift_label.text = "碎片数值:"
			shift_input_node.placeholder_text = "?"
			shift_input_node.text = ""
		_:
			shift_label.text = "输入:"
			shift_input_node.text = ""


## 切换标签页
var _switching_tab: bool = false

func _switch_tab(tab: int) -> void:
	var old_tab = current_tab
	current_tab = tab
	SoundManager.play_click()
	# 同步TabBar视觉选中状态（防止递归信号）
	if tab_bar and not _switching_tab:
		_switching_tab = true
		tab_bar.current_tab = tab
		_switching_tab = false
	# 淡出旧面板（不是新面板）
	var old_panel = decrypt_panel if old_tab == 0 else write_panel
	if old_panel:
		var fade_tween = create_tween()
		fade_tween.tween_property(old_panel, "modulate:a", 0.0, 0.15)
		await fade_tween.finished
	# 设置面板可见性
	_apply_tab_visibility(tab)
	# 淡入新面板
	var new_panel = decrypt_panel if tab == 0 else write_panel
	if new_panel:
		new_panel.modulate.a = 0.0
		var fade_in = create_tween()
		fade_in.tween_property(new_panel, "modulate:a", 1.0, 0.2)


func _apply_tab_visibility(tab: int) -> void:
	if decrypt_panel:
		decrypt_panel.visible = (tab == 0)
	if write_panel:
		write_panel.visible = (tab == 1)
	if decrypt_panel:
		decrypt_panel.queue_redraw()
	if write_panel:
		write_panel.queue_redraw()


## 档案按钮：打开档案探索器
func _on_archive_pressed() -> void:
	SoundManager.play_click()
	# 首次打开档案时显示探索旁白
	var ch = GameState.current_chapter
	if not _archive_opened_chapters.get(ch, false):
		_archive_opened_chapters[ch] = true
		var discover_id = "archive_discovery_ch" + str(ch)
		var discover_text = NarrativeSystem.get_text(discover_id)
		if not discover_text.is_empty() and not discover_text.begins_with("[文本缺失"):
			if decrypt_output:
				decrypt_output.append_text("\n\n[color=#778899]" + discover_text + "[/color]")
	archive_requested.emit()


## 加载邮件内容到解密界面（由Desktop.gd调用）
func load_mail_content(content: String) -> void:
	me_reply_cipher = content
	await _switch_tab(0)
	if cipher_input:
		cipher_input.text = content
	_select_tool_in_dropdown("caesar_wheel")
	_show_tool_hint("caesar_wheel")
	if decrypt_output:
		decrypt_output.scroll_following = false
		decrypt_output.text = "[color=yellow]邮件内容已加载到密文区。选择工具并输入参数进行解密。[/color]"
		decrypt_output.scroll_to_line(0)


## 尝试解密ME的回信（彩蛋邮件）
func _try_decrypt_me_reply() -> void:
	if current_tool_id != "caesar_wheel":
		_show_output("[color=red]这个工具似乎无法解密这封邮件。[/color]")
		return
	if not shift_input:
		_show_output("[color=red]请输入移位量。[/color]")
		return
	var input_text = shift_input.text.strip_edges()
	if input_text.is_empty():
		_show_output("[color=red]请输入移位量。[/color]")
		return
	if not input_text.is_valid_int():
		_show_output("[color=red]请输入数字。[/color]")
		return
	var shift = input_text.to_int()
	if shift < 0 or shift > 25:
		_show_output("[color=red]移位量不对。[/color]")
		return
	var decrypted = _caesar_decrypt(me_reply_cipher, shift)
	if shift == 3:
		decrypt_output.scroll_following = false
		decrypt_output.text = "[color=green]蜡封碎裂。解密成功。[/color]\n\n" + decrypted
		decrypt_output.scroll_to_line(0)
		GameState.easter_egg_unlocked = true
		if next_chapter_btn:
			next_chapter_btn.visible = true
			for conn in next_chapter_btn.pressed.get_connections():
				next_chapter_btn.pressed.disconnect(conn["callable"])
			# 第6章：彩蛋▼直接触发彩蛋CG
			# 非第6章：▼继续主线，彩蛋CG延迟到第6章后
			if GameState.current_chapter >= 6:
				next_chapter_btn.pressed.connect(_on_easter_egg_pressed)
			else:
				next_chapter_btn.pressed.connect(_on_next_chapter_pressed)
	else:
		decrypt_output.scroll_following = false
		decrypt_output.text = "[color=yellow]移位 %d：[/color]\n%s" % [shift, decrypted]
		decrypt_output.scroll_to_line(0)
		decrypt_output.append_text("\n\n[color=gray]似乎不太对。继续尝试。[/color]")


## 关闭按钮（装饰性）
func _on_close_pressed() -> void:
	_show_output("[color=gray]CIPHER.EXE 无法关闭。系统锁定。[/color]")


## 解密按钮
func _on_decrypt_pressed() -> void:
	SoundManager.play_click()
	if current_tool_id.is_empty():
		_show_output("[color=red]请先选择解密工具[/color]")
		SoundManager.play_fail()
		return

	# 频率统计工具：不需要答案输入，直接分析密文
	if current_tool_id == "frequency":
		if cipher_input and cipher_input.text.strip_edges().is_empty():
			_show_output("[color=red]请先在上方输入密文。点击「档案」查找密文。[/color]")
			return
		_show_frequency_analysis()
		return

	# 彩蛋邮件解密检测：如果输入的是ME的回信密文
	if not me_reply_cipher.is_empty() and cipher_input:
		var input_normalized = cipher_input.text.strip_edges().to_upper()
		var reply_normalized = me_reply_cipher.strip_edges().to_upper()
		if input_normalized == reply_normalized:
			_try_decrypt_me_reply()
			return

	var puzzle_id = _get_current_puzzle_id()
	if puzzle_id.is_empty():
		_show_output("[color=yellow]没有对应的谜题。[/color]")
		return
	var puzzle = PuzzleEngine.get_puzzle(puzzle_id)
	if puzzle.is_empty():
		_show_output("[color=red]谜题数据缺失[/color]")
		return
	if cipher_input and cipher_input.text.strip_edges().is_empty():
		_show_output("[color=red]请先输入密文。点击「档案」查找密文。[/color]")
		return
	var input_text = ""
	if shift_input:
		input_text = shift_input.text.strip_edges()
	if input_text.is_empty():
		_show_output("[color=red]请输入内容[/color]")
		return
	# 记录谜题尝试
	if StatsSystem:
		StatsSystem.record_attempt(GameState.current_chapter)
	if current_tool_id == "caesar_wheel":
		if not input_text.is_valid_int():
			_show_output("[color=red]请输入数字[/color]")
			return
		var shift = input_text.to_int()
		if shift < 0 or shift > 25:
			_show_output("[color=red]移位量不对。[/color]")
			return
		var success = PuzzleEngine.attempt_solve(puzzle_id, str(shift))
		if success:
			_on_puzzle_success(puzzle_id)
		else:
			_show_caesar_preview(shift)
			puzzle_failed.emit()
		return
	var success = PuzzleEngine.attempt_solve(puzzle_id, input_text)
	if success:
		_on_puzzle_success(puzzle_id)
	else:
		_show_decrypt_preview(current_tool_id, input_text)
		puzzle_failed.emit()


## 频率分析：统计字母出现频率 + 重合指数法推断密钥长度
func _show_frequency_analysis() -> void:
	if not cipher_input or not decrypt_output:
		return
	var cipher_text = cipher_input.text.strip_edges().to_upper()
	if cipher_text.is_empty():
		_show_output("[color=red]请先输入密文。[/color]")
		return

	# 只保留字母
	var letters_only = ""
	for ch in cipher_text:
		if ch >= 'A' and ch <= 'Z':
			letters_only += ch

	if letters_only.length() < 10:
		_show_output("[color=red]密文太短，无法进行频率分析。[/color]")
		return

	# 字母频率统计
	var freq = {}
	for i in range(26):
		freq[char(i + ord('A'))] = 0
	for ch in letters_only:
		freq[ch] += 1

	var total = letters_only.length()

	# 构建频率输出（按字母顺序）
	var freq_text = "[color=yellow]字母频率统计（共%d个字母）：[/color]\n\n" % total
	freq_text += "[color=gray]字母  次数   占比    条形图[/color]\n"

	# 找最高频率用于条形图缩放
	var max_count = 1
	for i in range(26):
		max_count = max(max_count, freq[char(i + ord('A'))])

	for i in range(26):
		var letter = char(i + ord('A'))
		var count = freq[letter]
		var pct = float(count) / total * 100.0
		var bar_len = int(float(count) / max_count * 30)
		var bar = ""
		for j in range(bar_len):
			bar += "█"
		freq_text += "  %s    %3d   %5.1f%%  %s\n" % [letter, count, pct, bar]

	# 重合指数法：尝试密钥长度1-8
	freq_text += "\n[color=yellow]重合指数分析（推测密钥长度）：[/color]\n"
	freq_text += "[color=gray]  密钥长度 1: IC = %.4f（单表替换，无法区分密钥长度）[/color]\n" % _calc_avg_ic(letters_only, 1)

	var best_len = 2
	var best_ic = 999.0
	for key_len in range(2, 9):
		if key_len > total / 4:
			break
		var avg_ic = _calc_avg_ic(letters_only, key_len)
		var marker = ""
		if abs(avg_ic - 0.0667) < abs(best_ic - 0.0667):
			best_ic = avg_ic
			best_len = key_len
		if abs(avg_ic - 0.0667) < 0.008:
			marker = " ← 可能"
		freq_text += "[color=gray]  密钥长度 %d: IC = %.4f%s[/color]\n" % [key_len, avg_ic, marker]

	freq_text += "\n[color=yellow]最可能的密钥长度: %d[/color]\n" % best_len
	freq_text += "[color=gray]英语 IC ≈ 0.0667，随机 IC ≈ 0.0385\n接近0.0667的密钥长度最可能正确。[/color]"

	decrypt_output.scroll_following = false
	decrypt_output.text = freq_text
	decrypt_output.scroll_to_line(0)


## 计算指定密钥长度下的平均重合指数
func _calc_avg_ic(text: String, key_len: int) -> float:
	if key_len <= 0 or text.length() < key_len * 2:
		return 0.0
	var total_ic = 0.0
	for offset in range(key_len):
		var group = ""
		var i = offset
		while i < text.length():
			group += text[i]
			i += key_len
		if group.length() < 2:
			continue
		var freq = {}
		for ch in group:
			freq[ch] = freq.get(ch, 0) + 1
		var n = group.length()
		var ic = 0.0
		for letter in freq:
			var c = freq[letter]
			ic += float(c * (c - 1)) / float(n * (n - 1))
		total_ic += ic
	return total_ic / float(key_len)


func _show_caesar_preview(shift: int) -> void:
	if not cipher_input or not decrypt_output:
		return
	var cipher_text = cipher_input.text.strip_edges()
	if cipher_text.is_empty():
		_show_output("[color=red]请先输入密文。[/color]")
		return
	var decrypted = _caesar_decrypt(cipher_text, shift)
	decrypt_output.scroll_following = false
	decrypt_output.text = "[color=yellow]移位 %d：[/color]\n%s" % [shift, decrypted]
	decrypt_output.scroll_to_line(0)
	decrypt_output.append_text("\n\n[color=gray]如果文本不通顺，继续尝试其他移位。[/color]")


## 通用解密预览：根据工具类型显示用当前密钥解密的结果
func _show_decrypt_preview(tool_id: String, key: String) -> void:
	if not cipher_input or not decrypt_output:
		return
	var cipher_text = cipher_input.text.strip_edges()
	if cipher_text.is_empty():
		_show_output("[color=red]请先输入密文。点击「档案」查找密文。[/color]")
		return
	var preview = ""
	match tool_id:
		"vigenere":
			if key.is_empty():
				_show_output("[color=red]请输入密钥。[/color]")
				return
			preview = _vigenere_decrypt(cipher_text, key)
			decrypt_output.scroll_following = false
			decrypt_output.text = "[color=yellow]密钥 \"%s\"：[/color]\n%s" % [key, preview]
			decrypt_output.scroll_to_line(0)
			decrypt_output.append_text("\n\n[color=gray]如果文本不通顺，密钥可能不对。[/color]")
		"enigma":
			preview = _enigma_decrypt_preview(cipher_text, key)
			decrypt_output.scroll_following = false
			decrypt_output.text = "[color=yellow]转子位置 \"%s\"：[/color]\n%s" % [key, preview]
			decrypt_output.scroll_to_line(0)
			decrypt_output.append_text("\n\n[color=gray]如果文本不通顺，转子位置可能不对。[/color]")
		"kerberos":
			preview = "[color=gray]Kerberos终端模拟：\n$ %s\n\n命令未识别或参数不足。[/color]" % key
			decrypt_output.scroll_following = false
			decrypt_output.text = preview
			decrypt_output.scroll_to_line(0)
		"rsa_browser":
			preview = _rsa_search_preview(key)
			decrypt_output.scroll_following = false
			decrypt_output.text = preview
			decrypt_output.scroll_to_line(0)
		"shamir":
			_shamir_preview(key)
			return
		_:
			_show_output("[color=red]解密失败。输入不对。[/color]")
			SoundManager.play_fail()


## 维吉尼亚解密
func _vigenere_decrypt(text: String, key: String) -> String:
	var result = ""
	var key_index = 0
	var key_upper = key.to_upper()
	if key_upper.is_empty():
		return text
	for ch in text:
		if ch >= 'A' and ch <= 'Z':
			var shift = ord(key_upper[key_index % key_upper.length()]) - ord('A')
			var code = ord(ch) - ord('A')
			code = (code - shift + 26) % 26
			result += char(code + ord('A'))
			key_index += 1
		elif ch >= 'a' and ch <= 'z':
			var shift = ord(key_upper[key_index % key_upper.length()]) - ord('A')
			var code = ord(ch) - ord('a')
			code = (code - shift + 26) % 26
			result += char(code + ord('a'))
			key_index += 1
		else:
			result += ch
	return result


## Enigma解密预览（简化模拟）
func _enigma_decrypt_preview(text: String, rotors: String) -> String:
	# 简化的Enigma模拟：对转子位置做凯撒移位
	var result = ""
	var shifts = [0, 0, 0]
	var r = rotors.to_lower()
	for i in range(min(3, r.length())):
		shifts[i] = (ord(r[i]) - ord('a')) % 26
	var idx = 0
	for ch in text:
		if ch >= 'A' and ch <= 'Z':
			var code = ord(ch) - ord('A')
			var s = shifts[idx % 3]
			code = (code - s + 26) % 26
			result += char(code + ord('A'))
			idx += 1
		elif ch >= 'a' and ch <= 'z':
			var code = ord(ch) - ord('a')
			var s = shifts[idx % 3]
			code = (code - s + 26) % 26
			result += char(code + ord('a'))
			idx += 1
		else:
			result += ch
	return result


## RSA密钥空间搜索预览
func _rsa_search_preview(start_val: String) -> String:
	if not start_val.is_valid_int():
		return "[color=red]请输入数字作为搜索起始值。[/color]"
	var n_val = 3233
	var start = start_val.to_int()
	var sqrt_n = int(sqrt(n_val))
	# 从起始值向上搜索因子
	var found = false
	var factor = 0
	for i in range(start, n_val):
		if i < 2:
			continue
		if n_val % i == 0:
			found = true
			factor = i
			break
		# 只搜到sqrt(N)*2范围，避免无限循环
		if i > sqrt_n * 2 + 10:
			break
	if found:
		var other = n_val / factor
		return "[color=yellow]密钥空间搜索：从 %d 开始...[/color]\n\n[color=green]找到因子！[/color]\n%d × %d = %d\n\n[color=gray]现在可以用这两个素数计算私钥了。[/color]" % [start, factor, other, n_val]
	else:
		return "[color=yellow]密钥空间搜索：从 %d 开始...[/color]\n\n[color=gray]搜索范围内未找到因子。尝试其他起始值。[/color]" % start


## Shamir碎片预览
func _shamir_preview(fragments: String) -> void:
	var parts = fragments.replace("，", ",").split(",", false)
	if parts.size() < 6:
		_show_output("[color=yellow]已输入 %d/6 个碎片。[/color]\n[color=gray]需要6个碎片值，用逗号分隔。[/color]" % parts.size())
		return
	if parts.size() > 6:
		_show_output("[color=red]碎片过多。需要恰好6个。[/color]")
		return
	# 显示已输入的碎片
	var display = "[color=yellow]6个碎片已输入：[/color]\n%s\n\n" % fragments
	display += "[color=gray]SHAMIR.EXE 正在验证...\n如果碎片顺序正确，将自动解密。否则请检查排列顺序。[/color]"
	_show_output(display)


func _caesar_decrypt(text: String, shift: int) -> String:
	var result = ""
	for ch in text:
		if ch >= 'A' and ch <= 'Z':
			var code = ord(ch) - ord('A')
			code = (code - shift + 26) % 26
			result += char(code + ord('A'))
		elif ch >= 'a' and ch <= 'z':
			var code = ord(ch) - ord('a')
			code = (code - shift + 26) % 26
			result += char(code + ord('a'))
		else:
			result += ch
	return result


## 谜题成功
func _on_puzzle_success(puzzle_id: String) -> void:
	if _puzzle_success_handled:
		return
	_puzzle_success_handled = true
	chapter_decrypted = true
	if StatsSystem:
		StatsSystem.record_success(GameState.current_chapter)
	crt_flicker_requested.emit()
	if hint_btn:
		hint_btn.visible = false
	var decrypted_text = NarrativeSystem.get_decrypted_text(puzzle_id)
	# 工具解锁已移至 _on_encrypt_pressed（写信发送后解锁）
	# 解密成功动画效果
	if decrypt_output:
		SoundManager.play_crack()
		# 全屏绿色脉冲
		_play_success_pulse()
		# 显示火漆信封图（短暂浮现后淡出）
		_show_envelope_flash()
		await get_tree().create_timer(0.15).timeout
		SoundManager.play_success()
		decrypt_output.scroll_following = false
		decrypt_output.text = "[color=#44ff44]▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓[/color]\n"
		decrypt_output.scroll_to_line(0)
		decrypt_output.append_text("[color=#44ff44]▓ 蜡封碎裂。解密成功。 ▓[/color]\n")
		decrypt_output.append_text("[color=#44ff44]▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓[/color]\n\n")
		await get_tree().create_timer(0.6).timeout
		decrypt_output.append_text(decrypted_text)
		# 解密后反思文本
		var post_id = "post_decrypt_ch" + str(GameState.current_chapter)
		var post_text = NarrativeSystem.get_text(post_id)
		if not post_text.is_empty() and not post_text.begins_with("[文本缺失"):
			await get_tree().create_timer(1.2).timeout
			decrypt_output.append_text("\n\n[color=#aaaaaa]" + post_text + "[/color]")
	# 第六章：结局（用▼按钮代替自动跳转）
	if GameState.current_chapter == 6:
		# 显示▼按钮，点击后触发结局
		if next_chapter_btn:
			next_chapter_btn.visible = true
			# 断开之前的连接
			for conn in next_chapter_btn.pressed.get_connections():
				next_chapter_btn.pressed.disconnect(conn["callable"])
			# NG+走独立结局（打破循环），一周目走真结局
			if GameState.is_new_game_plus:
				next_chapter_btn.pressed.connect(_on_ng_plus_ending_pressed)
			else:
				next_chapter_btn.pressed.connect(_on_true_ending_pressed)
	else:
		# 需要写信才能继续
		await get_tree().create_timer(0.4).timeout
		if decrypt_output:
			decrypt_output.append_text("\n\n[color=yellow]切换到「写信」标签页，用刚学的密码写一封信。[/color]")


## 下一章
func _on_next_chapter_pressed() -> void:
	print("[DEBUG] _on_next_chapter_pressed: letter_sent=", letter_sent, " chapter=", GameState.current_chapter)
	SoundManager.play_click()
	# 提示写信（不强制，但给明确引导）
	if not letter_sent and GameState.current_chapter < 6:
		print("[DEBUG] letter not sent, switching to write tab")
		await _switch_tab(1)  # 切到写信标签
		_set_write_output("[color=yellow]你还没写信。写完信后再继续下一章。[/color]\n[color=gray]（输入收件人、信件内容，选择加密工具，点击「加密发送」）[/color]")
		return
	if next_chapter_btn:
		next_chapter_btn.visible = false
	var next_chapter = GameState.current_chapter + 1
	print("[DEBUG] Advancing to chapter ", next_chapter)
	if next_chapter <= 6:
		GameState.set_chapter(next_chapter)
		print("[DEBUG] After set_chapter, current_chapter=", GameState.current_chapter)
		# 章节切换时自动保存
		SaveSystem.save_game()
		# 章节切换音效
		SoundManager.play_chapter_transition()


## 第六章真结局▼按钮
func _on_true_ending_pressed() -> void:
	if next_chapter_btn:
		next_chapter_btn.visible = false
	true_ending_triggered.emit()


## 第六章NG+结局▼按钮（打破循环）
func _on_ng_plus_ending_pressed() -> void:
	if next_chapter_btn:
		next_chapter_btn.visible = false
	ng_plus_ending_triggered.emit()


## 彩蛋CG▼按钮
func _on_easter_egg_pressed() -> void:
	if next_chapter_btn:
		next_chapter_btn.visible = false
	final_easter_egg_triggered.emit()


## 字数统计更新
func _update_write_char_count() -> void:
	if not _write_char_count or not write_input:
		return
	var count = write_input.text.length()
	_write_char_count.text = "%d %s" % [count, (I18nSystem.t("label.char_count") if I18nSystem else "字")]
	if count == 0:
		_write_char_count.add_theme_color_override("font_color", Color(0.5, 0.45, 0.2))
	elif count < 10:
		_write_char_count.add_theme_color_override("font_color", Color(1.0, 0.5, 0.3))
	else:
		_write_char_count.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
	# 状态提示
	if _write_status:
		if count == 0:
			_write_status.text = ""
		elif not chapter_decrypted and GameState.current_chapter < 6:
			_write_status.text = "提示: 先完成解密再写信"
		elif letter_sent:
			_write_status.text = "信已发送"
		else:
			_write_status.text = "写完后点击「加密发送」"


## 写信发送后解锁下一章工具
func _unlock_next_chapter_tools() -> void:
	var puzzle_id = _get_current_puzzle_id()
	if puzzle_id.is_empty():
		return
	var puzzle = PuzzleEngine.get_puzzle(puzzle_id)
	if puzzle.is_empty():
		return
	var unlocked_any = false
	if puzzle.has("unlock_tool") and not puzzle["unlock_tool"].is_empty():
		GameState.unlock_tool(puzzle["unlock_tool"])
		unlocked_any = true
	if puzzle.has("unlock_next") and not puzzle["unlock_next"].is_empty():
		GameState.unlock_tool(puzzle["unlock_next"])
		unlocked_any = true
	if unlocked_any:
		_refresh_tool_selector(true)
		_refresh_write_tool_selector()


## 加密发送（写信）
func _on_encrypt_pressed() -> void:
	if not chapter_decrypted and GameState.current_chapter != 6:
		_set_write_output("[color=red]请先完成当前章节的解密。[/color]")
		SoundManager.play_fail()
		return
	if write_input and write_input.text.strip_edges().is_empty():
		_set_write_output("[color=red]请输入信件内容。[/color]")
		SoundManager.play_fail()
		return
	var plaintext = write_input.text.strip_edges()
	var recipient = ""
	if recipient_input:
		recipient = recipient_input.text.strip_edges()
	if recipient.is_empty():
		_set_write_output("[color=red]请输入收件人。[/color]")
		return
	var key = ""
	if write_key_input:
		key = write_key_input.text.strip_edges()
	# 获取选中的加密工具
	var write_tool_id = "caesar_wheel"
	if write_tool_selector and write_tool_selector.item_count > 0 and write_tool_selector.selected >= 0:
		write_tool_id = write_tool_selector.get_item_metadata(write_tool_selector.selected)
	# 根据工具加密
	var encrypted = ""
	var method_name = ""
	match write_tool_id:
		"caesar_wheel":
			if key.is_empty():
				_set_write_output("[color=red]请输入移位量。[/color]")
				return
			encrypted = _caesar_encrypt(plaintext, key.to_int())
			method_name = "凯撒密码（移位 %s）" % key
		"vigenere":
			if key.is_empty():
				_set_write_output("[color=red]请输入密钥。[/color]")
				return
			encrypted = _vigenere_encrypt(plaintext, key)
			method_name = "维吉尼亚密码（密钥 %s）" % key
		"enigma":
			encrypted = "[Enigma加密: 转子 %s]" % key
			method_name = "Enigma（转子 %s）" % key
		"kerberos":
			encrypted = "[Kerberos: %s]" % key
			method_name = "Kerberos（%s）" % key
		"rsa_browser":
			encrypted = "[RSA加密: N=%s]" % key
			method_name = "RSA（N=%s）" % key
		"shamir":
			encrypted = "[Shamir: 碎片 %s]" % key
			method_name = "Shamir（%s）" % key
		"frequency":
			encrypted = plaintext
			method_name = "明文（频率统计不需要加密）"
		_:
			encrypted = plaintext
			method_name = "明文"
	letter_sent = true
	print("[DEBUG] Letter sent! letter_sent=true, chapter=", GameState.current_chapter)
	SoundManager.play_modem()
	# 写信发送后解锁下一章工具（原在解密成功时解锁，现推迟到写信后）
	_unlock_next_chapter_tools()
	# 彩蛋检测：收件人是ME，信件内容是ADYTUM，且用了RSA加密
	if recipient.to_upper() == "ME" and write_tool_id == "rsa_browser" and plaintext.to_upper() == "ADYTUM":
		_set_write_output("[color=green]信件已用%s加密并发送给ME。[/color]\n\n[color=yellow]等待回复...[/color]" % method_name)
		await get_tree().create_timer(2.0).timeout
		# 发出邮件信号，触发右下角邮件弹窗
		mail_received.emit(_generate_me_reply())
		# 如果不是第6章，仍然显示▼让玩家继续主线
		if GameState.current_chapter < 6 and chapter_decrypted:
			await get_tree().create_timer(1.0).timeout
			await _switch_tab(0)
			if next_chapter_btn:
				next_chapter_btn.visible = true
		return
	_set_write_output("[color=green]信件已用%s加密并发送给%s。[/color]\n\n[color=gray]加密结果：[/color]\n%s" % [method_name, recipient, encrypted])
	# 隐藏彩蛋检测：给Rover发送Wuthering Waves
	if recipient.to_lower() == "rover" and plaintext.to_lower() == "wuthering waves":
		var all_done = GameState.ww_mark_tool(write_tool_id)
		if all_done:
			# 集齐全部7种工具，触发彩蛋
			GameState.ww_mark_seen()
			ww_easter_egg_triggered.emit()
			return  # 彩蛋演出由Desktop接管，不自动切tab
	# 写信成功后，切回解密页并显示下一章按钮（第6章无下一章，不显示）
	await get_tree().create_timer(2.0).timeout
	await _switch_tab(0)
	if next_chapter_btn and GameState.current_chapter < 6:
		next_chapter_btn.visible = true
		print("[DEBUG] ▼ button shown after letter send, chapter=", GameState.current_chapter)


## 生成ME的回信（加密内容，玩家需要自己解密）
func _generate_me_reply() -> String:
	# 用凯撒移位3加密的彩蛋文本（玩家可以用字母转盘解密）
	var plaintext = "YOU FOUND ME. E.N. ERIC NEUMANN. 1997. YOU ARE HIM. ADYTUM MEANS THE INNERMOST SANCTUARY. YOU HAVE ALWAYS BEEN HERE."
	# 如果已经看过真结局，ME会额外透露B1的线索
	if GameState.true_ending_seen:
		plaintext += " P.S. THERE IS ANOTHER DOOR. B1 FLOOR. ERIC SEARCHED FOR YEARS. THE KEY IS IN TIME. TWO PRIME YEARS. ONE ON EVERY LETTER HE WROTE. ONE CARVED IN THE WALL. ASK L. FOR THE REST."
	return _caesar_encrypt(plaintext, 3)


## 凯撒加密（正向移位）
func _caesar_encrypt(text: String, shift: int) -> String:
	var result = ""
	for ch in text:
		if ch >= 'A' and ch <= 'Z':
			var code = ord(ch) - ord('A')
			code = (code + shift) % 26
			result += char(code + ord('A'))
		elif ch >= 'a' and ch <= 'z':
			var code = ord(ch) - ord('a')
			code = (code + shift) % 26
			result += char(code + ord('a'))
		else:
			result += ch
	return result


## 维吉尼亚加密
func _vigenere_encrypt(text: String, key: String) -> String:
	var result = ""
	var key_index = 0
	var key_upper = key.to_upper()
	if key_upper.is_empty():
		return text
	for ch in text:
		if ch >= 'A' and ch <= 'Z':
			var shift = ord(key_upper[key_index % key_upper.length()]) - ord('A')
			var code = ord(ch) - ord('A')
			code = (code + shift) % 26
			result += char(code + ord('A'))
			key_index += 1
		elif ch >= 'a' and ch <= 'z':
			var shift = ord(key_upper[key_index % key_upper.length()]) - ord('A')
			var code = ord(ch) - ord('a')
			code = (code + shift) % 26
			result += char(code + ord('a'))
			key_index += 1
		else:
			result += ch
	return result


func _get_current_puzzle_id() -> String:
	# 优先根据当前选中的工具确定谜题ID，而不是 GameState.current_chapter
	# 这样即使玩家在章节切换前手动切换工具，提示系统也能显示正确的提示
	match current_tool_id:
		"caesar_wheel": return "ch1_caesar"
		"vigenere": return "ch2_vigenere"
		"enigma": return "ch3_enigma"
		"kerberos": return "ch4_kerberos"
		"rsa_browser": return "ch5_rsa"
		"shamir": return "ch6_shamir"
		_:
			# 回退到章节映射
			match GameState.current_chapter:
				1: return "ch1_caesar"
				2: return "ch2_vigenere"
				3: return "ch3_enigma"
				4: return "ch4_kerberos"
				5: return "ch5_rsa"
				6: return "ch6_shamir"
				_: return ""


func _show_output(text: String) -> void:
	if decrypt_output:
		decrypt_output.scroll_following = false
		decrypt_output.text = text
		decrypt_output.scroll_to_line(0)


func _set_write_output(text: String) -> void:
	if write_output:
		write_output.scroll_following = false
		write_output.text = text
		write_output.scroll_to_line(0)


func _on_tool_unlocked(tool_id: String) -> void:
	# 解密成功流程中跳过输出刷新，避免覆盖成功动画和剧情文本
	# 工具选择器在 _on_puzzle_success 末尾统一刷新
	if _puzzle_success_handled:
		return
	_refresh_tool_selector()
	_refresh_write_tool_selector()
	if decrypt_output:
		var tool_name = tool_modules.get(tool_id, {}).get("name", tool_id)
		_show_output("[color=green]新工具已解锁: " + tool_name + "[/color]")


func _on_chapter_changed(chapter: int) -> void:
	print("[DEBUG] _on_chapter_changed: chapter=", chapter)
	await _setup_chapter(chapter)
	print("[DEBUG] _on_chapter_changed: _setup_chapter completed for chapter=", chapter)


func _on_puzzle_solved(puzzle_id: String) -> void:
	# PuzzleEngine发出solved信号时，触发解谜成功流程
	_on_puzzle_success(puzzle_id)


func _on_puzzle_attempt(puzzle_id: String, answer: String, success: bool) -> void:
	if not success:
		var count = _fail_counts.get(puzzle_id, 0) + 1
		_fail_counts[puzzle_id] = count
		# 2次失败后显示帮助按钮
		if count >= 2:
			_ensure_hint_button()
			if hint_btn:
				hint_btn.visible = true
		# 渐进式提示：根据章节动态决定触发阈值
		# 第一章2次、第二章3次、第三章起4次失败显示基础提示
		var base_threshold = _get_hint_threshold()
		# 用 call_deferred 延迟显示提示，避免被 _show_caesar_preview/_show_decrypt_preview 覆盖
		if count == base_threshold:
			call_deferred("_show_fail_reflection")
			call_deferred("_show_fallback_hint", puzzle_id)
		elif count == base_threshold + 2:
			call_deferred("_show_extended_hint", puzzle_id)
		elif count == base_threshold + 5:
			call_deferred("_show_critical_hint", puzzle_id)
	else:
		_fail_counts[puzzle_id] = 0
		if hint_btn:
			hint_btn.visible = false


## 获取当前章节的提示触发阈值
func _get_hint_threshold() -> int:
	match GameState.current_chapter:
		1: return 2
		2: return 3
		_: return 4


func _show_fallback_hint(puzzle_id: String) -> void:
	var puzzle = PuzzleEngine.get_puzzle(puzzle_id)
	if puzzle.is_empty():
		return
	var hint = puzzle.get("hint_after_3_fails", "")
	if not hint.is_empty() and decrypt_output:
		decrypt_output.append_text("\n\n[color=gray]" + hint + "[/color]")


## 解谜失败3次的内心反思（主角对自身能力的怀疑）
## 使用 call_deferred 延迟调用，避免被 _show_caesar_preview/_show_decrypt_preview 覆盖
func _show_fail_reflection() -> void:
	# 根据当前工具确定章节号，而不是 GameState.current_chapter
	var ch = _get_chapter_from_tool(current_tool_id)
	if ch == 0:
		ch = GameState.current_chapter
	var reflect_id = "puzzle_fail_reflection_ch" + str(ch)
	var reflect_text = NarrativeSystem.get_text(reflect_id)
	if reflect_text.is_empty() or reflect_text.begins_with("[文本缺失"):
		return
	if decrypt_output:
		decrypt_output.append_text("\n\n[color=#888899]" + reflect_text + "[/color]")


func _show_extended_hint(puzzle_id: String) -> void:
	# 第5次失败：给出具体方法方向，不给答案（从JSON数据读取）
	var puzzle = PuzzleEngine.get_puzzle(puzzle_id)
	if puzzle.is_empty():
		return
	var hint = puzzle.get("hint_extended", "")
	if not hint.is_empty() and decrypt_output:
		decrypt_output.append_text("\n\n[color=#ffaa44]" + hint + "[/color]")


func _show_critical_hint(puzzle_id: String) -> void:
	# 第8次失败：直接给出答案方向（从JSON数据读取）
	var puzzle = PuzzleEngine.get_puzzle(puzzle_id)
	if puzzle.is_empty():
		return
	var hint = puzzle.get("hint_critical", "")
	if not hint.is_empty() and decrypt_output:
		decrypt_output.append_text("\n\n[color=#ff6644]如果你实在解不开，答案在这里：[/color]\n[color=#ff6644]" + hint + "[/color]\n[color=gray]（密码学的乐趣在于过程。但如果卡住了，不妨看看答案，继续体验剧情。）[/color]")


## 创建帮助按钮（失败2次后出现）
func _ensure_hint_button() -> void:
	if hint_btn:
		return
	hint_btn = Button.new()
	hint_btn.text = "需要帮助？"
	hint_btn.visible = false
	hint_btn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint_btn.offset_left = 12
	hint_btn.offset_top = -68
	hint_btn.offset_right = 120
	hint_btn.offset_bottom = -44
	hint_btn.add_theme_font_size_override("font_size", 12)
	hint_btn.modulate = Color(0.8, 0.7, 0.4, 0.8)
	if not hint_btn.pressed.is_connected(_on_hint_btn_pressed):
		hint_btn.pressed.connect(_on_hint_btn_pressed)
	$DecryptPanel.add_child(hint_btn)


## 帮助按钮：重新显示当前等级的提示汇总
func _on_hint_btn_pressed() -> void:
	var puzzle_id = _get_current_puzzle_id()
	if puzzle_id.is_empty():
		return
	var count = _fail_counts.get(puzzle_id, 0)
	var threshold = _get_hint_threshold()
	if count < threshold:
		_show_output("[color=gray]再试几次。如果实在解不开，继续尝试会自动出现提示。[/color]")
		return
	_show_output("[color=yellow]—— 提示汇总 ——[/color]")
	_show_fallback_hint(puzzle_id)
	if count >= threshold + 2:
		_show_extended_hint(puzzle_id)
	if count >= threshold + 5:
		_show_critical_hint(puzzle_id)

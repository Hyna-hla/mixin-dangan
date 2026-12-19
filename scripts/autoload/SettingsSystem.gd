extends Node
## 设置系统 — 管理游戏全局设置，持久化到 user://settings.json

signal settings_changed()

var master_volume: float = 1.0
var sfx_volume: float = 0.8
var bgm_volume: float = 0.5
var crt_intensity: float = 1.0  # 0=关闭, 1=正常, 2=强
var text_speed: float = 1.0     # 0.5=慢, 1=正常, 2=快
var colorblind_mode: bool = false
var language: String = "zh"
var _extra_settings: Dictionary = {}  # 通用设置存储
var _crt_shader: Shader = null  # 缓存的CRT着色器引用
var _crt_nodes: Array = []  # 缓存已发现的CRT overlay节点

const SETTINGS_PATH := "user://settings.json"

func _ready() -> void:
	_crt_shader = load("res://assets/shaders/crt.gdshader")
	load_settings()
	_apply_settings()

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if not file:
		return
	var data = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(data) != TYPE_DICTIONARY:
		return
	master_volume = float(data.get("master_volume", 1.0)) if typeof(data.get("master_volume", 1.0)) == TYPE_FLOAT else 1.0
	sfx_volume = float(data.get("sfx_volume", 0.8)) if typeof(data.get("sfx_volume", 0.8)) == TYPE_FLOAT else 0.8
	bgm_volume = float(data.get("bgm_volume", 0.5)) if typeof(data.get("bgm_volume", 0.5)) == TYPE_FLOAT else 0.5
	crt_intensity = float(data.get("crt_intensity", 1.0)) if typeof(data.get("crt_intensity", 1.0)) == TYPE_FLOAT else 1.0
	text_speed = float(data.get("text_speed", 1.0)) if typeof(data.get("text_speed", 1.0)) == TYPE_FLOAT else 1.0
	colorblind_mode = data.get("colorblind_mode", false) if typeof(data.get("colorblind_mode", false)) == TYPE_BOOL else false
	language = data.get("language", "zh") if typeof(data.get("language", "zh")) == TYPE_STRING else "zh"
	_extra_settings = data.get("extra", {}) if typeof(data.get("extra", {})) == TYPE_DICTIONARY else {}

func save_settings() -> void:
	var data = {
		"master_volume": master_volume,
		"sfx_volume": sfx_volume,
		"bgm_volume": bgm_volume,
		"crt_intensity": crt_intensity,
		"text_speed": text_speed,
		"colorblind_mode": colorblind_mode,
		"language": language,
		"extra": _extra_settings,
	}
	var file = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()

func _apply_settings() -> void:
	# 主音量 — 控制全局 AudioServer Master 总线
	var master_db = linear_to_db(master_volume) if master_volume > 0.0 else -80.0
	AudioServer.set_bus_volume_db(0, master_db)
	# BGM 音量 — 控制章节BGM播放器
	if SoundManager._bgm_player:
		var bgm_db = linear_to_db(bgm_volume) if bgm_volume > 0.0 else -80.0
		SoundManager._bgm_player.volume_db = bgm_db
	# CRT 强度
	_apply_crt_intensity()

func _apply_crt_intensity() -> void:
	# 清理已销毁的缓存节点
	_crt_nodes = _crt_nodes.filter(func(n): return is_instance_valid(n))
	# 缓存为空时遍历场景树查找CRT节点
	if _crt_nodes.is_empty():
		var tree = get_tree()
		if not tree:
			return
		_collect_crt_nodes(tree.root)
	# 更新所有CRT节点的着色器参数
	for node in _crt_nodes:
		if is_instance_valid(node) and node.material is ShaderMaterial:
			_apply_crt_params(node.material as ShaderMaterial)

## 遍历场景树收集使用CRT着色器的节点（仅缓存为空时调用）
func _collect_crt_nodes(node: Node) -> void:
	if node is ColorRect and node.material is ShaderMaterial:
		var mat = node.material as ShaderMaterial
		if _crt_shader and mat.shader == _crt_shader:
			_crt_nodes.append(node)
	for child in node.get_children():
		_collect_crt_nodes(child)

## 设置单个CRT材质的着色器参数
func _apply_crt_params(mat: ShaderMaterial) -> void:
	match crt_intensity:
		0.0:
			mat.set_shader_parameter("scanline_strength", 0.0)
			mat.set_shader_parameter("aberration", 0.0)
			mat.set_shader_parameter("flicker", 0.0)
			mat.set_shader_parameter("vignette", 0.0)
			mat.set_shader_parameter("glitch_intensity", 0.0)
			mat.set_shader_parameter("static_noise", 0.0)
			mat.set_shader_parameter("phosphor_glow", 0.0)
		1.0:
			mat.set_shader_parameter("scanline_strength", 0.25)
			mat.set_shader_parameter("aberration", 0.5)
			mat.set_shader_parameter("flicker", 0.015)
			mat.set_shader_parameter("vignette", 0.3)
			mat.set_shader_parameter("glitch_intensity", 0.15)
			mat.set_shader_parameter("static_noise", 0.03)
			mat.set_shader_parameter("phosphor_glow", 0.2)
		2.0:
			mat.set_shader_parameter("scanline_strength", 0.4)
			mat.set_shader_parameter("aberration", 1.2)
			mat.set_shader_parameter("flicker", 0.03)
			mat.set_shader_parameter("vignette", 0.5)
			mat.set_shader_parameter("glitch_intensity", 0.3)
			mat.set_shader_parameter("static_noise", 0.06)
			mat.set_shader_parameter("phosphor_glow", 0.4)

## 创建设置面板（可在任意场景调用）
func create_settings_panel() -> AcceptDialog:
	var popup = AcceptDialog.new()
	popup.add_theme_font_size_override("font_size", 14)
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	popup.add_child(vbox)
	_fill_settings(popup, vbox)
	popup.confirmed.connect(popup.queue_free)
	popup.canceled.connect(popup.queue_free)
	return popup

# Rebuild after the option signal finishes, keeping the dialog and current values.
func _fill_settings(popup: AcceptDialog, vbox: VBoxContainer) -> void:
	if not is_instance_valid(popup) or popup.is_queued_for_deletion():
		return
	for row in vbox.get_children():
		vbox.remove_child(row)
		row.queue_free()
	popup.title = I18nSystem.t("settings.title")
	popup.ok_button_text = I18nSystem.t("button.confirm")
	# 主音量
	vbox.add_child(_make_slider_row(I18nSystem.t("settings.master_volume"), master_volume, 0.0, 1.0, 0.05,
		func(v): master_volume = v; _apply_settings(); save_settings()))
	# 音效音量
	vbox.add_child(_make_slider_row(I18nSystem.t("settings.sfx_volume"), sfx_volume, 0.0, 1.0, 0.05,
		func(v): sfx_volume = v; save_settings()))
	# BGM 音量
	vbox.add_child(_make_slider_row(I18nSystem.t("settings.bgm_volume"), bgm_volume, 0.0, 1.0, 0.05,
		func(v): bgm_volume = v; _apply_settings(); save_settings()))
	# CRT 强度
	vbox.add_child(_make_option_row(I18nSystem.t("settings.crt_intensity"), [I18nSystem.t("settings.crt.off"), I18nSystem.t("settings.crt.normal"), I18nSystem.t("settings.crt.strong")],
		int(crt_intensity),
		func(idx): crt_intensity = float(idx); _apply_crt_intensity(); save_settings()))
	# 打字速度
	vbox.add_child(_make_option_row(I18nSystem.t("settings.text_speed"), [I18nSystem.t("settings.speed.slow"), I18nSystem.t("settings.speed.normal"), I18nSystem.t("settings.speed.fast")],
		0 if text_speed < 0.75 else (2 if text_speed >= 1.5 else 1),
		func(idx): text_speed = [0.5, 1.0, 2.0][idx]; save_settings()))
	# 色弱模式
	vbox.add_child(_make_toggle_row(I18nSystem.t("settings.colorblind"), colorblind_mode,
		func(v): colorblind_mode = v; save_settings()))
	# 语言选择
	if I18nSystem:
		var langs = I18nSystem.get_available_langs()
		var lang_names: Array[String] = []
		var current_idx = 0
		for i in range(langs.size()):
			lang_names.append(I18nSystem.get_lang_name(langs[i]))
			if langs[i] == language:
				current_idx = i
		vbox.add_child(_make_option_row(I18nSystem.t("settings.language"), lang_names, current_idx,
			func(idx):
				I18nSystem.set_language(langs[idx])
				_fill_settings.call_deferred(popup, vbox)))

func _make_slider_row(label_text: String, value: float, min_v: float, max_v: float, step: float, on_change: Callable) -> HBoxContainer:
	var row = HBoxContainer.new()
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(144, 0)
	row.add_child(label)
	var slider = HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v): on_change.call(v))
	row.add_child(slider)
	return row

func _make_option_row(label_text: String, options: Array, selected: int, on_change: Callable) -> HBoxContainer:
	var row = HBoxContainer.new()
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(144, 0)
	row.add_child(label)
	var btn = OptionButton.new()
	for opt in options:
		btn.add_item(opt)
	btn.selected = selected
	btn.item_selected.connect(func(idx): on_change.call(idx))
	row.add_child(btn)
	return row

func _make_toggle_row(label_text: String, value: bool, on_change: Callable) -> HBoxContainer:
	var row = HBoxContainer.new()
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(144, 0)
	row.add_child(label)
	var btn = CheckButton.new()
	btn.button_pressed = value
	btn.toggled.connect(func(v): on_change.call(v))
	row.add_child(btn)
	return row

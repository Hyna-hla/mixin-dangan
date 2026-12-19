extends Node
## 国际化系统 — 中英日三语支持
## 翻译数据存储在 data/i18n/{lang}.json

signal language_changed(lang: String)

var current_lang: String = "zh"
var _translations: Dictionary = {}  # lang -> {key -> text}
var _available_langs: Array[String] = ["zh", "en", "ja"]

const LANG_NAMES: Dictionary = {
	"zh": "中文",
	"en": "English",
	"ja": "日本語",
}

func _ready() -> void:
	_load_all_translations()
	# 从设置加载语言偏好
	if SettingsSystem:
		current_lang = SettingsSystem.language if _translations.has(SettingsSystem.language) else "zh"
		SettingsSystem.language = current_lang

## 加载所有语言的翻译文件
func _load_all_translations() -> void:
	for lang in _available_langs:
		var path = "res://data/i18n/" + lang + ".json"
		if not FileAccess.file_exists(path):
			push_warning("I18n: 翻译文件不存在: " + path)
			continue
		var file = FileAccess.open(path, FileAccess.READ)
		if not file:
			continue
		var data = JSON.parse_string(file.get_as_text())
		file.close()
		if typeof(data) == TYPE_DICTIONARY:
			_translations[lang] = data

## 翻译文本
func t(key: String) -> String:
	for lang in [current_lang, "zh"]:
		var value = _translations.get(lang, {}).get(key)
		if value is String and not value.strip_edges().is_empty():
			return value
	return key

## 切换语言
func set_language(lang: String) -> void:
	if not _translations.has(lang):
		return
	if lang == current_lang:
		return
	current_lang = lang
	if SettingsSystem:
		SettingsSystem.language = lang
		SettingsSystem.save_settings()
	language_changed.emit(lang)

## 获取可用语言列表
func get_available_langs() -> Array[String]:
	var available: Array[String] = []
	for lang in _available_langs:
		if _translations.has(lang):
			available.append(lang)
	return available

## 获取语言显示名
func get_lang_name(lang: String) -> String:
	return LANG_NAMES.get(lang, lang)

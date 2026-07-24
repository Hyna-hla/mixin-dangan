extends Node
## 叙事系统
## 管理文本呈现、条件触发、二次曝光（通关后同一段文本含义变化）

signal text_displayed(text_id: String)

# 叙事文本库: { text_id: { "text": "...", "after_easter_egg": "...", "requires": "trigger_id" } }
var texts: Dictionary = {}
# 二周目叙事文本库（文件名含 _ng_ 的文件）
var ng_texts: Dictionary = {}


func _ready() -> void:
	_load_texts()


func _load_texts() -> void:
	var dir = DirAccess.open("res://data/narrative/")
	if not dir:
		push_warning("NarrativeSystem: cannot open data/narrative/")
		return
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if file_name.ends_with(".json"):
			_load_text_file("res://data/narrative/" + file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	print("NarrativeSystem: loaded %d texts (%d NG+)" % [texts.size(), ng_texts.size()])


func _load_text_file(path: String) -> void:
	var data = _load_json(path)
	if not data:
		return
	# 文件名含 _ng_ 的为二周目文本，存入独立字典
	var is_ng = path.contains("_ng_")
	var target = ng_texts if is_ng else texts
	for key in data:
		target[key] = data[key]


func _load_json(path: String) -> Dictionary:
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return {}
	var text = file.get_as_text()
	file.close()
	var json = JSON.new()
	if json.parse(text) != OK:
		return {}
	var data = json.data
	# JSON根节点可能为Array等非字典类型，需校验
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("NarrativeSystem: JSON root is not a Dictionary: " + path)
		return {}
	return data


## 获取文本（支持二次曝光 + 二周目切换）
func get_text(text_id: String) -> String:
	# 二周目优先从ng_texts取，回退到主文本库
	var source = ng_texts if GameState.is_new_game_plus else texts
	var text_data = source.get(text_id, {})
	if text_data.is_empty():
		# 回退到主文本库（防止NG+文本缺失）
		text_data = texts.get(text_id, {})
	if text_data.is_empty():
		return "[文本缺失: " + text_id + "]"

	# 二次曝光：彩蛋解锁后显示不同文本
	# 使用元进度easter_egg_seen（跨周目保留），而非easter_egg_unlocked（被reset清除）
	if GameState.easter_egg_seen and text_data.has("after_easter_egg"):
		return text_data["after_easter_egg"]

	# 暗线条件检查
	if text_data.has("requires_dark_trigger"):
		var trigger = text_data["requires_dark_trigger"]
		if not GameState.is_dark_line_triggered(trigger):
			# 暗线未触发，显示默认文本（如果有）
			return text_data.get("default", text_data.get("text", ""))

	return text_data.get("text", "")


## 显示文本并触发信号
func display_text(text_id: String) -> String:
	var text = get_text(text_id)
	text_displayed.emit(text_id)
	return text


## 获取软盘提示文本
func get_floppy_prompt(chapter: int) -> String:
	var text_id = "floppy_ch" + str(chapter)
	return get_text(text_id)


## 获取解密成功后的明文
func get_decrypted_text(puzzle_id: String) -> String:
	var text_id = puzzle_id + "_decrypted"
	return get_text(text_id)


## 获取工具解锁后的提示
func get_tool_unlock_text(tool_id: String) -> String:
	var text_id = "unlock_" + tool_id
	return get_text(text_id)


## 检查文本是否有二次曝光变体
func has_easter_egg_variant(text_id: String) -> bool:
	var source = ng_texts if GameState.is_new_game_plus else texts
	var text_data = source.get(text_id, {})
	if text_data.is_empty():
		text_data = texts.get(text_id, {})
	return text_data.has("after_easter_egg")

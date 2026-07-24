extends Node
## 全局游戏状态管理（Autoload单例）
## 管理游戏进度、工具解锁、钥匙串、碎片、暗线状态

signal tool_unlocked(tool_id: String)
signal fragment_collected(fragment_id: int)
signal dark_line_triggered(trigger_id: String)
signal chapter_changed(chapter: int)
signal b1_access_triggered()
signal endings_updated()

# 当前章节
var current_chapter: int = 0

# 二周目标志（运行时状态，reset时根据元进度自动判定）
var is_new_game_plus: bool = false

# 已解锁工具
var unlocked_tools: Array[String] = []

# 钥匙串（所有密钥）- key: key_id, value: {type, label, data}
var keychain: Dictionary = {}

# 碎片收集状态
var fragments: Dictionary = {
	1: false,  # 凯撒便条 - 数值2
	2: false,  # 美第奇密信 - 数值7
	3: false,  # Enigma日志 - 数值11
	4: false,  # 冷战备忘录 - 数值13
	5: false,  # RSA邮件 - 数值17
	6: false,  # 终章 - 数值19
}

# 碎片数值（素数）
var fragment_values: Dictionary = {
	1: 2,
	2: 7,
	3: 11,
	4: 13,
	5: 17,
	6: 19,
}

# 碎片对应的事件年份
var fragment_years: Dictionary = {
	1: -58,    # 公元前58年
	2: 1467,   # 文艺复兴
	3: 1941,   # 二战
	4: 1973,   # 冷战
	5: 2004,   # 现代
	6: 0,      # 现在（运行时填充）
}

# 暗线第一层触发状态
var dark_line_triggers: Dictionary = {}

# 彩蛋解锁状态
var easter_egg_unlocked: bool = false

# 最终选择
var final_choice: String = ""  # "remember" or "forget"

# ── 隐藏彩蛋：Wuthering Waves ──
var ww_tools_used: Dictionary = {}  # tool_id -> true
var ww_easter_egg_seen: bool = false
var lore_fragments_found: Dictionary = {}  # fragment_id -> true
const WW_REQUIRED_TOOLS: Array[String] = [
	"caesar_wheel", "frequency", "vigenere", "enigma",
	"kerberos", "rsa_browser", "shamir"
]

# ── 第三结局：B1圣殿之钥 ──
# 元进度（跨周目保存，reset不清除）
var true_ending_seen: bool = false
var easter_egg_seen: bool = false
var b1_unlocked: bool = false
const PROGRESS_PATH = "user://progress.json"


## 重置游戏状态（新游戏）— 不清除元进度
func reset() -> void:
	# 根据元进度判定是否为二周目（通关任一结局后进入二周目）
	is_new_game_plus = true_ending_seen or easter_egg_seen or b1_unlocked
	# 重建暗线映射表（PuzzleEngine作为autoload已就绪）
	if PuzzleEngine:
		PuzzleEngine.rebuild_dark_layer_map()
	current_chapter = 0
	unlocked_tools.clear()
	keychain.clear()
	for key in fragments:
		fragments[key] = false
	dark_line_triggers.clear()
	easter_egg_unlocked = false
	final_choice = ""


## ── 元进度管理（跨周目）──

func _ready() -> void:
	load_progress()

func mark_ending_seen(ending_type: String) -> void:
	match ending_type:
		"true":
			if not true_ending_seen:
				true_ending_seen = true
				endings_updated.emit()
		"easter_egg":
			if not easter_egg_seen:
				easter_egg_seen = true
				endings_updated.emit()
	save_progress()

func is_b1_available() -> bool:
	return true_ending_seen and easter_egg_seen and not b1_unlocked

func mark_b1_unlocked() -> void:
	b1_unlocked = true
	b1_access_triggered.emit()
	save_progress()

func load_progress() -> void:
	if not FileAccess.file_exists(PROGRESS_PATH):
		return
	var file = FileAccess.open(PROGRESS_PATH, FileAccess.READ)
	if not file:
		return
	var text = file.get_as_text()
	file.close()
	var data = JSON.parse_string(text)
	if data == null:
		return
	true_ending_seen = data.get("true_ending_seen", false)
	easter_egg_seen = data.get("easter_egg_seen", false)
	b1_unlocked = data.get("b1_unlocked", false)
	ww_easter_egg_seen = data.get("ww_easter_egg_seen", false)
	var saved_ww = data.get("ww_tools_used", {})
	ww_tools_used.clear()
	for key in saved_ww:
		ww_tools_used[key] = true
	var saved_lore = data.get("lore_fragments_found", {})
	lore_fragments_found.clear()
	for key in saved_lore:
		lore_fragments_found[key] = true

func save_progress() -> void:
	var data = {
		"true_ending_seen": true_ending_seen,
		"easter_egg_seen": easter_egg_seen,
		"b1_unlocked": b1_unlocked,
		"ww_easter_egg_seen": ww_easter_egg_seen,
		"ww_tools_used": ww_tools_used,
		"lore_fragments_found": lore_fragments_found,
	}
	var file = FileAccess.open(PROGRESS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()


## ── Wuthering Waves 隐藏彩蛋 ──

func ww_mark_tool(tool_id: String) -> bool:
	## 记录工具使用，返回是否集齐全部7种
	ww_tools_used[tool_id] = true
	save_progress()
	return ww_is_complete()

func ww_is_complete() -> bool:
	if ww_easter_egg_seen:
		return false
	for tool_id in WW_REQUIRED_TOOLS:
		if not ww_tools_used.get(tool_id, false):
			return false
	return true

func ww_mark_seen() -> void:
	ww_easter_egg_seen = true
	save_progress()


## 工具管理

func unlock_tool(tool_id: String) -> void:
	if tool_id not in unlocked_tools:
		unlocked_tools.append(tool_id)
		tool_unlocked.emit(tool_id)

func is_tool_unlocked(tool_id: String) -> bool:
	return tool_id in unlocked_tools


## 钥匙串管理

func add_key(key_id: String, key_data: Dictionary) -> void:
	keychain[key_id] = key_data

func has_key(key_id: String) -> bool:
	return keychain.has(key_id)

func get_key(key_id: String) -> Dictionary:
	return keychain.get(key_id, {})

func get_all_keys() -> Dictionary:
	return keychain


## 碎片管理

func collect_fragment(fragment_id: int) -> void:
	fragments[fragment_id] = true
	fragment_collected.emit(fragment_id)

func has_fragment(fragment_id: int) -> bool:
	return fragments.get(fragment_id, false)

func get_collected_fragment_count() -> int:
	var count = 0
	for id in fragments:
		if fragments[id]:
			count += 1
	return count

func get_fragment_value(fragment_id: int) -> int:
	return fragment_values.get(fragment_id, 0)

func get_fragment_year(fragment_id: int) -> int:
	return fragment_years.get(fragment_id, 0)


## 暗线管理

func trigger_dark_line(trigger_id: String) -> void:
	dark_line_triggers[trigger_id] = true
	dark_line_triggered.emit(trigger_id)

func is_dark_line_triggered(trigger_id: String) -> bool:
	return dark_line_triggers.get(trigger_id, false)

func get_dark_line_count() -> int:
	return dark_line_triggers.size()


## 章节管理

func set_chapter(chapter: int) -> void:
	if chapter != current_chapter:
		current_chapter = chapter
		chapter_changed.emit(chapter)


## 存档/读档

func save_game() -> Dictionary:
	return {
		"current_chapter": current_chapter,
		"unlocked_tools": unlocked_tools,
		"keychain": keychain,
		"fragments": fragments,
		"dark_line_triggers": dark_line_triggers,
		"easter_egg_unlocked": easter_egg_unlocked,
		"final_choice": final_choice,
	}

func load_game(data: Dictionary) -> void:
	# 读档时根据元进度重新判定二周目状态
	is_new_game_plus = true_ending_seen or easter_egg_seen or b1_unlocked
	if PuzzleEngine:
		PuzzleEngine.rebuild_dark_layer_map()
	current_chapter = data.get("current_chapter", 0)
	unlocked_tools.clear()
	var saved_tools = data.get("unlocked_tools", [])
	for tool_id in saved_tools:
		unlocked_tools.append(tool_id)
	keychain = data.get("keychain", {})
	# JSON反序列化后字典键为String，需转为int
	var saved_frags = data.get("fragments", {})
	for key in saved_frags:
		fragments[int(key)] = saved_frags[key]
	dark_line_triggers = data.get("dark_line_triggers", {})
	easter_egg_unlocked = data.get("easter_egg_unlocked", false)
	final_choice = data.get("final_choice", "")

func save_to_file(path: String) -> bool:
	var data = save_game()
	var file = FileAccess.open(path, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true

func load_from_file(path: String) -> bool:
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return false
	var text = file.get_as_text()
	file.close()
	var json = JSON.new()
	if json.parse(text) != OK:
		return false
	load_game(json.data)
	return true

extends Node
## 存档系统

const SAVE_PATH = "user://save.json"


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var data = {
		"chapter": GameState.current_chapter,
		"tools": GameState.unlocked_tools,
		"fragments": GameState.fragments,
		"keychain": GameState.keychain,
		"dark_line_triggers": GameState.dark_line_triggers,
		"easter_egg_unlocked": GameState.easter_egg_unlocked,
	}
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()
		print("SaveSystem: saved")


func load_game() -> void:
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var text = file.get_as_text()
	file.close()
	var data = JSON.parse_string(text)
	if data == null:
		return
	GameState.current_chapter = int(data.get("chapter", 1))
	# 读档时根据元进度重新判定二周目状态
	GameState.is_new_game_plus = GameState.true_ending_seen or GameState.easter_egg_seen or GameState.b1_unlocked
	# 重建暗线映射表
	if PuzzleEngine:
		PuzzleEngine.rebuild_dark_layer_map()
	GameState.unlocked_tools.clear()
	var saved_tools = data.get("tools", [])
	for tool_id in saved_tools:
		GameState.unlocked_tools.append(tool_id)
	var saved_frags = data.get("fragments", {})
	for key in saved_frags:
		GameState.fragments[int(key)] = saved_frags[key]
	GameState.keychain = data.get("keychain", {})
	GameState.dark_line_triggers = data.get("dark_line_triggers", {})
	GameState.easter_egg_unlocked = data.get("easter_egg_unlocked", false)
	print("SaveSystem: loaded chapter ", GameState.current_chapter)

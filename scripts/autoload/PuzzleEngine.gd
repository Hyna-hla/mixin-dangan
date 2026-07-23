extends Node
## 数据驱动的谜题引擎
## 每个谜题是JSON配置，不是硬编码
## 支持暗线回溯：用后续工具解旧谜题的隐藏层

signal puzzle_solved(puzzle_id: String)
signal puzzle_attempt(puzzle_id: String, answer: String, success: bool)
signal dark_layer_revealed(puzzle_id: String, tool_id: String)

# 已加载的谜题配置: { puzzle_id: config_dict }
var puzzles: Dictionary = {}

# 暗线映射: { puzzle_id: { tool_id: dark_puzzle_id } }
# 含义：用 tool_id 可以在 puzzle_id 上发现暗线隐藏层 dark_puzzle_id
var dark_layer_map: Dictionary = {
	"ch1_caesar": {
		"vigenere": "ch1_caesar_dark_vigenere",
	},
	"ch2_vigenere": {
		"enigma": "ch2_vigenere_dark_enigma",
	},
	"ch3_enigma": {
		"rsa_browser": "ch3_enigma_dark_rsa",
	},
	"ch4_kerberos": {
		"shamir": "ch4_kerberos_dark_shamir",
	},
	"ch5_rsa": {
		"frequency": "ch5_rsa_dark_frequency",
	},
}


func _ready() -> void:
	_load_puzzles()


func _load_puzzles() -> void:
	var dir = DirAccess.open("res://data/puzzles/")
	if not dir:
		push_warning("PuzzleEngine: cannot open data/puzzles/")
		return
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if file_name.ends_with(".json"):
			var path = "res://data/puzzles/" + file_name
			var data = _load_json(path)
			if data and data.has("id"):
				puzzles[data["id"]] = data
		file_name = dir.get_next()
	dir.list_dir_end()
	print("PuzzleEngine: loaded %d puzzles" % puzzles.size())


func _load_json(path: String) -> Dictionary:
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		push_warning("Cannot open: " + path)
		return {}
	var text = file.get_as_text()
	file.close()
	var json = JSON.new()
	var err = json.parse(text)
	if err != OK:
		push_warning("JSON parse error in %s: %s" % [path, json.get_error_message()])
		return {}
	return json.data


func get_puzzle(puzzle_id: String) -> Dictionary:
	return puzzles.get(puzzle_id, {})


## 尝试解谜
func attempt_solve(puzzle_id: String, answer: String) -> bool:
	var puzzle = get_puzzle(puzzle_id)
	if puzzle.is_empty():
		push_warning("Unknown puzzle: " + puzzle_id)
		return false

	var correct = puzzle.get("answer", "")
	# 统一比较：去除所有空格、转小写、中文逗号转英文
	var normalized_answer = answer.to_lower().replace(" ", "").replace("，", ",").strip_edges()
	var normalized_correct = correct.to_lower().replace(" ", "").replace("，", ",").strip_edges()
	var success = (normalized_answer == normalized_correct)

	puzzle_attempt.emit(puzzle_id, answer, success)

	if success:
		puzzle_solved.emit(puzzle_id)
		# 收集碎片
		if puzzle.has("fragment_id"):
			GameState.collect_fragment(puzzle["fragment_id"])
		# 解锁工具
		if puzzle.has("unlock_tool") and not puzzle["unlock_tool"].is_empty():
			GameState.unlock_tool(puzzle["unlock_tool"])
		# 解锁下一谜题的访问权限
		if puzzle.has("unlock_next") and not puzzle["unlock_next"].is_empty():
			GameState.unlock_tool(puzzle["unlock_next"])

	return success


## 检查用某工具是否可以解某谜题的暗线隐藏层
func can_reveal_dark_layer(puzzle_id: String, tool_id: String) -> bool:
	# 玩家必须已拥有该工具
	if not GameState.is_tool_unlocked(tool_id):
		return false
	# 必须已通关该谜题明线
	if not GameState.has_fragment(_get_fragment_id_for_puzzle(puzzle_id)):
		return false
	# 检查暗线映射
	if not dark_layer_map.has(puzzle_id):
		return false
	return dark_layer_map[puzzle_id].has(tool_id)


## 揭示暗线隐藏层
func reveal_dark_layer(puzzle_id: String, tool_id: String) -> Dictionary:
	if not can_reveal_dark_layer(puzzle_id, tool_id):
		return {}

	var dark_puzzle_id = dark_layer_map[puzzle_id][tool_id]
	var dark_puzzle = get_puzzle(dark_puzzle_id)
	dark_layer_revealed.emit(puzzle_id, tool_id)
	GameState.trigger_dark_line(puzzle_id + "_" + tool_id)
	return dark_puzzle


## 尝试解暗线谜题
func attempt_dark_solve(puzzle_id: String, tool_id: String, answer: String) -> bool:
	if not can_reveal_dark_layer(puzzle_id, tool_id):
		return false

	var dark_puzzle_id = dark_layer_map[puzzle_id][tool_id]
	var success = attempt_solve(dark_puzzle_id, answer)
	if success:
		GameState.trigger_dark_line(puzzle_id + "_" + tool_id + "_solved")
	return success


func _get_fragment_id_for_puzzle(puzzle_id: String) -> int:
	var puzzle = get_puzzle(puzzle_id)
	return puzzle.get("fragment_id", 0)


## 获取暗线映射表（供UI显示可用回溯）
func get_available_dark_layers() -> Array:
	var available = []
	for puzzle_id in dark_layer_map:
		for tool_id in dark_layer_map[puzzle_id]:
			if can_reveal_dark_layer(puzzle_id, tool_id):
				available.append({
					"puzzle_id": puzzle_id,
					"tool_id": tool_id,
					"dark_puzzle_id": dark_layer_map[puzzle_id][tool_id],
				})
	return available

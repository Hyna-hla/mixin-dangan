extends Node
## 数据驱动的谜题引擎
## 每个谜题是JSON配置，不是硬编码
## 支持暗线回溯：用后续工具解旧谜题的隐藏层

signal puzzle_solved(puzzle_id: String)
signal puzzle_attempt(puzzle_id: String, answer: String, success: bool)
signal dark_layer_revealed(puzzle_id: String, tool_id: String)

# 已加载的谜题配置: { puzzle_id: config_dict }
var puzzles: Dictionary = {}
# 二周目谜题配置（文件名含 _ng_ 的文件）
var ng_puzzles: Dictionary = {}

# 暗线映射: { puzzle_id: { tool_id: dark_puzzle_id } }
# 含义：用 tool_id 可以在 puzzle_id 上发现暗线隐藏层 dark_puzzle_id
var dark_layer_map: Dictionary = {}


func _ready() -> void:
	_load_puzzles()
	_build_dark_layer_map()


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
				var is_ng = file_name.contains("_ng_")
				if is_ng:
					ng_puzzles[data["id"]] = data
				else:
					puzzles[data["id"]] = data
		file_name = dir.get_next()
	dir.list_dir_end()
	print("PuzzleEngine: loaded %d puzzles (%d NG+)" % [puzzles.size(), ng_puzzles.size()])


## 从谜题数据的 dark_layers 字段动态构建暗线映射表
func _build_dark_layer_map() -> void:
	dark_layer_map.clear()
	# 二周目用NG+谜题的dark_layers，一周目用普通谜题的
	var sources = [puzzles, ng_puzzles] if GameState.is_new_game_plus else [puzzles]
	for src in sources:
		for puzzle_id in src:
			var puzzle = src[puzzle_id]
			if puzzle.has("dark_layers"):
				var dark_layers = puzzle["dark_layers"]
				# dark_layers 必须为字典：{ tool_id: { puzzle_id: ... } }
				if typeof(dark_layers) != TYPE_DICTIONARY:
					continue
				if not dark_layer_map.has(puzzle_id):
					dark_layer_map[puzzle_id] = {}
				for tool_id in dark_layers:
					var dark_info = dark_layers[tool_id]
					if typeof(dark_info) == TYPE_DICTIONARY:
						dark_layer_map[puzzle_id][tool_id] = dark_info.get("puzzle_id", "")

## 外部调用：二周目状态变更后重建暗线映射
func rebuild_dark_layer_map() -> void:
	_build_dark_layer_map()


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
	# 二周目优先返回NG+版本，回退到普通版本
	if GameState.is_new_game_plus and ng_puzzles.has(puzzle_id):
		return ng_puzzles[puzzle_id]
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
		# 工具解锁已移至 CipherApp._on_encrypt_pressed（写信发送后解锁）
		# 避免玩家跳过写信环节直接使用下章工具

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

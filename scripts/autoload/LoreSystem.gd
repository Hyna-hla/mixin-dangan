extends Node
## 隐藏传说碎片系统
## 持久化通过 GameState.lore_fragments_found 实现（保存在 progress.json）

signal fragment_found(id: String, title: String, text: String)

var _all_fragments: Array = []

func _ready() -> void:
	_load_fragments_data()

func _load_fragments_data() -> void:
	var path = "res://data/lore_fragments.json"
	if not FileAccess.file_exists(path):
		return
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return
	var data = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(data) == TYPE_ARRAY:
		_all_fragments = data

## 获取某个区域的所有碎片
func get_fragments_for_area(area_id: String) -> Array:
	var result = []
	for frag in _all_fragments:
		if frag.get("area", "") == area_id:
			result.append(frag)
	return result

## 检查碎片是否已发现
func find_fragment(id: String) -> bool:
	if not GameState:
		return false
	return GameState.lore_fragments_found.has(id)

## 收集碎片
func collect_fragment(id: String) -> bool:
	if not GameState:
		return false
	if GameState.lore_fragments_found.has(id):
		return false
	GameState.lore_fragments_found[id] = true
	GameState.save_progress()
	var frag = get_fragment_by_id(id)
	fragment_found.emit(id, frag.get("title", ""), frag.get("text", ""))
	return true

## 获取已发现数量
func get_found_count() -> int:
	if not GameState:
		return 0
	return GameState.lore_fragments_found.size()

## 获取总数
func get_total_count() -> int:
	return _all_fragments.size()

## 根据ID获取碎片数据
func get_fragment_by_id(id: String) -> Dictionary:
	for frag in _all_fragments:
		if frag.get("id", "") == id:
			return frag
	return {}

## 获取区域中第一个未发现的碎片（用于自动发现）
func get_next_undiscovered_in_area(area_id: String, chapter: int) -> Dictionary:
	for frag in _all_fragments:
		if frag.get("area", "") != area_id:
			continue
		if frag.get("requires_chapter", 1) > chapter:
			continue
		if not find_fragment(frag.get("id", "")):
			return frag
	return {}

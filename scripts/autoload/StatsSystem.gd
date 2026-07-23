extends Node
## 游戏统计系统 — 跟踪游玩时间、谜题尝试等

var play_time: float = 0.0
var puzzle_attempts: Dictionary = {}  # chapter -> count
var puzzle_successes: Dictionary = {}  # chapter -> count

func _process(delta: float) -> void:
	play_time += delta

func record_attempt(chapter: int) -> void:
	var key = str(chapter)
	puzzle_attempts[key] = puzzle_attempts.get(key, 0) + 1

func record_success(chapter: int) -> void:
	var key = str(chapter)
	puzzle_successes[key] = puzzle_successes.get(key, 0) + 1

func get_play_time_str() -> String:
	var hours = int(play_time / 3600)
	var minutes = int(play_time / 60) % 60
	var seconds = int(play_time) % 60
	return "%d:%02d:%02d" % [hours, minutes, seconds]

func get_total_attempts() -> int:
	var total = 0
	for key in puzzle_attempts:
		total += puzzle_attempts[key]
	return total

func get_total_successes() -> int:
	var total = 0
	for key in puzzle_successes:
		total += puzzle_successes[key]
	return total

func get_success_rate() -> float:
	var attempts = get_total_attempts()
	if attempts == 0:
		return 0.0
	return float(get_total_successes()) / float(attempts) * 100.0

func get_stats_summary() -> String:
	var lines = []
	lines.append("游玩时间: %s" % get_play_time_str())
	lines.append("解密尝试: %d 次" % get_total_attempts())
	lines.append("成功解密: %d 次" % get_total_successes())
	lines.append("成功率: %.1f%%" % get_success_rate())
	if LoreSystem:
		lines.append("传说碎片: %d / %d" % [LoreSystem.get_found_count(), LoreSystem.get_total_count()])
	lines.append("结局解锁: %d / 3" % _get_endings_count())
	return "\n".join(lines)

func _get_endings_count() -> int:
	var count = 0
	if GameState.true_ending_seen:
		count += 1
	if GameState.easter_egg_seen:
		count += 1
	if GameState.b1_unlocked:
		count += 1
	return count

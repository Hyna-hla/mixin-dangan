extends Node
## Steam 成就集成 — 优雅降级，无 Steam 时所有调用变为空操作
## 需要 GodotSteam 4.20+ 插件

signal achievement_unlocked(api_name: String)

var steam_available: bool = false

# 成就 API 名称（需与 Steamworks 后台配置一致）
const ACH_TRUE_ENDING := "ACH_TRUE_ENDING"
const ACH_EASTER_EGG := "ACH_EASTER_EGG"
const ACH_B1_UNLOCK := "ACH_B1_UNLOCK"
const ACH_WW_HIDDEN := "ACH_WW_HIDDEN"

func _ready() -> void:
	_initialize_steam()

func _initialize_steam() -> void:
	# 检查 Steam 单例是否存在（GodotSteam 未安装时不存在）
	if not Engine.has_singleton("Steam"):
		print("[Steamworks] GodotSteam 插件未安装，Steam 功能已禁用")
		steam_available = false
		return
	var Steam = Engine.get_singleton("Steam")
	# 开发测试用 AppID 480 (SpaceWar)，正式发布时替换为真实 AppID
	var resp = Steam.steamInitEx(480, false)
	if resp.get("status", 1) > 0:
		print("[Steamworks] Steam 初始化失败: %s" % resp.get("verbal", "unknown"))
		steam_available = false
		return
	steam_available = true
	print("[Steamworks] Steam 已连接: %s" % Steam.getPersonaName())

func _process(_delta: float) -> void:
	if not steam_available:
		return
	var Steam = Engine.get_singleton("Steam")
	Steam.run_callbacks()

## 解锁成就
func unlock_achievement(api_name: String) -> void:
	if not steam_available:
		return
	var Steam = Engine.get_singleton("Steam")
	# 检查是否已解锁，避免重复提交
	if Steam.getAchievement(api_name):
		return
	Steam.setAchievement(api_name)
	Steam.storeStats()
	print("[Steamworks] 成就解锁: %s" % api_name)
	achievement_unlocked.emit(api_name)

## 重置成就（测试用）
func clear_achievement(api_name: String) -> void:
	if not steam_available:
		return
	var Steam = Engine.get_singleton("Steam")
	Steam.clearAchievement(api_name)
	Steam.storeStats()

## 批量重置所有成就（测试用）
func clear_all_achievements() -> void:
	clear_achievement(ACH_TRUE_ENDING)
	clear_achievement(ACH_EASTER_EGG)
	clear_achievement(ACH_B1_UNLOCK)
	clear_achievement(ACH_WW_HIDDEN)

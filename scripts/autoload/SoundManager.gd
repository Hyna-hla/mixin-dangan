extends Node
## 程序化音效管理器
## 用AudioStreamWAV实时合成8-bit风格音效，无需外部音频文件

var _audio_players: Array[AudioStreamPlayer] = []
var _max_players: int = 6
var _muted: bool = false
var _ambient_player: AudioStreamPlayer = null
var _ambient_playing: bool = false
var _bgm_player: AudioStreamPlayer = null
var _bgm_playing: bool = false
var _current_bgm_chapter: int = -1
var _bgm_fade_tween: Tween = null

const SAMPLE_RATE := 44100

# 章节BGM音阶配置（五声音阶变体，营造不同氛围）
var _chapter_scales: Dictionary = {
	1: [261.63, 293.66, 329.63, 392.00, 440.00],  # C D E G A — 明亮，古罗马
	2: [220.00, 246.94, 293.66, 329.63, 369.99],  # A B D E F# — 中世纪神秘
	3: [196.00, 233.08, 261.63, 311.13, 349.23],  # G Bb C Eb F — 二战紧张
	4: [174.61, 207.65, 233.08, 277.18, 311.13],  # F G# Bb C# Eb — 冷战阴谋
	5: [164.81, 196.00, 220.00, 261.63, 293.66],  # E G A C D — 揭示真相
	6: [130.81, 155.56, 174.61, 207.65, 233.08],  # C Eb F G# Bb — 重组，低沉
}

func _ready() -> void:
	for i in range(_max_players):
		var player = AudioStreamPlayer.new()
		player.stream = null
		add_child(player)
		_audio_players.append(player)
	# 环境音专用播放器（持续循环）
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.stream = null
	_ambient_player.volume_db = -12.0
	add_child(_ambient_player)
	# BGM 专用播放器
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.stream = null
	_bgm_player.volume_db = -18.0
	add_child(_bgm_player)

## ── V21: 章节BGM系统 ──

## 播放章节BGM（4秒淡入）
func play_bgm(chapter: int) -> void:
	if _muted or _current_bgm_chapter == chapter:
		return
	# 立即停止旧BGM，不用淡出（避免旧stop_bgm回调杀掉新BGM）
	stop_bgm_instant()
	_current_bgm_chapter = chapter
	var scale: Array = _chapter_scales.get(chapter, _chapter_scales[1])
	# 生成 8 秒循环段落
	var duration = 8.0
	var samples = int(duration * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	# 用伪随机种子保证每次生成结果一致
	var seed_val = chapter * 12345.0
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		# 多层正弦波叠加，形成氛围和弦
		var note_idx = int(fmod(seed_val + t * 0.5, float(scale.size())))
		var freq1 = scale[note_idx % scale.size()]
		var freq2 = scale[(note_idx + 2) % scale.size()] * 0.5  # 低八度
		# 缓慢调制
		var lfo = sin(t * 0.15 * TAU) * 0.3 + 0.7
		var wave = sin(t * freq1 * TAU) * 0.15 * lfo
		wave += sin(t * freq2 * TAU) * 0.1 * lfo
		# 偶尔加入泛音
		if int(t * 2) % 3 == 0:
			wave += sin(t * freq1 * 2 * TAU) * 0.03
		# 环境噪声层
		wave += (randf() * 2.0 - 1.0) * 0.015
		var sample = int(wave * 16000.0)
		sample = clamp(sample, -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_bgm_player.stream = stream
	# 淡入
	_bgm_player.volume_db = -60.0
	_bgm_player.play()
	if _bgm_fade_tween:
		_bgm_fade_tween.kill()
	_bgm_fade_tween = create_tween()
	_bgm_fade_tween.tween_property(_bgm_player, "volume_db", -18.0, 4.0)
	_bgm_playing = true

## 停止BGM（3秒淡出）
func stop_bgm() -> void:
	if not _bgm_playing:
		return
	_bgm_playing = false
	_current_bgm_chapter = -1
	if _bgm_fade_tween:
		_bgm_fade_tween.kill()
	_bgm_fade_tween = create_tween()
	_bgm_fade_tween.tween_property(_bgm_player, "volume_db", -60.0, 3.0)
	_bgm_fade_tween.tween_callback(func():
		_bgm_player.stop()
		_bgm_player.stream = null
		_bgm_fade_tween = null
	)

## BGM 紧急停止（结局CG时立即切换）
func stop_bgm_instant() -> void:
	_bgm_playing = false
	_current_bgm_chapter = -1
	if _bgm_fade_tween:
		_bgm_fade_tween.kill()
		_bgm_fade_tween = null
	if _bgm_player.playing:
		_bgm_player.stop()
	_bgm_player.stream = null

## 播放键击音（打字机效果每个字符）
func play_key() -> void:
	if _muted:
		return
	_play_tone(800.0, 0.03, -0.7)

## 播放解密成功音（升调三连音）
func play_success() -> void:
	if _muted:
		return
	_play_tone(523.0, 0.1, -0.3)  # C5
	await get_tree().create_timer(0.1).timeout
	_play_tone(659.0, 0.1, -0.3)  # E5
	await get_tree().create_timer(0.1).timeout
	_play_tone(784.0, 0.2, -0.3)  # G5

## 播放解密失败音（低频嗡鸣）
func play_fail() -> void:
	if _muted:
		return
	_play_tone(150.0, 0.15, 0.5)

## 播放按钮点击音
func play_click() -> void:
	if _muted:
		return
	_play_tone(600.0, 0.02, -0.8)

## 播放工具切换音（短促电子音）
func play_switch() -> void:
	if _muted:
		return
	_play_tone(440.0, 0.05, -0.5)
	await get_tree().create_timer(0.05).timeout
	_play_tone(880.0, 0.05, -0.5)

## 播放蜡封碎裂音（噪声短脉冲）
func play_crack() -> void:
	if _muted:
		return
	_play_noise(0.15, -0.3)

## 播放通知弹出音（双音上升）
func play_notify() -> void:
	if _muted:
		return
	_play_tone(660.0, 0.06, -0.4)
	await get_tree().create_timer(0.06).timeout
	_play_tone(990.0, 0.08, -0.4)

## 播放章节切换音（低频到高频扫频）
func play_chapter() -> void:
	if _muted:
		return
	_play_sweep(200.0, 600.0, 0.5, -0.2)

## 播放开机硬盘音（噪声+低频）
func play_hdd() -> void:
	if _muted:
		return
	_play_noise(0.08, -0.6)
	await get_tree().create_timer(0.05).timeout
	_play_tone(120.0, 0.04, -0.7)

## 播放存档音（短促确认音）
func play_save() -> void:
	if _muted:
		return
	_play_tone(700.0, 0.05, -0.3)
	await get_tree().create_timer(0.05).timeout
	_play_tone(900.0, 0.08, -0.3)

## ── V18 新增音效 ──

## POST哔声（BIOS自检通过）
func play_boot_beep() -> void:
	if _muted:
		return
	_play_tone(1000.0, 0.08, -0.2)
	await get_tree().create_timer(0.1).timeout
	_play_tone(1000.0, 0.12, -0.2)

## 软驱寻道声（机械咔嗒+电机声）
func play_floppy() -> void:
	if _muted:
		return
	# 咔嗒声
	_play_noise(0.02, -0.4)
	await get_tree().create_timer(0.08).timeout
	_play_noise(0.02, -0.4)
	await get_tree().create_timer(0.06).timeout
	# 电机旋转声（低频方波）
	_play_tone(80.0, 0.3, -0.8)
	await get_tree().create_timer(0.15).timeout
	_play_noise(0.02, -0.5)
	await get_tree().create_timer(0.1).timeout
	_play_noise(0.02, -0.5)

## 错误蜂鸣（B1验证失败等）
func play_error() -> void:
	if _muted:
		return
	_play_tone(200.0, 0.1, 0.0)
	await get_tree().create_timer(0.12).timeout
	_play_tone(200.0, 0.1, 0.0)
	await get_tree().create_timer(0.12).timeout
	_play_tone(150.0, 0.2, 0.0)

## 门轴声（真结局开门）
func play_door() -> void:
	if _muted:
		return
	# 低频摩擦声 + 缓慢扫频
	_play_sweep(60.0, 120.0, 1.5, -0.4)
	await get_tree().create_timer(0.2).timeout
	_play_noise(0.8, -0.8)

## CRT高压通电声（开机瞬间）
func play_power_on() -> void:
	if _muted:
		return
	# 高频下降扫频，模拟CRT高压建立
	_play_sweep(2000.0, 400.0, 0.6, -0.5)

## 调制解调器声（发送加密信件）
func play_modem() -> void:
	if _muted:
		return
	# 握手音：高频脉冲序列
	_play_tone(1100.0, 0.05, -0.4)
	await get_tree().create_timer(0.06).timeout
	_play_tone(2100.0, 0.05, -0.4)
	await get_tree().create_timer(0.06).timeout
	_play_tone(1100.0, 0.05, -0.4)
	await get_tree().create_timer(0.08).timeout
	# 数据传输声（噪声脉冲）
	for i in range(5):
		_play_noise(0.04, -0.6)
		await get_tree().create_timer(0.06).timeout

## CG文本逐行出现音
func play_text_line() -> void:
	if _muted:
		return
	_play_tone(500.0, 0.04, -0.6)

## WW隐藏彩蛋：上升音阶+和弦
func play_ww_secret() -> void:
	if _muted:
		return
	var duration = 4.0
	var samples = int(duration * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		var progress = t / duration
		# 上升音阶：C4→E4→G4→C5→E5（五声音阶）
		var freq_index = int(progress * 5.0)
		var freqs = [261.6, 329.6, 392.0, 523.2, 659.2]
		var freq = freqs[clamp(freq_index, 0, 4)]
		# 平滑过渡
		var note_t = (progress * 5.0) - float(freq_index)
		var envelope = sin(note_t * PI) * 0.5
		# 最后一秒叠加三和弦
		var chord = 0.0
		if progress > 0.75:
			var chord_vol = (progress - 0.75) / 0.25
			chord = (sin(t * 523.2 * TAU) + sin(t * 659.2 * TAU) + sin(t * 783.9 * TAU)) * 0.15 * chord_vol
		var sample = int((sin(t * freq * TAU) * envelope * 0.4 + chord) * 16000.0)
		sample = clamp(sample, -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	var player = _get_player()
	player.stream = stream
	player.volume_db = -6.0
	player.play()


## UI悬停音效（轻微）
func play_hover() -> void:
	if _muted:
		return
	_play_tone(1200.0, 0.02, -0.8)

## 章节切换音效（上升音阶）
func play_chapter_transition() -> void:
	if _muted:
		return
	var notes = [261.6, 329.6, 392.0, 523.2]
	for i in range(notes.size()):
		await get_tree().create_timer(i * 0.08).timeout
		if not _muted:
			_play_tone(notes[i], 0.15, -0.6)

## 谜题失败音效（下降音）
func play_puzzle_fail() -> void:
	if _muted:
		return
	_play_tone(200.0, 0.3, -0.5)
	await get_tree().create_timer(0.1).timeout
	if not _muted:
		_play_tone(150.0, 0.3, -0.5)

## 工具解锁音效（和弦）
func play_tool_unlock() -> void:
	if _muted:
		return
	var notes = [392.0, 493.9, 587.3]
	for i in range(notes.size()):
		_play_tone(notes[i], 0.4, -0.5)

## 信件送达音效
func play_letter_delivered() -> void:
	if _muted:
		return
	_play_tone(880.0, 0.08, -0.6)
	await get_tree().create_timer(0.1).timeout
	if not _muted:
		_play_tone(1100.0, 0.12, -0.6)

## 启动环境嗡鸣（CRT持续低频嗡嗡声）
func play_ambient_start() -> void:
	if _ambient_playing or _muted:
		return
	_ambient_playing = true
	var samples = int(2.0 * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		# 低频嗡鸣 + 缓慢调制
		var hum = sin(t * 50.0 * TAU) * 0.3
		var mod = sin(t * 0.5 * TAU) * 0.1
		var noise = (randf() * 2.0 - 1.0) * 0.05
		var sample = int((hum + mod + noise) * 8000.0)
		sample = clamp(sample, -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_ambient_player.stream = stream
	_ambient_player.play()

## 停止环境嗡鸣
func play_ambient_stop() -> void:
	if not _ambient_playing:
		return
	_ambient_playing = false
	_ambient_player.stop()
	_ambient_player.stream = null

## 静音切换
func toggle_mute() -> void:
	_muted = not _muted
	if _muted:
		if _ambient_playing:
			_ambient_player.stop()
		if _bgm_playing:
			_bgm_player.stop()
	else:
		if _ambient_playing:
			_ambient_player.play()
		if _bgm_playing:
			_bgm_player.play()

func is_muted() -> bool:
	return _muted

# ── 内部实现 ──

func _get_player() -> AudioStreamPlayer:
	for player in _audio_players:
		if not player.playing:
			return player
	return _audio_players[0]

func _play_tone(freq: float, duration: float, vol_db: float) -> void:
	var player = _get_player()
	var samples = int(duration * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		# 方波 + 衰减包络（8-bit风格）
		var env = exp(-t * 8.0)
		var square = 1.0 if sin(t * freq * TAU) >= 0.0 else -1.0
		var sample = int(square * env * 16000.0)
		# 限幅
		sample = clamp(sample, -32767, 32767)
		# 小端序写入
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	player.stream = stream
	player.volume_db = vol_db
	player.play()

func _play_noise(duration: float, vol_db: float) -> void:
	var player = _get_player()
	var samples = int(duration * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		var env = exp(-t * 15.0)
		var noise = (randf() * 2.0 - 1.0)
		var sample = int(noise * env * 14000.0)
		sample = clamp(sample, -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	player.stream = stream
	player.volume_db = vol_db
	player.play()

func _play_sweep(freq_start: float, freq_end: float, duration: float, vol_db: float) -> void:
	var player = _get_player()
	var samples = int(duration * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		var progress = float(i) / samples
		var freq = lerpf(freq_start, freq_end, progress)
		var env = sin(t * freq * TAU) * exp(-t * 2.0)
		var sample = int(env * 12000.0)
		sample = clamp(sample, -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	player.stream = stream
	player.volume_db = vol_db
	player.play()

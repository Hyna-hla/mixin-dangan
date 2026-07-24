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
# 静音期间BGM是否被"暂停"（区别于被显式stop）
var _bgm_paused_by_mute: bool = false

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
## 三层复合结构：低音线（方波根音）+ 中音旋律（正弦五声音阶）+ 高频氛围层（泛音+LFO）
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
	var rng = RandomNumberGenerator.new()
	rng.seed = chapter * 7919
	# 相位累积（避免高频时浮点精度下降导致失真）
	var phase_bass = 0.0
	var phase_mel = 0.0
	var phase_harm = 0.0
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		# ── 第1层：低音线（每2秒换根音，方波低两个八度，缓慢起伏）──
		var bass_idx = int(t * 0.5) % scale.size()
		var bass_freq = scale[bass_idx] * 0.25
		phase_bass += bass_freq * TAU / SAMPLE_RATE
		var bass_env = 0.6 + 0.4 * sin(t * 0.5 * TAU)
		var bass = (1.0 if sin(phase_bass) >= 0.0 else -1.0) * 0.12 * bass_env
		# ── 第2层：中音旋律（每0.5秒切换音，正弦波，每音独立包络）──
		var mel_idx = int(fmod(seed_val + t * 2.0, float(scale.size())))
		var mel_freq = scale[mel_idx % scale.size()]
		phase_mel += mel_freq * TAU / SAMPLE_RATE
		var mel_env = sin(fmod(t * 2.0, 1.0) * PI)
		var mel = sin(phase_mel) * 0.1 * mel_env
		# ── 第3层：高频氛围（高八度泛音，0.3Hz LFO缓慢调制）──
		var harm_freq = mel_freq * 2.0
		phase_harm += harm_freq * TAU / SAMPLE_RATE
		var lfo = sin(t * 0.3 * TAU) * 0.5 + 0.5
		var harm = sin(phase_harm) * 0.03 * lfo
		# 环境噪声层
		var noise = (rng.randf() * 2.0 - 1.0) * 0.01
		var wave = bass + mel + harm + noise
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
	_bgm_paused_by_mute = false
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
	_bgm_paused_by_mute = false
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

## 播放解密成功音（上升音阶 C5→E5→G5→C6 + C大调和弦收尾）
func play_success() -> void:
	if _muted:
		return
	_play_tone(523.0, 0.08, -0.3)  # C5
	await get_tree().create_timer(0.08).timeout
	if _muted:
		return
	_play_tone(659.0, 0.08, -0.3)  # E5
	await get_tree().create_timer(0.08).timeout
	if _muted:
		return
	_play_tone(784.0, 0.08, -0.3)  # G5
	await get_tree().create_timer(0.08).timeout
	if _muted:
		return
	# C大调和弦收尾（C5+E5+G5+C6），更有成就感
	_play_chord([523.0, 659.0, 784.0, 1046.0], 0.35, -0.3)

## 播放解密失败音（下降音阶 + 三全音不协和音程）
func play_fail() -> void:
	if _muted:
		return
	_play_tone(300.0, 0.1, -0.5)
	await get_tree().create_timer(0.1).timeout
	if _muted:
		return
	_play_tone(250.0, 0.1, -0.5)
	await get_tree().create_timer(0.1).timeout
	if _muted:
		return
	# 三全音（增四度，最不协和音程）G#3 + D4，营造挫败感
	_play_chord([207.65, 293.66], 0.3, -0.5)

## 播放按钮点击音（正弦波短音，比方波柔和不刺耳）
func play_click() -> void:
	if _muted:
		return
	_play_blip(600.0, 0.03, -0.8)

## 播放工具切换音（短促电子音，正弦波双音上升）
func play_switch() -> void:
	if _muted:
		return
	_play_blip(440.0, 0.04, -0.5)
	await get_tree().create_timer(0.04).timeout
	if _muted:
		return
	_play_blip(880.0, 0.05, -0.5)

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
## 模拟80年代486电脑压电蜂鸣器：方波 + 40Hz颤动 + 快速起音包络
func play_boot_beep() -> void:
	if _muted:
		return
	_play_buzzer(1000.0, 0.1, -0.2)
	await get_tree().create_timer(0.12).timeout
	if _muted:
		return
	_play_buzzer(1000.0, 0.15, -0.2)

## 软驱寻道声（磁头加载 + 步进电机多段咔嗒 + 电机旋转 + 定位 + 读取尾声）
func play_floppy() -> void:
	if _muted:
		return
	# 磁头加载咔嗒
	_play_noise_click(0.012, -0.4)
	await get_tree().create_timer(0.06).timeout
	if _muted:
		return
	# 步进电机寻道（5段咔嗒，间隔递增模拟磁头移动）
	for i in range(5):
		if _muted:
			return
		_play_noise_click(0.01, -0.5)
		await get_tree().create_timer(0.035 + i * 0.005).timeout
	# 电机旋转声（低频方波嗡嗡）
	if _muted:
		return
	_play_tone(70.0, 0.35, -1.0)
	await get_tree().create_timer(0.12).timeout
	if _muted:
		return
	# 磁头定位咔嗒
	_play_noise_click(0.012, -0.5)
	await get_tree().create_timer(0.1).timeout
	if _muted:
		return
	# 读取尾声（轻微噪声）
	_play_noise(0.08, -1.0)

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
## 低频摩擦扫频 + 门体低频震动 + 混响尾音 + 低频拖尾
func play_door() -> void:
	if _muted:
		return
	# 低频摩擦声 + 缓慢扫频（门轴转动）
	_play_sweep(50.0, 100.0, 1.2, -0.4)
	await get_tree().create_timer(0.3).timeout
	if _muted:
		return
	# 门体震动（低频持续，营造重量感）
	_play_tone(80.0, 0.6, -0.6)
	await get_tree().create_timer(0.2).timeout
	if _muted:
		return
	# 混响尾音（衰减噪声模拟空间反射）
	_play_noise(0.8, -1.0)
	await get_tree().create_timer(0.1).timeout
	if _muted:
		return
	# 低频拖尾（重量感余韵）
	_play_tone(50.0, 1.0, -0.8)

## CRT高压通电声（开机瞬间）
## 低频嗡鸣渐起（高压建立）+ 高频下降扫频（高压稳定）
func play_power_on() -> void:
	if _muted:
		return
	# 低频嗡鸣渐起（CRT高压建立"嗡——"感）
	_play_swell(120.0, 0.3, -0.6)
	await get_tree().create_timer(0.2).timeout
	if _muted:
		return
	# 高频下降扫频（高压稳定）
	_play_sweep(2000.0, 400.0, 0.5, -0.5)

func play_power_off() -> void:
	if _muted:
		return
	# 高频急降扫频（高压释放）
	_play_sweep(600.0, 60.0, 0.3, -0.3)
	# 噪声爆裂（"嘭"的急降感）
	_play_noise(0.15, -0.4)

## CRT暖机三阶段音（嗡鸣→高频啸叫→稳定）
func play_crt_warmup() -> void:
	if _muted:
		return
	# 阶段1：低频嗡鸣渐起（高压建立）
	_play_swell(100.0, 0.8, -0.8)
	await get_tree().create_timer(0.8).timeout
	if _muted:
		return
	# 阶段2：高频啸叫（CRT行频特征音，模拟15kHz行频降至可听范围）
	_play_sweep(3000.0, 1500.0, 0.6, -1.2)
	await get_tree().create_timer(0.6).timeout
	if _muted:
		return
	# 阶段3：稳定嗡鸣（持续低频，暖机完成）
	_play_tone(120.0, 0.5, -0.7)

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
			_bgm_paused_by_mute = true
	else:
		if _ambient_playing:
			_ambient_player.play()
		# 仅恢复"被静音暂停"的BGM；若静音期间BGM被显式停止
		# （结局CG/返回主菜单调用 stop_bgm_instant），_bgm_playing 已为 false
		# 且 stream 被清空，此时不应恢复
		if _bgm_paused_by_mute and _bgm_playing and _bgm_player.stream != null:
			_bgm_player.play()
		_bgm_paused_by_mute = false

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

## 扫频（相位累积，避免频率变化时爆音/失真）
func _play_sweep(freq_start: float, freq_end: float, duration: float, vol_db: float) -> void:
	var player = _get_player()
	var samples = int(duration * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	var phase = 0.0
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		var progress = float(i) / samples
		var freq = lerpf(freq_start, freq_end, progress)
		phase += freq * TAU / SAMPLE_RATE
		var env = exp(-t * 2.0)
		var sample = int(sin(phase) * env * 12000.0)
		sample = clamp(sample, -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	player.stream = stream
	player.volume_db = vol_db
	player.play()

## 和弦（多频率正弦波叠加，相位累积避免拍频失真）
func _play_chord(freqs: Array, duration: float, vol_db: float) -> void:
	var player = _get_player()
	var samples = int(duration * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	var phases: Array = []
	phases.resize(freqs.size())
	for j in range(freqs.size()):
		phases[j] = 0.0
	var inv_n = 1.0 / float(freqs.size())
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		var env = exp(-t * 3.0)
		var wave = 0.0
		for j in range(freqs.size()):
			phases[j] += freqs[j] * TAU / SAMPLE_RATE
			wave += sin(phases[j])
		wave *= inv_n
		var sample = int(wave * env * 16000.0)
		sample = clamp(sample, -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	player.stream = stream
	player.volume_db = vol_db
	player.play()

## 正弦波短音（快速衰减，比方波柔和，用于按钮/切换音）
func _play_blip(freq: float, duration: float, vol_db: float) -> void:
	var player = _get_player()
	var samples = int(duration * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	var phase = 0.0
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		phase += freq * TAU / SAMPLE_RATE
		var env = exp(-t * 30.0)
		var sample = int(sin(phase) * env * 14000.0)
		sample = clamp(sample, -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	player.stream = stream
	player.volume_db = vol_db
	player.play()

## 压电蜂鸣器声（方波 + 40Hz颤动 + 快速起音包络，模拟486 BIOS蜂鸣器）
func _play_buzzer(freq: float, duration: float, vol_db: float) -> void:
	var player = _get_player()
	var samples = int(duration * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	var phase = 0.0
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		phase += freq * TAU / SAMPLE_RATE
		# 压电蜂鸣器颤动
		var tremolo = 1.0 + sin(t * 40.0 * TAU) * 0.05
		var square = 1.0 if sin(phase) >= 0.0 else -1.0
		# 快速起音 + 缓慢衰减
		var env = (1.0 - exp(-t * 200.0)) * exp(-t * 5.0)
		var sample = int(square * env * tremolo * 12000.0)
		sample = clamp(sample, -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	player.stream = stream
	player.volume_db = vol_db
	player.play()

## 带通噪声咔嗒（低通滤波白噪声 + 快速衰减，模拟机械咔嗒声）
func _play_noise_click(duration: float, vol_db: float) -> void:
	var player = _get_player()
	var samples = int(duration * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	var lp = 0.0
	var alpha_lp = 0.3
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		var env = exp(-t * 40.0)
		var white = (randf() * 2.0 - 1.0)
		lp = lp + alpha_lp * (white - lp)
		var sample = int(lp * env * 16000.0)
		sample = clamp(sample, -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	player.stream = stream
	player.volume_db = vol_db
	player.play()

## 渐起音（从0渐增到满振幅，模拟CRT高压建立"嗡——"的渐起感）
func _play_swell(freq: float, duration: float, vol_db: float) -> void:
	var player = _get_player()
	var samples = int(duration * SAMPLE_RATE)
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	var data = PackedByteArray()
	data.resize(samples * 2)
	var phase = 0.0
	for i in range(samples):
		var t = float(i) / SAMPLE_RATE
		phase += freq * TAU / SAMPLE_RATE
		# 渐起包络（从0指数趋近1）
		var env = 1.0 - exp(-t * 8.0)
		var sample = int(sin(phase) * env * 14000.0)
		sample = clamp(sample, -32767, 32767)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	stream.data = data
	player.stream = stream
	player.volume_db = vol_db
	player.play()

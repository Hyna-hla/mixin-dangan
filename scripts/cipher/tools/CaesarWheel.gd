extends Control
## 凯撒字母转盘工具
## 玩家拖动外圈对齐字母，实时显示移位后的文本
## agoo 0级 - 教学：试25种移位找通顺明文

@onready var outer_wheel: Control = $OuterWheel
@onready var inner_wheel: Control = $InnerWheel
@onready var shift_label: Label = $ShiftLabel
@onready var preview_text: RichTextLabel = $PreviewText
@onready var confirm_button: Button = $ConfirmButton

# 当前移位量
var current_shift: int = 0
# 输入的密文
var cipher_text: String = ""
# 是否正在拖动
var dragging: bool = false


func _ready() -> void:
	if confirm_button:
		confirm_button.pressed.connect(_on_confirm)


## 设置密文并开始解密
func set_cipher(text: String) -> void:
	cipher_text = text.to_upper()
	current_shift = 0
	_update_preview()


## 应用凯撒移位解密
func _caesar_decrypt(text: String, shift: int) -> String:
	var result = ""
	for ch in text:
		if ch >= 'A' and ch <= 'Z':
			var code = ord(ch) - ord('A')
			code = (code - shift + 26) % 26
			result += char(code + ord('A'))
		else:
			result += ch
	return result


## 更新预览
func _update_preview() -> void:
	if shift_label:
		shift_label.text = "移位: " + str(current_shift)
	if preview_text and not cipher_text.is_empty():
		var decrypted = _caesar_decrypt(cipher_text, current_shift)
		preview_text.text = decrypted


## 输入处理：鼠标拖动改变移位量
func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				# 检测是否点在转盘上
				var local = outer_wheel.get_local_mouse_position() if outer_wheel else Vector2.ZERO
				var center = outer_wheel.size / 2 if outer_wheel else Vector2.ZERO
				if local.distance_to(center) < 100:
					dragging = true
			else:
				dragging = false
	elif event is InputEventMouseMotion and dragging:
		# 根据鼠标移动方向改变移位量
		# 简化版：左右拖动改变移位
		if abs(event.relative.x) > 2:
			current_shift = (current_shift + int(sign(event.relative.x)) + 26) % 26
			_update_preview()


## 确认当前移位
func _on_confirm() -> void:
	var decrypted = _caesar_decrypt(cipher_text, current_shift)
	# 通过CipherApp尝试解谜
	# 解谜验证由PuzzleEngine处理
	if GameState.current_chapter == 1:
		var success = PuzzleEngine.attempt_solve("ch1_caesar", str(current_shift))
		if success:
			preview_text.text = "[color=green]蜡封碎裂。解密成功。[/color]"
		else:
			preview_text.text = "[color=yellow]移位" + str(current_shift) + "：文本不通顺。继续尝试。[/color]"

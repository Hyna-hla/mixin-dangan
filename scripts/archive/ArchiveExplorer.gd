extends Control
## 档案馆探索系统
## 2D平面地图，点击区域探索，寻找密文和线索

signal closed()

# 档案区域数据（乱序，不按章节排列）
# clue字段混合真实线索与误导性信息，玩家需自行判断
var areas: Array[Dictionary] = [
	{
		"id": "server",
		"name": "服务器机房",
		"desc": "机柜深处传出持续的低频嗡鸣，绿色指示灯在黑暗里明灭不定，频率没有规律。这间屋子保管着档案馆所有被切碎又拼回来的数据。磁带架上少了一盒，标签写着1997。",
		"chapter": 6,
		"clue": "维护日志中间有一行被划掉但仍可辨认：\"内存清理协议已执行。CTL-003号对象数据清除完毕。\"\n\n机柜背后的墙上，有人用尖锐物体刻了一行小字：\"不要相信指示灯。绿色不代表正常。\""
	},
	{
		"id": "hallway",
		"name": "走廊",
		"desc": "日光灯坏了一根，剩下那根把走廊照得发青。墙上的平面图褪了色，其中一块被人涂黑了。走廊尽头那扇门没有编号，门面积着厚灰。",
		"chapter": 0,
		"clue": "平面图上标注了六个区域，但有一个被涂黑了。旁边写着\"E.N. 1997\"\n\n墙角的灭火器箱上有人用马克笔写了一行字：\"这里的一切都是真的。除了让你看到的那些。\"\n\n门框旁边的墙上有几组竖线刻痕，像是某种计数。五组，每组四竖一斜。二十五个。",
		"clue_after_endings": "涂黑的部分被刮开了一些。底下露出另一层平面图——B1层。\nB1层平面图上刻着一行字：\"1951年封存。审批人：CTL-001。\"\n水泥墙面有凿痕，有人试图找到通往B1的楼梯，但没有成功。\n\n那二十五道刻痕重新看：五个名字，每个名字五画。第一个是E.N.。"
	},
	{
		"id": "desk",
		"name": "埃里克的办公桌",
		"desc": "桌腿垫着一本电话簿，桌面被咖啡渍洇成深浅不一的地图。抽屉半开着，钢笔帽上刻着E.N.。散落的纸片都在跟数字较劲，大部分算到一半就停了。",
		"chapter": 5,
		"clue": "\"素数太近会有漏洞——埃里克\"\n\n月历背面写着：\"如果钥匙不在锁里，就在造锁的人手里。\"\n\n一张便签纸上写着算式：\"√3233 ≈ 56.8。从1开始搜？太慢。从55？55=5×11不行。从56？56=2³×7不行。\" 便签被揉皱了，像是埃里克放弃了这个方向。\n\n书页间夹着一张照片：一个男人站在档案馆门口，身旁空着一个人的位置。照片背面写着\"1994.12 林摄\"。",
		"clue_after_endings": "键盘下面藏着一张折了好几次的纸条，字迹潦草：\n\n\"如果你找到了这个，说明你已经走完了两条路。\nB1的钥匙不在档案里。它在时间里。\n两个素数年。一个是我找到门的那年——你看得到，每封信上都有。\n一个是门被封死的那年——刻在走廊的墙上。\n相乘就是N。\ne不在我的笔记里。去问林。\n——E.N. 1997.12.08\""
	},
	{
		"id": "ancient",
		"name": "公元前档案区",
		"desc": "空气里压着陈年的霉味和竹简的涩。架子最高层放着亚历山大图书馆的焦黑残片。这片区域收藏的东西都被烧过——竹简、石片、手稿，烧法不同，理由一样。",
		"chapter": 1,
		"clue": "竹简背面有人用现代钢笔写了一行字：\"焚书和加密做的是同一件事——决定谁能看到真相。\"\n\n石片裂缝处夹着一张极小的纸条：\"移位7试试。\" 但纸条的墨水颜色和埃里克惯用的不同——像是另一个人写的。\n\n竹简最后一枚的背面刻着四个字：\"天机不可泄露\"。旁边有人用铅笔批注：\"但总有人在泄露。否则你来这干嘛。\""
	},
	{
		"id": "breakroom",
		"name": "休息室",
		"desc": "沙发塌了半边，微波炉的插头却没有灰。橱柜里有三包祁门红和一套刻着林字的茶具。公告板上钉着一张合影，前排中间那张脸被剪掉了。",
		"chapter": 0,
		"clue": "值班表上最后一个名字是\"林\"，日期是2004年。沙发垫下面压着一张纸条：\"RSA PUBLIC KEY: N=3233, e=17\"。纸条背面只写了两个字母：\"ME\"。\n\n值班表上方有人贴了一张剪报，标题是\"某市档案馆火灾，大批民国档案损毁\"。日期是1951年。剪报边角有人用红笔批注：\"有人放的火。\"\n\n风景画的画框背后藏着一页信纸，上面只有一行字：\"答案在素数里。从最大的开始找。\" 笔迹和纸条不同——像是故意误导。真正的素数要从最近的一对开始。",
		"clue_after_endings": "沙发垫下原有的纸条旁边，有人用不同颜色的笔添了几行字，笔迹更苍老：\n\n\"那是第五章的钥匙。B1的另有一把。\nB1用e=5。\n埃里克到死都没找到e。他只找到了两个年份。\n别重蹈覆辙。\n——L. 2004\""
	},
	{
		"id": "modern",
		"name": "近代密码区",
		"desc": "机油味混着旧纸的酸。Enigma转子组件搁在架子上，旁边是那台486。打字机卡着半页没打完的报告，色带还没干透。",
		"chapter": 3,
		"clue": "GHOST目录下有BLEX.NOTE——埃里克的笔记：\"先固定插线板为空，试转子。从最简单的开始。\"\n\n打字机上那张审查报告的纸角有一行手写小字：\"审查从未完成。报告从未提交。因为审查对象就是审查者自己。\"\n\nEnigma复制品旁边的卡片上写着：\"转子型号III-I-II。提示：答案在字母表的开头。\" 但卡片下方有人用不同笔迹添了一行：\"别信卡片。试Z-Y-X。\" 两行字迹看起来都不像埃里克的。",
		"clue_after_endings": "打字机色带被取下过又装回去——角度不对。拆开色带盒，里面夹着一条缩微胶卷：\n\n一张实验室平面图。标注\"CTL记忆转移实验场\"。图上有六个操作台，编号CTL-001到CTL-006。CTL-004的操作台上画了一个叉，旁边写着\"失败——对象保留意识，拒绝清除。\"\n\n胶卷最右边缘有一行极小的字：\"第四次，他学会了加密。\""
	},
	{
		"id": "special",
		"name": "特殊收藏区",
		"desc": "铁门半开着，门禁读卡器的灯早灭了。里面比外面暖，金属盒排成一列，盒面只有编号。碎纸机塞满了纸条，有人把它们一条条拼了回来。",
		"chapter": 4,
		"clue": "金属盒编号从CTL-001到CTL-006。CTL-001到CTL-003的盒子是空的。CTL-004的盒子有划痕，像是被打开过又关上了。CTL-005和CTL-006还在密封状态。\n\n碎纸片拼出的另一段：\"……志愿者出现排异反应……第四周期建议暂停……\"\n\nCTL-004的盒盖内侧刻着一行字，需要凑很近才看得到：\"K和L。一个守门，一个开门。启动命令是两个词用横线连起来。\" 但盒盖上还有一行更潦草的字划掉了这句：\"不对。是三个字母的缩写加动作。\"——后一句看起来才是埃里克的笔迹。",
		"clue_after_endings": "CTL-003的空盒底部贴着一张检查报告，日期是1998年3月：\n\n\"对象：CTL-003（代号：林知微）\n状态：记忆清除失败。对象保留了全部记忆并试图逃离。\n处置：降级为观察对象。撤销档案馆出入权限。\n备注：对象在逃离前带走了CTL-004的操作日志。\"\n\n报告最底部有人用红笔写了一行字：\"我没有逃。我回来了。带着我自己。——L.\""
	},
	{
		"id": "medieval",
		"name": "中世纪手稿区",
		"desc": "羊皮纸的酸味很重，火漆封口的信件码了一整架。阅读架上摊着密码表手稿，页边注密得盖住了正文。放大镜的握柄刻着Medici，被指甲刮花了。",
		"chapter": 2,
		"clue": "手稿的页边注写着：\"密码学的本质在于分配权力。隐藏信息只是手段。谁能破解，谁就拥有真相。教皇知道这一点。美第奇也知道。所以密码越来越复杂——因为被统治者越来越难以糊弄。\"\n\n火漆信封的背面有一行极小的字，像是寄件人草草写下后又涂掉了：\"钥匙是家族的名字。\" 旁边另一行字写着：\"要找城名。\" 两行字的笔迹不同。\n\n放大镜握柄上的\"Medici\"被指甲刮过，像是在否定这个线索。",
		"clue_after_endings": "手稿最后一页的夹层里有一张薄如蝉翼的纸：\n\n\"你写给自己的信。每一次都换一种密码。\n第一次你用石头刻字。第二次你用火漆封口。\n你一直以为自己在保护秘密。\n其实你在保护的是那个忘记秘密的自己。\n——CTL-001\""
	},
	{
		"id": "passage",
		"name": "地下通道",
		"desc": "混凝土墙渗着水，比外面冷几度。墙根的刮痕排列均匀，像在数日子。通道尽头是一面后浇的墙，刮痕在那里最深。",
		"chapter": 0,
		"clue": "混凝土墙根处嵌着一块铁牌，已被锈蚀覆盖大部分文字。依稀可辨：\"……依据1951年第7号令……本通道永久封闭……CTL项目转……\"\n\n刮痕的形状不像是绝望的挖掘。每道痕迹间距均匀，像是用刻痕来计算时间。约三百六十五道。",
		"clue_after_endings": "用紫外线灯照射混凝土墙，隐藏的字迹浮现：\n\n\"CTL-001的遗言：这个通道是我封的。为了让外面的东西进不来。\n外面的世界已经不记得我们了。这很好。\n如果你能读到这行字，说明你又找到了路。\n记住：ADYTUM是一种状态。你已经身处其中。只是你还不记得。\n——CTL-001 1951\""
	},
	{
		"id": "electrical",
		"name": "配电室",
		"desc": "低频嗡鸣灌满房间，待久了牙齿发酸。配电盘从1973年排到1997年，有一组被胶带封住，标签写着B1。胶带已经发黄发脆，但没人撕过。",
		"chapter": 0,
		"clue": "用电记录背面有人用铅笔写了一组数字，像是功率计算：\n\"记忆转移设备峰值: 4.2kW\n单次操作时长: 约45分钟\n建议间隔: 不低于72小时\n注：超过频率会导致对象脑电波不可逆紊乱\"\n\n配电盘旁边的工具箱里有一把螺丝刀，刀柄上缠着医用胶布，胶布上写着\"L.\"。",
		"clue_after_endings": "被封住的配电盘背面，用油性笔写了一段话：\n\n\"这组线路是CTL-001亲手接的。1973年。\n他告诉我，这栋楼的地基下面有东西。比档案馆更老。\n他说那个东西在选择我们。我们以为自己在做实验。实验在做我们。\n我没听懂。现在听懂了。\n——E.N. 1997.11\""
	},
	{
		"id": "restoration",
		"name": "档案修复室",
		"desc": "长台上摆着骨刀和和纸，胶水渍干成了硬壳。修复日志排了一整架，1997年后笔迹越来越潦草，2004年断了。抽屉里一副白手套，右手指尖发黑。",
		"chapter": 0,
		"clue": "1989年的修复日志中有一页被整页撕掉，装订线处残留几个字：\"……对象CTL-002的……记忆载体不稳定……建议销毁所有纸质……\"\n\n1997年日志最后一页写着：\"修复清单：1.罗马军令（已完成）2.美第奇信件（已完成）3.Enigma笔记（已完成）4.克格勃文件（已完成）5.RSA论文（已完成）6.档案馆平面图（拒绝修复）\" 第六项旁边画了一个叉。\n\n发黑的手套指尖经辨认沾的是碘酒——用于检测指纹的那种。",
		"clue_after_endings": "2004年日志的最后一页，字迹颤抖：\n\n\"今天修复了一样东西。一封信。寄给自己。\n火漆是1997年的，蜡封是2004年的。\n我不知道这是第几次修这封信了。\n每次修完，我都会忘。\n但信还在。\n——L.\""
	},
	{
		"id": "stairwell",
		"name": "天台楼梯间",
		"desc": "水泥楼梯转角堆着几十年的涂鸦，层层叠叠。最上面一行字很大：如果你在读这行字，你已经是第四个了。铁门上挂着新锁，钥匙孔旁刻着L。",
		"chapter": 0,
		"clue": "墙上的涂鸦按年代分层：\n\n1973年（红漆）：\"项目启动。我们会在历史上留名。\"\n1989年（圆珠笔）：\"埃里克入职。他问的问题太多了。\"\n1994年（铅笔）：\"林来了。她带来了一罐茶叶和一堆问题。\"\n1997年（记号笔）：\"他走了。走之前删了所有东西。但删不干净。\"\n2004年（钢笔）：\"我也该走了。但有人得留下来守着。\"\n\n铁门上新锁的钥匙孔旁刻着\"L\"。",
		"clue_after_endings": "铁门背后的水泥台阶上，有人用尖锐工具刻了一段话，被灰尘盖住大半：\n\n\"CTL-001说，天台是唯一能看到外面世界的地方。\n他每个星期天都上来看一次。\n他说他在看城市变没变。\n城市每次都没变。变的是看城市的人。\n\n我上来看过一次。城市的灯像碎纸机。\n每一盏灯都是一条被切碎的信息。\n——E.N.\""
	},
]

var desc_label: RichTextLabel
var copy_button: Button
var current_cipher_text: String = ""
var _scan_rect: ColorRect = null
var _scan_tween: Tween = null
var _typewriter_tween: Tween = null
var _map: ArchiveMap = null  # 档案馆视觉地图控件
var _current_area_index: int = 0
var _key_icon: TextureRect = null  # 档案钥匙图标

# 档案馆视觉地图布局：[row, col, area_id, 缩写名]
const MAP_LAYOUT: Array = [
	[0, 0, "hallway", "走廊"],
	[0, 1, "medieval", "手稿区"],
	[0, 2, "ancient", "公元前"],
	[0, 3, "modern", "密码区"],
	[1, 0, "special", "特藏区"],
	[1, 1, "desk", "办公桌"],
	[1, 2, "breakroom", "休息室"],
	[1, 3, "server", "服务器"],
	[2, 0, "passage", "地下道"],
	[2, 1, "electrical", "配电室"],
	[2, 2, "restoration", "修复室"],
	[2, 3, "stairwell", "楼梯间"],
]


func _ready() -> void:
	_build_ui()
	_apply_i18n()
	_add_dust_particles()


## 应用国际化文本
func _apply_i18n() -> void:
	if not I18nSystem:
		return
	# 更新UI文本
	var title_node = get_node_or_null("TitleLabel")
	if title_node:
		title_node.text = I18nSystem.t("archive.title")
	var back_btn = get_node_or_null("BackButton")
	if back_btn:
		back_btn.text = I18nSystem.t("archive.back")
	# 连接语言切换信号
	if not I18nSystem.language_changed.is_connected(_on_language_changed):
		I18nSystem.language_changed.connect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	_apply_i18n()


func _build_ui() -> void:
	var bg = ColorRect.new()
	bg.color = Color(0.06, 0.05, 0.03, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# 档案室门背景图（半透明叠加，增加空间感）
	var door_path = "res://assets/images/archive_door.jpg"
	if FileAccess.file_exists(door_path):
		var door_tex = load(door_path)
		if door_tex:
			var door_rect = TextureRect.new()
			door_rect.texture = door_tex
			door_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			door_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			door_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			door_rect.modulate = Color(0.3, 0.25, 0.15, 0.2)
			door_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(door_rect)

	# 灰尘粒子贴图作为背景纹理叠加
	var dust_path = "res://assets/images/dust_particle.jpg"
	if FileAccess.file_exists(dust_path):
		var dust_tex = load(dust_path)
		if dust_tex:
			var dust_rect = TextureRect.new()
			dust_rect.texture = dust_tex
			dust_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			dust_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			dust_rect.stretch_mode = TextureRect.STRETCH_TILE
			dust_rect.modulate = Color(0.2, 0.18, 0.1, 0.08)
			dust_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(dust_rect)

	var border_color = Color(0.4, 0.32, 0.15, 1)
	for side in ["top", "bottom", "left", "right"]:
		var border = ColorRect.new()
		border.color = border_color
		match side:
			"top":
				border.set_anchors_preset(Control.PRESET_TOP_WIDE)
				border.offset_bottom = 2
			"bottom":
				border.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
				border.offset_top = -2
			"left":
				border.set_anchors_preset(Control.PRESET_LEFT_WIDE)
				border.offset_right = 2
			"right":
				border.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
				border.offset_left = -2
		add_child(border)

	var title_bg = ColorRect.new()
	title_bg.color = Color(0.1, 0.08, 0.04, 1)
	title_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title_bg.offset_top = 2
	title_bg.offset_right = -2
	title_bg.offset_bottom = 36
	add_child(title_bg)

	var title = Label.new()
	title.name = "TitleLabel"
	title.text = "档案馆 — B2层"
	title.position = Vector2(14, 8)
	title.size = Vector2(200, 28)
	add_child(title)

	var close_btn = Button.new()
	close_btn.name = "BackButton"
	close_btn.text = "关闭"
	close_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close_btn.offset_left = -80
	close_btn.offset_top = 4
	close_btn.offset_right = -12
	close_btn.offset_bottom = 30
	close_btn.pressed.connect(_on_close)
	add_child(close_btn)

	# 档案馆视觉地图（空间布局，替代按钮列表）
	var layout := _build_map_layout()
	_map = ArchiveMap.new(layout)
	_map.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_map.offset_left = 20
	_map.offset_top = 44
	_map.offset_right = -20
	_map.offset_bottom = 248
	_map.area_clicked.connect(_on_area_pressed)
	add_child(_map)

	# 扫描线特效层
	_scan_rect = ColorRect.new()
	_scan_rect.color = Color(0.9, 0.8, 0.4, 0.0)
	_scan_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scan_rect.offset_top = 40
	_scan_rect.offset_bottom = -60
	_scan_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scan_rect.z_index = 50
	add_child(_scan_rect)

	# 描述区域
	desc_label = RichTextLabel.new()
	desc_label.bbcode_enabled = true
	desc_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	desc_label.offset_left = 20
	desc_label.offset_top = 250
	desc_label.offset_right = -20
	desc_label.offset_bottom = -60
	desc_label.scroll_following = true
	# 修复首行文字被顶部裁剪的问题
	desc_label.add_theme_constant_override("margin_top", 6)
	desc_label.add_theme_constant_override("margin_left", 4)
	desc_label.add_theme_constant_override("margin_right", 4)
	desc_label.add_theme_constant_override("margin_bottom", 4)
	add_child(desc_label)

	# 复制密文按钮
	copy_button = Button.new()
	copy_button.text = "复制密文到剪贴板"
	copy_button.visible = false
	copy_button.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	copy_button.offset_left = 20
	copy_button.offset_top = -50
	copy_button.offset_right = -20
	copy_button.offset_bottom = -20
	copy_button.pressed.connect(_on_copy_cipher)
	add_child(copy_button)

	desc_label.text = "[color=gray]点击上方区域进行探索。每个区域可能藏有密文或线索。[/color]"

	# 档案钥匙图标（找到密文时显示在描述区右上角）
	var key_path = "res://assets/images/archive_key.jpg"
	if FileAccess.file_exists(key_path):
		var key_tex = load(key_path)
		if key_tex:
			_key_icon = TextureRect.new()
			_key_icon.texture = key_tex
			_key_icon.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			_key_icon.offset_left = -100
			_key_icon.offset_top = 250
			_key_icon.offset_right = -24
			_key_icon.offset_bottom = 350
			_key_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			_key_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_key_icon.modulate = Color(0.8, 0.65, 0.3, 0.5)
			_key_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_key_icon.visible = false
			_key_icon.z_index = 10
			add_child(_key_icon)

	_create_dust_particles()


## 构建地图布局数据（按空间位置排列12个区域）
func _build_map_layout() -> Array:
	var layout := []
	for entry in MAP_LAYOUT:
		var area := _find_area_by_id(entry[2])
		if area.is_empty():
			continue
		layout.append({
			"area": area,
			"row": entry[0],
			"col": entry[1],
			"id": entry[2],
			"short": entry[3],
		})
	return layout


## 按id查找区域数据
func _find_area_by_id(id: String) -> Dictionary:
	for a in areas:
		if a.get("id", "") == id:
			return a
	return {}


## 创建档案界面灰尘粒子效果（缓慢飘浮的琥珀色灰尘）
func _create_dust_particles() -> void:
	var dust = CPUParticles2D.new()
	dust.amount = 40
	dust.lifetime = 5.0
	dust.one_shot = false
	dust.emitting = true
	dust.color = Color(1.0, 0.78, 0.35, 0.15)
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 3.0
	dust.initial_velocity_max = 12.0
	dust.direction = Vector2(0, -1)
	dust.spread = 180.0
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 2.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(512, 384)
	dust.position = Vector2(512, 384)
	add_child(dust)
	# 移动到背景之后、其他UI之前，使灰尘显示在背景层
	move_child(dust, 1)


## 档案室背景中添加飘动的灰尘粒子（ColorRect + Tween 实现）
func _add_dust_particles() -> void:
	# 在档案室背景中添加飘动的灰尘粒子
	for i in range(8):
		var dust = ColorRect.new()
		dust.color = Color(0.6, 0.5, 0.3, randf_range(0.05, 0.15))
		dust.size = Vector2(2, 2)
		dust.position = Vector2(randf_range(0, 1024), randf_range(0, 768))
		add_child(dust)
		# 随机飘动动画
		var tween = create_tween()
		tween.set_loops()
		tween.tween_property(dust, "position:y", dust.position.y - randf_range(30, 80), randf_range(3.0, 6.0))
		tween.parallel().tween_property(dust, "position:x", dust.position.x + randf_range(-20, 20), randf_range(3.0, 6.0))
		tween.tween_property(dust, "position:y", dust.position.y + randf_range(30, 80), randf_range(3.0, 6.0))
		tween.parallel().tween_property(dust, "position:x", dust.position.x + randf_range(-20, 20), randf_range(3.0, 6.0))


func _on_area_pressed(area: Dictionary) -> void:
	SoundManager.play_click()
	# 区域切换扫描线特效
	_play_scan_effect()
	# 先关闭自动跟随，设置文本后滚到顶部
	desc_label.scroll_following = false

	var text = "[color=yellow][b]%s[/b][/color]\n\n%s" % [area.name, area.desc]
	current_cipher_text = ""
	copy_button.visible = false

	# 如果该区域有谜题，显示密文
	if area.chapter > 0:
		var puzzle_id = _get_puzzle_id_for_chapter(area.chapter)
		var puzzle = PuzzleEngine.get_puzzle(puzzle_id)
		if not puzzle.is_empty():
			var cipher = puzzle.get("cipher_text", "")
			var archive = puzzle.get("archive_location", {})
			text += "\n\n[color=#888888]档案编号: %s[/color]" % archive.get("call_number", "?")
			text += "\n[color=#888888]位置: %s / %s[/color]" % [archive.get("floor", "?"), archive.get("shelf", "?")]
			text += "\n\n[color=#44ff44]找到密文：[/color]\n%s" % cipher
			current_cipher_text = cipher
			copy_button.visible = true
			# 找到密文时显示钥匙图标
			if _key_icon:
				_key_icon.visible = true
	else:
		if _key_icon:
			_key_icon.visible = false

	# 显示线索
	if area.clue != "":
		text += "\n\n[color=#aaaaaa]%s[/color]" % area.clue
	# 双结局后显示额外线索
	if GameState.true_ending_seen and GameState.easter_egg_seen:
		var extra_clue = area.get("clue_after_endings", "")
		if extra_clue != "":
			text += "\n\n[color=#ff9944]%s[/color]" % extra_clue

	# 隐藏传说碎片发现（每次探索区域时有几率发现）
	if LoreSystem:
		var frag = LoreSystem.get_next_undiscovered_in_area(area.id, GameState.current_chapter)
		if not frag.is_empty():
			LoreSystem.collect_fragment(frag.get("id", ""))

	# 打字机效果显示描述（仅对 RichTextLabel/Label 有效）
	if desc_label:
		desc_label.text = ""
		desc_label.visible_characters = 0
		desc_label.text = text
		if _typewriter_tween:
			_typewriter_tween.kill()
		_typewriter_tween = create_tween()
		_typewriter_tween.tween_method(func(n): desc_label.visible_characters = n, 0, len(text), 1.5)
	# 延迟到下一帧再滚动，确保文本布局已完成
	desc_label.scroll_following = false
	call_deferred("_scroll_to_top")


## 延迟滚动到顶部（等待文本布局完成）
func _scroll_to_top() -> void:
	if desc_label:
		desc_label.scroll_to_line(0)
		# 再延迟一帧确保滚动生效
		await get_tree().process_frame
		desc_label.scroll_to_line(0)


## 区域切换扫描线效果
func _play_scan_effect() -> void:
	if not _scan_rect:
		return
	if _scan_tween:
		_scan_tween.kill()
	_scan_rect.color.a = 0.0
	_scan_tween = create_tween()
	_scan_tween.tween_property(_scan_rect, "color:a", 0.15, 0.05)
	_scan_tween.tween_property(_scan_rect, "color:a", 0.0, 0.2)


func _get_puzzle_id_for_chapter(chapter: int) -> String:
	match chapter:
		1: return "ch1_caesar"
		2: return "ch2_vigenere"
		3: return "ch3_enigma"
		4: return "ch4_kerberos"
		5: return "ch5_rsa"
		6: return "ch6_shamir"
		_: return ""


## 复制密文到剪贴板（只复制纯密文，不包含其他文本）
func _on_copy_cipher() -> void:
	if not current_cipher_text.is_empty():
		SoundManager.play_click()
		DisplayServer.clipboard_set(current_cipher_text)
		# 确保打字机效果未完成时追加的文本也可见
		if desc_label:
			desc_label.visible_characters = -1
			desc_label.append_text("\n\n[color=green]密文已复制到剪贴板。回到CIPHER.EXE粘贴即可。[/color]")


func _on_close() -> void:
	SoundManager.play_click()
	visible = false
	closed.emit()


## 键盘导航：方向键/WASD 移动选中，Enter/Space 确认，Escape 关闭
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_UP, KEY_W:
				_navigate_areas(-1)
				get_viewport().set_input_as_handled()
			KEY_DOWN, KEY_S:
				_navigate_areas(1)
				get_viewport().set_input_as_handled()
			KEY_ENTER, KEY_SPACE:
				_select_current_area()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				_on_close()
				get_viewport().set_input_as_handled()


func _navigate_areas(direction: int) -> void:
	var area_count = _get_visible_area_count()
	if area_count == 0:
		return
	_current_area_index = wrapi(_current_area_index + direction, 0, area_count)
	_highlight_area(_current_area_index)


func _get_visible_area_count() -> int:
	# 返回当前可见的区域数量
	if _map:
		return _map.layout.size()
	return areas.size()


func _highlight_area(index: int) -> void:
	# 高亮选中的区域（仅移动视觉选中，不触发探索）
	if not _map or index < 0 or index >= _map.layout.size():
		return
	var entry = _map.layout[index]
	_map.selected_id = entry.id
	_map.queue_redraw()


func _select_current_area() -> void:
	# 选择当前高亮的区域（触发完整探索流程）
	if not _map or _map.layout.is_empty():
		return
	var entry = _map.layout[_current_area_index]
	_map.select_area(entry.area)


## 档案馆视觉地图控件：用 _draw() 绘制平面图，点击区域切换
class ArchiveMap extends Control:
	signal area_clicked(area: Dictionary)

	var layout: Array = []
	var selected_id: String = ""
	var visited: Dictionary = {}
	var hovered_id: String = ""
	var _blink_time: float = 0.0

	# 琥珀色主题
	const COLOR_OUTLINE := Color(0.4, 0.32, 0.15, 1)
	const COLOR_BG := Color(0.08, 0.065, 0.03, 1)
	const COLOR_CELL_BG := Color(0.12, 0.10, 0.05, 1)
	const COLOR_CELL_BORDER := Color(0.3, 0.25, 0.12, 1)
	const COLOR_VISITED_BG := Color(0.17, 0.14, 0.07, 1)
	const COLOR_VISITED_BORDER := Color(0.55, 0.44, 0.2, 1)
	const COLOR_HOVER_BORDER := Color(0.5, 0.4, 0.2, 1)
	const COLOR_AMBER := Color(1.0, 0.78, 0.35, 1)
	const COLOR_SELECTED_BG := Color(0.25, 0.18, 0.08, 1)
	const COLOR_TEXT := Color(0.82, 0.76, 0.58, 1)
	const COLOR_TEXT_SEL := Color(1.0, 0.92, 0.62, 1)
	const COLOR_HINT := Color(0.5, 0.45, 0.3, 1)

	const PAD := 16.0
	const GAP_X := 12.0
	const GAP_Y := 12.0
	const ROWS := 3
	const COLS := 4
	const FONT_SIZE := 13

	func _init(p_layout: Array = []) -> void:
		layout = p_layout
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _process(delta: float) -> void:
		# 仅在有选中区域（闪烁指示点动画）时才重绘，避免每帧无意义重绘
		if selected_id == "":
			return
		_blink_time += delta
		queue_redraw()

	## 根据行列计算区域单元格矩形（随控件尺寸自适应）
	func _get_cell_rect(row: int, col: int) -> Rect2:
		var avail_w := size.x - PAD * 2.0
		var avail_h := size.y - PAD * 2.0
		var cell_w := (avail_w - GAP_X * (COLS - 1)) / COLS
		var cell_h := (avail_h - GAP_Y * (ROWS - 1)) / ROWS
		var x := PAD + col * (cell_w + GAP_X)
		var y := PAD + row * (cell_h + GAP_Y)
		return Rect2(x, y, cell_w, cell_h)

	func _find_entry_at(pos: Vector2) -> Dictionary:
		for e in layout:
			if _get_cell_rect(e.row, e.col).has_point(pos):
				return e
		return {}

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var e := _find_entry_at(event.position)
			var new_id := ""
			if not e.is_empty():
				new_id = e.id
			if new_id != hovered_id:
				hovered_id = new_id
				queue_redraw()
		elif event is InputEventMouseButton:
			if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				var e := _find_entry_at(event.position)
				if not e.is_empty():
					select_area(e.area)
					accept_event()

	## 选中某区域并发出信号
	func select_area(area: Dictionary) -> void:
		selected_id = area.get("id", "")
		visited[selected_id] = true
		queue_redraw()
		area_clicked.emit(area)

	func _draw() -> void:
		# 档案馆轮廓背景
		var outline := Rect2(4, 4, size.x - 8, size.y - 8)
		draw_rect(outline, COLOR_BG, true)
		draw_rect(outline, COLOR_OUTLINE, false, 2.0)

		var font := get_theme_default_font()
		# 顶部小标题
		draw_string(font, Vector2(PAD, 13), "ARCHIVE MAP · B2", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COLOR_HINT)

		# 绘制每个区域单元格
		for e in layout:
			var r := _get_cell_rect(e.row, e.col)
			var id: String = e.id
			var is_selected := id == selected_id
			var is_visited := visited.has(id)
			var is_hovered := id == hovered_id and not is_selected

			var bg := COLOR_CELL_BG
			var border := COLOR_CELL_BORDER
			var border_w := 1.0
			if is_visited:
				bg = COLOR_VISITED_BG
				border = COLOR_VISITED_BORDER
			if is_hovered:
				border = COLOR_HOVER_BORDER
			if is_selected:
				bg = COLOR_SELECTED_BG
				border = COLOR_AMBER
				border_w = 2.0

			draw_rect(r, bg, true)
			draw_rect(r, border, false, border_w)

			# 已解密区域加 ✓ 前缀（保留原按钮列表的解密提示逻辑）
			var area: Dictionary = e.area
			var label_text: String = e.short
			if area.has("chapter") and area.chapter > 0 and GameState.has_fragment(area.chapter):
				label_text = "✓ " + label_text

			var color := COLOR_TEXT_SEL if is_selected else COLOR_TEXT
			_draw_centered_string(r, label_text, color)

		# 当前位置闪烁指示点
		if selected_id != "":
			for e in layout:
				if e.id == selected_id:
					var r := _get_cell_rect(e.row, e.col)
					var blink := 0.35 + 0.65 * (0.5 + 0.5 * sin(_blink_time * 4.0))
					var dot_pos := Vector2(r.end.x - 9, r.position.y + 9)
					# 外圈柔光
					draw_circle(dot_pos, 7.0, Color(COLOR_AMBER.r, COLOR_AMBER.g, COLOR_AMBER.b, blink * 0.25))
					# 中心点
					draw_circle(dot_pos, 4.0, Color(COLOR_AMBER.r, COLOR_AMBER.g, COLOR_AMBER.b, blink))
					break

	## 在矩形内水平+垂直居中绘制文字
	func _draw_centered_string(r: Rect2, text: String, color: Color) -> void:
		var font := get_theme_default_font()
		var w := int(r.size.x)
		var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, w, FONT_SIZE)
		var pos := Vector2(r.position.x, r.position.y + r.size.y * 0.5 + ts.y * 0.35)
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, FONT_SIZE, color)

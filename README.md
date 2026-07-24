# 密信档案 (Cipher Archive)

一款基于 Godot 4 引擎的解密叙事游戏。玩家扮演一名档案馆管理员，通过破解古典与现代密码学谜题，逐步揭开隐藏在档案深处的真相。

## 游戏特色

- **6 种密码学工具**：凯撒密码转盘、维吉尼亚密码、Enigma 机、Kerberos 认证、RSA 公钥加密、Shamir 秘密共享
- **多周目系统**：通关后解锁二周目（NG+），拥有独立剧情、谜题密钥与叙事视角
- **三重结局**：真结局、隐藏彩蛋结局（ADYTUM）、B1 层第三结局
- **复古 CRT 视觉**：琥珀色荧光屏、扫描线、色差、磷光残留、故障条纹等全套 CRT 后处理效果
- **程序化音效合成**：所有音效通过 WAV 实时合成，无外部音频文件依赖
- **多语言支持**：中文、英文、日文
- **色弱无障碍模式**：支持绿色弱视、红色弱视、蓝色弱视三种模式

## 技术栈

- **引擎**：Godot 4.7（GL Compatibility 模式）
- **语言**：GDScript
- **着色器**：Godot Shader Language（canvas_item）
- **数据格式**：JSON（剧情文本、谜题配置、多语言文本）

## 项目结构

```
密信档案/
├── assets/              # 美术与着色器资源
│   ├── images/          # 图片素材
│   └── shaders/         # CRT 后处理着色器
├── data/                # 游戏数据
│   ├── i18n/            # 多语言文本（zh/en/ja）
│   ├── narrative/       # 剧情文本（一周目 + NG+）
│   └── puzzles/         # 谜题配置（一周目 + NG+）
├── scenes/              # Godot 场景文件
├── scripts/             # GDScript 脚本
│   ├── archive/         # 档案室探索系统
│   ├── autoload/        # 全局单例（GameState, SoundManager 等）
│   ├── cipher/          # CIPHER.EXE 解密应用
│   └── desktop/         # 桌面环境与结局 CG
├── shaders/             # 色弱模式着色器
├── project.godot        # Godot 项目配置
└── export_presets.cfg   # 导出预设
```

## 快捷键

| 按键 | 功能 |
|------|------|
| ESC | 暂停菜单 |
| F5 | 快速保存 |
| F6 | 快速读取 |
| F9 | 退出游戏 |
| M | 静音切换 |

## 结局触发条件

| 结局 | 条件 |
|------|------|
| 真结局 | 第六章 Shamir 解密成功 |
| 隐藏彩蛋结局 | 在写信页面输入 ADYTUM 并用 RSA 加密发送 |
| B1 层结局 | 完成 NG+ 打破循环结局 + 观看彩蛋结局后，在 B1.EXE 输入 RSA 公钥 (3896147, 5) |

## 许可证

本项目仅供学习交流使用。

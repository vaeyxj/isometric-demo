# isometric-demo

Godot 4.6 等距战棋原型项目。

当前主场景：
- `res://scenes/world.tscn`

当前包含：
- 程序化生成的小型战棋地图
- 玩家回合 / 敌方回合
- 选中、移动、攻击、等待、重开
- 单位血条和基础战斗信息 HUD
- 近战 / 远程射程规则、草地减伤、盾兵护甲、反击

## 操作

- `LMB` 选择单位、移动、攻击
- `RMB` 或 `Space` 等待 / 跳过攻击
- `Tab` 切换到下一个可行动单位
- `Enter` 结束当前玩家回合

## 当前规则

- `Vanguard`：近战 1 格，盾兵，自带 `Guard +1`
- `Scout`：近战 1 格，移动更高
- `Raider`：近战 1 格，高伤害
- `Poacher`：远程 `2-3` 格，贴身不能攻击或反击
- 草地提供 `Guard +1`
- 被攻击后，如果存活且目标在自己射程内，会进行反击

## CLI 调试

控制台版本可直接做无头验证：

```powershell
& 'E:/Godot_v4.6.2-stable_win64_console.exe' --headless --path 'G:/godot/isometric-demo' --script 'res://scripts/validate_world_demo.gd'
```

预期输出：

```text
VALIDATION_OK turn=5 log=Victory. The crossing is secure.
```

导出首帧检查画面布局：

```powershell
& 'E:/Godot_v4.6.2-stable_win64_console.exe' --path 'G:/godot/isometric-demo' --write-movie 'G:/godot/isometric-demo/.debug_frames/frame.png' --fixed-fps 30 --quit-after 2 --resolution 1280x720
```

输出图片位置：
- `G:/godot/isometric-demo/.debug_frames/frame00000000.png`

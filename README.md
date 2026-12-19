# 武理漫游 · 鉴湖

一款以武汉理工大学鉴湖校区为舞台的第三人称校园探索游戏。你可以去爱特楼前的广场散步，到北岸帮许渺决定把一扇窗画在哪里，或沿着自行车棚找到鉴三教学楼的侧门。

[**下载 Windows x64 试玩包**](https://github.com/ICFY0722/wut-jianhu/releases/download/v0.1.0-jd2w-r2/WUT-Jianhu-JD2W-R2-Windows-x64.zip) · [版本与校验值](https://github.com/ICFY0722/wut-jianhu/releases/tag/v0.1.0-jd2w-r2) · [图文路线](docs/ROUTE.md) · [开发说明](CONTRIBUTING.md)

![夕阳下的鉴主广场，角色面朝爱特楼](docs/images/plaza.jpg)

## 第一次玩

准备 **Windows x64、64 位 [Python 3.12 或更高版本](https://www.python.org/downloads/windows/)**，以及支持 Vulkan Forward+ 的显卡和驱动。试玩 ZIP 约 167 MiB，自带 Godot 4.8 标准版。系统临时盘至少保留 2 GiB 空间。

1. 下载上面的 **Windows x64 试玩包**，完整解压到本机可写目录。保留 `inputs` 内的两个 ZIP 原样。
2. 双击 **`Play.cmd`**。首次需要校验资源、导入模型并检测显卡，请等到“武理漫游”总图出现。
3. 按主键盘 **1** 进入「南湖北院 · 鉴湖」。用 **WASD** 走路，鼠标环视，**Shift** 跑步，**空格** 跳跃。
4. **F2** 回到总图。要结束本次游戏，在游戏窗口按 **Alt + F4**。

试玩使用独立的临时目录，每次启动创建新会话，进度不跨局继承。清理系统临时文件前请先备份想保留的照片。如果缓存不完整，关闭游戏后运行 `Rebuild.cmd` 可创建新副本。

## 两段小路线

| 鉴湖北岸 · 窗外的风 | 鉴三教学楼 · 西侧小门 |
| --- | --- |
| ![许渺在湖边画画](docs/images/sketchbook.jpg) | ![北教三红墙下的侧门](docs/images/west-door.jpg) |
| 按 **M → 5**，向前走一小步。看到画本提示后按 **F**，用 **1** 或 **2** 选择亮窗或倒影。 | 按 **M → 7**，沿楼向左绕过蓝顶车棚。在“北教三”下方的窄门前按 **E**，等门滑开，用 **W** 进入、**S** 退出。 |

两站由地图分别到达。鉴三仅开放游戏设计的短门厅，默认视角可能遮住墙上的部分文字。[查看分段走法与实测截图](docs/ROUTE.md)。

## 这份源码包含什么

`game/` 是合并 Hub36 原版与可选补丁后的 Godot 工程，含源码、模型、音频、地图和字体。用 [Godot 4.8 stable](https://godotengine.org/download/archive/4.8-stable/) 在单独的开发副本中导入 `game/project.godot`，按 F5 即可运行基础工程。编辑器的存档路径遵循 Godot 默认设置。

**想体验上面两段 JD2W-R2 互动，请使用试玩包里的 `Play.cmd`。** 这两段内容由 [JD2W 启动脚本](jd2w/windows_play.gd)在校验通过后加载。GitHub 自动生成的 Source code 包侧重开发，未包含运行所需的原始双 ZIP 和引擎。开发者可从试玩包取出 `inputs/`，在干净的源码目录中复核。

```sh
git clone https://github.com/ICFY0722/wut-jianhu.git
cd wut-jianhu
python -I -B tools/release.py
```

以上命令只检查源码与发布清单的一致性，不会启动游戏。详见[源码结构与打包步骤](CONTRIBUTING.md)。

## 测试范围

JD2W-R2 在 Windows x64、Godot 4.8、Vulkan Forward+、RTX 5070 Ti Laptop GPU 上实测了进入鉴湖、步行、两条画本分支、同门进出、返回总图、再次进入和正常退出。其他校区入口、其他显卡与整片校园的通行情况尚未全面验收。鉴三教室、许渺第二幕和南岸新地标未纳入这一版。

## 许可与署名

- 原创代码采用 [MIT](LICENSE)，原创美术、音乐和叙事内容采用 [CC BY 4.0](LICENSES/CC-BY-4.0.md)。
- 地图数据 © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)，按 [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) 提供。字体、Godot 及其他组件详见[第三方声明](NOTICE.md)。

本项目为非官方创作。场景包含艺术化处理，不能用于实际导航或判断真实建筑的开放情况。

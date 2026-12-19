# 武理漫游 · 鉴湖

一款以武汉理工大学鉴湖校区为舞台的第三人称校园探索游戏。你可以去爱特楼前的广场散步，到北岸帮许渺决定把一扇窗画在哪里，或沿着自行车棚找到鉴三教学楼的侧门。

[**下载 Windows x64 免安装版 · 179 MiB**](https://github.com/ICFY0722/wut-jianhu/releases/download/v0.1.1-portable/WUT-Jianhu-v0.1.1-Windows-x64-Portable.zip) · [版本与校验值](https://github.com/ICFY0722/wut-jianhu/releases/tag/v0.1.1-portable) · [图文路线](docs/ROUTE.md) · [开发说明](CONTRIBUTING.md)

![夕阳下的鉴主广场，角色面朝爱特楼](docs/images/plaza.jpg)

## 第一次玩

**不需要安装 Python 或 Godot。** 准备 Windows 10/11 x64、支持 Vulkan Forward+ 的显卡和驱动，系统临时盘至少保留 2 GiB 空间。首次启动和游玩都可以离线进行。

1. 下载上面的 **Windows x64 免安装版**，完整解压到本机硬盘的新文件夹。保留 `Jianhu.exe` 旁边的 `Data` 文件夹，里面的 ZIP 无需再解压。
2. 双击 **`Jianhu.exe`**。首次启动会导入模型、检测显卡，并短暂打开一个测试窗口。等到「武理漫游」总图出现即可。
3. 按主键盘 **1** 进入「南湖北院 · 鉴湖」。用 **WASD** 走路，鼠标环视，**Shift** 跑步，**空格** 跳跃。
4. **F2** 回到总图。要结束本次游戏，在游戏窗口按 **Alt + F4**。

首次运行后，启动器会复核并复用本机缓存。每次游玩都会新建独立会话，进度不跨局继承。缓存校验失败时，可在提示框中选择「重试」重新导入。清理系统临时文件前，请先备份想保留的照片。相册路径见包内的 `README.txt`。

启动器尚未进行 Windows 代码签名。你可以用 PowerShell 的 `Get-FileHash` 核对下载 ZIP 的 [SHA-256](https://github.com/ICFY0722/wut-jianhu/releases/download/v0.1.1-portable/SHA256SUMS.txt)。[旧版 v0.1.0 试玩包](https://github.com/ICFY0722/wut-jianhu/releases/tag/v0.1.0-jd2w-r2) 保留了依赖系统 Python 的 `Play.cmd` 入口。

## 两段小路线

| 鉴湖北岸 · 窗外的风 | 鉴三教学楼 · 西侧小门 |
| --- | --- |
| ![许渺在湖边画画](docs/images/sketchbook.jpg) | ![北教三红墙下的侧门](docs/images/west-door.jpg) |
| 按 **M → 5**，向前走一小步。看到画本提示后按 **F**，用 **1** 或 **2** 选择亮窗或倒影。 | 按 **M → 7**，沿楼向左绕过蓝顶车棚。在“北教三”下方的窄门前按 **E**，等门滑开，用 **W** 进入、**S** 退出。 |

两站由地图分别到达。鉴三仅开放游戏设计的短门厅，默认视角可能遮住墙上的部分文字。[查看分段走法与实测截图](docs/ROUTE.md)。

## 这份源码包含什么

`game/` 是合并 Hub36 原版与可选补丁后的 Godot 工程，含源码、模型、音频、地图和字体。用 [Godot 4.8 stable](https://godotengine.org/download/archive/4.8-stable/) 在单独的开发副本中导入 `game/project.godot`，按 F5 即可运行基础工程。编辑器的存档路径遵循 Godot 默认设置。

**体验两段 JD2W-R2 互动请用免安装版的 `Jianhu.exe`。** 它调用随包的 Python 运行时和 [JD2W 启动脚本](jd2w/windows_play.gd)，通过原版校验后加载互动。游戏窗口沿用 `WHUT Open World (DEBUG)` 标题。GitHub 自动生成的 Source code 压缩包供开发使用，不含引擎和启动所需的原始双 ZIP。开发者可从免安装版取出 `Data/inputs/`，在干净的源码目录中复核。

```sh
git clone https://github.com/ICFY0722/wut-jianhu.git
cd wut-jianhu
python -I -B tools/release.py
```

以上命令只检查源码与发布清单的一致性，不会启动游戏。详见[源码结构与打包步骤](CONTRIBUTING.md)。

## 测试范围

v0.1.1 免安装包在 Windows 11 x64、Godot 4.8、Vulkan Forward+、RTX 5070 Ti Laptop GPU 上完成实测。测试时从进程的 PATH 移除了系统 Python 和 Godot，核对了包内解释器路径、首次导入、再次启动与正常退出。通过前台键盘输入走过鉴湖广场、北岸画本两种选择、鉴三门厅同门进出，并用 F2 返回总图后重新进入。

其他校区入口、其他显卡与整片校园的通行情况尚未全面验收。鉴三教室、许渺第二幕和南岸新地标未纳入这一版。

## 许可与署名

- 原创代码采用 [MIT](LICENSE)，原创美术、音乐和叙事内容采用 [CC BY 4.0](LICENSES/CC-BY-4.0.md)。
- 地图数据 © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)，按 [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) 提供。字体、Godot 及其他组件详见[第三方声明](NOTICE.md)。

本项目为非官方创作。场景包含艺术化处理，不能用于实际导航或判断真实建筑的开放情况。

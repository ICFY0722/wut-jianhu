# 开发与复核

欢迎提交问题和补丁。复现问题时请写明版本、系统、显卡、图形后端、到达地点的按键顺序、预期和实际结果。请先遮住日志里的用户名、本地路径、资格记录和其他私人信息。

## 源码位置

| 目录 | 适合从哪里读起 |
| --- | --- |
| `game/campus_hub/` | `hub.gd` 负责总图，`router.gd` 负责场景切换 |
| `game/scripts/` | `main.gd`、`explorer.gd`、`guide.gd`、`pose.gd` 分别处理场景、移动、地图、动作 |
| `game/art/`、`game/cast/`、`game/world/` | 模型、声音、角色和场地数据 |
| `game/addons/` | 各片区和可选互动的实现 |
| `jd2w/` | Windows 检查器、启动入口、许渺画本与鉴三门厅源码 |
| `tools/release.py` | 只读核对发布内容，或从原始输入构建新的 Windows ZIP |
| `docs/upstream/` | 两份基线包自带的历史说明和补丁清单，包含早期版本的测试范围 |

### 基础工程

使用 [Godot 4.8 stable 标准版](https://godotengine.org/download/archive/4.8-stable/) 导入 `game/project.godot`，等待资源导入完成并按 F5。请在单独的开发副本操作，编辑器可能产生或更新 `.import`、`.uid` 和缓存文件。若机器上还有同名游戏，直接在编辑器运行前注意 Godot 默认的用户数据目录可能重合。发布版启动器另建独立会话。

保持有意更改和自动生成的文件分开。需要修改游戏时，可以从发布标签新建分支，在开发副本中迭代。源码校验是比对这个版本的固定基线，修改后出现差异是预期行为。请勿将其他机器的缓存、用户目录或资格文件提交到仓库。

### 复核已发布版本

在全新克隆中使用 Python 3.12+。下列命令只依赖标准库。

```sh
python -I -B tools/release.py
```

程序读取 `jd2w/baseline.json` 并核对 1,067 个游戏文件和 12 个原始 JD2W 文件。此步骤不导入工程，不生成本机资格。

要复验双 ZIP 与仓库源码完全对应，请下载[同版 Windows 试玩包](https://github.com/ICFY0722/wut-jianhu/releases/tag/v0.1.0-jd2w-r2)，将解压出的 `inputs/` 目录放在仓库根目录。这里的文件名和二进制摘要均固定，不要重新压缩原包。

```sh
python -I -B tools/release.py --inputs inputs
```

原版提供 1,040 个游戏文件。可选补丁新增 27 个文件，并替换 `project.godot`、`yujiatou/central_entry.gd`、`addons/wut_me_academic/academic_play.gd`。详见[原始包摘要](BASELINE-SHA256.txt)和[补丁清单](docs/upstream/MANIFEST.json)。游戏中部分内容仍需相应功能开关，本次试玩保留 JD2W-R2 原有开关范围。

### 重建试玩 ZIP

```sh
python -I -B tools/release.py --inputs inputs --output dist/WUT-Jianhu-JD2W-R2-Windows-x64.zip
```

脚本只接受新输出路径，使用固定成员清单，完成后逐项读取并核对摘要。随包发布的是已经核验的原始双 ZIP、官方 Win64 GUI、启动器、说明和许可。它不会把工作区里的未发布修改、游戏缓存、存档或其他可执行文件打入包内。压缩库版本可能影响外层 ZIP 的校验值。

### Windows 原生试玩

在完整解压的 Windows 包内运行 `Play.cmd`，也可以手动分步执行。

```powershell
python -I -B -X utf8 play.py --qualify
python -I -B -X utf8 play.py --check
python -I -B -X utf8 play.py
```

- `--qualify` 先做只读预检，再新建独立目录，冷导入、还原导入配置并实测 Vulkan Forward+。原预检单独成功时退出码为 96，外层脚本会识别这一状态。完整资格成功后退出码为 0。
- `--check` 只定位本机资格文件并比对摘要。正常启动另由原版 `start_jd2w.py` 复核资源与设备。
- 首次运行无参数命令会自动执行必要的资格检查。若需要重新导入，运行 `Rebuild.cmd`。不要移动、复制或伪造资格文件。
- Windows 试用缓存位于 `%LOCALAPPDATA%\Temp\JD2WQ-*`，结果索引在本地 `local/`，每次游玩另建 `JD2W-play-sessions/play-*`。请勿提交这些目录。

新提交请说明受影响场景，以及是否实际走过[鉴湖路线](docs/ROUTE.md)。仅运行无画面的导入或源码检查时，请明确标注验证范围。新增素材附来源和授权说明，许可边界见 [NOTICE.md](NOTICE.md)。

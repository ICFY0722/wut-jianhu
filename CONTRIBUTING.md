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
| `tools/portable.py`、`windows/` | 生成免安装 ZIP，编译图形启动器并嵌入逐文件校验清单 |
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

要复验双 ZIP 与仓库源码完全对应，请下载 [Windows 免安装版](https://github.com/ICFY0722/wut-jianhu/releases/tag/v0.1.1-portable)，将 `Data/inputs/` 复制到仓库根目录的 `inputs/`。也可以使用 [v0.1.0](https://github.com/ICFY0722/wut-jianhu/releases/tag/v0.1.0-jd2w-r2) 的 `inputs/`。这里的文件名和二进制摘要均固定，不要重新压缩原包。

```sh
python -I -B tools/release.py --inputs inputs
```

原版提供 1,040 个游戏文件。可选补丁新增 27 个文件，并替换 `project.godot`、`yujiatou/central_entry.gd`、`addons/wut_me_academic/academic_play.gd`。详见[原始包摘要](BASELINE-SHA256.txt)和[补丁清单](docs/upstream/MANIFEST.json)。游戏中部分内容仍需相应功能开关，本次试玩保留 JD2W-R2 原有开关范围。

### 重建免安装版

只玩游戏时，解压后双击 `Jianhu.exe` 即可。下面的工具只在从源码构建时需要。

1. 在 Windows x64 上检出对应标签。准备 64 位 Python 3.12+、PowerShell 7.2+（`pwsh.exe`）和 Windows 的 .NET Framework 4.8 系列。构建脚本使用 PowerShell 自带的 Roslyn 编译器，不下载依赖。
2. 除上面的三个原始输入外，将 [Python 3.14.11 Windows embeddable package (64-bit)](https://www.python.org/ftp/python/3.14.11/python-3.14.11-embed-amd64.zip) 按原名 `python-3.14.11-embed-amd64.zip` 放到 `inputs/`。请直接使用官方 ZIP，保留其所有文件和许可。脚本会检查[官方 SHA-256](https://www.python.org/downloads/release/python-31411/)。
3. 在仓库根目录执行以下命令。目标 ZIP 必须是新文件。

```powershell
python -I -B -X utf8 tools/portable.py --inputs inputs --output dist/WUT-Jianhu-v0.1.1-Windows-x64-Portable.zip
```

发布脚本先复核原始包与源码，再将图标、鉴主广场实机图和必需文件的摘要嵌入启动器。打包器逐项核对写入的 111 个文件。使用相同的编译器、引用程序集、Python 和压缩库可以复核构建结果。本次构建使用 Python 3.12.10、PowerShell 7.7.0、Roslyn 5.9.0 和 .NET Framework 4.8.1。

### 启动器和本机缓存

- `Jianhu.exe` 以当前用户权限启动，核对文件后直接调用 `Data/runtime/python.exe`，工作目录为 `Data/`。启动器只给子进程传入 Windows 系统目录作为 PATH。引擎由原版 JD2W 程序调用。
- 进度条来自 Godot 导入日志中带资源名的 `reimport` 行。读取失败时仍显示当前阶段。日志不参与是否允许启动的决定。
- 每份解压目录的索引位于 `%LOCALAPPDATA%\WUT-Jianhu\JD2W-R2\<目录识别码>`。首次启动会在 `%LOCALAPPDATA%\Temp\JD2WQ-*` 生成本机缓存。每局使用独立的 `JD2W-play-sessions/play-*`，保留原工程、原有存档及旧缓存。
- 对缓存错误选择「重试」会调用原有 `--rebuild` 入口。排查问题时还可在解压目录运行 `Data\runtime\python.exe -I -B -X utf8 Data\play.py --check`，只检查本地索引和摘要。请先备份想保留的相册照片，再清理临时文件。

### 重建旧版脚本启动包

```sh
python -I -B tools/release.py --inputs inputs --output dist/WUT-Jianhu-JD2W-R2-Windows-x64.zip
```

脚本只接受新输出路径，使用固定成员清单，完成后逐项读取并核对摘要。随包发布的是已经核验的原始双 ZIP、官方 Win64 GUI、启动器、说明和许可。它不会把工作区里的未发布修改、游戏缓存、存档或其他可执行文件打入包内。压缩库版本可能影响外层 ZIP 的校验值。

### 旧版 Windows 脚本用法

在旧版 Windows 包内运行 `Play.cmd`，也可以使用本机 Python 手动分步执行。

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

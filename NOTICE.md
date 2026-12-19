# 版权与许可范围

《武理漫游 · 鉴湖》由 ICFY0722 及贡献者发布。项目主页为 [ICFY0722/wut-jianhu](https://github.com/ICFY0722/wut-jianhu)。这是独立制作的非官方校园探索作品。校园名称和地标用于识别场景，不代表校方参与或背书。

| 内容 | 许可与来源 |
| --- | --- |
| 本项目原创程序、着色器、启动脚本、工具和技术文档 | [MIT](LICENSE) |
| 原创角色、模型、美术、剧情、音效、音乐和实机截图中的原创表现 | [CC BY 4.0](LICENSES/CC-BY-4.0.md) |
| OpenStreetMap 地图数据及其衍生数据库 | © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)，[ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/) |
| Noto 系列字体子集 | [SIL Open Font License 1.1](https://openfontlicense.org/open-font-license-official-text/)，保留对应字体版权声明 |
| Godot 4.8 标准版及随附组件 | [引擎 MIT 许可](LICENSES/Godot-LICENSE.txt) · [贡献者](LICENSES/Godot-AUTHORS.md) · [第三方声明](LICENSES/Godot-COPYRIGHT.txt) |
| 免安装包中的 CPython 3.14.11 和随附组件 | [Python Software Foundation License 及第三方声明](https://docs.python.org/3.14/license.html)，原文随包保留在 `Data/runtime/LICENSE.txt` |

第三方权利按其原有许可保留。上表中的项目许可仅适用于本项目有权许可的部分。

## 地图与校园资料

地图数据经裁剪、坐标转换及美术布局调整。地图数据库与可提取的衍生数据继续按 ODbL 1.0 提供，包括项目用到的建筑轮廓、道路和场地几何。可从[本版源码](https://github.com/ICFY0722/wut-jianhu/tree/v0.1.0-jd2w-r2/game)取得，参见 `game/world/jianhu.json`、`game/world/layout.json`、`game/campus_hub/atlas.odbl.json`、各区 `*.odbl.json`、场地数据和导览图。部分数据源自 [Geofabrik 湖北区域提取](https://download.geofabrik.de/asia/china/hubei.html)。转载地图和相关截图时请保留适用的地图署名与许可说明。

建筑外观、景观、室内与人物情节包含创作和近似处理。校方及其他来源的网页、照片和全景图链接仅作为资料索引。原始参考材料的权利属于相应权利人。各场景的来源说明随源码中的 Markdown 文件保留。

## 字体

项目使用改名、子集化的 Noto Sans SC、Noto Sans CJK SC 和 Noto Serif CJK SC 等字型。保留字库内的版权与命名声明，含 Adobe（2014–2021，部分字型 2017–2024）与 Google 等上游贡献者。详见 [Noto Sans SC](LICENSES/OFL-NotoSansSC.txt)、[Noto CJK](LICENSES/Noto-CJK.txt) 和各子目录的原始通知。上游项目见 [Noto CJK](https://github.com/notofonts/noto-cjk) 与 [Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc)。

`game/ui/campus.ttf` 适用 Noto Sans SC 的 OFL。各分区的 OTF 子集（包括 Waterline SC 和 Westwalk SC）及字形轮廓来源详见对应的 OFL、FONT-LICENSE、FONT-NOTICE 文件与 `game/art/site/NSPF01/credits`。打包时保留字体原始通知和许可证。Windows 试玩 ZIP 另外将各模块的说明和许可归档在 `LICENSES/game/`，目录层次与源码相同。

## 运行时与发布包

Windows 试玩包中包含 [Godot Engine 4.8 stable Win64](https://godotengine.org/download/archive/4.8-stable/) 标准版 GUI，使用 [Godot 官方许可](https://godotengine.org/license/)。引擎版本对应 [6b1d9928d](https://github.com/godotengine/godot/tree/6b1d9928daae3867beddb1110a99468b4b09cf34)。

免安装版的 `Jianhu.exe` 为本项目的 MIT 启动器，使用 Windows 的 .NET Framework、游戏自带的浪花图标和鉴主广场实机截图。它调用随包提供的 [CPython 3.14.11 Windows embeddable package (64-bit)](https://www.python.org/downloads/release/python-31411/)。原始发行包中的文件逐字节保留，包括 Python Software Foundation 的版权、许可和 Windows 二进制组件的再分发说明。Microsoft 运行库等第三方文件适用各自的原条款。免安装包内的声明与路线说明位于 `Data/`，从该目录起阅读相对路径。旧版 `Play.cmd` 仍使用玩家本机的 Python。

两个原始源码 ZIP 保持验收时的字节，以便重复校验。历史说明中的 Windows 测试范围以本次发布页的 JD2W-R2 记录为准。再分发请一并保留许可声明、原始地图署名、字体说明和必要的引擎第三方声明。

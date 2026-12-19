# HY01 | 马房山东院 · 弘毅楼南门

**原样 Hub27 的独立增量**。新增 1 栋可连续进出建筑、1 个门位；5 个东院卡片共用同一建筑，不重复统计。

Hub 按 **9** 到东院学术区，从原体育馆侧步道走至青色玻璃筒楼下，过南广场、上原台阶，近处按 **E**。两扇门向内摆，能走到约 6 米深的示意门厅，再原路出去；退回广场后关门。**J** 保持旧室外落点，**F2** 正常返回 Hub。没有室内传送。H 隐藏提示，L / F7 不重置门状态。

[2014 门口主照](https://commons.wikimedia.org/wiki/File:East_Campus_IMG_20141101_094849.jpg)和[步道侧照](https://commons.wikimedia.org/wiki/File:East_Campus_IMG_20141101_094900.jpg)为 Geographyinitiative 署名；[2023 武理研媒转载](https://www.sohu.com/a/716303589_121123529)和[学校 2024 南广场记载](https://news.whut.edu.cn/zhxw/202403/t20240312_986601.shtml)提供后续参照。[OSM w264580791](https://www.openstreetmap.org/way/264580791)与独立 Esri 航片示南侧凸出部、广场与连接步道。保留原玻璃筒、雨棚、方柱、台阶及周边通路的几何和材质。开洞只改两节点的交叠三角形，侧固定玻璃仍阻挡。门宽、开门样式、短厅和布置是游戏释义；不代表真实室内、当下外观无改动或现场准入。无原照片、外来纹理、新字体、新依赖。

**重放**：核对 exact-overlay.json 的 Hub27 ZIP SHA，展开 game/ 的 6 个文件到新副本，Godot 正常导入 GLB。未附缓存。不覆盖本地原工程。在独立目录运行：

    godot --headless --path /path/to/game --fixed-fps 60 --audio-driver Dummy --script /path/to/qa/entry.gd -- --physical --sweep

基准 qa/baseline.gd 在未修改 Hub27 运行。候选用 Godot 4.7.2 / Jolt 无头运行，真实输入 W/Shift/E；无头鼠标无法捕获时只辅助朝向，不设角色位置。以 qa/summary.json 的精确检查、场景和哈希为准。Blender CPU 图仅模型预览，不代表 Godot 图、Windows/GPU 帧率或 Forward+ 观感。该增量采用原项目动画和图像设置。


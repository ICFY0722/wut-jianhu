# WTZ01 南湖南院卓越门 · 文治街西侧门前步道

## 可核查证据
- [武汉理工大学 2026 迎新交通指引](https://welcome.whut.edu.cn/info/1511/2481.htm) 证实南湖南院南门临文治街，设行人通行。该文关于 2026 年 9 月 12 日迎新，不证明现在无条件向外部公众开放。
- [学校保卫处 2022 校园门禁改造](https://news.whut.edu.cn/zhxw/202209/t20220920_886738.shtml) 明确名称“卓越门”及高车流、通道分工。[学校官方南门旧风光](https://www.whut.edu.cn/xiaoyuanwenhua/lgfw/202204/t20220408_1381122.shtml) 页面标记 2015 年 12 月 17 日，仅作历史身份佐证。
- [2025 年 3 月复试指引，南湖南门段](https://www.sohu.com/a/877004183_121123529) 实看两张：[广角](https://q8.itc.cn/q_70/images03/20250329/1a780d91b35a416ca1187455d12be47e.jpeg) 为两座独立浅顶门亭、轮廓和街面走向，SHA-256 1c1cd45f13deb0834d88e4b9b0a96053f37a87c52921b87473462696abb0a757；[近景](https://q0.itc.cn/q_70/images03/20250329/9b0ac779c0de42deb6a8d30293899266.jpeg) 有“武汉理工大学”金字独立标牌和车辆导流框，SHA-256 a415cbe5dfee7a33ef2eb76088ab7d55a6aab017d8d6ecfa02035d41ea1880db。EXIF 无拍摄日/GPS。街对侧盲道、自行车带及黄色车道框未在补丁移植。
- 实看 [Esri World Imagery](https://www.arcgis.com/home/item.html?id=10df2279f9684e4a9f6a7f08febac2a9) Zoom 19，视野中心 WGS84 114.3262900°E, 30.5055900°N。两座方顶门亭，西亭南面连续浅色校园侧门前铺装；西、东两道斑马线通向车行道，仅用于印证不该越过的边界。未验证图块采集日。近似配准步道终点 114.32593°E, 30.50549°N，只用于核实区位，边石位置和宽度未经测绘。
- [OSM 文治街 w231820215](https://www.openstreetmap.org/way/231820215) 为分幅车行道路；[文昌路 w236668172](https://www.openstreetmap.org/way/236668172) 以 n2478523793、n13924076137 接 [文治街另一分幅 w1527960432](https://www.openstreetmap.org/way/1527960432)。东西门亭对应 [w688038718](https://www.openstreetmap.org/way/688038718)、[w1527960405](https://www.openstreetmap.org/way/1527960405)。锁源 Geofabrik 湖北序列 874、2026-12-13 21:20:59 UTC、PBF SHA-256 0a86ff7f0c5a39d9c5b8f0e0a463e964091b74b5a1a5bdc807350273d56c1ef0。实时小窗 114.32475,30.50460,114.32691,30.50613 得 20 ways、302 nodes，返回 SHA-256 2040175243e595d9ba007f71ff4ca844f9459f8a0d238559757c3a4d431cd640，未见独立标为该门前铺地的 footway；采用可见的浅色铺装同侧范围而非假造人行道数据。原始 OSM 归属 © OpenStreetMap contributors，[ODbL 1.0](https://www.openstreetmap.org/copyright)。
- 未选择硅巷创业门。[校方开门报道](https://news.whut.edu.cn/zhxw/202512/t20251217_1361818.shtml) 与[湖北日报照片](https://hbrbapp.hubeidaily.net/97d37b5ccbab44a1aa0e74552da7fa12.jpg) 对上双闸、三至四道台阶、两根石柱和路侧行人绿灯；但没将其独立桩号和已有动线验真，不往任意宿舍边或文荟东门安插。第三方参考照片和底图均不分发。
- 技术沿用项目现有 Godot 移动、地图、材质和 Jolt，参考 [Godot CharacterBody3D](https://github.com/godotengine/godot-docs/blob/master/classes/class_characterbody3d.rst)。未新增游戏库。文字使用机器已有 [Noto Sans CJK SC](https://github.com/notofonts/noto-cjk) 的 OFL 子集，原基线字体不变。新增字体改名 Wenzhi Apron Sans，包含 129 个经过覆盖检查的码位，许可证随附。源字库 SHA-256 b76b0433203017ca80401b2ee0dd69350349871c4b19d504c34dbdd80541690a。

## 玩法变更
1. 只走主场景，选 2 进入南湖南院。M → 体育中心 → 卓越门内侧。此按钮只是选起点，人在原先可走区；之后一路走出门外向西转，再原路返回，无场景切换或传送。
2. 保留原 y=0 连续物理地面。只拆掉旧边界的一段游戏障碍，补上两端保留障碍、门前铺装、可见路缘收口和提示。保留两侧门亭、周边院墙、交通入口和南院旧路线。音效只在新增铺装局部判定为石材，不重写旧字节地表图。
3. 覆盖约 127.58 m²，定标起点到终点 26.10 游戏米，其中约 21 米在旧可走边外。路缘和停止点为拟合后游戏设计，不是现实测绘。西门亭仍沿用既有低模，不声称还原双翼屋顶，不开放车道/过街，不算跨校区连通。
4. 云端 Godot 4.7.2 无界面验证，Windows、真实 GPU 光影、实体鼠标点选和导航准确度未验证。请勿用游戏推断现实入校权限。

# N03 证据台账：鉴湖雅苑食堂（J28）
 
这是南湖北院／鉴湖建筑，不是西侧紧邻鉴二的韵苑，不是爱特楼、学海公寓或三实桥连接路。N03 还原有照片可见的 2019 年西入口外观和一段可走过渡，不承诺 2026 年门牌、装修或实际开放条件。

|证据|能判断的内容|不能从它判断的内容|
|---|---|---|
|[武理 GIS 南湖校区北院空中全景，1341](https://gis.whut.edu.cn/school/front/vr.shtml?act=view&isMobile=false&id=1341)，[左向原图](https://gis.whut.edu.cn/image/upload/1/vrFile/20190811/152616_70868/jianhu1.tiles/pano_l.jpg)|学校记录日期 2019-08-11，摄影点在 J28 西北侧。西立面完整可见十个红方框圆通风口、蓝檐、南端“西七食堂”竖字塔、双翼外梯和中段架空长廊。|非测量照片，不提供地面净宽、门型、跨度、高度、门厅平面或上下楼连通。|
|[花样大武汉署名街景在 2019-05-13 文章中](https://www.sohu.com/a/313688922_749656)，[对应原图](https://5b0988e595225.cdn.sohucs.com/images/20190513/f93f1986f6a54bd0bcb3f51b5053cee5.jpeg)|同一蓝檐、圆通风口、银色斜扶梯、上层露台和南端竖字塔。南翼左侧中段架空廊下可辨首层玻璃入口。照片裁去北端，只露出十口中的南段六口。|玻璃门的真实运动形式和尺寸；不显示门内整条餐线和楼梯。|
|[校后勤 2016 年图文](https://news.whut.edu.cn/xysh/201609/t20160921_758667.shtml)|确认当时鉴湖西六西七食堂一层和二层营业，并新装两部上下设备；外梯与露台照片支持建筑外部构成。|当下开放信息与完整室内走线。|
|[校 GIS 当前雅苑 J28](https://gis.whut.edu.cn/school/front/schoolindexpageleftnavgition.shtml?act=getEntity&id=1999) 与 [韵苑记录](https://gis.whut.edu.cn/school/front/schoolindexpageleftnavgition.shtml?act=getEntity&id=454)|J28 位于爱特楼东北、东侧邻路。韵苑为原鉴二旁食堂，位置相反。|没有入口坐标字段；新旧关系依画面和街区互证，不是对新装招牌的官方保证。|
|[校 2024 年翻修报道](https://news.whut.edu.cn/xysh/202409/t20240909_1278634.shtml)|列出韵苑二楼、雅苑是不同的维护对象；2024 年有提档升级。|不证明 2019 年照片门或外梯至今仍原样运行。|
|[OpenStreetMap w240587956](https://www.openstreetmap.org/way/240587956)，原项目 2026-12-14 记录条目|定位 J28 足印及临街西侧约 48×26 m 游戏基准。按架空廊和南端塔匹配门的位置。|未独立现场复量，不等同于施工数据。|
 
方位复核：同一校 GIS 局部坐标，航拍点 (212609.714,281202.612)，雅苑锚点 (212797.53,281132.08)，即从西北方向看临路长面。旧 OSM 局部坐标西壁是 [81.421,−78.248]→[83.488,−30.284]；西侧满墙碰撞对应旧布局第 199 号（0 起算）。原版已徒步查过碰撞和 E 键，没有把清单推测门 106 或 NN08 韵苑门廊当作照片证据。
 
照片判读后的游戏设计：以可辨玻璃开口的大致位置做两扇平移门和 5.72 m 深的短前厅，明确写“门内为游戏设计”。模型门位距原西壁中点向北约 4.65 m。2.92 m 门洞、2.793 m 净高及 4.7 cm 门槛是模型参数。楼上外梯和露台可见，现有可玩路径只在下层。未宣称真实无障碍认证、后厨、楼上餐区、全部入口或现状自动门。
 
照片仅观察；包内无学校或媒体照片、摄影裁剪、外来贴图或模型。保留原项目 © OpenStreetMap contributors / [ODbL 1.0](https://www.openstreetmap.org/copyright)；只用已有环境着色器和已有中文字体，不新增字体或授权。CPU 画面是新网格离线预览，不是照片或实机截图。
 
未随包分发的原图哈希：
 
- 校方左向航拍：d542e3d8ed235e42b46f629cdb8d0e4a8d79b0868562fa7f9ce4941d88c63c43
- 2019 地面正视：e577c2ca6392f5fc77b5beb2e35ba085b4e1276cceff4db1ea89b62ad6ba3fd1
- 2016 校方外梯图：707dc228d03c42d55eb0bf20760a78b2376217669f9c9516274eac6c5207089e
- 雅苑校 GIS 条目：687bb6a193055e51f657f344d8ebbf9fcac6b35391219fb0fe4744ed55971c4b
 
技术先看 [Godot 官方高星 TPS 示例](https://github.com/godotengine/tps-demo) 与 [AnimatableBody3D 官方文档](https://docs.godotengine.org/en/stable/classes/class_animatablebody3d.html)。N03 沿用项目自己的导览、原生动体碰撞、材质、时间设置与 Jolt 地形，无需复制 TPS 工程资源或安装依赖。

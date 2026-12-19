武理漫游｜Hub36 四项可选测试
飞马广场喷泉（3）／余家头主楼双门（4）／岑杉田径场支线（5）／武工楼短门厅（9）

这是累计源码补丁，不是完整游戏或新版默认玩法。它已包含先前的双入口补丁，
从干净的 Hub36 开始装即可，不需要先叠加旧补丁。

安装和启用
1. 把原版 WUT-Hub36-Libraries-and-Garden-Source-Trial.zip 解压到新的空文件夹，
   保留平常使用的原工程。本补丁只用于干净 Hub36，不复用旧工程的 .godot 缓存。
2. 单独解压本补丁，把其中的 game 文件夹合并到新副本已有的 game，
   不要变成 game\game。应只替换 3 个原文件：
   game\project.godot
   game\yujiatou\central_entry.gd
   game\addons\wut_me_academic\academic_play.gd
   其他均是新增文件。若提示替换更多原文件，先取消，核对副本。
3. 用 Godot 4.8 打开新副本的 game\project.godot，等资源导入完毕。
   点「调试 → 自定义运行实例」（Debug → Customize Run Instances），
   保持单实例，在「主运行参数」（Main Run Args）填一整行：

   -- --fm01 --c07-east-run --y03-paired --wg01

   最前面的两个短横线与后面的空格要保留。不必全开：
   喷泉用 --fm01，岑杉用 --c07-east-run，余家头双门用 --y03-paired，
   武工楼用 --wg01。只留想开的项；清空后重启，四项均关闭。
   按 F5 运行整个项目，不用 F6。WASD 移动，鼠标转向，F2 回图集。

进去怎么看
• 3「马房山西院／飞马广场、腾飞楼」：出生就面对飞马。先原地看水束，
  或按 W 往正前方走约 7 米到前庭，站在池栏外看。只改喷水，不改池底、栏杆或碰撞。
• 5「马房山东院／东院体育馆、田径场」，不是 9。进入夕照广场后，鼠标向右
  转约 150°，朝田径场方向按 W 走约 10 米。看到深蓝夹克的岑杉和「F 说句话」
  再按 F。选 1，就在跑道外侧和他同向并排走或慢跑，不用冲刺；选 2，
  走到跑道外侧，看到「等我过记号」就停下，等提示到点后分别看过去按 F。
  漏按不会超时。完成后 F2，再从 5 进来，能接着先前选择；计时只在这次运行中，
  退出游戏即清空，不会写入存档。近距离贴到角色时可能淡出或暂时隐藏，拉开一步即可。
• 4「余家头」：找教学主楼六柱门廊，别正对中央花槽。往左或右移一个门位，
  走近深色门按 E，步行入厅，绕方柱从另一侧的门按 E 出去。原楼梯栏杆仍是边界。
• 9「东院 · 弘毅楼」：从弘毅楼南广场面朝弧形玻璃楼向左沿白廊，绕廊端，
  再沿楼侧折回。找青瓦雨篷、黑底金字「武工楼」。走到玻璃门中间，按 E，
  等门全开再按 W。能走到后墙，原门返回。这里只做了门后能见的一小段，
  不通办公室或楼上。开门同时偏线冲刺，可能轻微向中线偏，等门全开更稳。

实测边界
云端 Linux Godot 4.7.2/Jolt 检查了真实按键、路面、镜头几何、F2 与功能开关；
未验证 Windows/Godot 4.8 Forward+ 的画面、透明排序、帧率或近景闪烁。
低角度贴栏转镜时，水线偶尔会擦过雕塑下沿；很近的水束会变淡。喷泉表现是
游戏内视觉解释，不等于现实喷泉运行时段。两处入口也不代表现实通行权限。
这是给现有 Hub36 的小范围测试，不是整校复刻或整栋楼开放。

参考（只提供链接，未嵌入图片）
武汉理工大学飞马广场：https://www.whut.edu.cn/xiaoyuanwenhua/lgfw/202204/t20220408_1381155.shtml
武汉理工大学「云上校园」飞马、武工楼、余家头主楼：https://www.720yun.com/vr/084jOptOsw7
校方介绍余家头建筑群：https://news.whut.edu.cn/zhxw/202208/t20220828_884993.shtml
余家头建筑参考（Buildings 2024）：https://www.mdpi.com/2075-5309/14/7/2078
地图来源 © OpenStreetMap contributors，沿用 Hub36 的 ODbL 说明：https://www.openstreetmap.org/copyright
Godot 4.8 运行参数：https://docs.godotengine.org/en/4.8/tutorials/scripting/debug/overview_of_debugging_tools.html#customize-run-instances

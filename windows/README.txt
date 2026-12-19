武理漫游 · 鉴湖    Windows x64 免安装试玩版    v0.1.1 / JD2W-R2

开始游戏
  1. 把整个 ZIP 解压到本机硬盘上的新文件夹，保留 Jianhu.exe 旁边的 Data 文件夹。
  2. 双击 Jianhu.exe。首次启动会导入资源、检测显卡，并短暂显示测试窗口。等待校园总图出现。
  3. 按主键盘数字 1 进入「南湖北院 · 鉴湖」。

不用安装 Python 或 Godot，也不用再解压 Data 里的文件。启动与游玩均可离线进行。
需要 Windows 10/11 x64 和支持 Vulkan Forward+ 的显卡及驱动。系统临时盘至少留出 2 GiB。

操作
  WASD 移动    鼠标环视    Shift 跑步    空格跳跃    M 地图    Esc 暂停
  F2 返回总图    Alt + F4 关闭游戏

  M → 5  鉴湖北岸。向前一小步，靠近许渺按 F，按 1 或 2 选择画面。
  M → 7  鉴三教学楼。向左绕过蓝顶车棚，到“北教三”下方两扇亮窗正下方的窄门。
          靠近按 E，等门打开后按 W 走进门厅，按 S 从同一扇门退回。
  看图走路线    Data\docs\ROUTE.md
  在线图文      https://github.com/ICFY0722/wut-jianhu/blob/v0.1.1-portable/docs/ROUTE.md

常见问题
  请完整解压后再打开，避免在压缩包内直接运行。不要单独移动 Jianhu.exe。
  文件缺失或校验失败时，请重新下载并解压到新的本地文件夹，避免云盘占位文件、链接目录和网络盘。
  显卡检测失败时，请检查 Vulkan 支持和驱动。启动器提供“重试”时，可在新目录重新导入。
  游戏窗口沿用 Godot 的 WHUT Open World (DEBUG) 标题。这是保留原版校验的源码试玩版。
  每次启动使用独立会话，进度不跨局继承。缓存和相册在当前用户的临时目录中。
  相册路径    %LOCALAPPDATA%\Temp\JD2WQ-*\JD2W-play-sessions\play-*\Roaming\Godot\app_userdata\WHUT Open World\Photos
  清理系统临时文件前请备份照片。请勿上传存档、资格文件和含有个人路径的日志。

项目与许可
  项目主页    https://github.com/ICFY0722/wut-jianhu
  非官方校园探索作品。室内为游戏设计，场景不能用于实际导航。
  原创代码采用 MIT，原创美术、音乐和叙事采用 CC BY 4.0。
  地图数据 © OpenStreetMap contributors，ODbL 1.0。https://www.openstreetmap.org/copyright
  许可与第三方声明见 Data\LICENSE、Data\NOTICE.md、Data\LICENSES 和 Data\runtime\LICENSE.txt。

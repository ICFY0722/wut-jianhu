// MIT. The launcher only drives play.py. All game and GPU decisions belong to JD2W.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32.SafeHandles;

[assembly: AssemblyTitle("武理漫游 · 鉴湖")]
[assembly: AssemblyDescription("鉴湖校园探索游戏 · JD2W-R2")]
[assembly: AssemblyCompany("ICFY0722")]
[assembly: AssemblyProduct("WUT Jianhu")]
[assembly: AssemblyCopyright("© 2026 ICFY0722 and WUT Jianhu contributors")]
[assembly: AssemblyVersion("0.1.1.0")]
[assembly: AssemblyFileVersion("0.1.1.0")]

internal sealed class Jianhu : Form
{
    const string Title = "武理漫游 · 鉴湖";
    const string Extract = "请把整个 ZIP 解压到本机硬盘上的新文件夹，保留 Jianhu.exe 旁的 Data 文件夹。";
    static readonly string Data = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Data");
    static readonly Assembly Self = Assembly.GetExecutingAssembly();

    [STAThread]
    static int Main()
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        bool first;
        using (var gate = new Mutex(true, @"Local\WUT-Jianhu-R2-" +
            Hash(Encoding.UTF8.GetBytes(Data.ToUpperInvariant())), out first))
        {
            if (!first)
            {
                MessageBox.Show("游戏已打开或正在准备。请切换到现有窗口。", Title);
                return 0;
            }
            using (var form = new Jianhu())
            {
                Application.Run(form);
                return form.result;
            }
        }
    }

    static string Hash(byte[] bytes)
    {
        using (var sha = SHA256.Create())
            return BitConverter.ToString(sha.ComputeHash(bytes)).Replace("-", "");
    }

    // Check the embedded file list before executing any code from Data. Never
    // search PATH for an interpreter or silently fall back to a system install.
    static void CheckFiles(CancellationToken stop)
    {
        if (!Directory.Exists(Data)) throw new InvalidDataException(Extract);
        var runtime = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        using (var sha = SHA256.Create())
        using (var input = new StreamReader(Self.GetManifestResourceStream("files.sha256")))
        {
            string line;
            while ((line = input.ReadLine()) != null)
            {
                stop.ThrowIfCancellationRequested();
                string name = line.Substring(66);
                string path = Path.Combine(Data, name.Replace('/', '\\'));
                if (name.StartsWith("runtime/")) runtime.Add(path);
                if (!File.Exists(path))
                    throw new InvalidDataException("缺少 " + name + "。\n\n" + Extract);
                using (var file = File.OpenRead(path))
                {
                    string digest = BitConverter.ToString(sha.ComputeHash(file)).Replace("-", "");
                    if (!digest.Equals(line.Substring(0, 64), StringComparison.OrdinalIgnoreCase))
                        throw new InvalidDataException(name + " 与发布版本不一致。\n\n" + Extract);
                }
            }
        }
        if (!runtime.SetEquals(Directory.GetFileSystemEntries(Path.Combine(Data, "runtime"))))
            throw new InvalidDataException("运行时目录的内容已变更。\n\n" + Extract);
    }

    // Cancellation is scoped to the process tree started by this window.
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern SafeFileHandle CreateJobObject(IntPtr attributes, string name);
    [DllImport("kernel32.dll")]
    static extern bool AssignProcessToJobObject(SafeFileHandle job, IntPtr process);
    [DllImport("kernel32.dll")]
    static extern bool TerminateJobObject(SafeFileHandle job, uint status);
    readonly object sync = new object();
    readonly CancellationTokenSource cancel = new CancellationTokenSource();
    SafeFileHandle job;
    bool starting, attached, inGame;
    int result = 1;
    string diagnostic = "", importLog;
    long bytesRead;
    int progress = -1;
    bool importing;
    // Godot also emits a 0–99% preparation pass under the same label. Count
    // only lines that actually name assets; the interface language can vary.
    static readonly Regex Percent = new Regex(
        @"(?m)^\[ *(\d{1,3})% *\] +reimport +\|[^\r\n]*\.(?:glb|otf|ttf|ogg|png|svg) *\r?$",
        RegexOptions.IgnoreCase | RegexOptions.CultureInvariant);

    readonly Stopwatch clock = Stopwatch.StartNew();
    readonly System.Windows.Forms.Timer ticker = new System.Windows.Forms.Timer();
    readonly Bitmap photo;
    readonly Label status = new Label(), hint = new Label(), elapsed = new Label();
    readonly float scale;
    readonly Color ink = Color.FromArgb(26, 49, 72);
    readonly Color sea = Color.FromArgb(17, 115, 128);

    int Px(int n) { return (int)Math.Round(n * scale); }

    Jianhu()
    {
        Text = Title;
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        AutoScaleMode = AutoScaleMode.None;
        using (var g = CreateGraphics())
            scale = Math.Min(g.DpiX / 96f, Math.Min(Screen.PrimaryScreen.WorkingArea.Width / 680f,
                Screen.PrimaryScreen.WorkingArea.Height / 430f));
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        ClientSize = new Size(Px(640), Px(368));
        BackColor = Color.FromArgb(250, 249, 244);
        DoubleBuffered = true;
        using (var stream = Self.GetManifestResourceStream("plaza.jpg"))
        using (var original = Image.FromStream(stream))
            photo = new Bitmap(original);
        AddLine(status, 24, 267, 480, 34, 18, FontStyle.Bold, ink);
        AddLine(elapsed, 500, 268, 116, 32, 14, FontStyle.Regular, sea);
        elapsed.TextAlign = ContentAlignment.MiddleRight;
        AddLine(hint, 24, 307, 592, 32, 14, FontStyle.Regular, Color.FromArgb(65, 84, 100));
        ticker.Interval = 250;
        ticker.Tick += delegate {
            elapsed.Text = clock.Elapsed.ToString(@"mm\:ss");
            if (importing && importLog != null) UpdateImport();
        };
        ticker.Start();
    }

    void AddLine(Label line, int x, int y, int width, int height, int size, FontStyle style, Color color)
    {
        line.Bounds = new Rectangle(Px(x), Px(y), Px(width), Px(height));
        line.TextAlign = ContentAlignment.MiddleLeft;
        line.ForeColor = color;
        line.Font = new Font("Microsoft YaHei UI", Px(size), style, GraphicsUnit.Pixel);
        Controls.Add(line);
    }

    protected override void OnPaint(PaintEventArgs args)
    {
        base.OnPaint(args);
        var g = args.Graphics;
        var area = new Rectangle(0, 0, ClientSize.Width, Px(248));
        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        g.DrawImage(photo, area, new Rectangle(2, 143, 1598, 620), GraphicsUnit.Pixel);
        var shade = new Rectangle(0, Px(100), area.Width, area.Height - Px(100));
        using (var fade = new LinearGradientBrush(shade, Color.Transparent, Color.FromArgb(210, 9, 27, 47), 90f))
            g.FillRectangle(fade, shade);
        using (var title = new Font("Microsoft YaHei UI", Px(30), FontStyle.Bold, GraphicsUnit.Pixel))
            g.DrawString(Title, title, Brushes.White, Px(20), Px(184));
        using (var credit = new Font("Segoe UI", Px(12), GraphicsUnit.Pixel))
        using (var format = new StringFormat { Alignment = StringAlignment.Far })
            g.DrawString("© OpenStreetMap contributors · ODbL", credit, Brushes.White,
                new PointF(Px(616), Px(210)), format);
        if (importing && progress >= 0)
        {
            using (var track = new SolidBrush(Color.FromArgb(213, 223, 222)))
                g.FillRectangle(track, Px(24), Px(350), Px(592), Px(4));
            using (var fill = new SolidBrush(sea))
                g.FillRectangle(fill, Px(24), Px(350), Px(592) * progress / 100, Px(4));
        }
    }

    // Display only the engine's overall reimport step, not the per-model
    // percentages. The log is optional and is never used to grant launch.
    void UpdateImport()
    {
        try
        {
            using (var log = new FileStream(importLog, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
            using (var reader = new StreamReader(log))
            {
                if (log.Length == bytesRead || log.Length > 1024 * 1024) return;
                bytesRead = log.Length;
                int highest = progress;
                foreach (Match m in Percent.Matches(reader.ReadToEnd()))
                    highest = Math.Max(highest, Math.Min(100, Int32.Parse(m.Groups[1].Value)));
                if (highest == progress) return;
                progress = highest;
                status.Text = "正在导入校园模型和声音    " + progress + "%";
                Invalidate(new Rectangle(Px(24), Px(350), Px(592), Px(4)));
            }
        }
        catch (IOException) { /* The file may not exist yet or be in use. */ }
        catch (UnauthorizedAccessException) { importLog = null; }
    }

    void Stage(string title, string subtitle)
    {
        if (importing)
        {
            importing = false;
            Invalidate();
        }
        status.Text = title;
        hint.Text = subtitle;
        AccessibleDescription = title + "。" + subtitle;
    }

    void Output(string line)
    {
        if (String.IsNullOrEmpty(line) || inGame || cancel.IsCancellationRequested) return;
        if (line.StartsWith("正在执行只读预检"))
            Stage("正在检查原版资源", "首次启动会自动导入模型和音频，请稍候。");
        else if (line.StartsWith("Isolated qualification workspace: "))
        {
            string dir = line.Substring("Isolated qualification workspace: ".Length).Trim();
            string temp = Path.Combine(Environment.GetEnvironmentVariable("LOCALAPPDATA"), "Temp");
            if (String.Equals(Path.GetDirectoryName(dir), temp, StringComparison.OrdinalIgnoreCase) &&
                Regex.IsMatch(Path.GetFileName(dir), "^JD2WQ-[a-f0-9]{16}$"))
                importLog = Path.Combine(dir, "import.log");
            Stage("正在准备独立的游戏目录", "原有工程和存档会保留。");
        }
        else if (line.StartsWith("Isolated stock import"))
        {
            Stage("正在导入校园模型和声音", "首次导入需要一点时间。完成后会自动打开游戏。");
            importing = true;
        }
        else if (line.StartsWith("Native Windows N04e"))
            Stage("正在检查显卡和画面", "即将短暂显示 Vulkan 测试窗口，请等待总图出现。");
        else if (line.StartsWith("鉴湖阶段版  |"))
            Stage("正在打开校园总图", "看到总图后，按主键盘数字 1 进入鉴湖。");
        else if (line.StartsWith("独立鉴湖进程"))
        {
            inGame = true;
            ticker.Stop();
            Hide();
        }
    }

    int Run(bool rebuild)
    {
        CheckFiles(cancel.Token);
        var start = new ProcessStartInfo {
            FileName = Path.Combine(Data, @"runtime\python.exe"),
            Arguments = "-I -B -X utf8 -u play.py" + (rebuild ? " --rebuild" : ""),
            WorkingDirectory = Data,
            UseShellExecute = false, CreateNoWindow = true,
            RedirectStandardOutput = true, RedirectStandardError = true,
            StandardOutputEncoding = Encoding.UTF8, StandardErrorEncoding = Encoding.UTF8
        };
        string windows = Environment.GetFolderPath(Environment.SpecialFolder.Windows);
        start.EnvironmentVariables["PATH"] = Environment.SystemDirectory + ";" + windows;
        start.EnvironmentVariables.Remove("PYTHONHOME");
        start.EnvironmentVariables.Remove("PYTHONPATH");
        using (var process = new Process { StartInfo = start })
        {
            process.OutputDataReceived += (sender, e) => {
                if (!String.IsNullOrEmpty(e.Data) && !cancel.IsCancellationRequested)
                    BeginInvoke(new Action<string>(Output), e.Data);
            };
            process.ErrorDataReceived += (sender, e) => {
                if (!String.IsNullOrWhiteSpace(e.Data) && diagnostic.Length < 800)
                    diagnostic += e.Data.Substring(0, Math.Min(360, e.Data.Length)) + "\n";
            };
            lock (sync)
            {
                cancel.Token.ThrowIfCancellationRequested();
                job = CreateJobObject(IntPtr.Zero, null);
                process.Start();
                attached = !job.IsInvalid && AssignProcessToJobObject(job, process.Handle);
            }
            process.BeginOutputReadLine();
            process.BeginErrorReadLine();
            process.WaitForExit();
            lock (sync)
            {
                job.Dispose();
                job = null;
            }
            return process.ExitCode;
        }
    }

    protected override async void OnShown(EventArgs e)
    {
        base.OnShown(e);
        bool rebuild = false;
        do
        {
            starting = true;
            inGame = false;
            importLog = null;
            progress = -1;
            bytesRead = 0;
            diagnostic = "";
            clock.Restart();
            ticker.Start();
            Stage("正在核对游戏文件", "准备就绪后将自动打开总图，按数字 1 进入鉴湖。");
            try { result = await Task.Run(() => Run(rebuild)); }
            catch (OperationCanceledException) { result = 1223; }
            catch (Exception error)
            {
                result = 1;
                diagnostic = error.Message;
            }
            starting = false;
            ticker.Stop();
            if (result == 0 || cancel.IsCancellationRequested) break;
            Show();
            Stage("游戏未能启动", "请查看提示，完成检查后再试。");
            bool retry = !rebuild && result == 95;
            string why = diagnostic.Trim().Replace("请用 Rebuild.cmd 创建独立的新副本。", "请重新导入资源。");
            if (why.Contains("scratch path") || why.Contains("No space left"))
                why = "请在系统临时盘留出至少 2 GiB 空间，并检查本机临时目录路径是否过长。";
            else if (why.Contains("no special paths") || why.Contains("linked input") ||
                     why.Contains("local fixed disks") || why.Contains("unresolved path"))
                why = "请使用本机硬盘上的普通文件夹，避免云端占位文件、目录链接和网络盘。\n\n" + Extract;
            else if (why.Contains("physical") || why.Contains("Vulkan") || why.Contains("vulkan-adapter"))
                why = "请检查显卡驱动是否支持 Vulkan Forward+，并确认使用了同一块显卡。\n\n" + why;
            else if (why.Contains("qualification refused") || why.Contains("stale import"))
                why = "本机缓存没有通过校验，请重新导入资源。\n\n" + why;
            if (String.IsNullOrWhiteSpace(why)) why = "请确认已完整解压游戏并检查显卡驱动。";
            if (retry) why += "\n\n选择“重试”会在全新目录中重新导入，保留旧数据。";
            var answer = MessageBox.Show(this, why + "\n\n退出码 " + result, Title,
                retry ? MessageBoxButtons.RetryCancel : MessageBoxButtons.OK, MessageBoxIcon.Warning);
            if (answer != DialogResult.Retry) break;
            rebuild = true;
        } while (true);
        Close();
    }

    protected override void OnFormClosing(FormClosingEventArgs e)
    {
        if (starting && e.CloseReason == CloseReason.UserClosing)
        {
            e.Cancel = true;
            lock (sync)
            {
                if (job != null && (!attached || !TerminateJobObject(job, 1223)))
                {
                    // A restricted host might not allow a nested job. Do not stop
                    // processes by name or target an unrelated running game.
                    WindowState = FormWindowState.Minimized;
                    return;
                }
                cancel.Cancel();
                Stage("正在取消启动", "已保留原有工程和存档。");
            }
        }
        base.OnFormClosing(e);
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing)
        {
            ticker.Dispose();
            photo.Dispose();
            cancel.Dispose();
            if (job != null) job.Dispose();
        }
        base.Dispose(disposing);
    }
}

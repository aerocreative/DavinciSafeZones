// ShotcutSafeZones: shows what social apps put on top of a vertical video in Shotcut.
// The pictures float over Shotcut's player in their own window. They are never in the
// project, so they can't end up in an export.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Runtime.Versioning;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using Condition = System.Windows.Automation.Condition;

[assembly: AssemblyTitle("ShotcutSafeZones")]
[assembly: AssemblyProduct("ShotcutSafeZones")]
[assembly: TargetFramework(".NETFramework,Version=v4.8")]

[StructLayout(LayoutKind.Sequential)]
struct Box
{
    public int Left, Top, Right, Bottom;
    public int Width { get { return Right - Left; } }
    public int Height { get { return Bottom - Top; } }
    public bool Touches(Box other)
    {
        return Left < other.Right && other.Left < Right && Top < other.Bottom && other.Top < Bottom;
    }
}

static class Win
{
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr window, out int process);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Box box);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr window);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr window, int command);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string type, string title);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr window, StringBuilder text, int size);
    [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr window, int index);
    [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr window, int index, int value);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int width, int height, uint flags);
}

// Finds the picture in Shotcut's player. Runs away from the panel's thread, because
// Shotcut can take a while to answer when it is busy.
class Player
{
    static readonly Condition VideoWidget = new OrCondition(
        new[] { "Mlt::VideoWidget", "D3DVideoWidget", "OpenGLVideoWidget" }
            .Select(name => (Condition)new PropertyCondition(AutomationElement.ClassNameProperty, name)).ToArray());

    static readonly int OurProcess = Process.GetCurrentProcess().Id;
    IntPtr window;
    int process;
    AutomationElement video;

    // Returns where the 9:16 picture is, in real pixels, or null when the overlay should hide.
    public Box? Find(out string status)
    {
        string title = Title();
        if (title == null && !FindShotcut())
        {
            status = "Open Shotcut to see the overlay.";
            return null;
        }
        title = title ?? Title();
        if (Zoomed())
        {
            status = "Set Shotcut's player to Zoom Fit to see the overlay.";
            return null;
        }

        Rect area;
        try
        {
            video = video ?? AutomationElement.FromHandle(window).FindFirst(TreeScope.Descendants, VideoWidget);
            area = video == null || video.Current.IsOffscreen ? Rect.Empty : video.Current.BoundingRectangle;
        }
        catch (Exception) // Shotcut closed, or it is too busy to answer
        {
            area = Rect.Empty;
        }
        if (area.IsEmpty || area.Width < 1 || area.Height < 1)
        {
            video = null;
            status = "Can't find Shotcut's player.";
            return null;
        }

        // The title reads "name - 1080x1920 30.00fps 2ch - Shotcut".
        var size = Regex.Match(title ?? "", @" - (\d+)x(\d+) [^-]* - Shotcut$");
        double width = size.Success ? double.Parse(size.Groups[1].Value) : 9;
        double height = size.Success ? double.Parse(size.Groups[2].Value) : 16;
        status = size.Success ? "This won't show in your export."
            : "Shotcut's video mode is Automatic, so this assumes your video is 9:16.";

        // The picture fills the player. In a wider project, use the 9:16 crop in the middle.
        double scale = Math.Min(area.Width / width, area.Height / height);
        double w = Math.Min(width * scale, height * scale * 9 / 16), h = w * 16 / 9;
        var box = new Box();
        box.Left = (int)Math.Round(area.Left + (area.Width - w) / 2);
        box.Top = (int)Math.Round(area.Top + (area.Height - h) / 2);
        box.Right = box.Left + (int)Math.Round(w);
        box.Bottom = box.Top + (int)Math.Round(h);
        return InFront(box) ? box : (Box?)null;
    }

    string Title()
    {
        var text = new StringBuilder(1024);
        Win.GetWindowText(window, text, text.Capacity);
        return text.ToString().EndsWith(" - Shotcut") ? text.ToString() : null;
    }

    bool FindShotcut()
    {
        video = null;
        foreach (var shotcut in Process.GetProcessesByName("shotcut"))
        {
            using (shotcut)
            {
                window = shotcut.MainWindowHandle;
                process = shotcut.Id;
            }
            if (Title() != null) return true;
        }
        return false;
    }

    // Shotcut saves the player's zoom as soon as it changes. 0 is Zoom Fit.
    static bool Zoomed()
    {
        string file = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            @"Meltytech\Shotcut\shotcut.ini");
        try
        {
            string section = "";
            using (var reader = new StreamReader(new FileStream(file, FileMode.Open, FileAccess.Read,
                FileShare.ReadWrite | FileShare.Delete)))
                for (string line = reader.ReadLine(); line != null; line = reader.ReadLine())
                {
                    if (line.StartsWith("[")) section = line;
                    if (section == "[player]" && line.StartsWith("zoom=")) return line != "zoom=0";
                }
        }
        catch (IOException) { }
        catch (UnauthorizedAccessException) { }
        return false;
    }

    // Hide behind other programs, and don't cover a Shotcut dialog that sits on the player.
    bool InFront(Box picture)
    {
        IntPtr front = Win.GetForegroundWindow();
        int owner;
        Win.GetWindowThreadProcessId(front, out owner);
        if (Win.IsIconic(window)) return false;
        if (front == window || owner == OurProcess) return true;
        Box other;
        return owner == process && Win.GetWindowRect(front, out other) && !other.Touches(picture);
    }
}

class Overlay : Window
{
    readonly Grid pictures = new Grid();
    IntPtr handle;

    public Overlay()
    {
        Title = "ShotcutSafeZones overlay";
        WindowStyle = WindowStyle.None;
        AllowsTransparency = true;
        Background = Brushes.Transparent;
        ShowInTaskbar = false;
        ShowActivated = false;
        Topmost = true;
        ResizeMode = ResizeMode.NoResize;
        Width = Height = 1;
        Content = pictures;
        handle = new WindowInteropHelper(this).EnsureHandle();
        // Clicks go through, it never takes focus, and it stays out of Alt+Tab.
        Win.SetWindowLong(handle, -20, Win.GetWindowLong(handle, -20) | 0x20 | 0x80 | 0x08000000);
    }

    public void Add(string app)
    {
        var source = new BitmapImage();
        source.BeginInit();
        source.StreamSource = Assembly.GetExecutingAssembly().GetManifestResourceStream(app + ".png");
        source.CacheOption = BitmapCacheOption.OnLoad;
        source.EndInit();
        var picture = new Image { Source = source, Stretch = Stretch.Fill, Tag = app };
        RenderOptions.SetBitmapScalingMode(picture, BitmapScalingMode.HighQuality);
        pictures.Children.Add(picture);
    }

    public void Place(Box? place, ICollection<string> shown)
    {
        foreach (Image picture in pictures.Children)
            picture.Visibility = shown.Contains((string)picture.Tag) ? Visibility.Visible : Visibility.Collapsed;
        if (place == null || shown.Count == 0)
        {
            Hide();
            return;
        }
        Show();
        Box now, box = place.Value;
        Win.GetWindowRect(handle, out now);
        if (!now.Equals(box))
            Win.SetWindowPos(handle, IntPtr.Zero, box.Left, box.Top, box.Width, box.Height, 0x0010 | 0x0004);
    }
}

static class Program
{
    static readonly string[][] Apps =
    {
        new[] { "tiktok", "TikTok" }, new[] { "reels", "Instagram Reels" }, new[] { "shorts", "YouTube Shorts" },
    };

    static readonly string Settings = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "ShotcutSafeZones", "settings.txt");

    [STAThread]
    static void Main()
    {
        bool first;
        using (new Mutex(true, "aerocreative.ShotcutSafeZones", out first))
        {
            if (first)
            {
                Run();
                return;
            }
        }
        IntPtr open = Win.FindWindow(null, "ShotcutSafeZones");
        Win.ShowWindow(open, 9); // restores it if it is minimized
        Win.SetForegroundWindow(open);
    }

    static void Run()
    {
        var shown = new HashSet<string>();
        if (File.Exists(Settings))
            shown.UnionWith(File.ReadAllLines(Settings).Where(line => line.StartsWith("show ")).Select(line => line.Substring(5)));

        var overlay = new Overlay();
        var status = new TextBlock { TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 6, 0, 0), MinHeight = 34 };
        var rows = new StackPanel { Margin = new Thickness(14) };
        var changed = new AutoResetEvent(true);

        foreach (string[] app in Apps)
        {
            string id = app[0];
            overlay.Add(id);
            var box = new CheckBox { Content = app[1], IsChecked = shown.Contains(id), Margin = new Thickness(0, 0, 0, 8) };
            // Checked and Unchecked also fire for screen readers. Click doesn't.
            RoutedEventHandler toggled = delegate
            {
                if (box.IsChecked == true) shown.Add(id); else shown.Remove(id);
                changed.Set();
                try
                {
                    Directory.CreateDirectory(Path.GetDirectoryName(Settings));
                    File.WriteAllLines(Settings, shown.Select(name => "show " + name));
                }
                catch (Exception error)
                {
                    MessageBox.Show("Couldn't save your choice for next time.\n\n" + error.Message, "ShotcutSafeZones");
                }
            };
            box.Checked += toggled;
            box.Unchecked += toggled;
            rows.Children.Add(box);
        }
        rows.Children.Add(status);

        var panel = new Window
        {
            Title = "ShotcutSafeZones", Content = rows, Width = 270, SizeToContent = SizeToContent.Height,
            ResizeMode = ResizeMode.CanMinimize, Topmost = true, Left = 100, Top = 100,
        };

        var follow = new Thread(() =>
        {
            var player = new Player();
            try
            {
                while (true)
                {
                    bool any = panel.Dispatcher.Invoke(() => shown.Count > 0);
                    string text = "Tick an app to see what it covers.";
                    // Leaves Shotcut alone while everything is off.
                    Box? place = any ? player.Find(out text) : null;
                    panel.Dispatcher.Invoke(() =>
                    {
                        overlay.Place(place, shown);
                        status.Text = text;
                    });
                    changed.WaitOne(any ? 150 : Timeout.Infinite);
                }
            }
            catch (OperationCanceledException) { } // the panel was closed
        });
        follow.IsBackground = true;

        var application = new Application { ShutdownMode = ShutdownMode.OnMainWindowClose };
        panel.Loaded += delegate { follow.Start(); };
        application.Run(panel);
    }
}

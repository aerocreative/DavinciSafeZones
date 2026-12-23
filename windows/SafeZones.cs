// ShotcutSafeZones and PremiereSafeZones: show what social apps put on top of a vertical video.
// The pictures float over the editor's player in their own window. They are never in the
// project, so they can't end up in an export.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Runtime.Versioning;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Imaging;

[assembly: AssemblyTitle(Host.Tool)]
[assembly: AssemblyProduct(Host.Tool)]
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
    [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr window, int relation);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr window);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr window, int command);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string type, string title);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr window, System.Text.StringBuilder text, int size);
    [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr window, int index);
    [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr window, int index, int value);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int width, int height, uint flags);
}

// Where the video picture is. The rest of this lives in shotcut/Player.cs and premiere/Monitor.cs.
partial class Host
{
    static readonly int OurProcess = Process.GetCurrentProcess().Id;

    // Centers a picture of this shape in the area. In a wide one, returns the 9:16 crop in the middle.
    static Box Fit(double left, double top, double areaWidth, double areaHeight, double width, double height)
    {
        double scale = Math.Min(areaWidth / width, areaHeight / height);
        double w = Math.Min(width * scale, height * scale * 9 / 16), h = w * 16 / 9;
        var box = new Box();
        box.Left = (int)Math.Round(left + (areaWidth - w) / 2);
        box.Top = (int)Math.Round(top + (areaHeight - h) / 2);
        box.Right = box.Left + (int)Math.Round(w);
        box.Bottom = box.Top + (int)Math.Round(h);
        return box;
    }

    // Hide behind other programs, and don't cover a dialog of the editor that sits on the picture.
    static bool InFront(IntPtr window, int process, Box picture)
    {
        IntPtr front = Win.GetForegroundWindow();
        int owner;
        Win.GetWindowThreadProcessId(front, out owner);
        if (Win.IsIconic(window)) return false;
        // A floating panel stays above the main window that owns it.
        if (front == window || owner == OurProcess || front != IntPtr.Zero && front == Win.GetWindow(window, 4)) return true;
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
        Title = Host.Tool + " overlay";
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
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), Host.Tool, "settings.txt");

    [STAThread]
    static void Main()
    {
        bool first;
        using (new Mutex(true, "aerocreative." + Host.Tool, out first))
        {
            if (first)
            {
                Run();
                return;
            }
        }
        IntPtr open = Win.FindWindow(null, Host.Tool);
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
                    MessageBox.Show("Couldn't save your choice for next time.\n\n" + error.Message, Host.Tool);
                }
            };
            box.Checked += toggled;
            box.Unchecked += toggled;
            rows.Children.Add(box);
        }
        rows.Children.Add(status);

        var panel = new Window
        {
            Title = Host.Tool, Content = rows, Width = 270, SizeToContent = SizeToContent.Height,
            ResizeMode = ResizeMode.CanMinimize, Topmost = true, Left = 100, Top = 100,
        };

        var follow = new Thread(() =>
        {
            var host = new Host();
            try
            {
                while (true)
                {
                    bool any = panel.Dispatcher.Invoke(() => shown.Count > 0);
                    string text = "Tick an app to see what it covers.";
                    // Leaves the editor alone while everything is off.
                    Box? place = any ? host.Find(out text) : null;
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

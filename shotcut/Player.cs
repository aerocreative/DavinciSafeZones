using System;
using System.Diagnostics;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Windows;
using System.Windows.Automation;
using Microsoft.Win32;
using Condition = System.Windows.Automation.Condition;

// Finds the picture in Shotcut's player. Runs away from the panel's thread, because
// Shotcut can take a while to answer when it is busy.
partial class Host
{
    public const string Tool = "ShotcutSafeZones", Tag = "shotcut-v";

    static readonly Condition VideoWidget = new OrCondition(
        new[] { "Mlt::VideoWidget", "D3DVideoWidget", "OpenGLVideoWidget" }
            .Select(name => (Condition)new PropertyCondition(AutomationElement.ClassNameProperty, name)).ToArray());

    IntPtr window;
    int process;
    AutomationElement video;

    // Returns where the 9:16 picture is, in real pixels, or null when the overlay should hide.
    public Box? Find(out string status)
    {
        string title = Title();
        if (title == null && !(CanSearch() && FindShotcut()))
        {
            status = "Open Shotcut to see the overlay.";
            return null;
        }
        title = title ?? Title();
        if (Away(window))
        {
            status = "Bring Shotcut's window back to see the overlay.";
            return null;
        }
        if (Zoomed())
        {
            status = "Set Shotcut's player to Zoom Fit to see the overlay.";
            return null;
        }

        Rect area;
        try
        {
            area = Area();
            if (area.IsEmpty && CanSearch())
            {
                video = AutomationElement.FromHandle(window).FindFirst(TreeScope.Descendants, VideoWidget);
                area = Area();
            }
        }
        catch (Exception) // Shotcut closed, or it is too busy to answer
        {
            video = null;
            area = Rect.Empty;
        }
        if (area.IsEmpty || area.Width < 1 || area.Height < 1)
        {
            status = "Can't find Shotcut's player.";
            return null;
        }

        // The title reads "name - 1080x1920 30.00fps 2ch - Shotcut".
        var size = Regex.Match(title ?? "", @" - (\d+)x(\d+) [^-]* - Shotcut$");
        double width = size.Success ? double.Parse(size.Groups[1].Value) : 9;
        double height = size.Success ? double.Parse(size.Groups[2].Value) : 16;
        status = size.Success ? "This won't show in your export."
            : "Shotcut's video mode is Automatic, so this assumes your video is 9:16.";

        var picture = Fit(area.Left, area.Top, area.Width, area.Height, width, height);
        return InSight(window, process, picture) ? picture : (Box?)null;
    }

    Rect Area()
    {
        return video == null || video.Current.IsOffscreen ? Rect.Empty : video.Current.BoundingRectangle;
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
                try
                {
                    window = shotcut.MainWindowHandle;
                    process = shotcut.Id;
                }
                catch (InvalidOperationException) { continue; } // it closed just now
            }
            if (Title() == null) continue;
            searched = DateTime.MinValue; // look for the player right away
            return true;
        }
        return false;
    }

    // Shotcut saves the player's zoom as soon as it changes. 0 is Zoom Fit.
    static bool Zoomed()
    {
        return (Registry.GetValue(@"HKEY_CURRENT_USER\Software\Meltytech\Shotcut\player", "zoom", null) ?? "0").ToString() != "0";
    }
}

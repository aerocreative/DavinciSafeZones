using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;
using Accessibility;

// Finds the picture in Premiere's Program Monitor. The video has its own window inside the panel,
// and at Fit the picture fills that window. The panel's name and zoom come from accessibility.
partial class Host
{
    public const string Tool = "PremiereSafeZones", Tag = "premiere-v";

    [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr parent, Win.Each each, IntPtr unused);
    [DllImport("oleacc.dll")] static extern int AccessibleObjectFromWindow(IntPtr window, uint part, ref Guid type,
        [MarshalAs(UnmanagedType.Interface)] out IAccessible found);
    [DllImport("oleacc.dll")] static extern int AccessibleChildren(IAccessible parent, int start, int count,
        [Out, MarshalAs(UnmanagedType.LPArray, SizeParamIndex = 2)] object[] children, out int found);

    IntPtr window, video;
    int process;
    IAccessible zoom;
    string missing;

    // Returns where the 9:16 picture is, in real pixels, or null when the overlay should hide.
    public Box? Find(out string status)
    {
        if (Away(window))
        {
            status = "Bring Premiere's window back to see the overlay.";
            return null;
        }
        string level = Zoom();
        if (level == null)
        {
            if (CanSearch())
            {
                Search();
                level = Zoom();
            }
            if (level == null)
            {
                status = missing;
                return null;
            }
        }
        if (level.Contains("%"))
        {
            status = "Set the Program Monitor's zoom to Fit to see the overlay.";
            return null;
        }
        status = "This won't show in your export.";

        // shortcut: assumes the picture is as tall as the monitor. A wide sequence in a monitor that is
        // narrower than 16:9 breaks that. Reading the sequence's size would take a Premiere plugin.
        Box area;
        if (!Win.GetWindowRect(video, out area) || area.Width < 1 || area.Height < 1) return null;
        var picture = Fit(area.Left, area.Top, area.Width, area.Height, 9, 16);
        return InSight(window, process, picture) ? picture : (Box?)null;
    }

    // "Fit" or a percentage. Null when the monitor is closed or behind another tab.
    string Zoom()
    {
        if (zoom == null || !Win.IsWindowVisible(video)) return null;
        try
        {
            return zoom.get_accValue(0);
        }
        catch (Exception) // the panel was rebuilt, or Premiere is too busy to answer
        {
            zoom = null;
            return null;
        }
    }

    // Keeps the last monitor it knew when it finds none, so the overlay is back at once after Export mode.
    void Search()
    {
        missing = "Open Premiere Pro to see the overlay.";
        foreach (var premiere in Process.GetProcessesByName("Adobe Premiere Pro"))
        {
            using (premiere) process = premiere.Id;
            missing = "Open a sequence in the Program Monitor. Premiere has to be in English.";
            // The monitor can be in the main window or in one of its own.
            var tops = new List<IntPtr>();
            Win.EnumWindows((top, unused) =>
            {
                int owner;
                Win.GetWindowThreadProcessId(top, out owner);
                if (owner == process && Win.IsWindowVisible(top)) tops.Add(top);
                return true;
            }, IntPtr.Zero);
            foreach (IntPtr top in tops)
                foreach (IntPtr panel in Inside(top, "DroverLord - TabPanel Window"))
                {
                    var videos = Inside(panel, "SubWindow");
                    if (videos.Count == 0) continue;
                    try
                    {
                        IAccessible root;
                        var type = typeof(IAccessible).GUID;
                        if (AccessibleObjectFromWindow(panel, 0xFFFFFFFC, ref type, out root) != 0) continue;
                        if (root.get_accName(0) != "Program Monitor") continue;
                        var level = Child(root, "Select Zoom Level");
                        if (level == null) continue;
                        window = top;
                        video = videos[0];
                        zoom = level;
                        return;
                    }
                    catch (Exception) { } // Premiere is too busy to answer, so try again later
                }
        }
    }

    static IAccessible Child(IAccessible parent, string name)
    {
        var children = new object[parent.accChildCount];
        int found;
        AccessibleChildren(parent, 0, children.Length, children, out found);
        for (int i = 0; i < found; i++)
        {
            var child = children[i] as IAccessible;
            if (child != null && child.get_accName(0) == name) return child;
        }
        return null;
    }

    static List<IntPtr> Inside(IntPtr parent, string title)
    {
        var found = new List<IntPtr>();
        EnumChildWindows(parent, (child, unused) =>
        {
            var text = new StringBuilder(64);
            Win.GetWindowText(child, text, text.Capacity);
            if (text.ToString() == title && Win.IsWindowVisible(child)) found.Add(child);
            return true;
        }, IntPtr.Zero);
        return found;
    }
}

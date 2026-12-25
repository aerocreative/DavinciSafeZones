using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Documents;

// Looks on GitHub for a newer version of one tool, asks, then downloads its installer.
// It sends nothing about you or your PC. Only an installer that matches its checksum is used.
static class Update
{
    const string Repo = "aerocreative/SafeZonesOverlay";

    // Returns the installer to run, or null when there is nothing newer or you said no.
    // The tools share one repository, so each looks at its own tags, such as shotcut-v1.2.0.
    public static async Task<string> Ask(string tool, string tag, string folder, Window owner)
    {
        var current = Assembly.GetExecutingAssembly().GetName().Version;
        if (current == new Version(0, 0, 0, 0)) return null; // a build that isn't a release
        string newest, skipped = Path.Combine(folder, "skip.txt");
        try
        {
            newest = await Task.Run(() => Newest(tool, tag));
            if (newest == null || new Version(newest) <= current) return null;
            if (File.Exists(skipped) && File.ReadAllText(skipped).Trim() == newest) return null;
        }
        catch (Exception) { return null; } // offline or GitHub is down, so look again next time

        string page = "https://github.com/" + Repo + "/releases/tag/" + tag + newest, installer = null;
        var link = new Hyperlink(new Run("See what's new"));
        link.Click += delegate { Process.Start(page); };
        var text = new TextBlock { TextWrapping = TextWrapping.Wrap };
        text.Inlines.Add(tool + " " + newest + " is out. You have " + current.ToString(3) + ". ");
        text.Inlines.Add(link);
        var skip = new CheckBox { Content = "Don't ask about this version again", Margin = new Thickness(0, 12, 0, 12) };
        var yes = new Button { Content = "Update now", IsDefault = true, Padding = new Thickness(12, 4, 12, 4) };
        var no = new Button { Content = "Later", IsCancel = true, Padding = new Thickness(12, 4, 12, 4), Margin = new Thickness(8, 0, 0, 0) };
        var buttons = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Right };
        buttons.Children.Add(yes);
        buttons.Children.Add(no);
        var rows = new StackPanel { Margin = new Thickness(16) };
        rows.Children.Add(text);
        rows.Children.Add(skip);
        rows.Children.Add(buttons);
        var prompt = new Window
        {
            Title = tool + " update", Content = rows, Width = 340, SizeToContent = SizeToContent.Height,
            ResizeMode = ResizeMode.NoResize, Topmost = true, Owner = owner, ShowInTaskbar = owner == null,
            WindowStartupLocation = owner == null ? WindowStartupLocation.CenterScreen : WindowStartupLocation.CenterOwner,
        };
        bool closed = false;
        prompt.Closed += delegate { closed = true; };
        yes.Click += async delegate
        {
            yes.IsEnabled = skip.IsEnabled = false;
            text.Text = "Downloading " + tool + " " + newest + "...";
            try
            {
                string file = await Task.Run(() => Download(tool, tag + newest));
                if (closed) return;
                installer = file;
                prompt.Close();
            }
            catch (Exception error)
            {
                text.Text = "Couldn't update, so nothing has changed. " + error.Message;
                yes.Content = "Try again";
                yes.IsEnabled = true;
            }
        };
        prompt.ShowDialog();
        if (installer == null && skip.IsChecked == true)
        {
            try
            {
                Directory.CreateDirectory(folder);
                File.WriteAllText(skipped, newest);
            }
            catch (Exception) { } // it will ask again
        }
        return installer;
    }

    // The installer starts this tool again when it is done.
    public static void Install(string installer)
    {
        try
        {
            Process.Start(installer, "/SILENT /NORESTART /update=1");
        }
        catch (Exception error)
        {
            MessageBox.Show("Windows didn't start the update, so nothing has changed.\n\n" + error.Message, "Update");
        }
    }

    // Leaves out a release that doesn't have its installer yet. GitHub takes about 15 minutes to build it.
    static string Newest(string tool, string tag)
    {
        var releases = (object[])new JavaScriptSerializer().DeserializeObject(
            System.Text.Encoding.UTF8.GetString(Get("https://api.github.com/repos/" + Repo + "/releases?per_page=100")));
        return releases.Cast<Dictionary<string, object>>()
            .Where(release => !(bool)release["draft"] && !(bool)release["prerelease"])
            .Where(release => new[] { "-Setup.exe", "-Setup.exe.sha256" }.All(end => ((object[])release["assets"])
                .Cast<Dictionary<string, object>>().Any(file => (string)file["name"] == tool + end)))
            .Select(release => Regex.Match((string)release["tag_name"], "^" + tag + @"(\d{1,5}\.\d{1,5}\.\d{1,5})$"))
            .Where(match => match.Success).Select(match => match.Groups[1].Value)
            .OrderByDescending(version => new Version(version)).FirstOrDefault();
    }

    static string Download(string tool, string release)
    {
        string url = "https://github.com/" + Repo + "/releases/download/" + release + "/" + tool + "-Setup.exe";
        string expected = System.Text.Encoding.UTF8.GetString(Get(url + ".sha256")).Trim().Split(' ')[0];
        byte[] installer = Get(url);
        using (var sha = SHA256.Create())
            if (BitConverter.ToString(sha.ComputeHash(installer)).Replace("-", "").ToLowerInvariant() != expected)
                throw new InvalidDataException("The download doesn't match its checksum.");
        string folder = Path.Combine(Path.GetTempPath(), Path.GetRandomFileName());
        Directory.CreateDirectory(folder);
        string path = Path.Combine(folder, tool + "-Setup.exe");
        File.WriteAllBytes(path, installer);
        return path;
    }

    static byte[] Get(string url)
    {
        var request = (HttpWebRequest)WebRequest.Create(url);
        request.UserAgent = "SafeZonesOverlay"; // GitHub refuses requests without one
        request.Timeout = request.ReadWriteTimeout = 15000;
        using (var response = request.GetResponse())
        using (var data = new MemoryStream())
        {
            if (response.ResponseUri.Scheme != "https") throw new InvalidDataException("The download isn't secure.");
            response.GetResponseStream().CopyTo(data);
            return data.ToArray();
        }
    }
}

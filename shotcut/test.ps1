# Checks ShotcutSafeZones against the real Shotcut. GitHub runs it on every push.
# Usage: test.ps1 <path to shotcut.exe>. It opens windows and takes over the screen.
param([string]$shotcut)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Drawing, System.Windows.Forms
Add-Type -ReferencedAssemblies System.Drawing @'
using System; using System.Drawing; using System.Runtime.InteropServices;
public static class Screen {
    public struct Box { public int Left, Top, Right, Bottom; public override string ToString() { return Left + "," + Top + "," + Right + "," + Bottom; } }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string type, string title);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Box box);
    [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr window, int x, int y, int w, int h, bool draw);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr window, int command);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr window);
    delegate bool Each(IntPtr window, IntPtr unused);
    [DllImport("user32.dll")] static extern bool EnumWindows(Each each, IntPtr unused);
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr window, int index);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out int process);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr window, System.Text.StringBuilder text, int size);
    // Every visible window from front to back.
    public static string List() {
        var list = new System.Text.StringBuilder();
        EnumWindows((window, unused) => {
            Box box; int process; var type = new System.Text.StringBuilder(99);
            if (!IsWindowVisible(window)) return true;
            GetWindowRect(window, out box); GetWindowThreadProcessId(window, out process); GetClassName(window, type, 99);
            list.AppendLine(process + " " + type + " " + box + " " + GetWindowLong(window, -20).ToString("x"));
            return true;
        }, IntPtr.Zero);
        return list.ToString();
    }
    // Where the test project's magenta picture is on the screen.
    public static Box Magenta(Bitmap shot) {
        var box = new Box { Left = int.MaxValue, Top = int.MaxValue };
        for (int y = 0; y < shot.Height; y++) for (int x = 0; x < shot.Width; x++) {
            var c = shot.GetPixel(x, y);
            if (c.R < 240 || c.G > 70 || c.B < 240) continue;
            box.Left = Math.Min(box.Left, x); box.Top = Math.Min(box.Top, y);
            box.Right = Math.Max(box.Right, x + 1); box.Bottom = Math.Max(box.Bottom, y + 1);
        }
        return box;
    }
}
'@
$folder = Join-Path ([IO.Path]::GetTempPath()) "ShotcutSafeZonesTest"
New-Item -ItemType Directory -Force $folder | Out-Null
$settings = "$env:LOCALAPPDATA\ShotcutSafeZones\settings.txt"

function Shoot([string]$save) {
    $all = [Windows.Forms.SystemInformation]::VirtualScreen
    $shot = New-Object Drawing.Bitmap $all.Width, $all.Height
    [Drawing.Graphics]::FromImage($shot).CopyFromScreen($all.Location, [Drawing.Point]::Empty, $all.Size)
    if ($save) { $shot.Save("$folder\$save.png") }
    return $shot
}
function Wait([string]$what, [scriptblock]$check) {
    foreach ($try in 1..80) { $found = & $check; if ($found) { return $found }; Start-Sleep -Milliseconds 500 }
    Shoot "failed" | Out-Null
    [Screen]::List() | Out-Host
    Get-Process | ? MainWindowTitle | Format-Table Id, ProcessName, MainWindowTitle | Out-Host
    throw "Gave up waiting for: $what"
}
function Child($window, [string]$name) {
    $root = [Windows.Automation.AutomationElement]::FromHandle($window)
    $root.FindFirst("Descendants", (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::NameProperty), $name))
}
function Toggle($element) { $element.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Toggle() }
function Panel { Wait "the panel" { $w = [Screen]::FindWindow([NullString]::Value, "ShotcutSafeZones"); if ([Screen]::IsWindowVisible($w)) { $w } } }
function Shown { [Screen]::IsWindowVisible([Screen]::FindWindow([NullString]::Value, "ShotcutSafeZones overlay")) }
function OverlayBox { $box = New-Object Screen+Box; [Screen]::GetWindowRect([Screen]::FindWindow([NullString]::Value, "ShotcutSafeZones overlay"), [ref]$box) | Out-Null; $box }
function Start-Overlay { Start-Process "$PSScriptRoot\..\dist\ShotcutSafeZones.exe" }
function Stop-Overlay { Get-Process ShotcutSafeZones -ErrorAction SilentlyContinue | Stop-Process; Start-Sleep 1 }

# The overlay has to sit on the picture. A wide project gets the 9:16 crop in the middle.
function Test-Position([string]$when, $picture) {
    $h = $picture.Bottom - $picture.Top; $w = [Math]::Min($picture.Right - $picture.Left, $h * 9 / 16)
    $left = ($picture.Left + $picture.Right - $w) / 2
    Start-Sleep 1
    $box = OverlayBox
    "${when}: picture $picture, overlay $box"
    $off = @(($box.Left - $left), ($box.Right - $left - $w), ($box.Top - $picture.Top), ($box.Bottom - $picture.Bottom)) | % { [Math]::Abs($_) }
    if (($off | Measure-Object -Maximum).Maximum -gt 2) { Shoot "failed" | Out-Null; throw "$when, the overlay is not on the picture" }
}

foreach ($case in "1080x1920 1", "1920x1080 1", "1080x1920 1.5") {
    $size, $env:QT_SCALE_FACTOR = $case -split " " # the second number scales Shotcut like a high-resolution screen would
    $w, $h = $size -split "x"
    $project = "$folder\$size.mlt"
    @"
<?xml version="1.0" encoding="utf-8"?>
<mlt LC_NUMERIC="C" version="7.33.0" producer="color">
  <profile description="test" width="$w" height="$h" progressive="1" sample_aspect_num="1" sample_aspect_den="1" display_aspect_num="$w" display_aspect_den="$h" frame_rate_num="30" frame_rate_den="1" colorspace="709"/>
  <producer id="color" in="0" out="299"><property name="length">300</property><property name="resource">#ffff00ff</property><property name="mlt_service">color</property></producer>
</mlt>
"@ | Set-Content -Encoding UTF8 $project
    $before = (Get-FileHash $project).Hash
    Stop-Overlay
    Remove-Item $settings -ErrorAction SilentlyContinue

    Start-Process $shotcut "`"$project`""
    $window = Wait "Shotcut to open $size" { (Get-Process shotcut -ErrorAction SilentlyContinue | ? MainWindowTitle -match "$size .* - Shotcut$" | Select-Object -First 1).MainWindowHandle }
    $picture = Wait "the picture" { $box = [Screen]::Magenta((Shoot)); if ($box.Right) { $box } }
    Start-Sleep 3
    $picture = [Screen]::Magenta((Shoot))

    Start-Overlay
    $panel = Panel
    [Screen]::MoveWindow($panel, 0, 480, 300, 200, $true) | Out-Null
    if (Shown) { throw "The overlay is on before anything is ticked" }
    foreach ($app in "TikTok", "Instagram Reels", "YouTube Shorts") { Toggle (Child $panel $app) }
    Wait "the overlay" { Shown } | Out-Null
    Test-Position "$case, first shown" $picture
    if (-not (Child $panel "This won't show in your export.")) { throw "The panel says something else" }
    Toggle (Child $panel "Instagram Reels"); Toggle (Child $panel "YouTube Shorts")
    Start-Sleep 1; Shoot $case | Out-Null
    Toggle (Child $panel "TikTok")
    Wait "the overlay to turn off" { -not (Shown) } | Out-Null
    [Screen]::SetForegroundWindow($window) | Out-Null

    # Move and resize Shotcut. The magenta is only measured while the overlay is off.
    [Screen]::ShowWindow($window, 9) | Out-Null
    [Screen]::MoveWindow($window, 60, 0, 900, 700, $true) | Out-Null
    Start-Sleep 3
    $picture = [Screen]::Magenta((Shoot))
    Toggle (Child $panel "TikTok")
    Wait "the overlay" { Shown } | Out-Null
    Test-Position "$case, after a resize" $picture

    $zoom = [Windows.Automation.AutomationElement]::FromHandle($window).FindFirst("Descendants",
        (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::HelpTextProperty), "Toggle zoom"))
    Toggle $zoom
    Wait "the overlay to hide when zoomed" { -not (Shown) } | Out-Null
    Toggle $zoom
    Wait "the overlay to come back at Zoom Fit" { Shown } | Out-Null

    $app = Get-Process ShotcutSafeZones
    $app.Handle | Out-Null # keeps the exit code readable
    $app.CloseMainWindow() | Out-Null
    if (-not $app.WaitForExit(10000) -or $app.ExitCode) { throw "The app did not close cleanly: $($app.ExitCode)" }
    Start-Overlay
    $panel = Panel
    Wait "the overlay to remember TikTok" { Shown } | Out-Null
    $box = OverlayBox
    [Screen]::MoveWindow($panel, $box.Left, $box.Top, 300, 200, $true) | Out-Null

    [Screen]::ShowWindow($window, 6) | Out-Null
    Wait "the overlay to hide with Shotcut" { -not (Shown) } | Out-Null
    Wait "the panel to notice Shotcut is minimized" { Child $panel "Bring Shotcut's window back to see the overlay." } | Out-Null
    [Screen]::ShowWindow($window, 9) | Out-Null
    Wait "the overlay to come back with Shotcut" { Shown } | Out-Null
    Start-Sleep 1
    $box = New-Object Screen+Box; [Screen]::GetWindowRect($panel, [ref]$box) | Out-Null
    $order = [Screen]::List()
    if ($order.IndexOf(" $box ") -lt 0 -or $order.IndexOf(" $box ") -gt $order.IndexOf(" $(OverlayBox) ")) { throw "The overlay covers the panel:`n$order" }
    $other = Start-Process notepad -PassThru
    $note = Wait "Notepad" { $other.Refresh(); if ($other.MainWindowHandle -ne 0) { $other.MainWindowHandle } }
    $box = OverlayBox
    [Screen]::MoveWindow($note, $box.Left - 150, $box.Top, 200, 200, $true) | Out-Null
    Wait "the overlay to hide behind another program" { -not (Shown) } | Out-Null
    [Screen]::MoveWindow($note, $box.Left - 260, $box.Top, 200, 200, $true) | Out-Null
    Wait "the overlay to come back next to another program" { Shown } | Out-Null
    $other | Stop-Process

    if ((Get-FileHash $project).Hash -ne $before) { throw "The project file changed" }
    Get-Process shotcut | Stop-Process
    Start-Sleep 2
    Wait "the panel to notice Shotcut closed" { Child (Panel) "Open Shotcut to see the overlay." } | Out-Null
    "${case}: passed"
}
Stop-Overlay

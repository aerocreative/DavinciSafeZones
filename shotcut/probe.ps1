Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Drawing, System.Windows.Forms
$out = "$PWD\probe"; New-Item -ItemType Directory -Force $out | Out-Null
function Shot($n) { $b=[Windows.Forms.SystemInformation]::VirtualScreen; $i=New-Object Drawing.Bitmap $b.Width,$b.Height; $g=[Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($b.Location,[Drawing.Point]::Empty,$b.Size); $h=New-Object Drawing.Bitmap $i,([int]($b.Width*0.75)),([int]($b.Height*0.75)); $m=New-Object IO.MemoryStream; $h.Save($m,[Drawing.Imaging.ImageFormat]::Jpeg); $x=[Convert]::ToBase64String($m.ToArray()); for($k=0;$k -lt $x.Length;$k+=4000){"IMG$n "+$x.Substring($k,[Math]::Min(4000,$x.Length-$k))} }
@'
<?xml version="1.0" encoding="utf-8"?>
<mlt LC_NUMERIC="C" version="7.33.0" title="Shotcut version 26.11.15" producer="producer0">
  <profile description="vertical" width="1080" height="1920" progressive="1" sample_aspect_num="1" sample_aspect_den="1" display_aspect_num="9" display_aspect_den="16" frame_rate_num="30" frame_rate_den="1" colorspace="709"/>
  <producer id="producer0" in="00:00:00.000" out="00:00:09.967"><property name="length">00:00:10.000</property><property name="resource">#ffff00ff</property><property name="mlt_service">color</property><property name="mlt_image_format">rgba</property></producer>
</mlt>
'@ | Set-Content -Encoding UTF8 "$out\test.mlt"
$p = Start-Process "$env:RUNNER_TEMP\shotcut\Shotcut\shotcut.exe" "`"$out\test.mlt`"" -PassThru
for($k=0;$k -lt 60 -and -not $p.MainWindowHandle;$k++){Start-Sleep 1;$p.Refresh()}; "window after $k s"; Start-Sleep 8; $p.Refresh(); "title: $($p.MainWindowTitle) exited: $($p.HasExited)"; Shot 1
Get-Process | ? MainWindowTitle | % {"win: $($_.Name) $($_.MainWindowTitle)"}; Get-ChildItem "$env:LOCALAPPDATA\Meltytech" -Recurse -ErrorAction SilentlyContinue | % FullName; Get-Content "$env:LOCALAPPDATA\Meltytech\Shotcut\shotcut-log.txt" -Tail 40 -ErrorAction SilentlyContinue
$root=[Windows.Automation.AutomationElement]::FromHandle($p.MainWindowHandle)
$t=[Diagnostics.Stopwatch]::StartNew()
$all=$root.FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition); "count $($all.Count) in $($t.ElapsedMilliseconds) ms"
foreach($e in $all){$c=$e.Current; $r=$c.BoundingRectangle; if($c.ClassName -match 'Video|Player|Quick|Scroll|Dialog|Message' -or $r.Width -gt 200 -or $c.Name -match 'zoom'){"$($c.ClassName) | $($c.AutomationId) | $($c.Name) | $($c.ControlType.ProgrammaticName) | $r"}}
Get-ChildItem "$env:LOCALAPPDATA\Meltytech\Shotcut" -ErrorAction SilentlyContinue | % Name
Get-Content "$env:LOCALAPPDATA\Meltytech\Shotcut\shotcut.ini" -ErrorAction SilentlyContinue | Select-Object -First 60
$a = Start-Process dist\ShotcutSafeZones.exe -PassThru; Start-Sleep 4
$me=[Windows.Automation.AutomationElement]::FromHandle((Get-Process -Id $a.Id).MainWindowHandle)
foreach($e in $me.FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition)){"mine: $($e.Current.ClassName) $($e.Current.Name)"; if($e.Current.Name -eq 'TikTok' -and $e.Current.ClassName -eq 'CheckBox'){$e.GetCurrentPattern([Windows.Automation.TogglePattern]::Pattern).Toggle()}}
Start-Sleep 4; Shot 2
foreach($e in $me.FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition)){"mine: $($e.Current.ClassName) $($e.Current.Name)"}
"my exe exited: $($a.HasExited)"

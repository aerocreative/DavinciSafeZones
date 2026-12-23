# PremiereSafeZones

An overlay for Adobe Premiere Pro that shows where TikTok, Instagram Reels and YouTube Shorts will cover your vertical video. There are also versions for [DaVinci Resolve](../README.md), [Shotcut](../shotcut/README.md) and [Blender](../blender/README.md).

![TikTok, Reels and Shorts](../preview.png)

It's a small app that runs next to Premiere and floats the overlay on top of the Program Monitor. It never touches your project, so the overlay won't show up in your export.

## Install

You need Premiere Pro in English, on 64-bit Windows 10 or 11. It has only been tested in Premiere Pro 2027 (27.0.1).

1. Download `PremiereSafeZones-Setup.exe` from the newest [PremiereSafeZones release](https://github.com/aerocreative/SafeZonesOverlay/releases?q=PremiereSafeZones&expanded=true).
2. Run it. You don't need admin rights.

Windows will probably stop you with "Windows protected your PC". That happens because the installer isn't signed, and signing certificates cost money. Click **More info**, then **Run anyway**.

To check the file before you run it, open PowerShell in your Downloads folder and type `Get-FileHash PremiereSafeZones-Setup.exe`. You should get the same code that's in the `.sha256` file on the release page. GitHub builds the installer from the code in this repository, and you can read [the build steps](../.github/workflows/installer.yml).

## Use

1. Open your vertical sequence in Premiere, so it shows in the Program Monitor.
2. Open PremiereSafeZones from the Start menu.
3. Tick the app you're posting to. You can tick more than one.

The overlay finds the Program Monitor and stays on the picture when you move or resize things. Clicks go through to Premiere. When another program is in front or a Premiere window covers the monitor, the overlay hides. Next time you open it, the same apps will be ticked.

Keep the Program Monitor's zoom on **Fit**. If you pick a percentage, the overlay hides until you go back.

In a wide sequence, the overlay sits on the vertical slice in the middle. That only works if the picture reaches the top and bottom of the Program Monitor, so make the panel wider if you see black bars there.

## Update or remove

To update, close PremiereSafeZones and run the newer installer. It keeps your settings.

To remove it, go to **Settings > Apps > Installed apps**.

## The pictures

All versions use the same pictures. The main guide explains [where the positions come from](../README.md#the-pictures) and which ones are estimates. Adobe has nothing to do with this project.

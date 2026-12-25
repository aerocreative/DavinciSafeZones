# PremiereSafeZones

An overlay for Adobe Premiere Pro that shows where TikTok, Instagram Reels and YouTube Shorts will cover your vertical video. There are also versions for [DaVinci Resolve](../README.md), [Shotcut](../shotcut/README.md) and [Blender](../blender/README.md).

![TikTok, Reels and Shorts](../preview.png)

It's a small app that runs next to Premiere and floats the overlay on top of the Program Monitor. It never touches your project, so the overlay won't show up in your export.

## Install

You need Premiere Pro on 64-bit Windows 10 or 11 or on macOS 12 or newer. On Windows, Premiere has to be in English. The Windows version was tested in Premiere Pro 2027 (27.0.1). Nobody has tried the Mac version with Premiere yet.

### Windows

1. Download `PremiereSafeZones-Setup.exe` from the newest [PremiereSafeZones release](https://github.com/aerocreative/SafeZonesOverlay/releases?q=PremiereSafeZones&expanded=true).
2. Run it. You don't need admin rights.

Windows will probably stop you with "Windows protected your PC". The installer isn't signed, because signing certificates cost money. Click **More info**, then **Run anyway**.

To check the file before you run it, open PowerShell in your Downloads folder and type `Get-FileHash PremiereSafeZones-Setup.exe`. You should get the same code that's in the `.sha256` file on the release page. GitHub builds the installer from the code in this repository, and you can read [the build steps](../.github/workflows/installer.yml).

### Mac

1. Download `PremiereSafeZones.pkg` from the same page.
2. Open it and follow the steps. It asks for your Mac password.

macOS will say it can't check the installer, because it isn't signed with a paid Apple account. Close that message, open **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.

## Use

1. Open your vertical sequence in Premiere, so it shows in the Program Monitor.
2. Open PremiereSafeZones from the Start menu, or from Applications on a Mac.
3. Tick the app you're posting to. You can tick more than one.

On Windows, the overlay finds the Program Monitor by itself and stays on the picture when you move or resize things. On a Mac, you [line it up yourself](#line-it-up-on-a-mac).

Clicks go through to Premiere. The overlay hides when another program or a Premiere window covers the picture. It remembers which apps you ticked.

Keep the Program Monitor's zoom on **Fit**. On Windows, the overlay hides if you pick a percentage and comes back when you return to Fit.

### Line it up on a Mac

The Mac version can't find the Program Monitor, so you show it where to go:

1. Click **Line up with the picture**. A see-through window appears.
2. Drag it over the picture in the Program Monitor and pull its edges until it covers the whole picture. Leave out the black bars.
3. Click **Done**.

The overlay now moves along with Premiere's window. The app remembers one spot for each window size, so it asks again the first time you use a new size. It can't tell when the picture moves inside that window, for example when you resize a panel, change the zoom or switch from a vertical to a wide sequence. If the overlay is off, line it up again.

### Wide sequences

In a wide sequence, the overlay sits on the vertical slice in the middle. On Windows that only works if the picture reaches the top and bottom of the Program Monitor, so make the panel wider if you see black bars there.

## Update or remove

On Windows, PremiereSafeZones looks on GitHub for a newer version each time you open it, and asks if you want it. Click **Install** and it updates, then opens again. **Skip this version** stops it from asking until the next one. The check sends nothing about you or your project.

Version 1.1.0 and older can't do this. To update those, or the Mac version, close PremiereSafeZones and run the newer installer. Your settings stay as they are either way.

To remove it on Windows, go to **Settings > Apps > Installed apps**. On a Mac, drag PremiereSafeZones from Applications to the Trash.

## The pictures

All versions use the same pictures. The main guide explains [where the positions come from](../README.md#the-pictures) and which ones are estimates. Adobe has nothing to do with this project.

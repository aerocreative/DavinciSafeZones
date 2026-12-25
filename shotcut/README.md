# ShotcutSafeZones

An overlay for the Shotcut video editor that shows where TikTok, Instagram Reels and YouTube Shorts will cover your vertical video. There are also versions for [DaVinci Resolve](../README.md), [Premiere Pro](../premiere/README.md) and [Blender](../blender/README.md).

![TikTok, Reels and Shorts](../preview.png)

It's a small app that runs next to Shotcut and floats the overlay on top of Shotcut's player. It never touches your project, so the overlay won't show up in your export.

## Install

You need Shotcut 26.11.15 or newer, on 64-bit Windows 10 or 11 or on macOS 12 or newer. In Shotcut 26.9 and 26.10 the timeline gets slow while an app like this one is running, and 26.11.15 fixed that.

### Windows

1. Download `ShotcutSafeZones-Setup.exe` from the newest [ShotcutSafeZones release](https://github.com/aerocreative/SafeZonesOverlay/releases?q=ShotcutSafeZones&expanded=true).
2. Run it. You don't need admin rights.

Windows will probably stop you with "Windows protected your PC". The installer isn't signed, because signing certificates cost money. Click **More info**, then **Run anyway**.

To check the file before you run it, open PowerShell in your Downloads folder and type `Get-FileHash ShotcutSafeZones-Setup.exe`. You should get the same code that's in the `.sha256` file on the release page. GitHub builds the installer from the code in this repository, and you can read [the build steps](../.github/workflows/installer.yml).

### Mac

1. Download `ShotcutSafeZones.pkg` from the same page.
2. Open it and follow the steps. It asks for your Mac password.

macOS will say it can't check the installer, because it isn't signed with a paid Apple account. Close that message, open **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.

## Use

1. Open your project in Shotcut. For a new one, pick a vertical size under **Settings > Video Mode**.
2. Open ShotcutSafeZones from the Start menu, or from Applications on a Mac.
3. Tick the app you're posting to. You can tick more than one.

On Windows, the overlay finds Shotcut's player by itself and stays on the picture when you move or resize things. On a Mac, you [line it up yourself](#line-it-up-on-a-mac).

Clicks go through to Shotcut. The overlay hides when another program or a Shotcut window covers the picture. It remembers which apps you ticked.

Keep the player on **Zoom Fit**. If you zoom in or out, the overlay hides until you go back.

### Line it up on a Mac

Shotcut on a Mac doesn't tell other apps where its player is, so you show the overlay where to go:

1. Click **Line up with the picture**. A see-through window appears.
2. Drag it over the picture and pull its edges until it covers the whole picture. Leave out the black bars.
3. Click **Done**.

The overlay now moves along with Shotcut's window. The app remembers one spot for each window size, so it asks again the first time you use a new size. It can't tell when the picture moves inside that window, for example when you resize a panel or switch from a vertical to a wide project. If the overlay is off, line it up again.

### Wide projects

In a wide project, the overlay sits on the vertical slice in the middle.

## Update or remove

On Windows, ShotcutSafeZones looks on GitHub for a newer version each time you open it, and asks if you want it. Click **Install** and it updates, then opens again. **Skip this version** stops it from asking until the next one. The check sends nothing about you or your project.

Version 1.1.0 and older can't do this. To update those, or the Mac version, close ShotcutSafeZones and run the newer installer. Your settings stay as they are either way.

To remove it on Windows, go to **Settings > Apps > Installed apps**. On a Mac, drag ShotcutSafeZones from Applications to the Trash.

## The pictures

All versions use the same pictures. The main guide explains [where the positions come from](../README.md#the-pictures) and which ones are estimates. Shotcut's makers have nothing to do with this project.

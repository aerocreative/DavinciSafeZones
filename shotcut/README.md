# ShotcutSafeZones

An overlay for the Shotcut video editor that shows where TikTok, Instagram Reels and YouTube Shorts will cover your vertical video. For DaVinci Resolve, use [DavinciSafeZones](../README.md).

![TikTok, Reels and Shorts](../preview.png)

It's a small app that runs next to Shotcut and floats the overlay on top of Shotcut's player. It never touches your project, so the overlay won't show up in your export.

## Install

You need 64-bit Windows 10 or 11 and Shotcut 26.11.15 or newer. In Shotcut 26.9 and 26.10 the timeline gets slow while an app like this one is running, and 26.11.15 fixed that.

1. Download `ShotcutSafeZones-Setup.exe` from the newest [ShotcutSafeZones release](https://github.com/aerocreative/davincisafezones/releases?q=ShotcutSafeZones&expanded=true).
2. Run it. You don't need admin rights.

Windows will probably stop you with "Windows protected your PC". That happens because the installer isn't signed, and signing certificates cost money. Click **More info**, then **Run anyway**.

To check the file before you run it, open PowerShell in your Downloads folder and type `Get-FileHash ShotcutSafeZones-Setup.exe`. You should get the same code that's in the `.sha256` file on the release page. GitHub builds the installer from the code in this repository, and you can read [the build steps](../.github/workflows/installer.yml).

## Use

1. Open your project in Shotcut. For a new one, pick a vertical size under **Settings > Video Mode**.
2. Open ShotcutSafeZones from the Start menu.
3. Tick the app you're posting to. You can tick more than one.

The overlay finds Shotcut's player and stays on the picture when you move or resize things. Clicks go through to Shotcut. When another program is in front or a Shotcut window covers the player, the overlay hides. Next time you open it, the same apps will be ticked.

Keep the player on **Zoom Fit**. If you zoom in or out, the overlay hides until you go back.

In a wide project, the overlay sits on the vertical slice in the middle.

## Update or remove

To update, close ShotcutSafeZones and run the newer installer. It keeps your settings. To remove it, go to **Settings > Apps > Installed apps** in Windows.

## The pictures

Both versions use the same pictures. The main guide explains [where the positions come from](../README.md#the-pictures) and which ones are estimates. Shotcut's makers have nothing to do with this project.

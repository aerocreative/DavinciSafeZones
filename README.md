# DavinciSafeZones

An overlay for DaVinci Resolve that shows where TikTok, Instagram Reels and YouTube Shorts will cover your vertical video. Turn it on while you edit and you can see if a title is about to end up under the like button.

Editing in something else? There's [PremiereSafeZones](premiere/README.md) for Premiere Pro, [ShotcutSafeZones](shotcut/README.md) for Shotcut and [BlenderSafeZones](blender/README.md) for Blender's video editor.

![TikTok, Reels and Shorts](preview.png)

The overlay floats on top of Resolve's viewer. It's never on your timeline, so it won't show up in your export.

## Install

You need DaVinci Resolve Studio on Windows or a Mac. The free version of Resolve can't run workflow integrations.

### Windows

1. Download `DavinciSafeZones-Setup.exe` from the [latest release](https://github.com/aerocreative/SafeZonesOverlay/releases/latest).
2. Run it. You don't need admin rights.
3. Restart Resolve.

Windows will probably stop you with "Windows protected your PC". The installer isn't signed, because signing certificates cost money. Click **More info**, then **Run anyway**.

To check the file before you run it, open PowerShell in your Downloads folder and type `Get-FileHash DavinciSafeZones-Setup.exe`. You should get the same code that's in the `.sha256` file on the release page. GitHub builds the installer from the code in this repository, and you can read [the build steps](.github/workflows/installer.yml).

### Mac

Nobody has tried the Mac version in Resolve on a real Mac yet. If something looks wrong, please [report it](https://github.com/aerocreative/SafeZonesOverlay/issues).

1. Download `DavinciSafeZones.pkg` from the [latest release](https://github.com/aerocreative/SafeZonesOverlay/releases/latest).
2. Open it and follow the steps. It asks for your Mac password, because Resolve's plugins are shared by everyone who uses the Mac.
3. Restart Resolve.

macOS will say it can't check the installer, because it isn't signed with a paid Apple account. Close that message, open **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.

You need Resolve from Blackmagic Design's website. The installer doesn't support the one from the App Store.

## Use

1. Open a vertical project, then go to **Workspace > Workflow Integrations > DavinciSafeZones**.
2. Tick the app you're posting to. You can tick more than one.
3. Untick it when you want a clear view again.

On Windows, the overlay finds the picture in the viewer and stays on it when you switch pages or resize a panel. Clicks go through to Resolve. The overlay hides on the Media page and when another window covers the viewer. It remembers which apps you ticked.

Keep the viewer's zoom on **Fit**. Resolve doesn't report how far you've dragged a zoomed picture, so the overlay can end up in the wrong place. If you zoom in far enough that the picture no longer fits, the overlay hides until you go back to Fit.

On a Mac, the overlay can't find the viewer by itself, so you line it up. You can also do that on Windows if the overlay lands in the wrong place:

1. On Windows, untick **Snap to the viewer**.
2. Click **Line up with the viewer**. A see-through window opens.
3. Move and resize that window until it covers the picture, then click **Done**.

You'll need to do this once for each Resolve page you use, and again if you resize the viewer.

## Update or remove

On Windows, DavinciSafeZones looks on GitHub for a newer version each time you open it, and asks if you want it. Click **Install**, wait for the message that it's done, then close the panel and open it again. **Skip this version** stops it from asking until the next one. The check sends nothing about you or your project.

Version 1.2.0 and older can't do this. To update those, or the Mac version, run the newer installer and restart Resolve. Your settings stay as they are either way.

To remove it on Windows, go to **Settings > Apps > Installed apps**. On a Mac, open Finder, press Shift-Command-G, paste `/Library/Application Support/Blackmagic Design/DaVinci Resolve` and delete the `DavinciSafeZones` folder and `Workflow Integration Plugins/DavinciSafeZones.lua`.

## The pictures

There's one transparent 1080x1920 PNG per app in `overlays/`. The icons are original drawings that resemble the ones in each app. TikTok, Instagram and YouTube have nothing to do with this project.

None of the three publishes where its buttons sit on a normal post, and the layout shifts with your phone and the length of your caption. Treat the overlay as a close guide and leave some room around it. These positions are from 2026-12-22:

| App | Taken from a source | Estimated |
|---|---|---|
| TikTok | Button column starts near y 880 ([ahzab/safezone](https://github.com/ahzab/safezone), measured on an iPhone, and [Joinugoki](https://www.joinugoki.com/blog/instagram-reels-safe-zone), from a mockup) | Spacing, top tabs, caption lines |
| Reels | Buttons start at y 1168 and the caption at y 1545 ([Joinugoki](https://www.joinugoki.com/blog/instagram-reels-safe-zone), from a mockup) | Spacing, button order, top tabs |
| Shorts | Which buttons there are and their order, from youtube.com | All positions |

To move something, edit its line in `build.js` and run it again. The icons are in `icons.js`.

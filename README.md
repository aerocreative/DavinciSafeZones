# DavinciSafeZones

See what TikTok, Instagram Reels and YouTube Shorts put on top of a vertical video, so you can keep titles and faces out from under their buttons, banners and captions.

![TikTok, Reels and Shorts](preview.png)

The pictures float over Resolve's viewer in their own window. They are never on your timeline, so they can't end up in an export.

## Install

You need Windows and DaVinci Resolve Studio. The free version of Resolve doesn't have workflow integrations.

1. Download `DavinciSafeZones-Setup.exe` from the [latest release](https://github.com/aerocreative/davincisafezones/releases/latest).
2. Run it. It doesn't ask for admin rights.
3. Restart Resolve.

Windows will probably say "Windows protected your PC", because the installer isn't signed with a paid certificate. Click **More info**, then **Run anyway**.

If you'd like to check the download first, open PowerShell in your Downloads folder and run `Get-FileHash DavinciSafeZones-Setup.exe`. The result should match the `.sha256` file on the release page. GitHub builds the installer from the files in this repository, and [the build steps](.github/workflows/installer.yml) are here to read.

## Use

1. Open a vertical project and go to **Workspace > Workflow Integrations > DavinciSafeZones**.
2. Tick TikTok, Instagram Reels or YouTube Shorts. Untick it to hide it again.
3. Keep **Snap to the viewer** ticked. The overlay then finds the picture in the viewer and follows it when you change pages or resize panels.

You can click straight through the overlay, so Resolve works as usual underneath. It hides while another app is in front, and on the Media page, which has no timeline viewer. Your choices are remembered for next time.

Set the viewer's zoom to **Fit**. If you zoom in too far, the overlay hides. If you zoom in a little and drag the picture around, Resolve doesn't say how far it moved, so the overlay can be off until you go back to Fit.

If snapping doesn't work on your setup, untick it and click **Line up with the viewer**. Drag the window that appears over the picture, then click **Done**. Each Resolve page remembers its own spot.

## Update or remove

To update, run the newer installer and restart Resolve. Your settings stay. To remove it, use **Settings > Apps > Installed apps** in Windows.

## What's drawn

`overlays/` has one clear 1080x1920 PNG per app. The icons are original drawings made to resemble each app's buttons. This project isn't connected to TikTok, Instagram or YouTube.

## How exact the positions are

No app publishes positions for normal posts, and they shift with phone size and caption length. These were set on 2026-12-22.

| App | Better supported | Estimated |
|---|---|---|
| TikTok | Button column starts near y 880 ([ahzab/safezone](https://github.com/ahzab/safezone), measured on an iPhone, and [Joinugoki](https://www.joinugoki.com/blog/instagram-reels-safe-zone), from a mockup) | Spacing, top tabs, caption lines |
| Reels | Buttons start at y 1168 and the caption at y 1545 ([Joinugoki](https://www.joinugoki.com/blog/instagram-reels-safe-zone), from a mockup) | Spacing, button order, top tabs |
| Shorts | Which buttons there are and their order, from youtube.com | All positions |

To move something, edit its line in `build.js` and run it again. The icons are in `icons.js`.

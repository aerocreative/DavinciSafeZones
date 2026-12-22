# DavinciSafeZones

See what TikTok, Instagram Reels and YouTube Shorts put on top of a vertical video, so you can keep titles and faces out from under their buttons, banners and captions.

![TikTok, Reels and Shorts](preview.png)

**Not ready to install yet.** The pictures in `overlays/` are done. The on/off toggle for DaVinci Resolve is still to come, and it won't ship until a test export comes out without the overlay in it. If you put one of these pictures on a track yourself, it will show up in your export.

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

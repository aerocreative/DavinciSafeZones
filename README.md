# DavinciSafeZones

An overlay for DaVinci Resolve that shows which parts of a vertical frame TikTok, Instagram Reels and YouTube Shorts cover with their own buttons and captions.

**Not tested in Resolve yet.** The drawing code has only been run on the CPU. Install steps will go here once it works in Resolve and a test export comes out clean.

It draws the things each app puts over your video: profile picture, like, comment, share, the banner at the top and the text at the bottom. TikTok is cyan, Reels is pink, Shorts is yellow. Tinted areas are the space a banner or caption can use, and bars stand for text.

![TikTok, Reels, Shorts, and all three together](preview.png)

## Where the positions come from

Set on 2026-12-22 for a 1080x1920 frame. No app publishes these for normal posts, and they shift with phone size and caption length.

| App | Better supported | Estimated |
|---|---|---|
| TikTok | Button column starts near y 880 ([ahzab/safezone](https://github.com/ahzab/safezone), measured on an iPhone, and [Joinugoki](https://www.joinugoki.com/blog/instagram-reels-safe-zone), from a mockup) | Spacing between buttons, top tabs, caption lines |
| Reels | Header ends at y 217, buttons start at y 1168, caption starts at y 1545 ([Joinugoki](https://www.joinugoki.com/blog/instagram-reels-safe-zone), from a mockup) | Spacing between buttons, button order |
| Shorts | Heart in place of the thumbs up, no dislike button ([YouTube](https://blog.youtube/news-and-events/youtube-shorts-experience-updates-features/)) | All positions |

To move something, edit its line in `DavinciSafeZones/safezones.h`.

## Test

    gcc -DLUT='"../DavinciSafeZones/All apps.dctl"' test/test.c -lm -o /tmp/t && /tmp/t

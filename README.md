# DavinciSafeZones

An overlay for DaVinci Resolve that shows which parts of a vertical frame TikTok, Instagram Reels and YouTube Shorts cover with their own buttons and captions.

**Not tested in Resolve yet.** The drawing code has only been run on the CPU. Install steps will go here once it works in Resolve and a test export comes out clean.

TikTok is a solid cyan line, Reels is long pink dashes, Shorts is short yellow dashes. Darkened areas are covered by at least one of the apps you picked.

## Measurements

Pixels covered from each edge of a 1080x1920 frame, read on 2026-12-22. All of them describe ads, so treat them as a cautious guide for normal posts.

| App | Top | Bottom | Left | Right | Button column | Read from |
|---|---|---|---|---|---|---|
| TikTok | 240 | 660 | 120 | 120 | right 300, below 840 | [ManyPixels](https://www.manypixels.co/blog/social-media-design/tiktok-ad-specs), measured from TikTok's template |
| Reels | 269 | 672 | 65 | 65 | right 227, below 1152 | [AdKit](https://adkit.so/tools/safe-zones/meta) |
| Shorts | 288 | 672 | 48 | 192 | none | [Pixfit](https://pixfit.ai/ad-sizes/demand-gen-safe-zones), read from Google's template |

To change a number, edit the top of `DavinciSafeZones/safezones.h`.

## Test

    gcc -DLUT='"../DavinciSafeZones/All apps.dctl"' test/test.c -lm -o /tmp/t && /tmp/t

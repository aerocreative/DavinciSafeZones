// Safe zones on a 1080x1920 frame, read 2026-12-22. Sources are in README.md.
// Left, top, right, bottom of the clear area, then the button column's left and top edges.
#define TIKTOK_ZONE 120.0f, 240.0f, 960.0f, 1260.0f, 780.0f, 840.0f
#define REELS_ZONE   65.0f, 269.0f, 1015.0f, 1248.0f, 853.0f, 1152.0f
#define SHORTS_ZONE  48.0f, 288.0f, 888.0f, 1248.0f, 888.0f, 1248.0f

__DEVICE__ int sz_clear(float x, float y, float l, float t, float r, float b, float bx, float by)
{
    return x >= l && x < r && y >= t && y < b && !(x >= bx && y >= by);
}

// 0 = clear, 1 = covered by the app, 2 = outline.
__DEVICE__ int sz_hit(float x, float y, float dash, float l, float t, float r, float b, float bx, float by)
{
    const float w = 5.0f;
    if (!sz_clear(x, y, l, t, r, b, bx, by)) return 1;
    int edge = !(sz_clear(x - w, y - w, l, t, r, b, bx, by) && sz_clear(x + w, y - w, l, t, r, b, bx, by) &&
                 sz_clear(x - w, y + w, l, t, r, b, bx, by) && sz_clear(x + w, y + w, l, t, r, b, bx, by));
    return edge && (dash == 0.0f || _fmod(x + y, dash) < dash * 0.6f) ? 2 : 0;
}

__DEVICE__ float3 sz_draw(int width, int height, int px, int py, float3 c, int tiktok, int reels, int shorts)
{
    // Fit a 9:16 frame in the middle of the picture, so 16:9 timelines show the vertical crop.
    float scale = _fminf((float)width / 1080.0f, (float)height / 1920.0f);
    float x = ((float)px + 0.5f - (float)width * 0.5f) / scale + 540.0f;
    float y = ((float)py + 0.5f - (float)height * 0.5f) / scale + 960.0f;
    if (x < 0.0f || x >= 1080.0f || y < 0.0f || y >= 1920.0f) return c;

    // Line style differs as well as color, so the apps can be told apart without color.
    int a = tiktok ? sz_hit(x, y, 0.0f, TIKTOK_ZONE) : 0;
    int b = reels ? sz_hit(x, y, 60.0f, REELS_ZONE) : 0;
    int d = shorts ? sz_hit(x, y, 20.0f, SHORTS_ZONE) : 0;
    if (a == 2) return make_float3(0.10f, 0.90f, 0.95f);
    if (b == 2) return make_float3(1.00f, 0.45f, 0.85f);
    if (d == 2) return make_float3(1.00f, 0.80f, 0.10f);
    if (a || b || d) return make_float3(c.x * 0.55f, c.y * 0.55f, c.z * 0.55f);
    return c;
}

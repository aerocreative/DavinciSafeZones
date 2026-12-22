// Draws the buttons, banners and text each app puts on top of a 1080x1920 video.
// Positions are pixels on that frame, set 2026-12-22. README.md says which are measured and which are estimates.

typedef struct { float shade, plate, glyph; } sz_mark;

__DEVICE__ float sz_box(float x, float y, float l, float t, float r, float b)
{
    return _fmaxf(_fmaxf(l - x, x - r), _fmaxf(t - y, y - b));
}

__DEVICE__ float sz_disc(float x, float y, float cx, float cy, float r)
{
    return _sqrtf((x - cx) * (x - cx) + (y - cy) * (y - cy)) - r;
}

__DEVICE__ float sz_line(float x, float y, float ax, float ay, float bx, float by, float r)
{
    float dx = bx - ax, dy = by - ay;
    float k = _fminf(1.0f, _fmaxf(0.0f, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)));
    return sz_disc(x, y, ax + k * dx, ay + k * dy, r);
}

#define SZ_HEART 0
#define SZ_COMMENT 1
#define SZ_BOOKMARK 2
#define SZ_ARROW 3
#define SZ_PLANE 4
#define SZ_PERSON 5
#define SZ_MORE 6
#define SZ_NOTE 7
#define SZ_LOOP 8
#define SZ_SEARCH 9
#define SZ_CAMERA 10

// Distance to an icon drawn inside a circle of radius 1, y down.
__DEVICE__ float sz_glyph(int kind, float x, float y)
{
    if (kind == SZ_HEART) {
        float square = (_fabs(x) + _fabs(y - 0.02f) - 0.5f) * 0.7071f;
        return _fminf(square, sz_disc(_fabs(x), y, 0.25f, -0.23f, 0.3536f));
    }
    if (kind == SZ_COMMENT) {
        float bubble = _fminf(sz_disc(x, y, 0.0f, -0.06f, 0.52f), sz_line(x, y, 0.2f, 0.3f, 0.38f, 0.5f, 0.09f));
        float dots = _fminf(sz_disc(_fabs(x), y, 0.25f, -0.06f, 0.08f), sz_disc(x, y, 0.0f, -0.06f, 0.08f));
        return _fmaxf(bubble, -dots);
    }
    if (kind == SZ_BOOKMARK) return _fmaxf(sz_box(x, y, -0.35f, -0.52f, 0.35f, 0.52f), (y - 0.2f - _fabs(x)) * 0.7071f);
    if (kind == SZ_ARROW) {
        float head = _fmaxf(-x, (x + _fabs(y + 0.12f) - 0.56f) * 0.7071f);
        return _fminf(head, sz_line(x, y, 0.05f, -0.12f, -0.45f, 0.36f, 0.14f));
    }
    if (kind == SZ_PLANE) {
        float edge = _fminf(sz_line(x, y, -0.5f, -0.42f, 0.5f, -0.42f, 0.07f), sz_line(x, y, 0.5f, -0.42f, 0.0f, 0.5f, 0.07f));
        edge = _fminf(edge, sz_line(x, y, 0.0f, 0.5f, -0.12f, -0.02f, 0.07f));
        edge = _fminf(edge, sz_line(x, y, -0.12f, -0.02f, -0.5f, -0.42f, 0.07f));
        return _fminf(edge, sz_line(x, y, -0.12f, -0.02f, 0.5f, -0.42f, 0.06f));
    }
    if (kind == SZ_PERSON) return _fminf(sz_disc(x, y, 0.0f, -0.24f, 0.27f), _fmaxf(sz_disc(x, y, 0.0f, 0.62f, 0.5f), y - 0.58f));
    if (kind == SZ_MORE) return _fminf(sz_disc(_fabs(x), y, 0.38f, 0.0f, 0.12f), sz_disc(x, y, 0.0f, 0.0f, 0.12f));
    if (kind == SZ_NOTE) {
        float note = _fminf(sz_disc(x, y, -0.18f, 0.32f, 0.2f), sz_line(x, y, -0.04f, 0.32f, -0.04f, -0.45f, 0.06f));
        return _fminf(note, sz_line(x, y, -0.04f, -0.42f, 0.32f, -0.2f, 0.08f));
    }
    if (kind == SZ_LOOP) {
        // Half turn symmetry gives the second arrow.
        float s = y > 0.0f ? -1.0f : 1.0f;
        x = x * s;
        y = y * s;
        float bar = _fminf(sz_line(x, y, -0.45f, -0.3f, 0.3f, -0.3f, 0.07f), sz_line(x, y, -0.45f, -0.3f, -0.45f, -0.05f, 0.07f));
        return _fminf(bar, _fmaxf(0.22f - x, (x + _fabs(y + 0.3f) - 0.52f) * 0.7071f));
    }
    if (kind == SZ_SEARCH) return _fminf(_fabs(sz_disc(x, y, -0.1f, -0.1f, 0.33f)) - 0.07f, sz_line(x, y, 0.17f, 0.17f, 0.45f, 0.45f, 0.08f));
    float body = _fminf(sz_box(x, y, -0.52f, -0.28f, 0.52f, 0.4f), sz_box(x, y, -0.2f, -0.42f, 0.2f, -0.2f));
    return _fmaxf(body, -(_fabs(sz_disc(x, y, 0.0f, 0.06f, 0.2f)) - 0.05f));
}

__DEVICE__ float sz_fill(float distance, float scale)
{
    return _fminf(1.0f, _fmaxf(0.0f, 0.5f - distance * scale));
}

__DEVICE__ sz_mark sz_icon(sz_mark m, float x, float y, float s, int kind, float cx, float cy, float r)
{
    float d = sz_disc(x, y, cx, cy, r);
    if (d > 2.0f / s) return m;
    m.plate = _fmaxf(m.plate, sz_fill(d, s));
    m.glyph = _fmaxf(m.glyph, sz_fill(sz_glyph(kind, (x - cx) / r, (y - cy) / r) * r, s));
    return m;
}

// A line of text or a text button, drawn as a bar.
__DEVICE__ sz_mark sz_text(sz_mark m, float x, float y, float s, float l, float t, float r, float b)
{
    float h = (b - t) * 0.5f;
    m.plate = _fmaxf(m.plate, sz_fill(sz_line(x, y, l + h, t + h, r - h, t + h, h), s));
    return m;
}

// The whole area a banner or caption can use.
__DEVICE__ sz_mark sz_area(sz_mark m, float x, float y, float s, float l, float t, float r, float b)
{
    m.shade = _fmaxf(m.shade, sz_fill(sz_box(x, y, l, t, r, b), s));
    return m;
}

__DEVICE__ sz_mark sz_tiktok(float x, float y, float s)
{
    sz_mark m = {0.0f, 0.0f, 0.0f};
    m = sz_area(m, x, y, s, 0.0f, 0.0f, 1080.0f, 160.0f);
    m = sz_text(m, x, y, s, 50.0f, 88.0f, 140.0f, 124.0f);      // LIVE
    m = sz_text(m, x, y, s, 260.0f, 88.0f, 410.0f, 124.0f);     // tabs
    m = sz_text(m, x, y, s, 450.0f, 88.0f, 630.0f, 124.0f);
    m = sz_text(m, x, y, s, 670.0f, 88.0f, 820.0f, 124.0f);
    m = sz_icon(m, x, y, s, SZ_SEARCH, 1000.0f, 106.0f, 42.0f);
    m = sz_icon(m, x, y, s, SZ_PERSON, 1000.0f, 940.0f, 60.0f);
    m = sz_icon(m, x, y, s, SZ_HEART, 1000.0f, 1090.0f, 54.0f);
    m = sz_icon(m, x, y, s, SZ_COMMENT, 1000.0f, 1230.0f, 54.0f);
    m = sz_icon(m, x, y, s, SZ_BOOKMARK, 1000.0f, 1370.0f, 54.0f);
    m = sz_icon(m, x, y, s, SZ_ARROW, 1000.0f, 1510.0f, 54.0f);
    m = sz_icon(m, x, y, s, SZ_NOTE, 1000.0f, 1650.0f, 54.0f);
    m = sz_area(m, x, y, s, 0.0f, 1550.0f, 900.0f, 1920.0f);
    m = sz_text(m, x, y, s, 40.0f, 1580.0f, 340.0f, 1620.0f);   // username
    m = sz_text(m, x, y, s, 40.0f, 1645.0f, 840.0f, 1679.0f);   // caption
    m = sz_text(m, x, y, s, 40.0f, 1700.0f, 660.0f, 1734.0f);
    m = sz_text(m, x, y, s, 40.0f, 1765.0f, 480.0f, 1799.0f);   // sound
    return m;
}

__DEVICE__ sz_mark sz_reels(float x, float y, float s)
{
    sz_mark m = {0.0f, 0.0f, 0.0f};
    m = sz_area(m, x, y, s, 0.0f, 0.0f, 1080.0f, 217.0f);
    m = sz_text(m, x, y, s, 80.0f, 130.0f, 270.0f, 180.0f);     // Reels title
    m = sz_icon(m, x, y, s, SZ_CAMERA, 975.0f, 155.0f, 44.0f);
    m = sz_icon(m, x, y, s, SZ_HEART, 975.0f, 1220.0f, 52.0f);
    m = sz_icon(m, x, y, s, SZ_COMMENT, 975.0f, 1350.0f, 52.0f);
    m = sz_icon(m, x, y, s, SZ_LOOP, 975.0f, 1480.0f, 52.0f);
    m = sz_icon(m, x, y, s, SZ_PLANE, 975.0f, 1610.0f, 52.0f);
    m = sz_icon(m, x, y, s, SZ_MORE, 975.0f, 1730.0f, 44.0f);
    m = sz_icon(m, x, y, s, SZ_NOTE, 975.0f, 1835.0f, 44.0f);
    m = sz_area(m, x, y, s, 0.0f, 1545.0f, 890.0f, 1920.0f);
    m = sz_icon(m, x, y, s, SZ_PERSON, 125.0f, 1615.0f, 46.0f);
    m = sz_text(m, x, y, s, 190.0f, 1596.0f, 450.0f, 1634.0f);  // username
    m = sz_text(m, x, y, s, 480.0f, 1586.0f, 640.0f, 1644.0f);  // Follow
    m = sz_text(m, x, y, s, 80.0f, 1690.0f, 820.0f, 1724.0f);   // caption
    m = sz_text(m, x, y, s, 80.0f, 1750.0f, 560.0f, 1784.0f);   // sound
    return m;
}

__DEVICE__ sz_mark sz_shorts(float x, float y, float s)
{
    sz_mark m = {0.0f, 0.0f, 0.0f};
    m = sz_area(m, x, y, s, 0.0f, 0.0f, 1080.0f, 200.0f);
    m = sz_icon(m, x, y, s, SZ_SEARCH, 870.0f, 130.0f, 44.0f);
    m = sz_icon(m, x, y, s, SZ_MORE, 990.0f, 130.0f, 44.0f);
    m = sz_icon(m, x, y, s, SZ_HEART, 984.0f, 1110.0f, 56.0f);
    m = sz_icon(m, x, y, s, SZ_COMMENT, 984.0f, 1260.0f, 56.0f);
    m = sz_icon(m, x, y, s, SZ_ARROW, 984.0f, 1410.0f, 56.0f);
    m = sz_icon(m, x, y, s, SZ_LOOP, 984.0f, 1560.0f, 56.0f);
    m = sz_icon(m, x, y, s, SZ_NOTE, 984.0f, 1710.0f, 56.0f);
    m = sz_area(m, x, y, s, 0.0f, 1580.0f, 880.0f, 1920.0f);
    m = sz_icon(m, x, y, s, SZ_PERSON, 95.0f, 1650.0f, 46.0f);
    m = sz_text(m, x, y, s, 160.0f, 1631.0f, 430.0f, 1669.0f);  // channel
    m = sz_text(m, x, y, s, 460.0f, 1614.0f, 680.0f, 1686.0f);  // Subscribe
    m = sz_text(m, x, y, s, 48.0f, 1730.0f, 820.0f, 1766.0f);   // title
    m = sz_text(m, x, y, s, 48.0f, 1790.0f, 600.0f, 1826.0f);
    return m;
}

__DEVICE__ float3 sz_mix(float3 c, float r, float g, float b, float k)
{
    return make_float3(c.x + (r - c.x) * k, c.y + (g - c.y) * k, c.z + (b - c.z) * k);
}

__DEVICE__ float3 sz_paint(float3 c, sz_mark m, float r, float g, float b)
{
    c = sz_mix(c, r, g, b, m.shade * 0.25f);
    c = sz_mix(c, r, g, b, m.plate * 0.95f);
    return sz_mix(c, 0.05f, 0.05f, 0.05f, m.glyph);
}

__DEVICE__ float3 sz_draw(int width, int height, int px, int py, float3 c, int tiktok, int reels, int shorts)
{
    // Fit a 9:16 frame in the middle of the picture, so 16:9 timelines show the vertical crop.
    float s = _fminf((float)width / 1080.0f, (float)height / 1920.0f);
    float x = ((float)px + 0.5f - (float)width * 0.5f) / s + 540.0f;
    float y = ((float)py + 0.5f - (float)height * 0.5f) / s + 960.0f;
    if (x < 0.0f || x >= 1080.0f || y < 0.0f || y >= 1920.0f) return c;
    if (tiktok) c = sz_paint(c, sz_tiktok(x, y, s), 0.10f, 0.90f, 0.95f);
    if (reels) c = sz_paint(c, sz_reels(x, y, s), 1.00f, 0.50f, 0.85f);
    if (shorts) c = sz_paint(c, sz_shorts(x, y, s), 1.00f, 0.80f, 0.10f);
    return c;
}

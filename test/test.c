// Runs the overlay on the CPU: gcc -DLUT='"../DavinciSafeZones/All apps.dctl"' test/test.c -lm -o /tmp/t && /tmp/t W H out.ppm
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#define __DEVICE__ static
#define _fmod fmodf
#define _fminf fminf
typedef struct { float x, y, z; } float3;
static float3 make_float3(float x, float y, float z) { float3 v = {x, y, z}; return v; }
#include LUT
int main(int n, char **v)
{
    assert(sz_clear(500, 700, TIKTOK_ZONE) && sz_clear(850, 700, TIKTOK_ZONE));
    assert(!sz_clear(850, 900, TIKTOK_ZONE));   // button column
    assert(!sz_clear(500, 1300, TIKTOK_ZONE) && !sz_clear(500, 200, TIKTOK_ZONE));
    assert(!sz_clear(900, 1200, REELS_ZONE) && sz_clear(900, 1100, REELS_ZONE));
    assert(sz_clear(880, 1240, SHORTS_ZONE) && !sz_clear(890, 1000, SHORTS_ZONE));
    if (n < 4) return 0;
    int w = atoi(v[1]), h = atoi(v[2]);
    FILE *f = fopen(v[3], "wb");
    fprintf(f, "P6 %d %d 255\n", w, h);
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
        float3 c = transform(w, h, x, y, 0.55f, 0.6f, 0.65f);
        fputc((int)(c.x * 255), f); fputc((int)(c.y * 255), f); fputc((int)(c.z * 255), f);
    }
    return fclose(f);
}

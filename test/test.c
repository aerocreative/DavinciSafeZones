// Runs the overlay on the CPU: gcc -DLUT='"../DavinciSafeZones/All apps.dctl"' test/test.c -lm -o /tmp/t && /tmp/t W H out.ppm
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#define __DEVICE__ static
#define _fmaxf fmaxf
#define _fabs fabsf
#define _sqrtf sqrtf
#define _fminf fminf
typedef struct { float x, y, z; } float3;
static float3 make_float3(float x, float y, float z) { float3 v = {x, y, z}; return v; }
#include LUT
int main(int n, char **v)
{
    assert(sz_tiktok(1000, 895, 1).plate > 0.9f);        // profile icon
    assert(sz_reels(975, 1220, 1).glyph > 0.9f);         // heart
    assert(sz_shorts(500, 1748, 1).plate > 0.9f);        // title
    assert(sz_tiktok(500, 50, 1).shade > 0.9f);          // top banner
    sz_mark a = sz_tiktok(500, 900, 1), b = sz_reels(500, 900, 1), c = sz_shorts(500, 900, 1);
    assert(a.shade + a.plate + b.shade + b.plate + c.shade + c.plate == 0);  // middle stays clear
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

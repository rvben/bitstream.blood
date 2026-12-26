/* Test only. Core Media computes the visible dimensions from the raw NAL units. */
#include <CoreMedia/CoreMedia.h>
#include <stdbool.h>
#include <stdio.h>

static bool check(const char *profile, size_t count, int width, int height)
{
    uint8_t bytes[3][1024];
    const uint8_t *sets[3];
    size_t sizes[3];
    for (size_t i = 0; i < count; ++i) {
        uint8_t n[4];
        if (fread(n, 1, 4, stdin) != 4) return false;
        size_t size = (size_t)n[0] << 24 | (size_t)n[1] << 16 | (size_t)n[2] << 8 | n[3];
        if (!size || size > sizeof(bytes[i]) || fread(bytes[i], 1, size, stdin) != size) return false;
        sets[i] = bytes[i];
        sizes[i] = size;
    }
    CMFormatDescriptionRef description = NULL;
    OSStatus status = count == 2
        ? CMVideoFormatDescriptionCreateFromH264ParameterSets(NULL, count, sets, sizes, 4, &description)
        : CMVideoFormatDescriptionCreateFromHEVCParameterSets(NULL, count, sets, sizes, 4, NULL, &description);
    if (status != 0 || !description) {
        fprintf(stderr, "%s rejected at %dx%d (status %d)\n", profile, width, height, (int)status);
        return false;
    }
    CGSize visible = CMVideoFormatDescriptionGetPresentationDimensions(description, false, true);
    CFRelease(description);
    if (visible.width != width || visible.height != height) {
        fprintf(stderr, "%s expected %dx%d, got %gx%g\n", profile, width, height, visible.width, visible.height);
        return false;
    }
    printf("%s %dx%d\n", profile, width, height);
    return true;
}

int main(void)
{
    const int sizes[][2] = {{640, 480}, {1366, 766}, {1920, 1080}, {3840, 2160}};
    for (size_t i = 0; i < sizeof(sizes) / sizeof(sizes[0]); ++i) {
        int w = sizes[i][0], h = sizes[i][1];
        if (!check("H.264 Constrained Baseline", 2, w, h) ||
            !check("H.264 High", 2, w, h) ||
            !check("H.265 Main", 3, w, h)) return 1;
    }
    return getchar() == EOF && !ferror(stdin) ? 0 : 1;
}

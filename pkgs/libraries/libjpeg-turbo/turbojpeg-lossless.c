#include <stdio.h>
#include <string.h>
#include <turbojpeg.h>

int main(void)
{
    const unsigned short pixels[] = {0, 16384, 32768, 65535};
    unsigned short decoded[4] = {0};
    unsigned char *jpeg = NULL;
    size_t jpeg_size = 0;
    tjhandle encoder = tj3Init(TJINIT_COMPRESS);
    tjhandle decoder = tj3Init(TJINIT_DECOMPRESS);

    if (!encoder || !decoder ||
        tj3Set(encoder, TJPARAM_LOSSLESS, 1) < 0 ||
        tj3Set(encoder, TJPARAM_PRECISION, 16) < 0 ||
        tj3Compress16(encoder, pixels, 2, 0, 2, TJPF_GRAY, &jpeg, &jpeg_size) < 0) {
        fprintf(stderr, "TurboJPEG lossless encoding failed: %s\n", tj3GetErrorStr(encoder));
        return 1;
    }

    if (tj3DecompressHeader(decoder, jpeg, jpeg_size) < 0 ||
        tj3Get(decoder, TJPARAM_JPEGWIDTH) != 2 ||
        tj3Get(decoder, TJPARAM_JPEGHEIGHT) != 2 ||
        tj3Get(decoder, TJPARAM_PRECISION) != 16 ||
        tj3Decompress16(decoder, jpeg, jpeg_size, decoded, 0, TJPF_GRAY) < 0 ||
        memcmp(pixels, decoded, sizeof pixels) != 0) {
        fprintf(stderr, "TurboJPEG lossless decoding failed: %s\n", tj3GetErrorStr(decoder));
        return 2;
    }

    tj3Free(jpeg);
    tj3Destroy(decoder);
    tj3Destroy(encoder);
    puts("jpeg16");
    return 0;
}

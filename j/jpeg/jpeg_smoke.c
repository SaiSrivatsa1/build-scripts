#include <stdio.h>
#include <jpeglib.h>

int main(void) {
    struct jpeg_compress_struct cinfo;
    struct jpeg_error_mgr jerr;

    cinfo.err = jpeg_std_error(&jerr);
    jpeg_create_compress(&cinfo);
    if (JPEG_LIB_VERSION < 90) {
        jpeg_destroy_compress(&cinfo);
        return 1;
    }
    jpeg_destroy_compress(&cinfo);
    printf("libjpeg smoke test passed: %d\n", JPEG_LIB_VERSION);
    return 0;
}

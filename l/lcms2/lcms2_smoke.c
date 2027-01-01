#include <lcms2.h>
#include <stdio.h>
int main(void) {
    cmsHPROFILE srgb = cmsCreate_sRGBProfile();
    cmsHPROFILE lab = cmsCreateLab4Profile(NULL);
    if (!srgb || !lab) return 1;
    cmsHTRANSFORM t = cmsCreateTransform(srgb, TYPE_RGB_8, lab, TYPE_Lab_DBL, INTENT_PERCEPTUAL, 0);
    if (!t) return 2;
    unsigned char rgb[3] = {255, 0, 0};
    cmsCIELab out;
    cmsDoTransform(t, rgb, &out, 1);
    cmsDeleteTransform(t);
    cmsCloseProfile(srgb);
    cmsCloseProfile(lab);
    printf("lcms2 smoke L=%g a=%g b=%g\n", out.L, out.a, out.b);
    return out.L > 0 ? 0 : 3;
}

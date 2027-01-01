#include <sodium.h>
#include <stdio.h>

int main(void) {
    unsigned char h[crypto_generichash_BYTES];
    if (sodium_init() < 0)
        return 1;
    crypto_generichash(h, sizeof h, (const unsigned char *)"abc", 3, NULL, 0);
    printf("libsodium %s %02x\n", sodium_version_string(), h[0]);
    return 0;
}

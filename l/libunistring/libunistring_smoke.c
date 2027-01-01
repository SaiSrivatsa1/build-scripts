#include <unistr.h>
#include <stdio.h>
int main(void) {
    const uint8_t s[] = "hello";
    size_t n = u8_strlen(s);
    printf("libunistring smoke len=%zu\n", n);
    return n == 5 ? 0 : 1;
}

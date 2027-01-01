#include <libpq-fe.h>
#include <stdio.h>
int main(void) {
    int v = PQlibVersion();
    printf("libpq version %d\n", v);
    return v >= 170000 ? 0 : 1;
}

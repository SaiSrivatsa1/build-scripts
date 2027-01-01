#include <solv/pool.h>
#include <stdio.h>
int main(void) {
    Pool *pool = pool_create();
    if (!pool) return 1;
    pool_free(pool);
    printf("libsolv smoke ok\n");
    return 0;
}

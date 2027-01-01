#include <event2/event.h>
#include <stdio.h>
int main(void) {
    const char *v = event_get_version();
    struct event_base *base = event_base_new();
    if (!v || !base) return 1;
    printf("libevent %s using %s\n", v, event_base_get_method(base));
    event_base_free(base);
    return 0;
}

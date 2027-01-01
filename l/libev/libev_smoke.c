#include <ev.h>
#include <stdio.h>

static void timer_cb(EV_P_ ev_timer *w, int revents) {
    (void)revents;
    ev_timer_stop(EV_A_ w);
    ev_break(EV_A_ EVBREAK_ALL);
}

int main(void) {
    struct ev_loop *loop = ev_default_loop(0);
    if (!loop) {
        return 1;
    }
    ev_timer timer;
    ev_timer_init(&timer, timer_cb, 0.01, 0.0);
    ev_timer_start(loop, &timer);
    ev_run(loop, 0);
    printf("libev smoke ok\n");
    return 0;
}

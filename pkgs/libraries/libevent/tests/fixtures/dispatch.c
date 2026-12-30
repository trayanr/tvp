#include <assert.h>
#include <stdio.h>
#include <sys/time.h>

#include <event2/event.h>
#include <event2/http.h>
#include <event2/thread.h>

struct dispatch {
    struct event_base *base;
    unsigned int calls;
};

static void on_timer(evutil_socket_t fd, short events, void *argument)
{
    struct dispatch *state = argument;

    (void)fd;
    assert(events & EV_TIMEOUT);
    ++state->calls;
    assert(event_base_loopbreak(state->base) == 0);
}

int main(void)
{
    assert(evthread_use_pthreads() == 0);

    struct dispatch state = { .base = event_base_new() };
    assert(state.base);
    struct evhttp *http = evhttp_new(state.base);
    assert(http);

    struct event *timer = evtimer_new(state.base, on_timer, &state);
    assert(timer);
    const struct timeval now = { 0, 0 };
    assert(evtimer_add(timer, &now) == 0);
    assert(event_base_dispatch(state.base) == 0);
    assert(state.calls == 1);

    event_free(timer);
    evhttp_free(http);
    event_base_free(state.base);
    puts(event_get_version());
    return 0;
}

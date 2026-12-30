#include <assert.h>
#include <stdio.h>
#include <string.h>

#include <event2/buffer.h>
#include "message.h"

int main(void)
{
    struct evbuffer *wire = evbuffer_new();
    struct tvp_message *sent = tvp_message_new();
    struct tvp_message *received = tvp_message_new();
    char *value;

    assert(wire && sent && received);
    assert(EVTAG_ASSIGN(sent, value, "event-rpcgen") == 0);
    tvp_message_marshal(wire, sent);
    assert(evbuffer_get_length(wire) > 0);
    assert(tvp_message_unmarshal(received, wire) == 0);
    assert(EVTAG_GET(received, value, &value) == 0);
    assert(strcmp(value, "event-rpcgen") == 0);
    assert(evbuffer_get_length(wire) == 0);

    tvp_message_free(received);
    tvp_message_free(sent);
    evbuffer_free(wire);
    puts("rpc-round-trip");
    return 0;
}

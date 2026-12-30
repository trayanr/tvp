#include <assert.h>
#include <stdbool.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>

#include <event2/bufferevent.h>
#include <event2/bufferevent_ssl.h>
#include <event2/event.h>
#include <event2/util.h>
#include <openssl/err.h>
#include <openssl/ssl.h>

static const char payload[] = "libevent TLS payload";

struct exchange {
    struct event_base *base;
    struct bufferevent *client;
    bool client_connected;
    bool server_connected;
    bool received;
};

static void receive_payload(struct bufferevent *server, void *argument)
{
    struct exchange *exchange = argument;
    char actual[sizeof(payload)] = { 0 };
    size_t bytes = bufferevent_read(server, actual, sizeof(actual));

    assert(bytes == sizeof(payload));
    assert(memcmp(actual, payload, sizeof(payload)) == 0);
    exchange->received = true;
    assert(event_base_loopbreak(exchange->base) == 0);
}

static void on_tls_event(struct bufferevent *bev, short events, void *argument)
{
    struct exchange *exchange = argument;

    if (events & BEV_EVENT_CONNECTED) {
        SSL *ssl = bufferevent_openssl_get_ssl(bev);
        assert(ssl && SSL_is_init_finished(ssl));
        if (bev == exchange->client) {
            assert(SSL_get_verify_result(ssl) == X509_V_OK);
            exchange->client_connected = true;
            assert(bufferevent_write(bev, payload, sizeof(payload)) == 0);
        } else {
            exchange->server_connected = true;
        }
        return;
    }

    fprintf(stderr, "TLS bufferevent failed with event flags %#x\n", (unsigned int)events);
    unsigned long error;
    while ((error = bufferevent_get_openssl_error(bev)) != 0)
        fprintf(stderr, "%s\n", ERR_error_string(error, NULL));
    assert(event_base_loopbreak(exchange->base) == 0);
}

int main(void)
{
    SSL_CTX *context = SSL_CTX_new(TLS_method());
    assert(context);
    assert(SSL_CTX_use_certificate_file(context, "cert.pem", SSL_FILETYPE_PEM) == 1);
    assert(SSL_CTX_use_PrivateKey_file(context, "key.pem", SSL_FILETYPE_PEM) == 1);
    assert(SSL_CTX_load_verify_locations(context, "cert.pem", NULL) == 1);

    SSL *server_ssl = SSL_new(context);
    SSL *client_ssl = SSL_new(context);
    assert(server_ssl && client_ssl);
    SSL_set_verify(client_ssl, SSL_VERIFY_PEER, NULL);
    assert(SSL_set1_dnsname(client_ssl, "localhost") == 1);

    struct exchange exchange = { .base = event_base_new() };
    assert(exchange.base);
    evutil_socket_t sockets[2];
    assert(evutil_socketpair(AF_UNIX, SOCK_STREAM, 0, sockets) == 0);
    assert(evutil_make_socket_nonblocking(sockets[0]) == 0);
    assert(evutil_make_socket_nonblocking(sockets[1]) == 0);

    struct bufferevent *server = bufferevent_openssl_socket_new(
        exchange.base, sockets[0], server_ssl, BUFFEREVENT_SSL_ACCEPTING,
        BEV_OPT_CLOSE_ON_FREE);
    exchange.client = bufferevent_openssl_socket_new(
        exchange.base, sockets[1], client_ssl, BUFFEREVENT_SSL_CONNECTING,
        BEV_OPT_CLOSE_ON_FREE);
    assert(server && exchange.client);
    bufferevent_setwatermark(server, EV_READ, sizeof(payload), 0);
    bufferevent_setcb(server, receive_payload, NULL, on_tls_event, &exchange);
    bufferevent_setcb(exchange.client, NULL, NULL, on_tls_event, &exchange);
    assert(bufferevent_enable(server, EV_READ | EV_WRITE) == 0);
    assert(bufferevent_enable(exchange.client, EV_READ | EV_WRITE) == 0);
    assert(event_base_dispatch(exchange.base) == 0);
    assert(exchange.client_connected && exchange.server_connected && exchange.received);

    bufferevent_free(exchange.client);
    bufferevent_free(server);
    event_base_free(exchange.base);
    SSL_CTX_free(context);
    puts("tls-round-trip");
    return 0;
}

#include <jansson.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifndef JANSSON_THREAD_SAFE_REFCOUNT
#error "Thread-safe reference counting is required on the GNU/Linux build"
#endif

int main(void) {
    if (strcmp(jansson_version_str(), JANSSON_VERSION) != 0)
        return EXIT_FAILURE;

    json_error_t error;
    json_t *value = json_loads("{\"value\":0.1,\"enabled\":true}", JSON_REJECT_DUPLICATES, &error);
    if (!value) {
        fprintf(stderr, "%s\n", error.text);
        return EXIT_FAILURE;
    }

    char *encoded = json_dumps(value, JSON_COMPACT | JSON_SORT_KEYS);
    json_decref(value);
    if (!encoded)
        return EXIT_FAILURE;

    puts(encoded);
    free(encoded);
    return EXIT_SUCCESS;
}

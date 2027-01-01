#include <stdio.h>
#include <string.h>
#include <sys/capability.h>
#include <sys/psx_syscall.h>
#include <sys/syscall.h>
#include <unistd.h>

int main(void)
{
    cap_value_t value;
    if (cap_from_name("cap_chown", &value) != 0 || value != CAP_CHOWN) {
        fputs("Unexpected capability name mapping\n", stderr);
        return 1;
    }

    cap_t parsed = cap_from_text("cap_chown=ep");
    if (!parsed) {
        fputs("Could not parse a capability set\n", stderr);
        return 1;
    }
    char *text = cap_to_text(parsed, NULL);
    int matches = text && strcmp(text, "cap_chown=ep") == 0;
    cap_free(text);
    cap_free(parsed);
    if (!matches) {
        fputs("Capability set did not round-trip\n", stderr);
        return 1;
    }
    if (psx_syscall3(SYS_getpid, 0, 0, 0) != getpid()) {
        fputs("libpsx returned an unexpected process ID\n", stderr);
        return 1;
    }
    return 0;
}

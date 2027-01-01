#include <pwd.h>
#include <security/pam_appl.h>
#include <stdio.h>
#include <unistd.h>

static int converse(int count, const struct pam_message **messages,
                    struct pam_response **responses, void *data)
{
    (void)count;
    (void)messages;
    (void)responses;
    (void)data;
    return PAM_CONV_ERR;
}

int main(void)
{
    struct pam_conv conversation = { converse, NULL };
    pam_handle_t *handle = NULL;
    struct passwd *user = getpwuid(getuid());
    int status = pam_start_confdir("tvp-cap", user ? user->pw_name : "root",
                                  &conversation, "pam.d", &handle);
    if (status != PAM_SUCCESS) {
        fprintf(stderr, "Could not load the PAM fixture: %d\n", status);
        return 1;
    }

    status = pam_authenticate(handle, PAM_SILENT);
    if (status != PAM_SUCCESS)
        fprintf(stderr, "pam_cap could not read the sample policy: %s\n",
                pam_strerror(handle, status));
    return pam_end(handle, status) != PAM_SUCCESS || status != PAM_SUCCESS;
}

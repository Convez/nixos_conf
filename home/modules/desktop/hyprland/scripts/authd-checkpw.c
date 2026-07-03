/*
 * authd-checkpw: setuid root helper for hyprlock to authenticate via authd.
 *
 * This binary is meant to be called by pam_exec.so with expose_authtok.
 * It reads the password from stdin, then uses the PAM API to authenticate
 * the user through a PAM service that includes pam_authd_exec.so.
 *
 * Install:
 *   gcc -o /usr/local/bin/authd-checkpw authd-checkpw.c -lpam
 *   chown root:root /usr/local/bin/authd-checkpw
 *   chmod 4755 /usr/local/bin/authd-checkpw
 *
 * PAM config needed: /etc/pam.d/authd-checkpw
 *   auth required pam_authd_exec.so /usr/libexec/authd-pam
 *   account required pam_permit.so
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <security/pam_appl.h>

#define MAX_PASSWORD 256
#define PAM_SERVICE "authd-checkpw"

static char password_buf[MAX_PASSWORD];

/*
 * PAM conversation function — provides the password we read from stdin
 */
static int conv_func(int num_msg, const struct pam_message **msg,
                     struct pam_response **resp, void *appdata_ptr)
{
    struct pam_response *reply;
    int i;

    reply = calloc(num_msg, sizeof(struct pam_response));
    if (!reply)
        return PAM_CONV_ERR;

    for (i = 0; i < num_msg; i++) {
        switch (msg[i]->msg_style) {
        case PAM_PROMPT_ECHO_OFF:
        case PAM_PROMPT_ECHO_ON:
            reply[i].resp = strdup(password_buf);
            if (!reply[i].resp) {
                free(reply);
                return PAM_CONV_ERR;
            }
            break;
        case PAM_TEXT_INFO:
        case PAM_ERROR_MSG:
            /* ignore informational messages */
            reply[i].resp = NULL;
            break;
        default:
            free(reply);
            return PAM_CONV_ERR;
        }
    }

    *resp = reply;
    return PAM_SUCCESS;
}

int main(int argc, char *argv[])
{
    const char *username;
    pam_handle_t *pamh = NULL;
    struct pam_conv conv = { conv_func, NULL };
    int ret;
    ssize_t n;

    /* Ensure we're running as root (setuid should handle this) */
    if (setuid(0) != 0) {
        fprintf(stderr, "authd-checkpw: failed to setuid(0)\n");
        return 1;
    }

    /* Get username from PAM_USER environment (set by pam_exec.so) */
    username = getenv("PAM_USER");
    if (!username) {
        fprintf(stderr, "authd-checkpw: PAM_USER not set\n");
        return 1;
    }

    /* Read password from stdin (pam_exec.so expose_authtok sends it) */
    memset(password_buf, 0, sizeof(password_buf));
    n = read(STDIN_FILENO, password_buf, sizeof(password_buf) - 1);
    if (n <= 0) {
        fprintf(stderr, "authd-checkpw: failed to read password\n");
        return 1;
    }
    /* Strip trailing newline if present */
    if (n > 0 && password_buf[n - 1] == '\n')
        password_buf[n - 1] = '\0';

    /* Open PAM session using our authd-checkpw service */
    ret = pam_start(PAM_SERVICE, username, &conv, &pamh);
    if (ret != PAM_SUCCESS) {
        fprintf(stderr, "authd-checkpw: pam_start failed: %s\n",
                pam_strerror(pamh, ret));
        return 1;
    }

    /* Authenticate */
    ret = pam_authenticate(pamh, 0);
    if (ret != PAM_SUCCESS) {
        fprintf(stderr, "authd-checkpw: auth failed: %s\n",
                pam_strerror(pamh, ret));
        pam_end(pamh, ret);
        return 1;
    }

    /* Check account validity */
    ret = pam_acct_mgmt(pamh, 0);
    if (ret != PAM_SUCCESS) {
        fprintf(stderr, "authd-checkpw: account check failed: %s\n",
                pam_strerror(pamh, ret));
        pam_end(pamh, ret);
        return 1;
    }

    pam_end(pamh, PAM_SUCCESS);
    return 0;
}

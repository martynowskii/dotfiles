#include <stddef.h>
#include <security/pam_modules.h>

/* pam_unix has already prompted. Only an explicitly empty answer may reach Howdy. */
PAM_EXTERN int pam_sm_authenticate(pam_handle_t *pamh, int flags, int argc,
                                   const char **argv)
{
    const void *token = NULL;
    if (pam_get_item(pamh, PAM_AUTHTOK, &token) != PAM_SUCCESS || !token)
        return PAM_AUTH_ERR;
    return *(const char *)token == '\0' ? PAM_SUCCESS : PAM_AUTH_ERR;
}

PAM_EXTERN int pam_sm_setcred(pam_handle_t *pamh, int flags, int argc,
                              const char **argv)
{
    return PAM_IGNORE;
}

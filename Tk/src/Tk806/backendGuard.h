#ifndef TK_BACKEND_GUARD_H
#define TK_BACKEND_GUARD_H

#include <string.h>

static void TkBackendClaim(pTHX_ const char *backend)
{
    SV *owner = Perl_get_sv(aTHX_ "TkBackendGuard::OWNER", TRUE);

    if (!owner) {
        croak("Unable to create TkBackendGuard state");
    }
    if (SvOK(owner)) {
        STRLEN length;
        const char *current = SvPV(owner, length);
        if (length != strlen(backend) || memcmp(current, backend, length) != 0) {
            croak("Tk backends are mutually exclusive: %s is already loaded", current);
        }
    } else {
        sv_setpv(owner, backend);
    }
}

#endif

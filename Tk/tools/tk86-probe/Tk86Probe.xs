#define PERL_NO_GET_CONTEXT
#include <EXTERN.h>
#include <perl.h>
#include <XSUB.h>
#include <tcl.h>
#include <tk.h>

static Tcl_Interp *probeInterp;

static SV *TclStringToSV(pTHX_ const char *value, int length) {
    SV *sv = newSVpvn(value, length);
    SvUTF8_on(sv);
    return sv;
}

static int PerlCallbackCmd(ClientData clientData, Tcl_Interp *interp, int objc,
                           Tcl_Obj *CONST objv[]) {
    dTHX;
    CV *cv = (CV *) clientData;
    dSP;
    int count;
    (void) interp;
    (void) objc;
    (void) objv;

    ENTER;
    SAVETMPS;
    PUSHMARK(sp);
    XPUSHs(sv_2mortal(newSVpv("perl-callback", 13)));
    PUTBACK;
    count = call_sv((SV *) cv, G_SCALAR);
    SPAGAIN;
    if (count > 0) {
        SV *result = POPs;
        STRLEN length;
        char *value = SvPVutf8(result, length);
        Tcl_SetObjResult(probeInterp, Tcl_NewStringObj(value, (int) length));
    } else {
        Tcl_SetObjResult(probeInterp, Tcl_NewStringObj("no-result", 9));
    }
    PUTBACK;
    FREETMPS;
    LEAVE;
    return TCL_OK;
}

MODULE = Tk86Probe PACKAGE = Tk86Probe

void
new()
CODE:
    probeInterp = Tcl_CreateInterp();
    if (probeInterp == NULL || Tcl_Init(probeInterp) != TCL_OK ||
        Tk_Init(probeInterp) != TCL_OK || Tcl_InitStubs(probeInterp, "8.6", 0) == NULL ||
        Tk_InitStubs(probeInterp, "8.6", 0) == NULL) {
        croak("Tcl/Tk 8.6 init failed: %s",
              probeInterp ? Tcl_GetStringResult(probeInterp) : "no interp");
    }
    XSRETURN_YES;

void
destroy()
CODE:
    if (probeInterp != NULL) {
        Tcl_DeleteInterp(probeInterp);
        probeInterp = NULL;
    }
    XSRETURN_EMPTY;

SV *
eval(script)
    const char *script
CODE:
    {
        Tcl_Obj *result;
        int code = Tcl_EvalEx(probeInterp, script, -1, 0);
        int length = 0;
        const char *value;
        result = Tcl_GetObjResult(probeInterp);
        value = Tcl_GetStringFromObj(result, &length);
        if (code != TCL_OK) {
            croak("Tcl error: %s", value);
        }
        RETVAL = TclStringToSV(aTHX_ value, length);
    }
OUTPUT:
    RETVAL

SV *
callback(cv)
    CV *cv
CODE:
    {
        Tcl_Obj *result;
        int code;
        Tcl_CreateObjCommand(probeInterp, "perlCallback", PerlCallbackCmd,
                             (ClientData) cv, NULL);
        code = Tcl_EvalEx(probeInterp, "perlCallback", 13, 0);
        result = Tcl_GetObjResult(probeInterp);
        if (code != TCL_OK) {
            croak("callback Tcl error: %s", Tcl_GetStringResult(probeInterp));
        }
        {
            int length = 0;
            const char *value = Tcl_GetStringFromObj(result, &length);
            RETVAL = TclStringToSV(aTHX_ value, length);
        }
    }
OUTPUT:
    RETVAL

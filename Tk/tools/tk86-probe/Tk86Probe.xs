#define PERL_NO_GET_CONTEXT
#include <EXTERN.h>
#include <perl.h>
#include <XSUB.h>
#include <tcl.h>
#include <tk.h>

static Tcl_Interp *probeInterp;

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
        Tcl_SetObjResult(probeInterp, Tcl_NewStringObj(SvPV_nolen(result), -1));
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
        Tk_Init(probeInterp) != TCL_OK) {
        croak("Tcl/Tk init failed: %s",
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
        RETVAL = newSVpvn(value, length);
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
            RETVAL = newSVpvn(value, length);
        }
    }
OUTPUT:
    RETVAL

#define PERL_NO_GET_CONTEXT
#include <EXTERN.h>
#include <perl.h>
#include <XSUB.h>
#include <tcl.h>
#include <tk.h>

static Tcl_Interp *tk86Interp;

static int PerlCallCmd(ClientData clientData, Tcl_Interp *interp, int objc,
                       Tcl_Obj *CONST objv[]) {
    dTHX;
    CV *cv = (CV *) clientData;
    dSP;
    int i;
    int count;
    (void) interp;

    ENTER;
    SAVETMPS;
    PUSHMARK(sp);
    for (i = 0; i < objc; i++) {
        int length = 0;
        const char *value = Tcl_GetStringFromObj(objv[i], &length);
        XPUSHs(sv_2mortal(newSVpvn(value, length)));
    }
    PUTBACK;
    count = call_sv((SV *) cv, G_SCALAR);
    SPAGAIN;
    if (count > 0) {
        SV *result = POPs;
        Tcl_SetObjResult(tk86Interp, Tcl_NewStringObj(SvPV_nolen(result), -1));
    } else {
        Tcl_ResetResult(tk86Interp);
    }
    PUTBACK;
    FREETMPS;
    LEAVE;
    return TCL_OK;
}

MODULE = Tk::Tk86 PACKAGE = Tk::Tk86

void
new()
CODE:
    tk86Interp = Tcl_CreateInterp();
    if (tk86Interp == NULL || Tcl_Init(tk86Interp) != TCL_OK ||
        Tk_Init(tk86Interp) != TCL_OK) {
        croak("Tcl/Tk init failed: %s",
              tk86Interp ? Tcl_GetStringResult(tk86Interp) : "no interp");
    }
    XSRETURN_YES;

void
destroy()
CODE:
    if (tk86Interp != NULL) {
        Tcl_DeleteInterp(tk86Interp);
        tk86Interp = NULL;
    }
    XSRETURN_EMPTY;

SV *
eval(script)
    const char *script
CODE:
    {
        int code = Tcl_EvalEx(tk86Interp, script, -1, 0);
        Tcl_Obj *result = Tcl_GetObjResult(tk86Interp);
        int length = 0;
        const char *value = Tcl_GetStringFromObj(result, &length);
        if (code != TCL_OK) {
            croak("Tcl error: %s", value);
        }
        RETVAL = newSVpvn(value, length);
    }
OUTPUT:
    RETVAL

SV *
call(cv, ...)
    CV *cv
CODE:
    {
        int i;
        int code;
        Tcl_Obj **objv = (Tcl_Obj **) ckalloc((items + 1) * sizeof(Tcl_Obj *));
        Tcl_Obj *result;
        int length = 0;
        const char *value;

        objv[0] = Tcl_NewStringObj("perlCall", 8);
        Tcl_IncrRefCount(objv[0]);
        for (i = 1; i < items; i++) {
            STRLEN svlen;
            char *arg = SvPV(ST(i), svlen);
            objv[i] = Tcl_NewStringObj(arg, (int) svlen);
            Tcl_IncrRefCount(objv[i]);
        }
        Tcl_CreateObjCommand(tk86Interp, "perlCall", PerlCallCmd,
                             (ClientData) cv, NULL);
        code = Tcl_EvalObjv(tk86Interp, items, objv, 0);
        result = Tcl_GetObjResult(tk86Interp);
        value = Tcl_GetStringFromObj(result, &length);
        if (code != TCL_OK) {
            SV *error = newSVpvn(value, length);
            for (i = 0; i < items; i++) {
                Tcl_DecrRefCount(objv[i]);
            }
            ckfree(objv);
            croak("Tcl call error: %s", SvPV_nolen(error));
        }
        RETVAL = newSVpvn(value, length);
        for (i = 0; i < items; i++) {
            Tcl_DecrRefCount(objv[i]);
        }
        ckfree(objv);
    }
OUTPUT:
    RETVAL

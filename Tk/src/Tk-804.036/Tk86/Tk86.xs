#define PERL_NO_GET_CONTEXT
#include <EXTERN.h>
#include <perl.h>
#include <XSUB.h>
#include <limits.h>
#include <stdio.h>
#include <string.h>
#include <tcl.h>
#include <tk.h>
#include "../backendGuard.h"

static Tcl_Interp *tk86Interp;
static CV **callbackCVs;
static char **callbackNames;
static int callbackCount;
static unsigned long callbackNextID;

static SV *TclStringToSV(pTHX_ const char *value, int length) {
    SV *sv = newSVpvn(value, length);
    SvUTF8_on(sv);
    return sv;
}

static SV *TclObjToSV(pTHX_ Tcl_Obj *obj) {
    int length = 0;
    const char *value = Tcl_GetStringFromObj(obj, &length);
    return TclStringToSV(aTHX_ value, length);
}

static int IsBinarySV(SV *sv) {
    return sv_isobject(sv) && SvROK(sv) &&
        sv_derived_from(sv, "Tk::Tk86::Binary");
}

static int SVFitsTclLength(pTHX_ SV *sv) {
    SV *value = IsBinarySV(sv) ? SvRV(sv) : sv;
    STRLEN length;

    if (IsBinarySV(sv)) {
        (void) SvPV(value, length);
    } else {
        (void) SvPVutf8(value, length);
    }
    return length <= INT_MAX;
}

static void CheckSVLength(pTHX_ SV *sv) {
    if (!SVFitsTclLength(aTHX_ sv)) {
        croak("Tcl argument is too large");
    }
}

static Tcl_Obj *SVToTclObj(pTHX_ SV *sv) {
    STRLEN length;
    const char *value;

    if (IsBinarySV(sv)) {
        value = SvPV(SvRV(sv), length);
        return Tcl_NewStringObj(value, (int) length);
    }
    value = SvPVutf8(sv, length);
    return Tcl_NewStringObj(value, (int) length);
}

static void RequireInterp(pTHX_) {
    if (tk86Interp == NULL) {
        croak("Tk::Tk86 interpreter is not initialized");
    }
}

static int PerlCallbackCmd(ClientData clientData, Tcl_Interp *interp, int objc,
                           Tcl_Obj *CONST objv[]) {
    dTHX;
    CV *cv = (CV *) clientData;
    dSP;
    int i;
    int count;
    int status = TCL_OK;
    (void) objc;

    ENTER;
    SAVETMPS;
    PUSHMARK(sp);
    for (i = 0; i < objc; i++) {
        XPUSHs(sv_2mortal(TclObjToSV(aTHX_ objv[i])));
    }
    PUTBACK;
    count = call_sv((SV *) cv, G_SCALAR | G_EVAL);
    SPAGAIN;
    if (SvTRUE(ERRSV)) {
        STRLEN length;
        char *error = SvPVutf8(ERRSV, length);
        if (length > INT_MAX) {
            Tcl_SetObjResult(interp, Tcl_NewStringObj("callback error is too large", -1));
        } else {
            Tcl_SetObjResult(interp, Tcl_NewStringObj(error, (int) length));
        }
        status = TCL_ERROR;
    } else if (count > 0) {
        SV *result = POPs;
        if (!SVFitsTclLength(aTHX_ result)) {
            Tcl_SetObjResult(interp, Tcl_NewStringObj("callback result is too large", -1));
            status = TCL_ERROR;
        } else {
            Tcl_Obj *resultObj = SVToTclObj(aTHX_ result);
            Tcl_SetObjResult(interp, resultObj);
        }
    } else {
        Tcl_ResetResult(interp);
    }
    PUTBACK;
    FREETMPS;
    LEAVE;
    return status;
}

static SV *RegisterCallback(pTHX_ CV *cv) {
    char name[64];

    RequireInterp(aTHX);
    if (callbackCount == INT_MAX || callbackNextID == ULONG_MAX) {
        croak("too many Tk86 callbacks");
    }
    snprintf(name, sizeof(name), "::perlCallback%lu", callbackNextID++);

    Renew(callbackCVs, callbackCount + 1, CV *);
    Renew(callbackNames, callbackCount + 1, char *);
    callbackCVs[callbackCount] = cv;
    callbackNames[callbackCount] = savepv(name);
    SvREFCNT_inc(cv);
    if (Tcl_CreateObjCommand(tk86Interp, name, PerlCallbackCmd, (ClientData) cv,
                             NULL) == NULL) {
        SvREFCNT_dec(cv);
        Safefree(callbackNames[callbackCount]);
        callbackNames[callbackCount] = NULL;
        croak("cannot register Tk86 callback: %s", Tcl_GetStringResult(tk86Interp));
    }
    callbackCount++;
    return newSVpv(name, 0);
}

static int DeleteCallback(const char *name) {
    int i;

    if (tk86Interp == NULL) {
        return 0;
    }
    for (i = 0; i < callbackCount; i++) {
        if (strcmp(callbackNames[i], name) == 0) {
            int last = callbackCount - 1;
            Tcl_DeleteCommand(tk86Interp, name);
            SvREFCNT_dec(callbackCVs[i]);
            Safefree(callbackNames[i]);
            callbackCVs[i] = callbackCVs[last];
            callbackNames[i] = callbackNames[last];
            callbackCount = last;
            if (callbackCount == 0) {
                Safefree(callbackCVs);
                Safefree(callbackNames);
                callbackCVs = NULL;
                callbackNames = NULL;
            } else {
                Renew(callbackCVs, callbackCount, CV *);
                Renew(callbackNames, callbackCount, char *);
            }
            return 1;
        }
    }
    return 0;
}

static SV *EvalCommand(pTHX_ SV *command, SV **args, int first, int items,
                       int resultIsBinary) {
    int count = items - first + 1;
    Tcl_Obj **objv;
    Tcl_Obj *result;
    int code;
    int i;
    int binaryLength;
    SV *retval;

    RequireInterp(aTHX);
    CheckSVLength(aTHX_ command);
    for (i = first; i < items; i++) {
        CheckSVLength(aTHX_ args[i]);
    }
    objv = (Tcl_Obj **) ckalloc((size_t) count * sizeof(Tcl_Obj *));
    objv[0] = SVToTclObj(aTHX_ command);
    Tcl_IncrRefCount(objv[0]);
    for (i = first; i < items; i++) {
        objv[i - first + 1] = SVToTclObj(aTHX_ args[i]);
        Tcl_IncrRefCount(objv[i - first + 1]);
    }

    code = Tcl_EvalObjv(tk86Interp, count, objv, 0);
    result = Tcl_GetObjResult(tk86Interp);
    if (code != TCL_OK) {
        SV *error = TclObjToSV(aTHX_ result);
        for (i = 0; i < count; i++) {
            Tcl_DecrRefCount(objv[i]);
        }
        ckfree(objv);
        sv_2mortal(error);
        croak("Tcl command error: %s", SvPV_nolen(error));
    }
    if (resultIsBinary) {
        const unsigned char *bytes = Tcl_GetByteArrayFromObj(result, &binaryLength);
        retval = newSVpvn((const char *) bytes, binaryLength);
        SvUTF8_off(retval);
    } else {
        retval = TclObjToSV(aTHX_ result);
    }
    for (i = 0; i < count; i++) {
        Tcl_DecrRefCount(objv[i]);
    }
    ckfree(objv);
    return retval;
}

MODULE = Tk::Tk86 PACKAGE = Tk::Tk86

void
new()
CODE:
    if (tk86Interp != NULL) {
        croak("Tk::Tk86 interpreter is already initialized");
    }
    tk86Interp = Tcl_CreateInterp();
    if (tk86Interp == NULL || Tcl_Init(tk86Interp) != TCL_OK ||
        Tk_Init(tk86Interp) != TCL_OK || Tcl_InitStubs(tk86Interp, "8.6", 0) == NULL ||
        Tk_InitStubs(tk86Interp, "8.6", 0) == NULL) {
        SV *error = newSVpv(tk86Interp ? Tcl_GetStringResult(tk86Interp) : "no interp", 0);
        if (tk86Interp != NULL) {
            Tcl_DeleteInterp(tk86Interp);
            tk86Interp = NULL;
        }
        sv_2mortal(error);
        croak("Tcl/Tk 8.6 init failed: %s", SvPV_nolen(error));
    }
    XSRETURN_YES;

void
destroy()
CODE:
    if (tk86Interp != NULL) {
        int i;
        for (i = 0; i < callbackCount; i++) {
            Tcl_DeleteCommand(tk86Interp, callbackNames[i]);
            SvREFCNT_dec(callbackCVs[i]);
            Safefree(callbackNames[i]);
        }
        Safefree(callbackCVs);
        Safefree(callbackNames);
        callbackCVs = NULL;
        callbackNames = NULL;
        callbackCount = 0;
        callbackNextID = 0;
        Tcl_DeleteInterp(tk86Interp);
        tk86Interp = NULL;
    }
    XSRETURN_EMPTY;

SV *
eval(script)
    SV *script
CODE:
    {
        int code;
        int scriptLength;
        STRLEN length;
        char *value;
        Tcl_Obj *result;
        RequireInterp(aTHX);
        value = SvPVutf8(script, length);
        if (length > INT_MAX) {
            croak("Tcl script is too large");
        }
        scriptLength = (int) length;
        code = Tcl_EvalEx(tk86Interp, value, scriptLength, 0);
        result = Tcl_GetObjResult(tk86Interp);
        if (code != TCL_OK) {
            croak("Tcl error: %s", Tcl_GetString(result));
        }
        RETVAL = TclObjToSV(aTHX_ result);
    }
OUTPUT:
    RETVAL

SV *
invoke(command, ...)
    SV *command
CODE:
    RequireInterp(aTHX);
    RETVAL = EvalCommand(aTHX_ command, &ST(0), 1, items, 0);
OUTPUT:
    RETVAL

SV *
binaryInvoke(command, ...)
    SV *command
CODE:
    RequireInterp(aTHX);
    RETVAL = EvalCommand(aTHX_ command, &ST(0), 1, items, 1);
OUTPUT:
    RETVAL

SV *
call(cv, ...)
    CV *cv
CODE:
    {
        SV *command;
        RequireInterp(aTHX);
        command = RegisterCallback(aTHX_ cv);
        sv_2mortal(command);
        RETVAL = EvalCommand(aTHX_ command, &ST(0), 1, items, 0);
    }
OUTPUT:
    RETVAL

SV *
callback(cv)
    CV *cv
CODE:
    RequireInterp(aTHX);
    RETVAL = RegisterCallback(aTHX_ cv);
OUTPUT:
    RETVAL

int
callbackDelete(command)
    const char *command
CODE:
    RETVAL = DeleteCallback(command);
OUTPUT:
    RETVAL

SV *
list(...)
CODE:
    {
        Tcl_Obj **objv;
        Tcl_Obj *listObj;
        int i;
        int length = 0;
        const char *value;
        RequireInterp(aTHX);
        for (i = 0; i < items; i++) {
            CheckSVLength(aTHX_ ST(i));
        }
        objv = (Tcl_Obj **) ckalloc((size_t) (items ? items : 1) * sizeof(Tcl_Obj *));
        for (i = 0; i < items; i++) {
            objv[i] = SVToTclObj(aTHX_ ST(i));
            Tcl_IncrRefCount(objv[i]);
        }
        listObj = Tcl_NewListObj(items, objv);
        value = Tcl_GetStringFromObj(listObj, &length);
        RETVAL = TclStringToSV(aTHX_ value, length);
        for (i = 0; i < items; i++) {
            Tcl_DecrRefCount(objv[i]);
        }
        Tcl_DecrRefCount(listObj);
        ckfree(objv);
    }
OUTPUT:
    RETVAL

SV *
_split_list(value)
    SV *value
CODE:
    {
        Tcl_Obj *listObj;
        Tcl_Obj **objv;
        int objc = 0;
        int i;
        STRLEN length;
        char *string;
        AV *values;
        RequireInterp(aTHX);
        string = SvPVutf8(value, length);
        if (length > INT_MAX) {
            croak("Tcl list is too large");
        }
        listObj = Tcl_NewStringObj(string, (int) length);
        Tcl_IncrRefCount(listObj);
        if (Tcl_ListObjGetElements(tk86Interp, listObj, &objc, &objv) != TCL_OK) {
            SV *error = TclObjToSV(aTHX_ Tcl_GetObjResult(tk86Interp));
            Tcl_DecrRefCount(listObj);
            sv_2mortal(error);
            croak("invalid Tcl list: %s", SvPV_nolen(error));
        }
        values = newAV();
        av_extend(values, objc);
        for (i = 0; i < objc; i++) {
            av_push(values, TclObjToSV(aTHX_ objv[i]));
        }
        Tcl_DecrRefCount(listObj);
        RETVAL = newRV_noinc((SV *) values);
    }
OUTPUT:
    RETVAL

void
_main_loop()
CODE:
    RequireInterp(aTHX);
    Tk_MainLoop();
    XSRETURN_EMPTY;

BOOT:
    TkBackendClaim(aTHX_ "Tk86");

#define PERL_NO_GET_CONTEXT
#include <EXTERN.h>
#include <perl.h>
#include <XSUB.h>
#include <ctype.h>
#include <errno.h>
#include <jpeglib.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <tcl.h>
#include <tk.h>
#include "backendGuard.h"

#if BITS_IN_JSAMPLE != 8
#error "Tk86 requires an 8-bit libjpeg build"
#endif

typedef struct Tk86Callback {
    CV *cv;
    char *name;
    Tcl_Command token;
    int oneShot;
} Tk86Callback;

typedef struct Tk86FileHandler {
    int fd;
    int refs;
    int registered;
    Tk86Callback *callbacks[3];
} Tk86FileHandler;

static Tcl_Interp *tk86Interp;
static Tk86Callback **callbacks;
static int callbackCount;
static unsigned long callbackNextID;
static Tk86FileHandler **fileHandlers;
static int fileHandlerCount;
static SV **variableTraces;
static int variableTraceCount;
static int tk86EvalDepth;
static int tk86DestroyRequested;

typedef struct Tk86JpegError {
    struct jpeg_error_mgr pub;
    jmp_buf jump;
    char message[JMSG_LENGTH_MAX];
} Tk86JpegError;

typedef struct Tk86JpegDestination {
    struct jpeg_destination_mgr pub;
    unsigned char *data;
    size_t size;
    size_t capacity;
} Tk86JpegDestination;

typedef struct Tk86JpegSource {
    struct jpeg_source_mgr pub;
    const unsigned char *data;
    size_t length;
} Tk86JpegSource;

static void Tk86JpegErrorExit(j_common_ptr cinfo) {
    Tk86JpegError *error = (Tk86JpegError *) cinfo->err;
    (*cinfo->err->format_message) (cinfo, error->message);
    longjmp(error->jump, 1);
}

static void Tk86JpegOutputMessage(j_common_ptr cinfo) {
    Tk86JpegError *error = (Tk86JpegError *) cinfo->err;
    (*cinfo->err->format_message) (cinfo, error->message);
    return;
}

static void Tk86JpegFail(Tk86JpegError *error, const char *message) {
    snprintf(error->message, sizeof(error->message), "%s", message);
    longjmp(error->jump, 1);
    return;
}

static void Tk86JpegDestinationInit(j_compress_ptr cinfo) {
    Tk86JpegDestination *destination = (Tk86JpegDestination *) cinfo->dest;
    destination->size = 0;
    destination->capacity = 16384;
    destination->data = (unsigned char *) malloc(destination->capacity);
    if (destination->data == NULL) {
        Tk86JpegFail((Tk86JpegError *) cinfo->err,
                     "cannot allocate Tk86 JPEG output buffer");
    }
    destination->pub.next_output_byte = destination->data;
    destination->pub.free_in_buffer = destination->capacity;
    return;
}

static boolean Tk86JpegDestinationEmpty(j_compress_ptr cinfo) {
    Tk86JpegDestination *destination = (Tk86JpegDestination *) cinfo->dest;
    size_t used = destination->capacity - destination->pub.free_in_buffer;
    size_t capacity;
    unsigned char *data;

    destination->size = used;
    if (destination->capacity > SIZE_MAX / 2) {
        Tk86JpegFail((Tk86JpegError *) cinfo->err, "Tk86 JPEG output is too large");
    }
    capacity = destination->capacity * 2;
    data = (unsigned char *) realloc(destination->data, capacity);
    if (data == NULL) {
        Tk86JpegFail((Tk86JpegError *) cinfo->err,
                     "cannot grow Tk86 JPEG output buffer");
    }
    destination->data = data;
    destination->capacity = capacity;
    destination->pub.next_output_byte = destination->data + used;
    destination->pub.free_in_buffer = capacity - used;
    return TRUE;
}

static void Tk86JpegDestinationTerm(j_compress_ptr cinfo) {
    Tk86JpegDestination *destination = (Tk86JpegDestination *) cinfo->dest;
    destination->size = destination->capacity - destination->pub.free_in_buffer;
    return;
}

static void Tk86JpegSourceInit(j_decompress_ptr cinfo) {
    Tk86JpegSource *source = (Tk86JpegSource *) cinfo->src;
    source->pub.next_input_byte = source->data;
    source->pub.bytes_in_buffer = source->length;
    return;
}

static boolean Tk86JpegSourceFill(j_decompress_ptr cinfo) {
    static const unsigned char eoi[2] = { 0xff, JPEG_EOI };
    Tk86JpegSource *source = (Tk86JpegSource *) cinfo->src;
    source->pub.next_input_byte = eoi;
    source->pub.bytes_in_buffer = 2;
    return TRUE;
}

static void Tk86JpegSourceSkip(j_decompress_ptr cinfo, long bytes) {
    Tk86JpegSource *source = (Tk86JpegSource *) cinfo->src;
    if (bytes <= 0) {
        return;
    }
    if ((size_t) bytes > source->pub.bytes_in_buffer) {
        source->pub.bytes_in_buffer = 0;
    }
    else {
        source->pub.next_input_byte += bytes;
        source->pub.bytes_in_buffer -= (size_t) bytes;
    }
    return;
}

static void Tk86JpegSourceTerm(j_decompress_ptr cinfo) {
    (void) cinfo;
    return;
}

static int Tk86PpmSkipSpace(const unsigned char *data, size_t length, size_t *offset) {
    while (*offset < length) {
        if (isspace(data[*offset])) {
            (*offset)++;
        }
        else if (data[*offset] == '#') {
            while (*offset < length && data[*offset] != '\n' && data[*offset] != '\r') {
                (*offset)++;
            }
        }
        else {
            break;
        }
    }
    return *offset < length;
}

static int Tk86PpmNumber(const unsigned char *data, size_t length, size_t *offset,
                         unsigned long maximum, unsigned long *value) {
    unsigned long number = 0;
    if (!Tk86PpmSkipSpace(data, length, offset) || !isdigit(data[*offset])) {
        return 0;
    }
    while (*offset < length && isdigit(data[*offset])) {
        unsigned int digit = (unsigned int) (data[*offset] - '0');
        if (number > (maximum - digit) / 10) {
            return 0;
        }
        number = number * 10 + digit;
        (*offset)++;
    }
    if (*offset >= length || !isspace(data[*offset])) {
        return 0;
    }
    *value = number;
    return 1;
}

static int Tk86ParsePpm(const unsigned char *data, size_t length, JDIMENSION *width,
                        JDIMENSION *height, size_t *pixelOffset) {
    size_t offset = 0;
    unsigned long columns;
    unsigned long rows;
    unsigned long maximum;

    if (length < 3 || data[0] != 'P' || data[1] != '6' || !isspace(data[2])) {
        return 0;
    }
    offset = 2;
    if (!Tk86PpmNumber(data, length, &offset, ULONG_MAX, &columns) || columns == 0 ||
        !Tk86PpmNumber(data, length, &offset, ULONG_MAX, &rows) || rows == 0 ||
        !Tk86PpmNumber(data, length, &offset, 255, &maximum) || maximum != 255) {
        return 0;
    }
    offset++;
    if (columns > UINT_MAX || rows > UINT_MAX ||
        (size_t) columns > SIZE_MAX / 3 || (size_t) rows > SIZE_MAX / ((size_t) columns * 3) ||
        length - offset < (size_t) columns * (size_t) rows * 3) {
        return 0;
    }
    *width = (JDIMENSION) columns;
    *height = (JDIMENSION) rows;
    *pixelOffset = offset;
    return 1;
}

static SV *TclStringToSV(pTHX_ const char *value, int length) {
    SV *sv = newSVpvn(value, length);
    if (is_utf8_string((const U8 *) value, (STRLEN) length)) {
        SvUTF8_on(sv);
    }
    return sv;
}

static SV *TclObjToSV(pTHX_ Tcl_Obj *obj) {
    const Tcl_ObjType *byteType = Tcl_GetObjType("bytearray");
    int length = 0;
    if (byteType != NULL && obj->typePtr == byteType) {
        const unsigned char *bytes = Tcl_GetByteArrayFromObj(obj, &length);
        return newSVpvn((const char *) bytes, length);
    }
    {
        const char *value = Tcl_GetStringFromObj(obj, &length);
        return TclStringToSV(aTHX_ value, length);
    }
}

static int TclObjIsList(Tcl_Obj *obj) {
    return obj != NULL && obj->typePtr != NULL && obj->typePtr->name != NULL &&
        strcmp(obj->typePtr->name, "list") == 0;
}

static SV *TclObjToListSV(pTHX_ Tcl_Obj *obj, int depth) {
    if (depth > 0 && TclObjIsList(obj)) {
        int objc = 0;
        Tcl_Obj **objv = NULL;
        if (Tcl_ListObjGetElements(tk86Interp, obj, &objc, &objv) == TCL_OK) {
            AV *av = newAV();
            int i;
            if (objc > 0) {
                av_extend(av, objc - 1);
            }
            for (i = 0; i < objc; i++) {
                av_push(av, TclObjToListSV(aTHX_ objv[i], depth - 1));
            }
            return newRV_noinc((SV *) av);
        }
    }
    return TclObjToSV(aTHX_ obj);
}


static int IsBinarySV(SV *sv) {
    return sv_isobject(sv) && SvROK(sv) &&
        sv_derived_from(sv, "Tk86::Binary");
}

static int SVFitsTclLength(pTHX_ SV *sv) {
    SV *value = IsBinarySV(sv) ? SvRV(sv) : sv;
    STRLEN length;

    if (!SvOK(value)) {
        return 1;
    }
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
    SV *valueSV = IsBinarySV(sv) ? SvRV(sv) : sv;

    if (!SvOK(valueSV)) {
        return Tcl_NewStringObj("", 0);
    }
    if (IsBinarySV(sv)) {
        value = SvPV(valueSV, length);
        return Tcl_NewByteArrayObj((const unsigned char *) value, (int) length);
    }
    value = SvPV(sv, length);
    if (!is_utf8_string((const U8 *) value, length)) {
        return Tcl_NewByteArrayObj((const unsigned char *) value, (int) length);
    }
    if (SvUTF8(sv)) {
        return Tcl_NewStringObj(value, (int) length);
    }
    value = SvPVutf8(sv, length);
    return Tcl_NewStringObj(value, (int) length);
}

static Tcl_Obj *SVToTclObjDeep(pTHX_ SV *sv, int depth);

static Tcl_Obj *PerlArrayToTcl(pTHX_ SV *sv, int depth) {
    AV *array = (AV *) SvRV(sv);
    SSize_t count = av_count(array);
    Tcl_Obj **objects;
    Tcl_Obj *list;
    SSize_t i;

    if (count > INT_MAX) {
        croak("Perl array is too large for Tcl");
    }
    objects = (Tcl_Obj **) ckalloc((size_t) (count ? count : 1) * sizeof(Tcl_Obj *));
    for (i = 0; i < count; i++) {
        SV **item = av_fetch(array, i, 0);
        objects[i] = item ? SVToTclObjDeep(aTHX_ *item, depth + 1)
                          : Tcl_NewStringObj("", 0);
        Tcl_IncrRefCount(objects[i]);
    }
    list = Tcl_NewListObj((int) count, objects);
    for (i = 0; i < count; i++) {
        Tcl_DecrRefCount(objects[i]);
    }
    ckfree(objects);
    return list;
}

static int CompareHashEntries(const void *left, const void *right) {
    const HE *a = *(HE * const *) left;
    const HE *b = *(HE * const *) right;
    return strcmp(HeKEY(a), HeKEY(b));
}

static Tcl_Obj *PerlHashToTcl(pTHX_ SV *sv, int depth) {
    HV *hash = (HV *) SvRV(sv);
    Tcl_Obj *dict = Tcl_NewDictObj();
    STRLEN count = HvUSEDKEYS(hash);
    HE **entries;
    STRLEN i;

    if (count > (STRLEN) INT_MAX) {
        Tcl_DecrRefCount(dict);
        croak("Perl hash is too large for Tcl");
    }
    entries = (HE **) ckalloc((size_t) (count ? count : 1) * sizeof(HE *));
    hv_iterinit(hash);
    for (i = 0; i < count; i++) {
        entries[i] = hv_iternext(hash);
    }
    qsort(entries, count, sizeof(HE *), CompareHashEntries);
    for (i = 0; i < count; i++) {
        HE *entry = entries[i];
        Tcl_Obj *key = Tcl_NewStringObj(HeKEY(entry), HeKLEN(entry));
        Tcl_Obj *value = SVToTclObjDeep(aTHX_ HeVAL(entry), depth + 1);
        int code;
        Tcl_IncrRefCount(key);
        Tcl_IncrRefCount(value);
        code = Tcl_DictObjPut(tk86Interp, dict, key, value);
        Tcl_DecrRefCount(key);
        Tcl_DecrRefCount(value);
        if (code != TCL_OK) {
            ckfree(entries);
            Tcl_DecrRefCount(dict);
            croak("cannot build Tcl dictionary: %s", Tcl_GetStringResult(tk86Interp));
        }
    }
    ckfree(entries);
    return dict;
}

static Tcl_Obj *SVToTclObjDeep(pTHX_ SV *sv, int depth) {
    SV *value;

    if (depth > 64) {
        croak("Perl data structure nesting is too deep");
    }
    if (!SvROK(sv) || IsBinarySV(sv) || sv_isobject(sv)) {
        return SVToTclObj(aTHX_ sv);
    }
    value = SvRV(sv);
    if (SvTYPE(value) == SVt_PVAV) {
        return PerlArrayToTcl(aTHX_ sv, depth);
    }
    if (SvTYPE(value) == SVt_PVHV) {
        return PerlHashToTcl(aTHX_ sv, depth);
    }
    if (SvTYPE(value) == SVt_IV || SvTYPE(value) == SVt_NV ||
        SvTYPE(value) == SVt_PV || SvTYPE(value) == SVt_PVIV ||
        SvTYPE(value) == SVt_PVNV || SvTYPE(value) == SVt_PVMG) {
        return SVToTclObjDeep(aTHX_ value, depth + 1);
    }
    return SVToTclObj(aTHX_ sv);
}

static SV *TclObjToPerlDeep(pTHX_ Tcl_Obj *obj, int depth) {
    const Tcl_ObjType *type;
    const Tcl_ObjType *dictType;
    const Tcl_ObjType *listType;

    if (depth > 64) {
        croak("Tcl data structure nesting is too deep");
    }
    type = obj->typePtr;
    dictType = Tcl_GetObjType("dict");
    listType = Tcl_GetObjType("list");
    if (dictType != NULL && type == dictType) {
        HV *hash = newHV();
        Tcl_DictSearch search;
        Tcl_Obj *keyObj;
        Tcl_Obj *valueObj;
        int done;

        Tcl_DictObjFirst(tk86Interp, obj, &search, &keyObj, &valueObj, &done);
        while (!done) {
            SV *key = TclObjToSV(aTHX_ keyObj);
            STRLEN length;
            char *bytes = SvPV(key, length);
            SV *value = TclObjToPerlDeep(aTHX_ valueObj, depth + 1);
            hv_store(hash, bytes, length, value, 0);
            SvREFCNT_dec(key);
            Tcl_DictObjNext(&search, &keyObj, &valueObj, &done);
        }
        return newRV_noinc((SV *) hash);
    }
    if (listType != NULL && type == listType) {
        Tcl_Obj **objects;
        int count;
        int i;
        AV *array;

        if (Tcl_ListObjGetElements(tk86Interp, obj, &count, &objects) != TCL_OK) {
            croak("invalid Tcl list: %s", Tcl_GetStringResult(tk86Interp));
        }
        array = newAV();
        av_extend(array, count);
        for (i = 0; i < count; i++) {
            av_push(array, TclObjToPerlDeep(aTHX_ objects[i], depth + 1));
        }
        return newRV_noinc((SV *) array);
    }
    return TclObjToSV(aTHX_ obj);
}

static char *PerlVariableTrace(ClientData clientData, Tcl_Interp *interp,
                               const char *name1, const char *name2, int flags) {
    dTHX;
    SV *target = (SV *) clientData;
    dSP;
    int count;
    char *error = NULL;

    if (flags & (TCL_TRACE_UNSETS | TCL_TRACE_DESTROYED)) {
        int traceFlags = TCL_TRACE_WRITES | TCL_TRACE_UNSETS | TCL_GLOBAL_ONLY;
        if (flags & TCL_INTERP_DESTROYED) {
            return NULL;
        }
        if (Tcl_TraceVar2(interp, name1, name2, traceFlags, PerlVariableTrace,
                          clientData) != TCL_OK) {
            return "cannot restore Tk86 variable trace";
        }
        return NULL;
    }

    ENTER;
    SAVETMPS;
    PUSHMARK(sp);
    XPUSHs(target);
    {
        Tcl_Obj *value = Tcl_GetVar2Ex(interp, name1, name2, TCL_GLOBAL_ONLY);
        XPUSHs(sv_2mortal(value ? TclObjToPerlDeep(aTHX_ value, 0) : newSV(0)));
    }
    PUTBACK;
    count = call_method("_store_from_tcl", G_SCALAR | G_EVAL);
    SPAGAIN;
    if (SvTRUE(ERRSV)) {
        error = "Perl variable trace callback failed";
    } else if (count > 0) {
        (void) POPs;
    }
    PUTBACK;
    FREETMPS;
    LEAVE;
    return error;
}

static void TrackVariableTrace(SV *target) {
    Renew(variableTraces, variableTraceCount + 1, SV *);
    variableTraces[variableTraceCount++] = target;
    SvREFCNT_inc(target);
}

static void UntrackVariableTrace(SV *target) {
    int i;

    for (i = 0; i < variableTraceCount; i++) {
        if (variableTraces[i] == target) {
            int last = --variableTraceCount;
            SvREFCNT_dec(target);
            if (i != last) {
                variableTraces[i] = variableTraces[last];
            }
            if (variableTraceCount == 0) {
                Safefree(variableTraces);
                variableTraces = NULL;
            } else {
                Renew(variableTraces, variableTraceCount, SV *);
            }
            return;
        }
    }
}

static void RequireInterp(pTHX_) {
    if (tk86Interp == NULL) {
        croak("Tk86 interpreter is not initialized");
    }
}

static int DeleteCallback(const char *name);
static void PerlCallbackDeleteProc(ClientData clientData);
static void CancelAllFileHandlers(void);


/* ------------------------------------------------------------------ */
/* Minimal XDND drop target support                                    */
/* ------------------------------------------------------------------ */

typedef struct Tk86XdndTarget {
    Window window;
    SV *callback;
    Window source;
    long drop_x;
    long drop_y;
} Tk86XdndTarget;

static Tk86XdndTarget **xdndTargets = NULL;
static int xdndTargetCount = 0;
static int xdndHandlerInstalled = 0;
static Display *xdndDisplay = NULL;
static Atom xdndAwareAtom = None;
static Atom xdndEnterAtom = None;
static Atom xdndLeaveAtom = None;
static Atom xdndPositionAtom = None;
static Atom xdndStatusAtom = None;
static Atom xdndDropAtom = None;
static Atom xdndFinishedAtom = None;
static Atom xdndSelectionAtom = None;
static Atom xdndActionCopyAtom = None;
static Atom xdndTypeListAtom = None;
static Atom xdndUtf8Atom = None;
static Atom xdndTextPropertyAtom = None;
static Atom xdndTargetsAtom = None;

typedef struct Tk86XdndSource {
    Window window;
    Window target;
    int active;
    SV *text;
} Tk86XdndSource;

static Tk86XdndSource xdndSource = { None, None, 0, NULL };

static int XdndGenericHandler(ClientData clientData, XEvent *eventPtr);
static Window XdndWidgetWindow(pTHX_ SV *path);
extern Time TkCurrentTime(Display *display);

static void XdndCleanup(void) {
    int index;
    dTHX;
    for (index = 0; index < xdndTargetCount; index++) {
        Tk86XdndTarget *target = xdndTargets[index];
        SvREFCNT_dec(target->callback);
        Safefree(target);
    }
    Safefree(xdndTargets);
    xdndTargets = NULL;
    xdndTargetCount = 0;
    if (xdndHandlerInstalled) {
        Tk_DeleteGenericHandler(XdndGenericHandler, NULL);
        xdndHandlerInstalled = 0;
    }
    xdndDisplay = NULL;
    xdndAwareAtom = None;
    xdndEnterAtom = None;
    xdndLeaveAtom = None;
    xdndPositionAtom = None;
    xdndStatusAtom = None;
    xdndDropAtom = None;
    xdndFinishedAtom = None;
    xdndSelectionAtom = None;
    xdndActionCopyAtom = None;
    xdndTypeListAtom = None;
    xdndUtf8Atom = None;
    xdndTextPropertyAtom = None;
    xdndTargetsAtom = None;
    if (xdndSource.text != NULL) {
        SvREFCNT_dec(xdndSource.text);
        xdndSource.text = NULL;
    }
    xdndSource.window = None;
    xdndSource.target = None;
    xdndSource.active = 0;
    return;
}

static void XdndInit(Display *display) {
    if (xdndDisplay == display && xdndAwareAtom != None) {
        return;
    }
    xdndDisplay = display;
    xdndAwareAtom = XInternAtom(display, "XdndAware", False);
    xdndEnterAtom = XInternAtom(display, "XdndEnter", False);
    xdndLeaveAtom = XInternAtom(display, "XdndLeave", False);
    xdndPositionAtom = XInternAtom(display, "XdndPosition", False);
    xdndStatusAtom = XInternAtom(display, "XdndStatus", False);
    xdndDropAtom = XInternAtom(display, "XdndDrop", False);
    xdndFinishedAtom = XInternAtom(display, "XdndFinished", False);
    xdndSelectionAtom = XInternAtom(display, "XdndSelection", False);
    xdndActionCopyAtom = XInternAtom(display, "XdndActionCopy", False);
    xdndTypeListAtom = XInternAtom(display, "XdndTypeList", False);
    xdndUtf8Atom = XInternAtom(display, "UTF8_STRING", False);
    xdndTextPropertyAtom = XInternAtom(display, "Tk86XdndText", False);
    xdndTargetsAtom = XInternAtom(display, "TARGETS", False);
    if (!xdndHandlerInstalled) {
        Tk_CreateGenericHandler(XdndGenericHandler, NULL);
        xdndHandlerInstalled = 1;
    }
    return;
}

static Tk86XdndTarget *XdndFindTarget(Window window) {
    int index;
    for (index = 0; index < xdndTargetCount; index++) {
        if (xdndTargets[index]->window == window) {
            return xdndTargets[index];
        }
    }
    return NULL;
}

static void XdndSendStatus(Display *display, Window target, Window source,
                           int accept) {
    XEvent event;
    XWindowAttributes attributes;
    long width = 0;
    long height = 0;
    if (XGetWindowAttributes(display, target, &attributes) != 0) {
        width = attributes.width;
        height = attributes.height;
    }
    memset(&event, 0, sizeof(event));
    event.xclient.type = ClientMessage;
    event.xclient.window = source;
    event.xclient.message_type = xdndStatusAtom;
    event.xclient.format = 32;
    event.xclient.data.l[0] = (long) target;
    event.xclient.data.l[1] = accept ? 1 : 0;
    event.xclient.data.l[2] = 0;
    event.xclient.data.l[3] = (width & 0xFFFF) | ((height & 0xFFFF) << 16);
    event.xclient.data.l[4] = (long) xdndActionCopyAtom;
    XSendEvent(display, source, False, NoEventMask, &event);
    XFlush(display);
    return;
}

static void XdndSendFinished(Display *display, Window target, Window source,
                             int success) {
    XEvent event;
    memset(&event, 0, sizeof(event));
    event.xclient.type = ClientMessage;
    event.xclient.window = source;
    event.xclient.message_type = xdndFinishedAtom;
    event.xclient.format = 32;
    event.xclient.data.l[0] = (long) target;
    event.xclient.data.l[1] = success ? 1 : 0;
    event.xclient.data.l[4] = (long) xdndActionCopyAtom;
    XSendEvent(display, source, False, NoEventMask, &event);
    XFlush(display);
    return;
}


static void XdndSendMessage(Display *display, Window target, Atom type,
                            long l0, long l1, long l2, long l3, long l4) {
    XEvent event;
    memset(&event, 0, sizeof(event));
    event.xclient.type = ClientMessage;
    event.xclient.window = target;
    event.xclient.message_type = type;
    event.xclient.format = 32;
    event.xclient.data.l[0] = l0;
    event.xclient.data.l[1] = l1;
    event.xclient.data.l[2] = l2;
    event.xclient.data.l[3] = l3;
    event.xclient.data.l[4] = l4;
    XSendEvent(display, target, False, NoEventMask, &event);
    XFlush(display);
    return;
}

static int XdndIsAware(Display *display, Window window) {
    Atom actualType = None;
    int actualFormat = 0;
    unsigned long itemCount = 0;
    unsigned long bytesAfter = 0;
    unsigned char *property = NULL;
    int aware = 0;
    if (XGetWindowProperty(display, window, xdndAwareAtom, 0, 1, False,
                           AnyPropertyType, &actualType, &actualFormat,
                           &itemCount, &bytesAfter, &property) == Success
        && property != NULL) {
        aware = 1;
        XFree(property);
    }
    return aware;
}

static Window XdndFindTargetAt(Display *display, int root_x, int root_y) {
    Window root = RootWindow(display, DefaultScreen(display));
    Window current = root;
    Window found = None;
    int depth;
    for (depth = 0; depth < 64; depth++) {
        Window root_return = None;
        Window parent_return = None;
        Window *children = NULL;
        unsigned int childCount = 0;
        Window next = None;
        int index;
        if (!XQueryTree(display, current, &root_return, &parent_return,
                        &children, &childCount)) {
            break;
        }
        for (index = (int) childCount - 1; index >= 0; index--) {
            int child_x = 0;
            int child_y = 0;
            Window child_return = None;
            XWindowAttributes attributes;
            if (!XTranslateCoordinates(display, root, children[index], root_x,
                                       root_y, &child_x, &child_y,
                                       &child_return)) {
                continue;
            }
            if (!XGetWindowAttributes(display, children[index], &attributes)) {
                continue;
            }
            if (child_x >= 0 && child_y >= 0 && child_x < attributes.width
                && child_y < attributes.height) {
                next = children[index];
                if (XdndIsAware(display, next)) {
                    found = next;
                }
                break;
            }
        }
        if (children != NULL) {
            XFree(children);
        }
        if (next == None) {
            break;
        }
        current = next;
    }
    return found;
}


static int XdndSourceStart(pTHX_ SV *path, SV *text, long root_x, long root_y) {
    Window window = XdndWidgetWindow(aTHX_ path);
    Tk_Window tkwin = Tk_NameToWindow(tk86Interp, SvPV_nolen(path),
                                      Tk_MainWindow(tk86Interp));
    Display *display = Tk_Display(tkwin);
    Window target;
    XdndInit(display);
    target = XdndFindTargetAt(display, (int) root_x, (int) root_y);
    if (xdndSource.text != NULL) {
        SvREFCNT_dec(xdndSource.text);
    }
    SvREFCNT_inc(text);
    xdndSource.text = text;
    xdndSource.window = window;
    xdndSource.target = target;
    xdndSource.active = target != None ? 1 : 0;
    if (target == None) {
        return 0;
    }
    {
        Time timestamp = TkCurrentTime(display);
        XdndSendMessage(display, target, xdndEnterAtom, (long) window,
                        (long) (5 << 24), (long) xdndUtf8Atom, 0, 0);
        XdndSendMessage(display, target, xdndPositionAtom, (long) window, 0,
                        (root_x & 0xFFFF) | ((root_y & 0xFFFF) << 16),
                        (long) timestamp, (long) xdndActionCopyAtom);
    }
    return 1;
}

static int XdndSourceMotion(pTHX_ SV *path, long root_x, long root_y) {
    Window window;
    Tk_Window tkwin;
    Display *display;
    Window target;
    if (!xdndSource.active) {
        return 0;
    }
    window = XdndWidgetWindow(aTHX_ path);
    tkwin = Tk_NameToWindow(tk86Interp, SvPV_nolen(path),
                            Tk_MainWindow(tk86Interp));
    display = Tk_Display(tkwin);
    if (window != xdndSource.window) {
        return 0;
    }
    target = XdndFindTargetAt(display, (int) root_x, (int) root_y);
    if (target != xdndSource.target) {
        if (xdndSource.target != None) {
            XdndSendMessage(display, xdndSource.target, xdndLeaveAtom,
                            (long) window, 0, 0, 0, 0);
        }
        xdndSource.target = target;
        if (target == None) {
            xdndSource.active = 0;
            return 0;
        }
        XdndSendMessage(display, target, xdndEnterAtom, (long) window,
                        (long) (5 << 24), (long) xdndUtf8Atom, 0, 0);
    }
    XdndSendMessage(display, target, xdndPositionAtom, (long) window, 0,
                    (root_x & 0xFFFF) | ((root_y & 0xFFFF) << 16),
                    (long) TkCurrentTime(display), (long) xdndActionCopyAtom);
    return 1;
}

static int XdndSourceDrop(pTHX_ SV *path) {
    Tk_Window tkwin;
    Display *display;
    Window window;
    if (!xdndSource.active || xdndSource.target == None) {
        return 0;
    }
    window = XdndWidgetWindow(aTHX_ path);
    tkwin = Tk_NameToWindow(tk86Interp, SvPV_nolen(path),
                            Tk_MainWindow(tk86Interp));
    display = Tk_Display(tkwin);
    if (window != xdndSource.window) {
        return 0;
    }
    XdndSendMessage(display, xdndSource.target, xdndDropAtom, (long) window,
                    0, (long) TkCurrentTime(display), 0, 0);
    return 1;
}

static void XdndSourceCancel(pTHX_ SV *path) {
    Tk_Window tkwin;
    Display *display;
    Window window;
    if (!xdndSource.active) {
        return;
    }
    window = XdndWidgetWindow(aTHX_ path);
    tkwin = Tk_NameToWindow(tk86Interp, SvPV_nolen(path),
                            Tk_MainWindow(tk86Interp));
    display = Tk_Display(tkwin);
    if (xdndSource.target != None) {
        XdndSendMessage(display, xdndSource.target, xdndLeaveAtom,
                        (long) window, 0, 0, 0, 0);
    }
    xdndSource.target = None;
    xdndSource.active = 0;
    return;
}

static void XdndRunCallback(Tk86XdndTarget *target, SV *text) {
    dTHX;
    dSP;
    ENTER;
    SAVETMPS;
    PUSHMARK(SP);
    XPUSHs(sv_2mortal(text));
    XPUSHs(sv_2mortal(newSViv((IV) target->drop_x)));
    XPUSHs(sv_2mortal(newSViv((IV) target->drop_y)));
    PUTBACK;
    call_sv(target->callback, G_DISCARD | G_EVAL);
    if (SvTRUE(ERRSV)) {
        warn("Tk86 XDND callback failed: %s", SvPV_nolen(ERRSV));
    }
    FREETMPS;
    LEAVE;
    return;
}

static void XdndHandleSelectionNotify(Display *display, XSelectionEvent *event) {
    Tk86XdndTarget *target = XdndFindTarget(event->requestor);
    Window source;
    Atom actualType = None;
    int actualFormat = 0;
    unsigned long itemCount = 0;
    unsigned long bytesAfter = 0;
    unsigned char *property = NULL;
    SV *text;
    if (target == NULL) {
        return;
    }
    source = target->source;
    target->source = None;
    if (event->property == None) {
        if (source != None) {
            XdndSendFinished(display, target->window, source, 0);
        }
        text = newSV(0);
        XdndRunCallback(target, text);
        return;
    }
    if (XGetWindowProperty(display, target->window, event->property, 0,
                           0x1FFFFFFF, True, AnyPropertyType, &actualType,
                           &actualFormat, &itemCount, &bytesAfter,
                           &property) != Success) {
        property = NULL;
    }
    if (property != NULL && actualFormat == 8) {
        text = newSVpvn((char *) property, (STRLEN) itemCount);
    } else {
        text = newSV(0);
    }
    if (property != NULL) {
        XFree(property);
    }
    if (source != None) {
        XdndSendFinished(display, target->window, source, 1);
    }
    XdndRunCallback(target, text);
    return;
}



static int XdndGenericHandler(ClientData clientData, XEvent *eventPtr) {
    dTHX;
    Tk86XdndTarget *target;
    (void) clientData;
    if (xdndDisplay == NULL) {
        return 0;
    }
    if (eventPtr->type == SelectionNotify
        && eventPtr->xselection.selection == xdndSelectionAtom) {
        Tk86XdndTarget *notifyTarget =
            XdndFindTarget(eventPtr->xselection.requestor);
        if (notifyTarget != NULL) {
            XdndHandleSelectionNotify(xdndDisplay, &eventPtr->xselection);
            return 1;
        }
    }
    if (eventPtr->type != ClientMessage) {
        return 0;
    }
    if (eventPtr->xclient.message_type == xdndStatusAtom) {
        if (xdndSource.active && xdndSource.window == eventPtr->xclient.window) {
            /* Accept flag is informational for this minimal source. */
        }
        return 1;
    }
    if (eventPtr->xclient.message_type == xdndFinishedAtom) {
        if (xdndSource.window == eventPtr->xclient.window) {
            xdndSource.target = None;
            xdndSource.active = 0;
        }
        return 1;
    }
    target = XdndFindTarget(eventPtr->xclient.window);
    if (target == NULL) {
        return 1;
    }
    if (eventPtr->xclient.message_type == xdndEnterAtom) {
        target->source = (Window) eventPtr->xclient.data.l[0];
        return 1;
    }
    if (eventPtr->xclient.message_type == xdndPositionAtom) {
        long packed = eventPtr->xclient.data.l[2];
        if (target->source == None) {
            target->source = (Window) eventPtr->xclient.data.l[0];
        }
        target->drop_x = packed & 0xFFFF;
        target->drop_y = (packed >> 16) & 0xFFFF;
        if (target->drop_x & 0x8000) {
            target->drop_x -= 0x10000;
        }
        if (target->drop_y & 0x8000) {
            target->drop_y -= 0x10000;
        }
        XdndSendStatus(xdndDisplay, target->window, target->source, 1);
        return 1;
    }
    if (eventPtr->xclient.message_type == xdndLeaveAtom) {
        target->source = None;
        return 1;
    }
    if (eventPtr->xclient.message_type == xdndDropAtom) {
        Time timestamp = (Time) eventPtr->xclient.data.l[2];
        target->source = (Window) eventPtr->xclient.data.l[0];
        XConvertSelection(xdndDisplay, xdndSelectionAtom, xdndUtf8Atom,
                          xdndTextPropertyAtom, target->window, timestamp);
        XFlush(xdndDisplay);
        return 1;
    }
    return 0;
}

static Window XdndWidgetWindow(pTHX_ SV *path) {
    Tk_Window tkwin;
    const char *name;
    RequireInterp(aTHX);
    name = SvPV_nolen(path);
    tkwin = Tk_NameToWindow(tk86Interp, name, Tk_MainWindow(tk86Interp));
    if (tkwin == NULL) {
        croak("unknown Tk86 widget path: %s", name);
    }
    if (Tk_WindowId(tkwin) == None) {
        Tk_MakeWindowExist(tkwin);
    }
    if (Tk_WindowId(tkwin) == None) {
        croak("Tk86 widget has no X window: %s", name);
    }
    return Tk_WindowId(tkwin);
}

static void XdndRegister(pTHX_ SV *path, SV *callback) {
    Tk_Window tkwin;
    Display *display;
    Window window;
    Tk86XdndTarget *target;
    Atom version = 5;
    int index;
    if (!SvROK(callback) || SvTYPE(SvRV(callback)) != SVt_PVCV) {
        croak("Tk86 XDND callback must be a code reference");
    }
    window = XdndWidgetWindow(aTHX_ path);
    tkwin = Tk_NameToWindow(tk86Interp, SvPV_nolen(path),
                            Tk_MainWindow(tk86Interp));
    display = Tk_Display(tkwin);
    XdndInit(display);
    target = XdndFindTarget(window);
    if (target == NULL) {
        Renew(xdndTargets, xdndTargetCount + 1, Tk86XdndTarget *);
        target = (Tk86XdndTarget *) safemalloc(sizeof(Tk86XdndTarget));
        target->window = window;
        target->callback = NULL;
        target->source = None;
        target->drop_x = 0;
        target->drop_y = 0;
        xdndTargets[xdndTargetCount++] = target;
    } else {
        SvREFCNT_dec(target->callback);
        target->source = None;
    }
    SvREFCNT_inc(callback);
    target->callback = callback;
    XChangeProperty(display, window, xdndAwareAtom, XA_ATOM, 32,
                    PropModeReplace, (unsigned char *) &version, 1);
    XFlush(display);
    (void) index;
    return;
}

static void XdndUnregister(pTHX_ SV *path) {
    Window window = XdndWidgetWindow(aTHX_ path);
    int index;
    for (index = 0; index < xdndTargetCount; index++) {
        Tk86XdndTarget *target = xdndTargets[index];
        if (target->window == window) {
            if (xdndDisplay != NULL) {
                XDeleteProperty(xdndDisplay, window, xdndAwareAtom);
                XFlush(xdndDisplay);
            }
            SvREFCNT_dec(target->callback);
            Safefree(target);
            xdndTargets[index] = xdndTargets[--xdndTargetCount];
            return;
        }
    }
    return;
}

static void XdndSendTestMessage(pTHX_ SV *path, SV *message, SV *source_path,
                                long timestamp, long x, long y) {
    Tk_Window tkwin;
    Display *display;
    Window window;
    Window source;
    XEvent event;
    const char *type;
    window = XdndWidgetWindow(aTHX_ path);
    source = XdndWidgetWindow(aTHX_ source_path);
    tkwin = Tk_NameToWindow(tk86Interp, SvPV_nolen(path),
                            Tk_MainWindow(tk86Interp));
    display = Tk_Display(tkwin);
    XdndInit(display);
    type = SvPV_nolen(message);
    memset(&event, 0, sizeof(event));
    event.xclient.type = ClientMessage;
    event.xclient.window = window;
    event.xclient.format = 32;
    if (strcmp(type, "XdndEnter") == 0) {
        event.xclient.message_type = xdndEnterAtom;
        event.xclient.data.l[0] = (long) source;
        event.xclient.data.l[1] = (long) (5 << 24);
        event.xclient.data.l[2] = (long) xdndUtf8Atom;
    } else if (strcmp(type, "XdndPosition") == 0) {
        event.xclient.message_type = xdndPositionAtom;
        event.xclient.data.l[0] = (long) source;
        event.xclient.data.l[1] = 0;
        event.xclient.data.l[2] = (x & 0xFFFF) | ((y & 0xFFFF) << 16);
        event.xclient.data.l[3] = timestamp;
        event.xclient.data.l[4] = (long) xdndActionCopyAtom;
    } else if (strcmp(type, "XdndDrop") == 0) {
        event.xclient.message_type = xdndDropAtom;
        event.xclient.data.l[0] = (long) source;
        event.xclient.data.l[1] = 0;
        event.xclient.data.l[2] = timestamp;
    } else if (strcmp(type, "XdndLeave") == 0) {
        event.xclient.message_type = xdndLeaveAtom;
        event.xclient.data.l[0] = (long) source;
    } else {
        croak("unknown Tk86 XDND test message: %s", type);
    }
    XSendEvent(display, window, False, NoEventMask, &event);
    XFlush(display);
    return;
}

static void DeleteInterpNow(void) {
    int i;

    if (tk86Interp == NULL) {
        tk86DestroyRequested = 0;
        return;
    }
    CancelAllFileHandlers();
    XdndCleanup();
    while (callbackCount > 0) {
        int before = callbackCount;
        Tk86Callback *entry = callbacks[callbackCount - 1];
        Tcl_DeleteCommandFromToken(tk86Interp, entry->token);
        if (callbackCount == before) {
            callbackCount--;
            SvREFCNT_dec(entry->cv);
            Safefree(entry->name);
            Safefree(entry);
            if (callbackCount == 0) {
                Safefree(callbacks);
                callbacks = NULL;
            }
        }
    }
    Safefree(callbacks);
    callbacks = NULL;
    for (i = 0; i < variableTraceCount; i++) {
        SvREFCNT_dec(variableTraces[i]);
    }
    Safefree(variableTraces);
    variableTraces = NULL;
    variableTraceCount = 0;
    Tcl_DeleteInterp(tk86Interp);
    tk86Interp = NULL;
    tk86EvalDepth = 0;
    tk86DestroyRequested = 0;
}

static void FinishDeferredDestroy(void) {
    if (tk86DestroyRequested && tk86EvalDepth == 0) {
        DeleteInterpNow();
    }
}

static int PerlCallbackCmd(ClientData clientData, Tcl_Interp *interp, int objc,
                           Tcl_Obj *CONST objv[]) {
    dTHX;
    Tk86Callback *entry = (Tk86Callback *) clientData;
    CV *cv = entry->cv;
    char name[64];
    int oneShot = entry->oneShot;
    dSP;
    int i;
    int count;
    int status = TCL_OK;

    snprintf(name, sizeof(name), "%s", entry->name);
    SvREFCNT_inc(cv);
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
    SvREFCNT_dec(cv);
    if (oneShot) {
        DeleteCallback(name);
    }
    return status;
}

static void PerlCallbackDeleteProc(ClientData clientData) {
    dTHX;
    Tk86Callback *entry = (Tk86Callback *) clientData;
    int i;

    for (i = 0; i < callbackCount; i++) {
        if (callbacks[i] == entry) {
            int last = --callbackCount;
            if (i != last) {
                callbacks[i] = callbacks[last];
            }
            if (callbackCount == 0) {
                Safefree(callbacks);
                callbacks = NULL;
            } else {
                Renew(callbacks, callbackCount, Tk86Callback *);
            }
            break;
        }
    }
    SvREFCNT_dec(entry->cv);
    Safefree(entry->name);
    Safefree(entry);
}

static SV *RegisterCallback(pTHX_ CV *cv, int oneShot) {
    char name[64];
    Tk86Callback *entry;

    RequireInterp(aTHX);
    if (callbackCount == INT_MAX || callbackNextID == ULONG_MAX) {
        croak("too many Tk86 callbacks");
    }
    snprintf(name, sizeof(name), "::perlCallback%lu", callbackNextID++);

    Newx(entry, 1, Tk86Callback);
    entry->cv = cv;
    entry->name = savepv(name);
    entry->token = NULL;
    entry->oneShot = oneShot;
    SvREFCNT_inc(cv);
    Renew(callbacks, callbackCount + 1, Tk86Callback *);
    callbacks[callbackCount] = entry;
    entry->token = Tcl_CreateObjCommand(tk86Interp, name, PerlCallbackCmd,
                                        (ClientData) entry, PerlCallbackDeleteProc);
    if (entry->token == NULL) {
        SvREFCNT_dec(cv);
        Safefree(entry->name);
        Safefree(entry);
        callbacks[callbackCount] = NULL;
        croak("cannot register Tk86 callback: %s", Tcl_GetStringResult(tk86Interp));
    }
    callbackCount++;
    return newSVpv(name, 0);
}

static Tk86Callback *FindCallback(const char *name) {
    int i;

    for (i = 0; i < callbackCount; i++) {
        if (strcmp(callbacks[i]->name, name) == 0) {
            return callbacks[i];
        }
    }
    return NULL;
}

static int DeleteCallback(const char *name) {
    int i;

    if (tk86Interp == NULL) {
        return 0;
    }
    for (i = 0; i < callbackCount; i++) {
        if (strcmp(callbacks[i]->name, name) == 0) {
            Tcl_DeleteCommandFromToken(tk86Interp, callbacks[i]->token);
            return 1;
        }
    }
    return 0;
}

static int FileHandlerMask(const Tk86FileHandler *entry) {
    static const int masks[3] = {TCL_READABLE, TCL_WRITABLE, TCL_EXCEPTION};
    int mask = 0;
    int i;

    for (i = 0; i < 3; i++) {
        if (entry->callbacks[i] != NULL) {
            mask |= masks[i];
        }
    }
    return mask;
}

static void ReleaseFileHandler(Tk86FileHandler *entry) {
    entry->refs--;
    if (entry->refs == 0) {
        Safefree(entry);
    }
}

static void RemoveFileHandler(Tk86FileHandler *entry) {
    int i;

    if (!entry->registered) {
        return;
    }
    entry->registered = 0;
    Tcl_DeleteFileHandler(entry->fd);
    for (i = 0; i < fileHandlerCount; i++) {
        if (fileHandlers[i] == entry) {
            int last = --fileHandlerCount;
            if (i != last) {
                fileHandlers[i] = fileHandlers[last];
            }
            if (fileHandlerCount == 0) {
                Safefree(fileHandlers);
                fileHandlers = NULL;
            } else {
                Renew(fileHandlers, fileHandlerCount, Tk86FileHandler *);
            }
            break;
        }
    }
    for (i = 0; i < 3; i++) {
        entry->callbacks[i] = NULL;
    }
    ReleaseFileHandler(entry);
}

static void PerlFileHandler(ClientData clientData, int readyMask);

static void UpdateFileHandler(Tk86FileHandler *entry) {
    int mask;

    if (!entry->registered) {
        return;
    }
    mask = FileHandlerMask(entry);
    if (mask == 0) {
        RemoveFileHandler(entry);
    } else {
        Tcl_CreateFileHandler(entry->fd, mask, PerlFileHandler, (ClientData) entry);
    }
}

static Tk86FileHandler *FindFileHandler(int fd) {
    int i;

    for (i = 0; i < fileHandlerCount; i++) {
        if (fileHandlers[i]->fd == fd) {
            return fileHandlers[i];
        }
    }
    return NULL;
}

static void PerlFileHandler(ClientData clientData, int readyMask) {
    dTHX;
    dSP;
    Tk86FileHandler *entry = (Tk86FileHandler *) clientData;
    static const int masks[3] = {TCL_READABLE, TCL_WRITABLE, TCL_EXCEPTION};
    CV *localCallbacks[3] = {NULL, NULL, NULL};
    char localNames[3][64] = {{0}, {0}, {0}};
    int stillCurrent;
    int i;

    entry->refs++;
    for (i = 0; i < 3; i++) {
        if (entry->callbacks[i] != NULL) {
            localCallbacks[i] = entry->callbacks[i]->cv;
            snprintf(localNames[i], sizeof(localNames[i]), "%s", entry->callbacks[i]->name);
            SvREFCNT_inc(localCallbacks[i]);
        }
    }
    ENTER;
    SAVETMPS;
    PUSHMARK(sp);
    for (i = 0; i < 3; i++) {
        if ((readyMask & masks[i]) && localCallbacks[i] != NULL && entry->registered) {
            PUTBACK;
            call_sv((SV *) localCallbacks[i], G_VOID | G_EVAL);
            SPAGAIN;
            if (SvTRUE(ERRSV)) {
                STRLEN length;
                char *error = SvPVutf8(ERRSV, length);
                stillCurrent = entry->callbacks[i] != NULL &&
                    strcmp(entry->callbacks[i]->name, localNames[i]) == 0;
                if (stillCurrent) {
                    entry->callbacks[i] = NULL;
                    DeleteCallback(localNames[i]);
                    UpdateFileHandler(entry);
                }
                if (length > INT_MAX) {
                    Tcl_SetObjResult(tk86Interp,
                                     Tcl_NewStringObj("file event callback error is too large", -1));
                } else {
                    Tcl_SetObjResult(tk86Interp, Tcl_NewStringObj(error, (int) length));
                }
                Tcl_BackgroundError(tk86Interp);
            }
        }
    }
    PUTBACK;
    FREETMPS;
    LEAVE;
    for (i = 0; i < 3; i++) {
        if (localCallbacks[i] != NULL) {
            SvREFCNT_dec(localCallbacks[i]);
        }
    }
    ReleaseFileHandler(entry);
}

static void CancelAllFileHandlers(void) {
    int count = fileHandlerCount;
    Tk86FileHandler **entries = fileHandlers;
    int i;
    int j;

    fileHandlers = NULL;
    fileHandlerCount = 0;
    if (entries == NULL) {
        return;
    }
    for (i = 0; i < count; i++) {
        Tk86FileHandler *entry = entries[i];

        if (entry->registered) {
            entry->registered = 0;
            Tcl_DeleteFileHandler(entry->fd);
        }
        for (j = 0; j < 3; j++) {
            entry->callbacks[j] = NULL;
        }
        ReleaseFileHandler(entry);
    }
    Safefree(entries);
}

static SV *EvalCommandList(pTHX_ SV *command, SV **args, int first, int items) {
    int count = items - first + 1;
    Tcl_Obj **objv;
    Tcl_Obj *result;
    int code;
    int i;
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
        objv[i - first + 1] = SVToTclObjDeep(aTHX_ args[i], 0);
        Tcl_IncrRefCount(objv[i - first + 1]);
    }

    tk86EvalDepth++;
    code = Tcl_EvalObjv(tk86Interp, count, objv, 0);
    tk86EvalDepth--;
    result = Tcl_GetObjResult(tk86Interp);
    if (code != TCL_OK) {
        SV *error = TclObjToSV(aTHX_ result);
        for (i = 0; i < count; i++) {
            Tcl_DecrRefCount(objv[i]);
        }
        ckfree(objv);
        FinishDeferredDestroy();
        sv_2mortal(error);
        croak("Tcl command error: %s", SvPV_nolen(error));
    }
    if (TclObjIsList(result)) {
        retval = TclObjToListSV(aTHX_ result, 64);
    } else {
        retval = TclObjToSV(aTHX_ result);
    }
    for (i = 0; i < count; i++) {
        Tcl_DecrRefCount(objv[i]);
    }
    ckfree(objv);
    FinishDeferredDestroy();
    return retval;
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
        objv[i - first + 1] = SVToTclObjDeep(aTHX_ args[i], 0);
        Tcl_IncrRefCount(objv[i - first + 1]);
    }

    tk86EvalDepth++;
    code = Tcl_EvalObjv(tk86Interp, count, objv, 0);
    tk86EvalDepth--;
    result = Tcl_GetObjResult(tk86Interp);
    if (code != TCL_OK) {
        SV *error = TclObjToSV(aTHX_ result);
        for (i = 0; i < count; i++) {
            Tcl_DecrRefCount(objv[i]);
        }
        ckfree(objv);
        FinishDeferredDestroy();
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
    FinishDeferredDestroy();
    return retval;
}


static int Tk86PropertyXError(ClientData data, XErrorEvent *event) {
    int *failed = (int *) data;
    *failed = 1;
    return 0;
}

static Tk_Window Tk86PropertyWindow(pTHX_ SV *target, Tk_Window base, Window *xid) {
    STRLEN length = 0;
    const char *name = SvPV(target, length);
    Tk_Window window;
    char *end = NULL;
    unsigned long parsed;

    if (length == 4 && strncmp(name, "root", 4) == 0) {
        *xid = RootWindowOfScreen(Tk_Screen(base));
        return base;
    }
    if (length > 0 && name[0] == '.') {
        window = Tk_NameToWindow(tk86Interp, name, base);
        if (window == NULL) {
            croak("Bad window '%s'", name);
        }
        Tk_MakeWindowExist(window);
        *xid = Tk_WindowId(window);
        return window;
    }
    errno = 0;
    parsed = strtoul(name, &end, 10);
    if (length > 0 && end != name && *end == '\0' && errno == 0) {
        *xid = (Window) parsed;
        return base;
    }
    window = Tk_NameToWindow(tk86Interp, name, base);
    if (window == NULL) {
        croak("Bad window '%s'", name);
    }
    Tk_MakeWindowExist(window);
    *xid = Tk_WindowId(window);
    return window;
}

static int Tk86PropertyFormat(Display *display, Window xid, Atom atom,
                              unsigned long *bytes_after) {
    Atom type = None;
    int format = 0;
    unsigned long count = 0;
    unsigned char *prop = NULL;
    unsigned long after = 0;

    if (XGetWindowProperty(display, xid, atom, 0L, 0L, False, AnyPropertyType,
                           &type, &format, &count, &after, &prop) != Success) {
        return 0;
    }
    if (prop != NULL) {
        XFree(prop);
    }
    if (bytes_after != NULL) {
        *bytes_after = after;
    }
    if (type == None) {
        return 0;
    }
    return format;
}

static SV *Tk86PropertyGet(pTHX_ Tk_Window base, Window xid, const char *name) {
    Display *display = Tk_Display(base);
    Atom atom = Tk_InternAtom(base, name);
    unsigned long bytes_after = 0;
    int format = Tk86PropertyFormat(display, xid, atom, &bytes_after);
    Atom type = None;
    unsigned long count = 0;
    unsigned long after = 0;
    unsigned char *prop = NULL;
    unsigned long length;
    SV *result;

    if (format == 0) {
        croak("Property %s does not exist on 0x%lx", name, (unsigned long) xid);
    }
    length = bytes_after / 4 + 1;
    if (XGetWindowProperty(display, xid, atom, 0L, (long) length, False,
                           AnyPropertyType, &type, &format, &count, &after,
                           &prop) != Success) {
        croak("X error in XGetWindowProperty()");
    }
    if (prop == NULL || type == None) {
        if (prop != NULL) {
            XFree(prop);
        }
        croak("Property %s does not exist on 0x%lx", name, (unsigned long) xid);
    }
    if (format == 8) {
        result = newSVpvn((const char *) prop, (STRLEN) count);
    } else {
        AV *array = newAV();
        const char *type_name = Tk_GetAtomName(base, type);
        unsigned long i;
        av_push(array, newSVpv(type_name != NULL ? type_name : "", 0));
        for (i = 0; i < count; i++) {
            unsigned long value;
            if (format == 16) {
                value = ((unsigned short *) prop)[i];
            } else if (format == 32) {
                value = ((unsigned long *) prop)[i];
            } else {
                XFree(prop);
                SvREFCNT_dec((SV *) array);
                croak("No type for format %d", format);
            }
            if (type == XA_ATOM) {
                const char *atom_name = value != None
                    ? Tk_GetAtomName(base, (Atom) value) : NULL;
                if (atom_name != NULL) {
                    av_push(array, newSVpv(atom_name, 0));
                }
            } else {
                av_push(array, newSVuv(value));
            }
        }
        result = newRV_noinc((SV *) array);
    }
    XFree(prop);
    return result;
}

static int Tk86PropertySet(pTHX_ Tk_Window base, Window xid, const char *name,
                           const char *type_name, int format, SV *value) {
    Display *display = Tk_Display(base);
    Atom atom = Tk_InternAtom(base, name);
    Atom type = Tk_InternAtom(base, type_name);
    unsigned char *data = NULL;
    unsigned long count = 0;
    int result = 1;

    if (format == 8) {
        STRLEN length = 0;
        const char *string = SvPV(value, length);
        count = (unsigned long) length + 1;
        data = (unsigned char *) ckalloc(count);
        memcpy(data, string, length);
        data[length] = 0;
    } else if (format == 16 || format == 32) {
        AV *array = NULL;
        SSize_t i;
        if (SvROK(value) && SvTYPE(SvRV(value)) == SVt_PVAV) {
            array = (AV *) SvRV(value);
            count = (unsigned long) av_count(array);
        } else {
            STRLEN length = 0;
            (void) SvPV(value, length);
            count = 1;
        }
        if (format == 16) {
            data = (unsigned char *) ckalloc((size_t) (count ? count : 1) * sizeof(unsigned short));
        } else {
            data = (unsigned char *) ckalloc((size_t) (count ? count : 1) * sizeof(unsigned long));
        }
        for (i = 0; i < (SSize_t) count; i++) {
            SV *item;
            STRLEN length = 0;
            const char *text;
            long parsed;
            char *end = NULL;
            unsigned long number;
            if (array != NULL) {
                SV **entry = av_fetch(array, i, 0);
                item = entry != NULL ? *entry : &PL_sv_undef;
            } else {
                item = value;
            }
            text = SvPV(item, length);
            errno = 0;
            parsed = strtol(text, &end, 10);
            if (end != text && *end == '\0' && errno == 0) {
                number = (unsigned long) parsed;
            } else if (type == XA_ATOM) {
                number = (unsigned long) Tk_InternAtom(base, text);
            } else {
                ckfree((char *) data);
                croak("Invalid property integer '%s'", text);
            }
            if (format == 16) {
                ((unsigned short *) data)[i] = (unsigned short) number;
            } else {
                ((unsigned long *) data)[i] = number;
            }
        }
    } else {
        croak("No type for format %d", format);
    }
    {
        int failed = 0;
        Tk_ErrorHandler handler = Tk_CreateErrorHandler(display, -1, -1, -1,
            Tk86PropertyXError, (ClientData) &failed);
        XChangeProperty(display, xid, atom, type, format, PropModeReplace, data, (int) count);
        XFlush(display);
        if (handler != NULL) {
            Tk_DeleteErrorHandler(handler);
        }
        if (failed) {
            result = 0;
        }
    }
    ckfree((char *) data);
    return result;
}

static SV *Tk86PropertyList(pTHX_ Tk_Window base, Window xid) {
    Display *display = Tk_Display(base);
    Atom *list = NULL;
    int count = 0;
    int i;
    AV *array = newAV();
    int failed = 0;
    Tk_ErrorHandler handler = Tk_CreateErrorHandler(display, -1, -1, -1,
        Tk86PropertyXError, (ClientData) &failed);

    list = XListProperties(display, xid, &count);
    if (failed) {
        if (list != NULL) {
            XFree(list);
        }
        if (handler != NULL) {
            Tk_DeleteErrorHandler(handler);
        }
        croak("X error in XListProperties()");
    }
    for (i = 0; i < count; i++) {
        if (list[i] != None) {
            const char *atom_name = Tk_GetAtomName(base, list[i]);
            if (atom_name != NULL) {
                av_push(array, newSVpv(atom_name, 0));
            }
        }
    }
    if (list != NULL) {
        XFree(list);
    }
    if (handler != NULL) {
        Tk_DeleteErrorHandler(handler);
    }
    return newRV_noinc((SV *) array);
}

MODULE = Tk86 PACKAGE = Tk86

void
new()
CODE:
    if (tk86Interp != NULL) {
        croak("Tk86 interpreter is already initialized");
    }
    tk86Interp = Tcl_CreateInterp();
    tk86EvalDepth = 0;
    tk86DestroyRequested = 0;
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
    {
        SV *generation = get_sv("Tk86::BACKEND_GENERATION", GV_ADD);
        sv_setiv(generation, SvIV(generation) + 1);
    }
    XSRETURN_YES;

void
_destroy()
CODE:
    if (tk86Interp != NULL) {
        tk86DestroyRequested = 1;
        if (tk86EvalDepth == 0) {
            DeleteInterpNow();
        }
    }
    XSRETURN_EMPTY;

SV *
x11_property(target, subcommand, ...)
    SV *target
    SV *subcommand
CODE:
{
    Tk_Window base;
    Tk_Window window;
    Window xid = None;
    STRLEN length = 0;
    const char *command;
    SV **argv = &ST(2);
    int argc = items - 2;
    int failed = 0;
    Tk_ErrorHandler handler = NULL;
    SV *retval = &PL_sv_undef;

    RequireInterp(aTHX);
    base = Tk_MainWindow(tk86Interp);
    if (base == NULL) {
        croak("Tk main window is not available");
    }
    window = Tk86PropertyWindow(aTHX_ target, base, &xid);
    (void) window;
    command = SvPV(subcommand, length);
    handler = Tk_CreateErrorHandler(Tk_Display(base), -1, -1, -1,
        Tk86PropertyXError, (ClientData) &failed);
    if (length > 0 && command[0] == 'l') {
        retval = Tk86PropertyList(aTHX_ base, xid);
    } else if (length > 0 && command[0] == 'e') {
        Atom atom;
        int format;
        if (argc < 1) {
            croak("property exists requires an atom name");
        }
        atom = Tk_InternAtom(base, SvPV_nolen(argv[0]));
        format = Tk86PropertyFormat(Tk_Display(base), xid, atom, NULL);
        retval = newSViv(format);
    } else if (length > 0 && command[0] == 'g') {
        if (argc < 1) {
            croak("property get requires an atom name");
        }
        retval = Tk86PropertyGet(aTHX_ base, xid, SvPV_nolen(argv[0]));
    } else if (length > 0 && command[0] == 'd') {
        Atom atom;
        if (argc < 1) {
            croak("property delete requires an atom name");
        }
        atom = Tk_InternAtom(base, SvPV_nolen(argv[0]));
        XDeleteProperty(Tk_Display(base), xid, atom);
        XFlush(Tk_Display(base));
        retval = newSViv(1);
    } else if (length > 0 && command[0] == 's') {
        if (argc < 4) {
            croak("property set requires atom, type, format and value");
        }
        retval = newSViv(Tk86PropertySet(aTHX_ base, xid,
            SvPV_nolen(argv[0]), SvPV_nolen(argv[1]), (int) SvIV(argv[2]), argv[3]));
    } else {
        if (handler != NULL) {
            Tk_DeleteErrorHandler(handler);
        }
        croak("bad property option: must be get, exists, list, delete or set");
    }
    if (handler != NULL) {
        Tk_DeleteErrorHandler(handler);
    }
    if (failed) {
        SvREFCNT_dec(retval);
        croak("X error in property operation");
    }
    RETVAL = retval;
}
OUTPUT:
    RETVAL

SV *
x11_selection_owner(target, selection)
    SV *target
    SV *selection
CODE:
{
    Tk_Window base;
    Tk_Window window;
    Window xid = None;
    Atom atom;
    Window owner;

    RequireInterp(aTHX);
    base = Tk_MainWindow(tk86Interp);
    if (base == NULL) {
        croak("Tk main window is not available");
    }
    window = Tk86PropertyWindow(aTHX_ target, base, &xid);
    (void) window;
    atom = Tk_InternAtom(base, SvPV_nolen(selection));
    owner = XGetSelectionOwner(Tk_Display(base), atom);
    RETVAL = newSVuv((UV) owner);
}
OUTPUT:
    RETVAL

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
        tk86EvalDepth++;
        code = Tcl_EvalEx(tk86Interp, value, scriptLength, 0);
        tk86EvalDepth--;
        result = Tcl_GetObjResult(tk86Interp);
        if (code != TCL_OK) {
            SV *error = TclObjToSV(aTHX_ result);
            FinishDeferredDestroy();
            sv_2mortal(error);
            croak("Tcl error: %s", SvPV_nolen(error));
        }
        RETVAL = TclObjToSV(aTHX_ result);
        FinishDeferredDestroy();
    }
OUTPUT:
    RETVAL

SV *
invoke(command, ...)
    SV *command
CODE:
    {
        STRLEN length = 0;
        const char *text;
        RequireInterp(aTHX);
        text = SvPV(command, length);
        if (items == 1 && length > 14
            && strncmp(text, "::perlCallback", 14) == 0
            && memchr(text, ' ', (size_t) length) != NULL) {
            int code;
            Tcl_Obj *result;
            tk86EvalDepth++;
            code = Tcl_EvalEx(tk86Interp, text, (int) length, 0);
            tk86EvalDepth--;
            result = Tcl_GetObjResult(tk86Interp);
            if (code != TCL_OK) {
                SV *error = TclObjToSV(aTHX_ result);
                FinishDeferredDestroy();
                sv_2mortal(error);
                croak("Tcl error: %s", SvPV_nolen(error));
            }
            RETVAL = TclObjToSV(aTHX_ result);
            FinishDeferredDestroy();
        } else {
            RETVAL = EvalCommand(aTHX_ command, &ST(0), 1, items, 0);
        }
    }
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
invoke_list_obj(command, ...)
    SV *command
CODE:
    RequireInterp(aTHX);
    RETVAL = EvalCommandList(aTHX_ command, &ST(0), 1, items);
OUTPUT:
    RETVAL

SV *
xlistfonts(pattern, maximum)
    SV *pattern
    int maximum
CODE:
    {
        Tk_Window mainwin;
        Display *display;
        char **names;
        AV *list;
        int count = 0;
        int index;
        const char *value;
        RequireInterp(aTHX);
        mainwin = Tk_MainWindow(tk86Interp);
        if (mainwin == NULL) {
            XSRETURN_EMPTY;
        }
        display = Tk_Display(mainwin);
        if (display == NULL) {
            XSRETURN_EMPTY;
        }
        if (maximum <= 0) {
            maximum = 128;
        }
        value = SvPV_nolen(pattern);
        names = XListFonts(display, value, maximum, &count);
        list = newAV();
        if (names != NULL) {
            for (index = 0; index < count; index++) {
                av_push(list, newSVpv(names[index], 0));
            }
            XFreeFontNames(names);
        }
        RETVAL = newRV_noinc((SV *) list);
    }
OUTPUT:
    RETVAL

int
xdnd_source_start(path, text, x, y)
    SV *path
    SV *text
    long x
    long y
CODE:
    RETVAL = XdndSourceStart(aTHX_ path, text, x, y);
OUTPUT:
    RETVAL

int
xdnd_source_motion(path, x, y)
    SV *path
    long x
    long y
CODE:
    RETVAL = XdndSourceMotion(aTHX_ path, x, y);
OUTPUT:
    RETVAL

int
xdnd_source_drop(path)
    SV *path
CODE:
    RETVAL = XdndSourceDrop(aTHX_ path);
OUTPUT:
    RETVAL

void
xdnd_source_cancel(path)
    SV *path
CODE:
    XdndSourceCancel(aTHX_ path);

int
xdnd_source_active()
CODE:
    RETVAL = xdndSource.active ? 1 : 0;
OUTPUT:
    RETVAL

void
xdnd_register(path, callback)
    SV *path
    SV *callback
CODE:
    XdndRegister(aTHX_ path, callback);

void
xdnd_unregister(path)
    SV *path
CODE:
    XdndUnregister(aTHX_ path);

void
xdnd_send_test(path, message, source_path, timestamp, x, y)
    SV *path
    SV *message
    SV *source_path
    long timestamp
    long x
    long y
CODE:
    XdndSendTestMessage(aTHX_ path, message, source_path, timestamp, x, y);

SV *
callback(cv)
    CV *cv
CODE:
    RequireInterp(aTHX);
    RETVAL = RegisterCallback(aTHX_ cv, 0);
OUTPUT:
    RETVAL

SV *
callbackOnce(cv)
    CV *cv
CODE:
    RequireInterp(aTHX);
    RETVAL = RegisterCallback(aTHX_ cv, 1);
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
_channel_from_fd(fd, mode)
    int fd
    int mode
CODE:
    {
        Tcl_Channel channel;
        const char *name;
        int duplicate;
        RequireInterp(aTHX);
        if (fd < 0 || (mode != TCL_READABLE && mode != TCL_WRITABLE)) {
            croak("invalid Tk86 channel descriptor");
        }
        duplicate = dup(fd);
        if (duplicate < 0) {
            croak("cannot duplicate Tk86 channel descriptor: %s", strerror(errno));
        }
        channel = Tcl_MakeFileChannel((ClientData) (intptr_t) duplicate, mode);
        if (channel == NULL) {
            close(duplicate);
            croak("cannot create Tk86 file channel");
        }
        Tcl_RegisterChannel(tk86Interp, channel);
        name = Tcl_GetChannelName(channel);
        if (name == NULL) {
            Tcl_UnregisterChannel(tk86Interp, channel);
            croak("cannot register Tk86 file channel");
        }
        RETVAL = newSVpv(name, 0);
    }
OUTPUT:
    RETVAL

void
fileeventSet(fd, index, command)
    int fd
    int index
    const char *command
CODE:
    {
        Tk86FileHandler *entry;
        RequireInterp(aTHX);
        if (fd < 0 || index < 0 || index > 2) {
            croak("invalid Tk86 file event descriptor");
        }
        entry = FindFileHandler(fd);
        if (entry == NULL) {
            Newx(entry, 1, Tk86FileHandler);
            entry->fd = fd;
            entry->refs = 1;
            entry->registered = 1;
            entry->callbacks[0] = NULL;
            entry->callbacks[1] = NULL;
            entry->callbacks[2] = NULL;
            Renew(fileHandlers, fileHandlerCount + 1, Tk86FileHandler *);
            fileHandlers[fileHandlerCount++] = entry;
        }
        if (command[0] == '\0') {
            entry->callbacks[index] = NULL;
        } else {
            Tk86Callback *callback = FindCallback(command);
            if (callback == NULL) {
                croak("unknown Tk86 file event callback");
            }
            entry->callbacks[index] = callback;
        }
        UpdateFileHandler(entry);
    }
    XSRETURN_YES;

void
_fileevent_cancel_fd(fd)
    int fd
CODE:
    {
        Tk86FileHandler *entry = FindFileHandler(fd);
        if (entry != NULL) {
            RemoveFileHandler(entry);
        }
    }
    XSRETURN_YES;

void
fileeventCancelAll()
CODE:
    CancelAllFileHandlers();
    XSRETURN_YES;

SV *
fileeventGet(fd, index)
    int fd
    int index
CODE:
    {
        Tk86FileHandler *entry;
        if (fd < 0 || index < 0 || index > 2) {
            croak("invalid Tk86 file event descriptor");
        }
        entry = FindFileHandler(fd);
        if (entry == NULL || entry->callbacks[index] == NULL) {
            XSRETURN_UNDEF;
        }
        RETVAL = newSVpv(entry->callbacks[index]->name, 0);
    }
OUTPUT:
    RETVAL

int
_do_one_event(flags)
    int flags
CODE:
    RequireInterp(aTHX);
    tk86EvalDepth++;
    RETVAL = Tcl_DoOneEvent(flags);
    tk86EvalDepth--;
    FinishDeferredDestroy();
OUTPUT:
    RETVAL

void
variableCreate(name, value, target)
    const char *name
    SV *value
    SV *target
CODE:
    {
        Tcl_Obj *valueObj;
        Tcl_Obj *stored;
        int flags = TCL_TRACE_WRITES | TCL_TRACE_UNSETS | TCL_GLOBAL_ONLY;
        RequireInterp(aTHX);
        if (!sv_isobject(target) || !sv_derived_from(target, "Tk86::Variable")) {
            croak("Tk86 variable trace target is invalid");
        }
        CheckSVLength(aTHX_ value);
        valueObj = SVToTclObjDeep(aTHX_ value, 0);
        stored = Tcl_SetVar2Ex(tk86Interp, name, NULL, valueObj, TCL_GLOBAL_ONLY);
        if (stored == NULL) {
            Tcl_Obj *current = Tcl_GetVar2Ex(tk86Interp, name, NULL, TCL_GLOBAL_ONLY);
            if (current != valueObj) {
                Tcl_DecrRefCount(valueObj);
            }
            croak("cannot create Tcl variable: %s", Tcl_GetStringResult(tk86Interp));
        }
        if (stored != valueObj) {
            Tcl_DecrRefCount(valueObj);
        }
        if (Tcl_TraceVar(tk86Interp, name, flags, PerlVariableTrace,
                         (ClientData) target) != TCL_OK) {
            croak("cannot trace Tcl variable: %s", Tcl_GetStringResult(tk86Interp));
        }
        TrackVariableTrace(target);
    }
    XSRETURN_YES;

void
variableSet(name, value)
    const char *name
    SV *value
CODE:
    {
        Tcl_Obj *valueObj;
        Tcl_Obj *stored;
        RequireInterp(aTHX);
        CheckSVLength(aTHX_ value);
        valueObj = SVToTclObjDeep(aTHX_ value, 0);
        stored = Tcl_SetVar2Ex(tk86Interp, name, NULL, valueObj, TCL_GLOBAL_ONLY);
        if (stored == NULL) {
            Tcl_Obj *current = Tcl_GetVar2Ex(tk86Interp, name, NULL, TCL_GLOBAL_ONLY);
            if (current != valueObj) {
                Tcl_DecrRefCount(valueObj);
            }
            croak("cannot set Tcl variable: %s", Tcl_GetStringResult(tk86Interp));
        }
        if (stored != valueObj) {
            Tcl_DecrRefCount(valueObj);
        }
    }
    XSRETURN_YES;

SV *
variableGet(name)
    const char *name
CODE:
    {
        Tcl_Obj *value;
        RequireInterp(aTHX);
        value = Tcl_GetVar2Ex(tk86Interp, name, NULL, TCL_GLOBAL_ONLY);
        if (value == NULL) {
            XSRETURN_UNDEF;
        }
        RETVAL = TclObjToSV(aTHX_ value);
    }
OUTPUT:
    RETVAL

void
variableDestroy(name, target)
    const char *name
    SV *target
CODE:
    {
        int flags = TCL_TRACE_WRITES | TCL_TRACE_UNSETS | TCL_GLOBAL_ONLY;
        if (tk86Interp != NULL) {
            Tcl_UntraceVar(tk86Interp, name, flags, PerlVariableTrace,
                           (ClientData) target);
        }
        UntrackVariableTrace(target);
        if (tk86Interp != NULL) {
            (void) Tcl_UnsetVar(tk86Interp, name, TCL_GLOBAL_ONLY);
        }
    }
    XSRETURN_YES;

SV *
jpegToPpm(data, fast = 0, grayscale = 0)
    SV *data
    int fast
    int grayscale
CODE:
    {
        STRLEN length;
        SV *input = IsBinarySV(data) ? SvRV(data) : data;
        const char *bytes = SvPV(input, length);
        j_decompress_ptr cinfo = NULL;
        Tk86JpegError *error = NULL;
        Tk86JpegSource *jpegSource = NULL;
        unsigned char *volatile pixels = NULL;
        unsigned char *volatile row = NULL;
        unsigned char *volatile ppm = NULL;
        size_t pixelSize = 0;
        size_t rgbSize = 0;
        size_t ppmSize = 0;
        int headerSize = 0;
        volatile int created = 0;
        int components;
        JDIMENSION width;
        JDIMENSION height;

        if (length == 0 || length > ULONG_MAX) {
            croak("invalid Tk86 JPEG data");
        }
        cinfo = (j_decompress_ptr) calloc(1, sizeof(struct jpeg_decompress_struct));
        error = (Tk86JpegError *) calloc(1, sizeof(Tk86JpegError));
        jpegSource = (Tk86JpegSource *) calloc(1, sizeof(Tk86JpegSource));
        if (cinfo == NULL || error == NULL || jpegSource == NULL) {
            free(jpegSource);
            free(error);
            free(cinfo);
            croak("cannot allocate Tk86 JPEG decompressor");
        }
        jpegSource->data = (const unsigned char *) bytes;
        jpegSource->length = length;
        jpegSource->pub.init_source = Tk86JpegSourceInit;
        jpegSource->pub.fill_input_buffer = Tk86JpegSourceFill;
        jpegSource->pub.skip_input_data = Tk86JpegSourceSkip;
        jpegSource->pub.resync_to_restart = jpeg_resync_to_restart;
        jpegSource->pub.term_source = Tk86JpegSourceTerm;
        jpegSource->pub.bytes_in_buffer = 0;
        jpegSource->pub.next_input_byte = NULL;
        error->message[0] = '\0';
        cinfo->err = jpeg_std_error(&error->pub);
        error->pub.error_exit = Tk86JpegErrorExit;
        error->pub.output_message = Tk86JpegOutputMessage;
        if (setjmp(error->jump)) {
            char message[JMSG_LENGTH_MAX];
            if (created) {
                jpeg_destroy_decompress(cinfo);
            }
            snprintf(message, sizeof(message), "%s",
                     error->message[0] ? error->message : "unknown error");
            free(pixels);
            free(row);
            free(ppm);
            free(jpegSource);
            free(error);
            free(cinfo);
            croak("cannot decode Tk86 JPEG: %s", message);
        }
        jpeg_create_decompress(cinfo);
        created = 1;
        cinfo->src = &jpegSource->pub;
        if (jpeg_read_header(cinfo, TRUE) != JPEG_HEADER_OK) {
            Tk86JpegFail(error, "cannot read Tk86 JPEG header");
        }
        if (cinfo->data_precision != 8 || sizeof(JSAMPLE) != sizeof(unsigned char)) {
            Tk86JpegFail(error, "unsupported Tk86 JPEG precision");
        }
        if (fast) {
            cinfo->dct_method = JDCT_FASTEST;
            cinfo->do_fancy_upsampling = FALSE;
        }
        components = grayscale || cinfo->jpeg_color_space == JCS_GRAYSCALE ? 1 : 3;
        cinfo->out_color_space = components == 1 ? JCS_GRAYSCALE : JCS_RGB;
        jpeg_start_decompress(cinfo);
        width = cinfo->output_width;
        height = cinfo->output_height;
        if (width == 0 || height == 0 || (size_t) width > SIZE_MAX / (size_t) components) {
            Tk86JpegFail(error, "invalid Tk86 JPEG dimensions");
        }
        {
            size_t rowSize = (size_t) width * (size_t) components;
            if ( (size_t) height > SIZE_MAX / rowSize ) {
                Tk86JpegFail(error, "Tk86 JPEG is too large");
            }
            pixelSize = rowSize * (size_t) height;
        }
        if (pixelSize > SIZE_MAX / 3) {
            Tk86JpegFail(error, "Tk86 JPEG is too large");
        }
        rgbSize = components == 1 ? pixelSize * 3 : pixelSize;
        pixels = (unsigned char *) malloc(pixelSize);
        row = (unsigned char *) malloc((size_t) width * (size_t) components);
        if (pixels == NULL || row == NULL) {
            Tk86JpegFail(error, "cannot allocate Tk86 JPEG buffer");
        }
        while (cinfo->output_scanline < height) {
            JDIMENSION y = cinfo->output_scanline;
            JSAMPROW rowPointer = row;
            if (jpeg_read_scanlines(cinfo, &rowPointer, 1) != 1) {
                Tk86JpegFail(error, "cannot read Tk86 JPEG scanline");
            }
            memcpy(pixels + (size_t) y * (size_t) width * (size_t) components,
                   row, (size_t) width * (size_t) components);
        }
        jpeg_finish_decompress(cinfo);
        headerSize = snprintf(NULL, 0, "P6\n%u %u\n255\n", (unsigned int) width,
                              (unsigned int) height);
        if (headerSize < 0 || rgbSize > SIZE_MAX - (size_t) headerSize) {
            Tk86JpegFail(error, "Tk86 JPEG is too large");
        }
        ppmSize = (size_t) headerSize + rgbSize;
        ppm = (unsigned char *) malloc(ppmSize);
        if (ppm == NULL) {
            Tk86JpegFail(error, "cannot allocate Tk86 PPM buffer");
        }
        snprintf((char *) ppm, ppmSize, "P6\n%u %u\n255\n", (unsigned int) width,
                 (unsigned int) height);
        if (components == 3) {
            memcpy(ppm + headerSize, pixels, pixelSize);
        }
        else {
            size_t i;
            for (i = 0; i < (size_t) width * (size_t) height; i++) {
                ppm[headerSize + i * 3] = pixels[i];
                ppm[headerSize + i * 3 + 1] = pixels[i];
                ppm[headerSize + i * 3 + 2] = pixels[i];
            }
        }
        RETVAL = newSVpvn((const char *) ppm, ppmSize);
        SvUTF8_off(RETVAL);
        jpeg_destroy_decompress(cinfo);
        created = 0;
        free(pixels);
        free(row);
        free(ppm);
        free(jpegSource);
        free(error);
        free(cinfo);
    }
OUTPUT:
    RETVAL

SV *
jpegEncode(data, quality = 75, smooth = 0, optimize = 0, progressive = 0, grayscale = 0)
    SV *data
    int quality
    int smooth
    int optimize
    int progressive
    int grayscale
    CODE:
    {
        STRLEN length;
        const unsigned char *bytes;
        SV *source = IsBinarySV(data) ? SvRV(data) : data;
        j_compress_ptr cinfo = NULL;
        Tk86JpegDestination *destination = NULL;
        Tk86JpegError *error = NULL;
        JDIMENSION width;
        JDIMENSION height;
        size_t pixelOffset;
        size_t rowSize;
        volatile int created = 0;

        if (quality < 0 || quality > 100 || smooth < 0 || smooth > 100) {
            croak("Tk86 JPEG quality and smoothing must be between 0 and 100");
        }
        bytes = (const unsigned char *) SvPV(source, length);
        if (!Tk86ParsePpm(bytes, length, &width, &height, &pixelOffset)) {
            croak("invalid Tk86 binary PPM data");
        }
        rowSize = (size_t) width * 3;
        cinfo = (j_compress_ptr) calloc(1, sizeof(struct jpeg_compress_struct));
        destination = (Tk86JpegDestination *) calloc(1, sizeof(Tk86JpegDestination));
        error = (Tk86JpegError *) calloc(1, sizeof(Tk86JpegError));
        if (cinfo == NULL || destination == NULL || error == NULL) {
            free(error);
            free(destination);
            free(cinfo);
            croak("cannot allocate Tk86 JPEG compressor");
        }
        cinfo->err = jpeg_std_error(&error->pub);
        error->pub.error_exit = Tk86JpegErrorExit;
        error->pub.output_message = Tk86JpegOutputMessage;
        destination->pub.init_destination = Tk86JpegDestinationInit;
        destination->pub.empty_output_buffer = Tk86JpegDestinationEmpty;
        destination->pub.term_destination = Tk86JpegDestinationTerm;
        if (setjmp(error->jump)) {
            char message[JMSG_LENGTH_MAX];
            if (created) {
                jpeg_destroy_compress(cinfo);
            }
            snprintf(message, sizeof(message), "%s",
                     error->message[0] ? error->message : "unknown error");
            free(destination->data);
            free(destination);
            free(error);
            free(cinfo);
            croak("cannot encode Tk86 JPEG: %s", message);
        }
        jpeg_create_compress(cinfo);
        created = 1;
        cinfo->dest = &destination->pub;
        cinfo->image_width = width;
        cinfo->image_height = height;
        cinfo->input_components = 3;
        cinfo->in_color_space = JCS_RGB;
        jpeg_set_defaults(cinfo);
        if (grayscale) {
            jpeg_set_colorspace(cinfo, JCS_GRAYSCALE);
        }
        jpeg_set_quality(cinfo, quality, FALSE);
        cinfo->smoothing_factor = smooth;
        cinfo->optimize_coding = optimize ? TRUE : FALSE;
        if (progressive) {
            jpeg_simple_progression(cinfo);
        }
        jpeg_start_compress(cinfo, TRUE);
        while (cinfo->next_scanline < height) {
            JSAMPROW row = (JSAMPROW) (bytes + pixelOffset +
                                       (size_t) cinfo->next_scanline * rowSize);
            if (jpeg_write_scanlines(cinfo, &row, 1) != 1) {
                Tk86JpegFail(error, "cannot write Tk86 JPEG scanline");
            }
        }
        jpeg_finish_compress(cinfo);
        RETVAL = newSVpvn((const char *) destination->data, destination->size);
        SvUTF8_off(RETVAL);
        jpeg_destroy_compress(cinfo);
        created = 0;
        free(destination->data);
        free(destination);
        free(error);
        free(cinfo);
    }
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
            objv[i] = SVToTclObjDeep(aTHX_ ST(i), 0);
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
dict(...)
CODE:
    {
        Tcl_Obj *dictObj;
        int i;
        int length = 0;
        const char *value;
        RequireInterp(aTHX);
        if (items % 2 != 0) {
            croak("Tcl dictionary requires key/value pairs");
        }
        for (i = 0; i < items; i++) {
            CheckSVLength(aTHX_ ST(i));
        }
        dictObj = Tcl_NewDictObj();
        for (i = 0; i < items; i += 2) {
            Tcl_Obj *key = SVToTclObjDeep(aTHX_ ST(i), 0);
            Tcl_Obj *item = SVToTclObjDeep(aTHX_ ST(i + 1), 0);
            int code;
            Tcl_IncrRefCount(key);
            Tcl_IncrRefCount(item);
            code = Tcl_DictObjPut(tk86Interp, dictObj, key, item);
            Tcl_DecrRefCount(key);
            Tcl_DecrRefCount(item);
            if (code != TCL_OK) {
                Tcl_DecrRefCount(dictObj);
                croak("cannot build Tcl dictionary: %s", Tcl_GetStringResult(tk86Interp));
            }
        }
        value = Tcl_GetStringFromObj(dictObj, &length);
        RETVAL = TclStringToSV(aTHX_ value, length);
        Tcl_DecrRefCount(dictObj);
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
    tk86EvalDepth++;
    Tk_MainLoop();
    tk86EvalDepth--;
    FinishDeferredDestroy();
    XSRETURN_EMPTY;

BOOT:
    TkBackendClaim(aTHX_ "Tk86");

#include "tixPort.h"
#include "tix.h"
#include "tkVMacro.h"

static int DItemStyleParseProc _ANSI_ARGS_((ClientData clientData, Tcl_Interp *interp,
                                            Tk_Window tkwin, Tcl_Obj *value, char *widRec,
                                            int offset));

static Tcl_Obj *DItemStylePrintProc _ANSI_ARGS_((ClientData clientData, Tk_Window tkwin,
                                                 char *widRec, int offset,
                                                 Tcl_FreeProc **freeProcPtr));

static int DItemStyleParseProc(ClientData clientData, Tcl_Interp *interp, Tk_Window tkwin,
                               Tcl_Obj *value, char *widRec, int offset)
{
    return TixDItemStyleParseProc(clientData, interp, tkwin, value, widRec, offset);
}

static Tcl_Obj *DItemStylePrintProc(ClientData clientData, Tk_Window tkwin, char *widRec,
                                    int offset, Tcl_FreeProc **freeProcPtr)
{
    return TixDItemStylePrintProc(clientData, tkwin, widRec, offset, freeProcPtr);
}

Tk_CustomOption tixConfigItemStyle = {
    DItemStyleParseProc,
    DItemStylePrintProc,
    0,
};

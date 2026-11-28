/* Pull in system's real include files if possible */
#include "Lang.h"
#include <X11/X.h>
#include <X11/Xlib.h>
#if !defined(_TKINTXLIBDECLS)
#include <X11/Xutil.h>
#ifndef _XLIB
#include "Xlib.h"
#endif
#include "Xlib_f.h"

#ifndef __WIN32__
#include <X11/XKBlib.h>

/*
 * The vtable keeps the historical three-argument XKeycodeToKeysym ABI,
 * but keyboard handling uses the non-deprecated XKB entry point.
 */
static KeySym
TkXKeycodeToKeysym(Display *display, KeyCode keycode, int index)
{
    return XkbKeycodeToKeysym(display, keycode, index / 2, index & 1);
}
#endif

static unsigned XlibVSize(void) { return sizeof(XlibVtab); }

/* The legacy vtable initializer still names the deprecated Xlib symbol. */
#if defined(__GNUC__) || defined(__clang__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wdeprecated-declarations"
#endif
static XlibVtab XlibVtable =
{
 XlibVSize,
#define VFUNC(type,name,mem,args) name,
#define VVAR(type,name,mem)      &name,
#include "Xlib.t"
#undef VFUNC
#undef VVAR
};
#if defined(__GNUC__) || defined(__clang__)
#pragma GCC diagnostic pop
#endif
XlibVtab *XlibVptr;
XlibVtab *XlibVGet(void)
{
#ifndef __WIN32__
    XlibVtable.V_XKeycodeToKeysym = TkXKeycodeToKeysym;
#endif
    return XlibVptr = &XlibVtable;
}
#endif

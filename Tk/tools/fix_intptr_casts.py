#!/usr/bin/env python3
"""int <-> pointer 캐스트를 intptr_t 경유로 바꿔 64비트 경고를 제거한다.

각 치환은 기대 개수를 명시하며, 개수가 다르면 실패한다.
"""
import sys

REPL = {
    'pTk/mTk/tclGeneric/tclHash.c': [
        ('(unsigned int) key', '(unsigned int)(intptr_t) key', 2),
        ('(unsigned int) hPtr->hash', '(unsigned int)(intptr_t) hPtr->hash', 5),
        ('(unsigned int) entryPtr->hash', '(unsigned int)(intptr_t) entryPtr->hash', 1),
        ('(VOID *) hash', '(VOID *)(intptr_t) hash', 1),
    ],
    'pTk/mTk/generic/tkObj.c': [
        ('(VOID *) (intval)', '(VOID *)(intptr_t)(intval)', 1),
        ('((int) TclObjInternal(objPtr)->twoPtrValue.ptr1)',
         '((int)(intptr_t) TclObjInternal(objPtr)->twoPtrValue.ptr1)', 1),
    ],
    'pTk/mTk/generic/tkUtil.c': [
        ('(int)clientData', '(int)(intptr_t)clientData', 3),
        ('((int) clientData)', '((int)(intptr_t) clientData)', 2),
        ('return (int) keyObjPtr->internalRep.twoPtrValue.ptr2;',
         'return (int)(intptr_t) keyObjPtr->internalRep.twoPtrValue.ptr2;', 1),
        ('(VOID *) mPtr->numKey', '(VOID *)(intptr_t) mPtr->numKey', 1),
    ],
    'pTk/mTk/generic/tkStyle.c': [
        ('(int) Tcl_GetHashValue(entryPtr)', '(int)(intptr_t) Tcl_GetHashValue(entryPtr)', 2),
        ('(ClientData) elementId', '(ClientData)(intptr_t) elementId', 1),
    ],
    'pTk/mTk/unix/tkUnixMenu.c': [
        ('(TkMenuPlatformEntryData) ((65 * mePtr->height)',
         '(TkMenuPlatformEntryData)(intptr_t) ((65 * mePtr->height)', 1),
        ('(TkMenuPlatformEntryData) ((75 * mePtr->height)',
         '(TkMenuPlatformEntryData)(intptr_t) ((75 * mePtr->height)', 1),
        ('(TkMenuPlatformEntryData)\n\t\t\t((80 * mePtr->height) / 100)',
         '(TkMenuPlatformEntryData)(intptr_t)\n\t\t\t((80 * mePtr->height) / 100)', 1),
        ('(TkMenuPlatformEntryData)\n\t\t\tmePtr->height',
         '(TkMenuPlatformEntryData)(intptr_t)\n\t\t\tmePtr->height', 1),
        ('(int) mePtr->platformEntryData', '(int)(intptr_t) mePtr->platformEntryData', 3),
    ],
    'pTk/mTk/generic/tkCursor.c': [
        ('(unsigned int) cursor', '(unsigned int)(intptr_t) cursor', 1),
    ],
    'pTk/mTk/generic/tkBind.c': [
        ('(Display *) number', '(Display *)(intptr_t) number', 1),
    ],
    'pTk/mTk/generic/tkCanvUtil.c': [
        ('p = (char *) (dash->number > (int) sizeof(char *)) ?',
         'p = (dash->number > (int) sizeof(char *)) ?', 1),
        ('ptr = (char *) ( dash->number > sizeof(char *)) ?',
         'ptr = ( dash->number > sizeof(char *)) ?', 1),
    ],
    'pTk/mTk/additions/imgXPM.c': [
        ('(char *) color1', '(char *)(intptr_t) color1', 3),
        ('Tcl_SetHashValue(hPtr, (char *) data);',
         'Tcl_SetHashValue(hPtr, (char *)(intptr_t) data);', 1),
        ('col = (int)Tcl_GetHashValue(hPtr);',
         'col = (unsigned int)(intptr_t)Tcl_GetHashValue(hPtr);', 2),
    ],
    'pTk/ptkCanvGroup.c': [
        ('(char *) id', '(char *)(intptr_t) id', 2),
    ],
    'pTk/mTk/generic/tkCanvas.c': [
        ('(char *) id', '(char *)(intptr_t) id', 3),
        ('(char *) searchPtr->id', '(char *)(intptr_t) searchPtr->id', 2),
        ('(char *) itemPtr->id', '(char *)(intptr_t) itemPtr->id', 2),
    ],
    'pTk/mTk/generic/tkListbox.c': [
        ('(char *)i', '(char *)(intptr_t)i', 12),
        ('(char *)first', '(char *)(intptr_t)first', 1),
        ('(char *)index', '(char *)(intptr_t)index', 1),
        ('(char *)(i + 1)', '(char *)(intptr_t)(i + 1)', 1),
        ('(char *)(i + offset)', '(char *)(intptr_t)(i + offset)', 2),
    ],
    'pTk/mTk/tclGeneric/tclTimer.c': [
        ('(Tcl_TimerToken) tsdPtr->lastTimerId',
         '(Tcl_TimerToken)(intptr_t) tsdPtr->lastTimerId', 1),
        ('(int)timerHandlerPtr->token', '(int)(intptr_t)timerHandlerPtr->token', 1),
    ],
}

ok = True
for path, subs in REPL.items():
    with open(path, encoding='utf-8') as fh:
        text = fh.read()
    orig = text
    for old, new, expected in subs:
        n = text.count(old)
        if n == 0 and new in text:
            print(f"  {path}: 이미 적용됨 {old[:50]!r}")
            continue
        if n != expected:
            print(f"FAIL {path}: {old!r} 기대 {expected}, 발견 {n}")
            ok = False
            continue
        text = text.replace(old, new)
        print(f"  {path}: {n}x {old[:50]!r}")
    if text != orig:
        with open(path, 'w', encoding='utf-8') as fh:
            fh.write(text)

sys.exit(0 if ok else 1)

# Tk86 API 패리티 현황

> 기준: `tk86-porting` Phase 17
> 공개 네임스페이스: `Tk86`
> `Tk86`은 기존 `Tk`를 대체하지 않는 영구 병렬 백엔드다.
> 완성 조건은 기존 Tk의 모든 위젯·API·자원을 독립적으로 제공하는 것이다.

## 공존과 독립성 전제

- 같은 설치본에 `Tk`와 `Tk86`가 포함된다.
- 두 백엔드는 서로 다른 프로세스에서 각각 독립적으로 사용한다.
- Tk86은 기존 Tk 모듈을 런타임에 로드하거나 호출하지 않고 독립 동작해야 한다.
- 같은 프로세스 혼용은 지원하지 않으며, `TkBackendGuard`는 미지원 혼용 방지용 안전장치로 유지한다.
- 기존 Tk의 Tix·파생 위젯·Canvas 사용자 정의 아이템·문서·이미지 자원도 Tk86의 필수 이식 대상이다.
- 전체 위젯 1:1 목록과 남은 항목은 [`TK86-WIDGETS.md`](TK86-WIDGETS.md)에서 관리한다.

## 구현 범위

| 영역 | 상태 | 비고 |
|---|---|---|
| MainWindow·Widget | 부분 구현 | 창 생성·파괴, pack/grid/place, bind, 변수·콜백, winfo 일부. `Derived` 기반 Component/ConfigSpecs/Delegates 지원 |
| 공통 호환 계층 | 부분 구현 | `Configure`·`Submethods`·`DelegateFor`·`Delegate`·`winfo*`/pack/grid/place/event/grab/focus/font/Busy·Unbusy/Getimage/tkwait·focusSave·grabSave/UnderlineAmpersand·SetAmpText·AddBindTag·SetBindtags·Walk·Descendants·scrollBind·ColorOptions·BalloonInfo·FindAltKeyTarget·SetFocusGrab·RestoreFocusGrab·AmpWidget·menu·PostPopupMenu·Palette·Darken·setPalette·clipboardKeysyms·pathname·bindDump·XEvent·Callback·privateData·TkHash·IS·atom·atomname·containing·RecolorTree·PrintConfig·ConfigSpecs·OnDestroy·ImageMethod Widget 편의 메서드·`Derived` 확장. `PASSIVE`·`METHOD`·`SETMETHOD`·`SELF`·`CHILDREN`·다중 대상·해시 대상·`ConfigDefault`·`ConfigAlias`·`Configured`·파괴 시 정리 지원. 다중·ADVERTISED·중첩 DESCENDANTS·alias chain 회귀 보강·Containing/Widget 경로 조회·ASkludge·Frame FindMenu·MainWindow/Toplevel FindMenu·MainWindow Existing·BusyRecurse·Frame CreateOptions·Image Tk_image·Balloon ButtonUp·Toplevel -menu 연동·Toplevel Icon·Toplevel CreateOptions·CancelRepeat/RepeatId·ForwardEvent/PassEvent·tabFocus·InitObject/Populate/_OnDestroy/_Destroyed |
| 위젯 옵션 노출 | 기본 완료 | 네이티브 옵션, Tk86 전용 옵션 registry, `configure`/`cget` 병합, `-bg`·`-bd` 별칭 5필드 정규화와 전체 `configure` 옵션명 중복 제거. Dirlist/DirTree 포함 27개 위젯의 옵션 왕복·고유성 검증 |
| 핵심 위젯 | 부분 구현 | native Tcl 기본 동작, Button·Checkbutton·Radiobutton `Invoke`, Entry `wordstart`/`wordend`/`deltainsert`/`Backspace`/`Transpose`/`Paste`/`getSelected`/`SeeInsert`, Listbox SetList/selectAll/unselectAll/getSelected/deleteSelected/clipboardPaste와 Cut/Paste/Clear 가상 이벤트 제공. Text·Entry·Listbox·Canvas의 CamelCase 별칭을 실제 메서드로 노출. Button Enter/Leave/butDown/butUp/AutoInvoke/AmpWidgetPostHook, Panedwindow MarkSash/DragSash/ReleaseSash/Motion/Cursor/Leave, Frame Menubar 지원. Frame freeze_on_map/queuePack/packscrollbars/sbset/Default(bind/focus/menu/selection 위임), bindClass/bindAll/unbindClass/unbindAll/unbind와 파괴 시 콜백 정리 지원 |
| Toplevel·Wm | 부분 구현 | title/geometry/attributes/grid/iconposition 오프셋 해석, protocol, manage/forget/stackorder/iconphoto 포함 주요 wm 하위 명령·AnchorAdjust·Popup(-popover/-popanchor/-overanchor)·WmDeleteWindow/MoveResizeWindow/Post/전체 화면 크기 FullScreen Widget 메서드·FG_Create/FG_Destroy/FG_BindIn/FG_BindOut/FG_In/FG_Out |
| Tcl/Tk 8.6 고수준 | 부분 구현 | `tk` scaling/appname/windowingsystem/inactive/caret/scaling 등 Widget 편의 포함/useinputmethods, `event`, `grab`, `option`, focus 순회, tk 대화상자 래퍼 |
| ttk 고수준 | 부분 구현 | theme names/create/settings script·callback, element names/create/options, style layout/layoutTree, state/instate/identify, Treeview exists/index/tag/xview/yview, Notebook tab/hide/show, Combobox popdown |
| Canvas·Text 고수준 | 부분 구현 | 전체 주요 Tcl 하위 명령과 Perl/Tk식 별칭, tag/mark/edit/search/replace/peer/window/image |
| Photo 고수준 | 부분 구현 | get/put/copy/transparency/blank/redither/read/write/data, configure 전체/옵션 spec, image names/types |
| Menu | 부분 구현 | `Menu::Item` wrapper invoke/configure/cget/delete/type, entryconfigure 전체/단일 옵션, 항목 추가·삽입(index 반환)·삭제·콜백·variable·invoke·post/unpost/Post·Unpost·PostOverPoint(global grab·focus 복원)·activate·xposition/yposition·GenerateMenuSelect, image/compound/menu clone·FindName/FirstEntry/NextEntry/typeIS/FindMenu/TraverseWithinMenu·cascade -menuitems·BalloonInfo·AmpArgs·MasterMenu·UpArrow/DownArrow/LeftArrow/RightArrow/NextMenu·Enter/Leave/Motion/ButtonDown/Invoke/Escape/RestoreOldGrab·tearOffMenu·tkMenuDup·CreateArgs·InitObject·Menubutton·command -button |
| Menubutton·Optionmenu | 부분 구현 | 메뉴 생성·항목 추가, 선택 값·라벨·콜백·옵션 교체. Optionmenu는 단일 옵션·전체 configure 조회와 native 옵션 위임 지원. Menubutton은 Post·Unpost·PostFirst·ButtonDown·ButtonUp·Motion·Enter·Leave·FindMenu와 Enter/Leave/Button/B1-Motion 인스턴스 바인딩, menu command/cascade/checkbutton/radiobutton/entryconfigure/entrycget 편의 API 지원. 파괴 시 전역 추적 menubutton 정리 |
| Scrolled | 부분 구현 | 파생 프레임, configure 전체/단일 옵션, 가로·세로 스크롤바, `o` 자동 숨김·`-autohidetime` 지연, 코너 위젯·corner 배경 상속/raised relief/sync_corner_color, 배치 변경, 내부 위젯 메서드 위임 |
| DialogBox·Dialog | 부분 구현 | 버튼·메시지·bitmap/image/font·grab/global grab·focus 저장/복원·Popup 옵션·선택 대기·명령/showcommand 콜백·buttons/default/cancel cget·configure 전체/단일 옵션(커스텀 옵션 행 포함)·-title/-foreground/-background 전파·기본 버튼 active 표시·버튼 Return·Escape·Dialog message justify/wraplength/anchor·iconname |
| ErrorDialog | 부분 구현 | 오류 대화상자·스택 추적·싱글톤·정리 콜백·appendtraceback 재설정 |
| Spinbox | 부분 구현 | Tcl 8.6 Spinbox 명령, Entry 상속 API, Invoke 반복·Button1·Motion·Button1Release |
| Scale | 부분 구현 | Tcl 8.6 Scale 명령, get/set/identify/coords 위임, Increment(big/little)·Activate·Enter/Leave·ButtonDown/Drag/ButtonUp·ControlPress·EndDrag |
| Scrollbar | 부분 구현 | Tcl 8.6 Scrollbar get/set/Needed, Callback 명령 리스트 호출, ScrlByUnits/ScrlByPages/ScrlToPos/ScrlTopBottom·Enter/Leave/Motion/ButtonDown/ButtonUp/Select/StartDrag/Drag/EndDrag |
| ColorSelect·ColorDialog | 부분 구현 | named color, configure 전체/단일 옵션, RGB/HSB/CMY 스케일, 미리보기, Accept/Cancel, palette Add/Delete·-palette·add_color/delete_color/set_palette |
| FileSelect | 부분 구현 | 디렉터리·파일 목록, configure 전체/단일 옵션, 다중 선택, filetypes·typevariable·filetype Optionmenu UI, 기본 확장자, overwrite 확인, 글로브/정규식 필터, 다중 선택, 생성·검증·모달 선택, `FDialog` 래퍼 |
| BrowseEntry | 부분 구현 | LabEntry·Button·popup Listbox, choices·insert/get·listcmd·browsecmd/browse2cmd·variable·state·readonly·arrowimage·autolimit/autowidth·labelFont/labelForeground/labelBackground·목록 키/클릭 바인딩·popup global grab/restore·MSWin32 style popup 위치·solid/raised relief·hover 선택·space/Return/LbCopySelection/LbIndex/ButtonHack·LabEntryWidget/ButtonWidget/ListboxWidget·shrinkwrap/updateListWidth/limitheight/_max·SetBindings |
| ProgressBar | 부분 구현 | Canvas 기반 값·variable trace·from/to·길이/폭 화면 단위·0 크기 자동 계산·색상 구간·블록/gap·resolution·방향 anchor·anchor/variable 접근자 |
| MsgBox | 부분 구현 | 4개 builtin bitmap/Image icon·6개 대소문자 무시 type·message/detail/title·default 검증/active 표시·modal Show·focus/grab 복원·transient·Subwidget 버튼·버튼 순서·Return/Escape/Alt-Key·파괴 중 cancel 반환·underline·separator/justify/wraplength |
| Table | 부분 구현 | Canvas viewport+place 셀, put/get·totalRows/Columns·Posn·see·clear·x/y view·방향별 지연 스크롤바·고정 행/열 mask·viewport 밖 셀 unmapped·visibleCells·-lazycells proxy 셀·rows/columns 축소 시 범위 밖 셀 정리·Create·scrollbars/fixedrows/fixedcolumns·sizeN/total/constrain 유틸리티·FocusChildren/QueueLayout/Layout/SlaveGeometryRequest/LostSlave/_init/_view/상수 |
| NoteBook | 부분 구현 | 탭 Button·페이지 Frame, add/pages/page_widget/pageconfigure 전체/단일 옵션/raise/delete, underline/state, createcmd 1회·raisecmd, Next/Prev·Control-Tab·FindMenu, 탭 폭 자동 축소·drag 재배치·move_page, -dynamicgeometry 본문 크기 정책·raised 활성 페이지 조회·identify/MouseDown/MouseUp/FocusNext/SetFocusByKey/BalloonInfo·ClassInit/NoteBookFind·MasterGeomProc/SlaveGeometryRequest/LostSlave/ClientGeomProc/QueueResize/Resize/InitTabSize/TraverseToNoteBook |
| TextEdit | 부분 구현 | TextUndo 상속, EditMenuItems·FileMenuItems, Push/PopUndo·Redo·OperationMode·Load/Save(SaveAs 폴백)/IncludeFile·ConfirmDiscard·MarkSelectionsSavePositions/Restore·GetMarkedSelectedLineNumbers·insert/deleteStringAtStartOfSelectedLines·clipboardCut/Paste·Column_Copy_or_Cut/clipboardColumnCut/Paste·lowercase insert/delete·InsertKeypress merge·GlobCount/addGlobStart/addGlobEnd, 선택 줄 indent/unindent/comment/uncomment, 괄호·중괄호·대괄호·따옴표 쌍 highlight tag, KeyRelease/ButtonRelease 자동 강조, GUI callback queue와 Increment/Set/Get·schedule/cancel/restart·SetCursor/insert/delete/OverstrikeMode 콜백 재시작·ClassInit F5-F8 클래스 바인딩·InitObject·debug_code_f1/f2·searchForBaseCharacterInPair |
| Tiler | 부분 구현 | Frame+grid 행/열 배치, Manage/ManageGeometry/Forget·Layout·scroll·moveto·yview·-propagate·-yscrollcommand·ClassInit/FocusIn 클래스 바인딩 |
| Adjuster | 부분 구현 | separator·button, packAfter·packForget·packAdjust·Restore·slave_expand_off·slave·side·vert, 실제 드래그 크기 조절·-delay 가이드·resize cursor, 더블 클릭 -restore 원복·SizeChange/Mapped·delta_width/delta_height·delta_width_bar/delta_height_bar |
| IconList | 부분 구현 | Canvas+스크롤바, Add/Get/Delete/DeleteAll/Size/Selection/Curselection/Index/See/Arrange, browsecmd·ReturnKey·Reset·Double1·FocusIn/FocusOut·AutoScan/Leave1, drag 범위 선택·자동 스캔·-itemwidth/-itemheight·-autocenter·-anchor |
| ColorEditor | 부분 구현 | Toplevel+ColorSelect, menubar File/Colors/Help, attribute menu·status label/Toplevel·Set Palette(Tk palette engine)·palette/add_color/delete_color/set_palette·set_title(highlight 반영)·Apply/Close/Show |
| TList | 부분 구현 | Listbox 기반 text 모드·HList 기반 image 모드·XDND 옵션 전달, 계층 entry·indent/+/− indicator·open/close/toggle·addchild·entry insert/delete/entrycget/entryconfigure 전체·단일 옵션/get/selection/anchor/nearest/see·command/browsecmd·selectAll/unselectAll/getSelected/deleteSelected/clipboardCopy/Cut/Paste·dragsite/dropsite·실제 drag/drop 콜백과 가상 이벤트·Up/Down/Control-Home/End 키 탐색·KeyboardBrowse/KeyboardActivate·Double1·Next/Prior·GetNearest·DirKey·info size/up/down/left/right·info anchor/next/prev/data·HList nearest/GetNearest 헤더 보정·disabled 필터·xview/yview·KeyboardHome/KeyboardEnd·UpDown/ShiftUpDown/LeftRight·native selection anchor/Shift/Ctrl 동기화·Button1/ShiftButton1/CtrlButton1/Button1Motion/ButtonRelease1/ButtonRelease_1/Control_ButtonRelease_1/Control_B1_Motion/B1_Enter/AutoScan·CancelRepeat/RepeatId |
| HList | 부분 구현 | Canvas 기반 add/info/entrycget/get/hide/show/selection/anchor/selectAll/getSelected/deleteSelected, multi-column itemCreate/Configure(전체·단일 옵션)/Cget/Delete, header 렌더링·header configure(전체·단일 옵션)·indicator create/configure/cget/delete/exists/size(전체·단일 옵션)·x/y scrollcommand·dragsite/dropsite·clipboard Copy/Cut/Paste·실제 drag/drop 콜백과 가상 이벤트·Up/Down/Control-Home/End/space/Return 키 탐색·Shift/Ctrl 클릭·CreateArgs·Button1/ShiftButton1/CtrlButton1/Button1Motion/ButtonRelease1/ButtonRelease_1/Control_ButtonRelease_1/Control_B1_Motion/B1_Enter/AutoScan/Double1/KeyboardActivate/KeyboardBrowse·CancelRepeat/RepeatId·BalloonInfo 해시 항목 메시지 |
| FloatEntry | 부분 구현 | Entry 기반 value·invoke·post/unpost·FocusIn·configure value/command·CODE/ARRAY/문자열 callback·Escape/Return·highlightthickness 기본 0·TixGrid -editclass 편집기 |
| TixGrid·ItemStyle | 부분 구현 | 2차원 셀 set/get/unset/size·-state disabled 상호작용 차단·widget background·widget/cell font·widget/cell foreground·cell text/image -background/-foreground/-selectforeground/-anchor/-justify/-underline/-padx/-pady(-size/-pad0/-pad1, auto/chars)·가변 행/열 렌더링·-formatcmd와 format grid/border 배경/테두리/선택색·leftmargin/topmargin 고정 마진 영역·sort(-type/-order/-key/-command)·마진 XDND export/drop·selection(set/adjust/toggle/includes/clear 범위)/nearest·index/info/exists/bbox·xview/yview/geometryinfo(뷰포트 크기)·범위 move·selection 그리기·Select/SelectSingle/SetAnchor/SetEdit/DoneEdit/CheckEdit/SetFocus/DirKey/Return/Space/GetState/SetState/GoState/ChgState·GoState_* 상태 머신 핸들러 54개·Button_1/Shift_Button_1/Control_Button_1/ButtonRelease_1/B1_Motion/Control_B1_Motion/Double_1/B1_Leave/B1_Enter/Control_B1_Leave/Control_B1_Enter/AutoScan/StartScan/DoScan/Button_Motion/Control_Button_Motion/Button_Leave/Control_Button_Leave·-itemtype/-floatingcols/-floatingrows/-sizecmd/-selectborderwidth·row/column selectunit·Entry 셀 편집기·Tab/Shift-Tab 이동·editnotify/editstart/editdone·클릭 browse·dragsite/dropsite·dragsiteSet/Clear·dropsiteSet/Clear·-dragcmd/-dragcommand·-dropcmd/-dropcommand·가상 이벤트·이미지 셀 드래그·CopyCell/CutCell/PasteCell 클립보드·SelectionOwnCell/drag-start PRIMARY 연동·방향키/Home/End/space/Return 탐색·Shift/Ctrl 클릭·Shift+방향키 범위 선택·PasteSelection/DropSelection PRIMARY drop·-xdndcommand X11 XDND drop |
| Pixmap·TixPixmap | 부분 구현 | XPM 파서와 Photo 기반 Pixmap 이미지 |
| Tree·DirTree·Dirlist | 부분 구현 | HList 기반 계층 트리·이미지 indicator·경로 regex·-openwait 비동기 opencmd·디렉터리 탐색·Photo 아이콘·Dirlist/DirTree name/size/date/type 정렬·showsymlinks marker·Dirlist 배치 지연 로딩·DirTreeDialog |
| Balloon·NBFrame·Pane | 부분 구현 | 풍선 도움말(화면 경계 보정 포함)·Popup/SetStatus/ClearStatus/Subclient/ButtonDown/Motion/SwitchToClient/Verify/grabBad·탭 프레임(-dynamiclayout 탭 폭 축소·move)·스크롤 가능한 Pane(QueueLayout/Layout/AdjustXY/Manage/SlaveGeometryRequest/LostSlave/xyview) |
| TextList·Reindex* | 부분 구현 | Text 기반 목록 API, selectAll/getSelected/deleteSelected/clipboardCopy/Cut/Paste, SetList·getChar/indexChar/insertChar/deleteChar·tag/mark element/char API, Up/Down·Control-Home/End·Copy/Cut/Paste/SelectAll/Clear 바인딩과 Reindex 파생 클래스, -selectmode 옵션·BeginSelect/BeginExtend/BeginToggle/Motion/ExtendUpDown/DataExtend/AutoScan/ButtonRelease_1 |
| Animation | 부분 구현 | Photo 프레임·재생/일시정지/재개/정지·fast_forward/reverse·set_period, GIF 다중 프레임 add_gif/load_gif·clear_frames·delay/loop/disposal 해석·blank 처리 |
| FBox·FDialog | 부분 구현 | FileSelect 기반 getOpenFile/getSaveFile/getExistingDirectory·-directoryonly 래퍼, 공개 UI·콜백 메서드 29개·-type/-force/-sortcmd·FDialog 래퍼 |
| LabEntry·LabFrame·LabRadiobutton | 부분 구현 | Label+Entry, Label+내부 Frame, 다중 Radiobutton. LabFrame은 place 기반 acrosstop·font/foreground/borderwidth/relief/background 매핑·labelside 전환 지원. LabRadiobutton은 기본 내부 variable·-value·전체 option 위임 지원 |
| Font | 부분 구현 | 생성·설정·configure 전체/옵션 조회·families/names/create·metrics 목록·measure, `Pattern`·X11 field getter·bare point/pixel·Clone, `Name` 스칼라/리스트(XListFonts) 문맥 |
| Clipboard·After | 부분 구현 | Widget 메서드, 함수형 타이머, `Tk86::After` 객체·repeat/once/time·widget 파괴 시 취소 |
| ttk | 부분 구현 | 18개 위젯 생성·주요 동작, 전체 옵션 configure/cget 왕복과 파괴·재생성 수명 검증 |
| Photo·Bitmap | 부분 구현 | 공통 Image 기반, PNG/GIF/PPM, libjpeg JPEG 읽기·쓰기, XBM Bitmap |
| Canvas | 부분 구현 | 표준 아이템·태그·8.6 `imove`/`moveto`/`rChars`, scan/select/raise/lower, `group`/`grid` 호환 계층·AutoScrollRegion/updateScrollRegion·get_corners·BalloonInfo 항목 메시지 |
| Text·Entry | 부분 구현 | Tcl 8.6 명령, ROText 읽기 전용·ClassInit·bindRdOnly 클래스 바인딩, TextUndo undo/redo·insert_UNDO/delete_UNDO. Text selectAll/selectLine/selectWord/Backspace/InsertKeypress/GotoLineNumber/태그 텍스트 조회·삭제·FindAll/FindNext/FindAndReplaceAll/ReplaceSelectionsWith·FindPopUp/FindAndReplacePopUp·markExists/insertTab/deleteToEndofLine/openLine/NextPara/PrevPara/ScrollPages/Contents/SelectTo/ResetAnchor/Transpose/MenuLabels/SearchMenuItems/GetMenu/KeySelect/Tk 커서 겸용 Delete/Tag·Tags(Tk86::Text::Tag 프록시)·파일핸들 tie(TIEHANDLE/PRINT/PRINTF/WRITE)·AutoScan/B1_Leave/GotoLineNumberPopUp/WhatLineNumberPopUp/Destroy 태그 캐시 정리/ViewMenuItems·clipboardPaste/clipboardColumnCopy/Column_Copy_or_Cut·선택 대체 Insert/UpDownLine/adjustSelect/Button1/B1_Motion/Button2/Motion2/ButtonRelease2, Text column clipboard와 SetCursor, Entry word/backspace/transpose/paste·ClosestGap/SetCursor/InsertSelection·KeySelect·Tcl 인덱스/Tk 커서 겸용 Insert/Delete·Button1/MouseSelect/Motion/AutoScan/Shift_1/Control_1/Button_2/B2_Motion/ButtonRelease_2/Button1Release/tabFocus API 지원. 표준 Cut/Copy/Paste 가상 이벤트 검증 |
| 이벤트·타이머 | 부분 구현 | `fileevent`, `doOneEvent`, `after`, 가상 이벤트. Canvas·Text tagBind와 배열 bind, 외부 callback rename/delete·after 취소 정리, trace operation/callback 단위 삭제 |
| 변수 | 부분 구현 | 스칼라·배열·해시, 중첩 리스트·딕셔너리, `REF` 스칼라. 배열·해시 연산 실패 롤백과 Tcl trace 오류 시 refcount 안전성 완료. 중첩 직접 수정은 `Sync`로 명시 반영 |
| IO | 부분 구현 | Tcl 채널 기반 자식 출력, 줄 버퍼, 종료 상태, 반복 wait, Event::IO PerlIO read/readline/getc 혼합 보존 |

JPEG는 시스템 libjpeg을 우선 사용하고, 없으면 C11/PIC로 빌드한 번들 JPEG 6b로
폴백한다. `Photo::data(-format => 'jpeg')`는 base64 JPEG을 반환하고 `write`는 raw
JPEG 파일을 기록한다. `read`·`put`은 JPEG 경로에서 raw·base64·`Tk86::Binary`
입력을 내용으로 자동 감지하며, 그 외 형식은 Tcl/Tk에 위임한다. `-fast` 읽기 옵션과
`-quality`·`-smooth`·`-optimize`·`-progressive`·`-grayscale`·`-from`·`-background`
쓰기 옵션을 지원한다. Tcl 옵션 약어, 1~4개 좌표, Tcl 정수 표기, 중복 `-format`의
마지막 값 선택도 따른다.

## 알려진 격차

- `Tk86::Derived`는 `PASSIVE`·`METHOD`·`SETMETHOD`·`SELF`·`CHILDREN`·`DESCENDANTS`·`ADVERTISED`·`CALLBACK`·다중 대상·해시 대상·`ConfigDefault`·`ConfigAlias`·`Configured`를 지원한다. `ConfigChanged`는 idle 단위로 병합되고 파괴 시 취소되며, 파괴 시 ConfigSpecs·값·advertised subwidget 상태를 정리한다. DESCENDANTS는 중첩 child까지 재귀 순회하며, 다중 대상·중첩 배열·다중 키 해시 대상·ADVERTISED·alias chain 조합을 검증했다. 복잡한 ConfigSpecs 조합과 부모·직접 파괴 시 cleanup, callback array의 CODE·객체·메서드 대상 위젯 우선 인자 전달을 검증했다.
- `Menu`는 방향키 탐색(`UpArrow`/`DownArrow`/`LeftArrow`/`RightArrow`)과 `NextMenu`, `Enter`/`Leave`/`Motion`/`ButtonDown`/`Invoke`/`Escape`, `RestoreOldGrab`, `tearOffMenu` 공개 래퍼를 제공한다. `tkMenuDup`은 메뉴 옵션·항목·cascade 하위 메뉴·변수/콜백 공유·bindtags를 재귀적으로 복제한다. `NextEntry`는 menubar의 cascade 항목에서 하위 메뉴를 게시하고 첫 항목을 활성화한다.
- `Menu::add`와 `Menu::insert`는 Tcl 숫자 인덱스를 반환한다. Perl 스타일 항목은 `Command`·`Cascade` 등만 `Menu::Item` 객체로 반환한다.
- `Menu::clone`은 label·accelerator·state·image·compound·variable·value/onvalue/offvalue·menu·색상/폰트와 command callback을 복사한다. clone과 원본은 같은 Perl variable·callback을 공유하며, `Menu::Item` wrapper는 invoke/configure/cget/delete/type을 제공한다.
- `DialogBox`·`Dialog`는 기본/취소 버튼·버튼별 Return·`-global` grab·Popup 위치 옵션·이전 focus/grab 저장·복원, `-focus`, `-title`, `-foreground`/`-background`의 하위 위젯 전파, CODE/ARRAY/Callback 명령 콜백을 제공한다. Dialog는 `iconname`과 message label의 `-justify`/`-wraplength`/`-anchor` 옵션을 제공한다. 잘못된 default/cancel 버튼 이름은 경고한다.
- `ColorSelect`는 named color 팔레트·palette 선택 동기화·RGB/HSB/CMY·미리보기·hex 변환·scale 변경 반영을 제공한다. `ColorDialog`는 color space를 전달하고 `ColorEditor`는 ApplyDefault·키 바인딩을 제공한다. palette Add/Delete 버튼과 `-palette`·`add_color`·`delete_color`·`set_palette` API를 제공한다. 중복 추가는 기존 항목을 선택하고, `set_palette`는 중복과 무효 색상을 걸러낸다.
- `FileSelect`는 엔트리·목록 선택, 다중 선택, filetypes, typevariable, 기본 확장자, filter/regexp/verify, 명령 callback, overwrite 확인, `FDialog` 래퍼를 제공한다. `FBox`·`FDialog`는 `-multiple`·`-filetypes`·`-type`·`-force`·`-sortcmd` 옵션과 getOpenFile/getSaveFile/getExistingDirectory, 공개 UI·콜백 메서드 29개를 제공한다. filetype 선택 Optionmenu와 typevariable 동기화도 제공한다.
- `Tk86::After`는 once/repeat·time·cancel·widget 자동 취소를 제공한다. Canvas·Text `tagBind`와 배열 bind는 원본 callback을 보존하고 위젯 파괴 시 등록 callback을 해제한다. callback 명령은 Tcl command token으로 삭제하므로 외부 rename 뒤에도 안전하게 정리되며, 외부 Tcl `after cancel`은 다음 after/afterInfo/afterCancel 호출에서 registry를 정리한다. Widget bind/unbind와 Canvas·Text tagBind는 실제 Tcl bind 스크립트를 조회해 외부 교체·해제를 감지하고 stale Perl callback 명령을 해제한다.
- 모달 대화상자는 표시 전 idle 갱신과 안전한 grab/release를 사용한다. 표시 불가 창에서는 grab 실패를 무시하고 대화상자 루프 자체는 계속 동작한다.
- `ROText`는 읽기 전용 키·붙여넣기 바인딩과 복사만 제공하며 기존 Perl 메뉴 통합은 없다. `Text::bindRdOnly`는 편집 차단·Escape/Control-slash/Control-backslash 선택 조작을 클래스 태그에 등록한다.
- `TextUndo`는 텍스트 스냅샷 기반 undo/redo와 함께 태그 범위·마크 위치를 보존·복원하고 Undo/Redo가 포함된 `EditMenuItems`를 제공한다. Push/PopUndo·Redo, ShiftRedo, OperationMode, AddOperation, FileName, PerlIO_layers, EmptyDocument, Load, Save, IncludeFile, FileMenuItems, ConfirmDiscard, ConfirmEmptyDocument, ConfirmExit, MarkSelectionsSavePositions, RestoreSelectionsMarkedSaved, GetMarkedSelectedLineNumbers, insertStringAtStartOfSelectedLines, deleteStringAtStartOfSelectedLines, lowercase insert/delete, InsertKeypress, clipboardCut/Paste, Column_Copy_or_Cut, clipboardColumnCut/Paste, GlobCount, addGlobStart, addGlobEnd, TextUndoFileProgress, CloseFileProgress도 지원한다. `GlobStart`/`GlobEnd`·`GlobStart_UNDO`/`GlobEnd_UNDO`·`insert_UNDO`/`delete_UNDO` 역연산·`ClassInit`·`<<Undo>>`/`<<Redo>>` 바인딩도 제공한다.
- `Frame`은 `-label`·`-labelVariable`·`-labelPack`으로 라벨 서브위젯을 생성·배치하고 `label`/`labelVariable`/`labelPack` 접근자를 제공한다. Frame 파생 위젯도 동일 옵션을 상속한다. `CreateOptions`/`CreateArgs`로 생성 시 전용 옵션을 분리한다.
- `BrowseEntry`는 choices·목록 선택·listcmd/browsecmd·variable·state(readonly 포함)·arrowimage·autolimitheight·autolistwidth·팝업 현재 값 선택·Return/Escape/클릭 바인딩·팝업 global grab과 이전 grab 복원을 제공한다. MSWin32 style 팝업 위치와 solid/raised relief, hover에 따른 목록 선택을 지원한다.
- `ProgressBar`는 값·variable write trace·길이/폭·색상 구간·블록/gap·resolution·e/s 방향 채움·음수 범위를 제공한다. `-length`/`-width`의 화면 단위(`i`/`c`/`m` 등)를 픽셀로 변환하고, 0 크기는 값 범위와 기본 두께로 자동 계산한다.
- `MsgBox`는 builtin bitmap과 Image 아이콘·대소문자 무시 type·message/detail·default 검증과 active 표시·modal Show·이전 focus/grab 복원·viewable parent transient·버튼 Subwidget·타입별 버튼 순서·Return/Escape/Alt-Key·underline·separator/justify/wraplength를 제공한다. Show 중 파괴되면 cancel 동작을 반환한다. Unix/X11 범위에서 검증했으며 Windows/aqua 네이티브 스타일은 범위 제외다.
- `Table`은 Canvas viewport+inner Frame에 셀을 `place`로 배치하고 `xview`/`yview`·`see`·방향별 scrollbar·`-fixedrows`/`-fixedcolumns` 실제 freeze mask를 제공한다. 셀 크기는 현재 ReqWidth/ReqHeight에서 매 레이아웃마다 재계산하고, viewport 밖 셀은 `place`에서 제외해 mapped window 수를 제한하며 `visibleCells`로 현재 배치된 셀을 조회한다. `rows`/`columns`를 줄이면 범위 밖 셀을 파괴하고, `Create`·`scrollbars`·`fixedrows`·`fixedcolumns` 편의 메서드를 제공한다. 기본 모드에서는 셀 위젯을 eager 생성하고, `-lazycells` 모드에서는 문자열 셀을 `Tk86::Table::Cell` proxy로 저장해 viewport에 들어올 때 실제 Label을 생성·퇴장 시 unrealize한다.
- `NoteBook`은 탭 버튼·페이지 전환·underline/state·createcmd 1회 실행·raisecmd·Next/Prev·Control-Tab·FindPage/FindMenu·활성 페이지 삭제 후 자동 선택을 제공한다. 탭 위치 기반 `identify`, `MouseDown`/`MouseUp`, `FocusNext`, `SetFocusByKey`, 페이지별 `BalloonInfo`, `ClassInit` 클래스 바인딩과 `NoteBookFind`를 제공한다. 탭 폭은 탭 바 폭에 맞춰 자동 축소되고, 탭 버튼 drag로 순서를 재배치하거나 `move_page`로 이동할 수 있다. `-dynamicgeometry`가 꺼져 있으면(기본값) 가장 큰 페이지 크기를 예약하고, 켜져 있으면 현재 페이지만큼 본문 크기를 요청한다.
- `TextEdit`은 들여쓰기·주석·GUI callback queue, `EditMenuItems`, 커서 주변 `()`·`{}`·`[]`·`""`·`''` 쌍 highlight tag를 제공한다. `insert`/`delete`/`OverstrikeMode` 변경 시 GUI 콜백 큐를 재시작한다. `KeyRelease`·`ButtonRelease-1`에서 자동으로 쌍을 강조한다.
- `Tiler`는 Frame+grid 기반 행/열 배치, 가상 행 슬라이스, 스크롤 이동과 grid row/column weight를 통한 동적 셀 확장을 제공한다. `ScrlTiler`는 `Scrolled(Tiler)`로 동작한다. `ManageGeometry`/`Forget`/`SlaveGeometryRequest`/`change_size`와 `-propagate`·`-yscrollcommand`를 제공한다. `ClassInit`은 Configure/FocusIn/Up/Down/Prior/Next 클래스 바인딩을 등록한다.
- `Adjuster`는 separator·button, `packAdjust`, side별 resize cursor, 포인터 드래그에 따른 slave 크기 조절을 제공한다. `-delay`가 켜져 있으면 드래그 중 가이드 선을 표시하고 release 시 크기를 적용한다. `-restore`가 켜져 있으면 더블 클릭으로 첫 드래그 전 크기로 복원한다. `SizeChange`/`Mapped`와 `delta_width`/`delta_height`·`delta_width_bar`/`delta_height_bar` 공개 래퍼를 제공한다.
- `IconList`는 이미지·텍스트 셀 레이아웃, 다중 선택, anchor·range clear, 마우스·Shift/Ctrl 클릭, 방향키·Home/End·Return, prefix 검색(`Goto`), 실제 `See` 스크롤, command/browsecmd callback, anchor 기준 drag 범위 선택과 가장자리 자동 스캔을 제공한다.
- `ColorEditor`는 ColorSelect 내장·File/Colors/Help 메뉴·색상 attribute 메뉴·상태 label·Apply Default/Set Palette·`add_menu_item`/`delete_menu_item`·`-display_status`를 제공한다. `-display_status`가 켜지면 별도 상태 Toplevel에 적용 attribute와 대상 widget을 표시한다. 내장 ColorSelect의 palette/add_color/delete_color/set_palette를 위임한다. Set Palette는 `Tk86::Tk->setPalette`로 전체 Tk palette 엔진을 적용한다.
- Listbox `BalloonInfo`는 `@x,y` 위치의 항목 인덱스로 배열 메시지를 선택하고, 알 수 없는 옵션은 `undef`로 무시한다.
- `Text`는 `markExists`·`insertTab`·`deleteToEndofLine`·`openLine`·`NextPara`/`PrevPara`·`ScrollPages`로 줄·문단 편집과 페이지 이동을 처리한다.
- Listbox는 배열/스칼라 tie 인터페이스(`TIEARRAY`/`TIESCALAR`/FETCH/STORE/PUSH/POP/SHIFT/UNSHIFT/SPLICE/DELETE/EXISTS)를 제공한다. `clipEvents`/`xyIndex`/`UpDown`/`SelectAll`로 복사 전용 클립보드, 좌표→항목 매핑, 활성 항목 이동, 모드별 전체 선택을 처리한다. `BeginSelect`/`BeginExtend`/`BeginToggle`/`Motion`/`ExtendUpDown`으로 브라우즈·확장·다중 선택 조작을 수행한다. `DataExtend`/`Cancel`/`Cntrl_Home`/`Cntrl_End`/`Cntrl_backslash`로 키보드 확장·취소·처음/끝 이동을 지원한다. `AutoScan`/`ButtonRelease_1`로 드래그 자동 스크롤·릴리스 활성화를 지원한다.
- `Entry`는 `ClosestGap`·`SetCursor`·`InsertSelection`으로 클릭 위치·커서 이동·선택 삽입을 처리한다.
- `TList`는 Listbox 기반 계층 entry·indent/indicator·open/close/toggle·addchild·entry index와 표시 row 매핑·selection/anchor/nearest/see·command/browsecmd·font/height/width/select 색상 옵션을 제공한다. `dragsite`/`dropsite`의 set/clear·info, `-dragcommand`/`-dropcommand`, 실제 마우스 드래그·드롭과 `<<TListDrag>>`/`<<TListDrop>>` 가상 이벤트를 지원한다. image 모드는 HList backend를 사용해 `[path, text, image]` entry, 이미지 그리기, selection·nearest·itemconfigure/itemcget와 browsecmd/command/dragcommand/dropcommand, `<<TListDrag>>`/`<<TListDrop>>` 가상 이벤트 매핑을 지원한다. 공개 이벤트 래퍼 `Button1`·`ShiftButton1`·`CtrlButton1`·`Button1Motion`·`ButtonRelease1`·`ButtonRelease_1`·`Control_ButtonRelease_1`·`Control_B1_Motion`·`B1_Enter`·`AutoScan`·`Double1`을 제공하고 `CancelRepeat`/`RepeatId`로 자동 스캔 예약을 관리한다.
- `HList`는 Canvas 기반 행 목록, separator·indent·indicator·selection·browse/command·addchild·계층 삭제, 다중 column item API, header 렌더링·header divider drag column resize·dragsite/dropsite를 제공한다. 실제 마우스 드래그·드롭, `-dragcommand`/`-dropcommand`, `<<HListDrag>>`/`<<HListDrop>>` 가상 이벤트, Up/Down·Control-Home/End·space·Return 키 탐색, Shift-click 범위 선택·Control-click 토글을 지원한다. ItemStyle의 anchor/foreground/font/justify를 entry·header 렌더링에 적용하고 항목 옵션이 style을 덮어쓴다. `suspendDraw`/`resumeDraw`와 `AddMany`로 대량 entry를 한 번에 그린다. `-xdndcommand`로 X11 XDND drop target을 등록해 텍스트와 대상 entry를 받고, `-xdndexport`로 드래그한 entry 텍스트를 외부에 export한다. `BalloonInfo`는 y 좌표의 entry를 찾아 해시 키별 메시지를 돌려준다. 공개 이벤트 래퍼 `Button1`·`ShiftButton1`·`CtrlButton1`·`Button1Motion`·`ButtonRelease1`·`ButtonRelease_1`·`Control_ButtonRelease_1`·`Control_B1_Motion`·`B1_Enter`·`AutoScan`·`Double1`·`KeyboardActivate`·`KeyboardBrowse`를 제공하고 `CancelRepeat`/`RepeatId`로 자동 스캔 예약을 관리한다.
- `FloatEntry`는 Entry 기반 value·invoke·post/unpost·FocusIn 전체 선택·configure value/command·array callback·Escape unpost·Return invoke를 제공한다. grab은 매핑된 위젯에서만 시도하며, TixGrid `-editclass`로 셀 편집기로 선택할 수 있다.
- `TixGrid`는 `Select`/`SelectSingle`/`SetAnchor`/`myanchorGet`/`mynearest`/`SetEdit`/`DoneEdit`/`CheckEdit`/`SetFocus`/`DirKey`/`Return`/`Space` 공개 래퍼와 `GetState`/`SetState`/`GoState`/`ChgState` 지연 편집 큐, `split_s2a`를 제공한다. 원본 TixGrid의 레거시 `GoState_*` 상태 머신 핸들러 54개(단일·browse·multiple·extended·indicator 상태 포함)를 구현했고, `ChgState`는 매핑된 상태의 핸들러를 실행한다. 공개 마우스·스캔 래퍼 `Button_1`·`Shift_Button_1`·`Control_Button_1`·`ButtonRelease_1`·`B1_Motion`·`Control_B1_Motion`·`Double_1`·`B1_Leave`·`B1_Enter`·`Control_B1_Leave`·`Control_B1_Enter`·`AutoScan`·`StartScan`·`DoScan`·`Button_Motion`·`Control_Button_Motion`·`Button_Leave`·`Control_Button_Leave`를 제공한다.
- `TixGrid`는 2차원 셀·selection 시각화·nearest·format·이미지 셀·grid line·Entry 기반 셀 편집기·Tab/Shift-Tab 셀 이동·`editnotifycmd`/`editstartcmd`/`editdonecmd`·클릭 browse·드래그/드롭을 제공한다. `dragsite`/`dropsite`의 `get`·`set`·`clear`와 `dragsiteSet`/`Clear`·`dropsiteSet`/`Clear`, `-dragcmd`/`-dragcommand`·`-dropcmd`/`-dropcommand`, 점선 드래그 피드백, `<<TixGridDrag>>`·`<<TixGridDrop>>` 가상 이벤트와 이미지 셀 드래그를 지원한다. CopyCell/CutCell/PasteCell과 캔버스 `<<Copy>>`·`<<Cut>>`·`<<Paste>>` 바인딩으로 클립보드 연동을 제공하고, SelectionOwnCell과 드래그 시작 시 PRIMARY selection을 export한다. 방향키·Control-Home/End·space·Return으로 활성 셀을 이동·선택·호출하고 Shift-click·Shift+방향키 범위 선택과 Control-click 토글, PRIMARY selection 기반 PasteSelection/DropSelection을 지원한다. `-editclass`로 Entry 계열 셀 편집기를 선택할 수 있다. `-xdndcommand`로 실제 X11 XDND drop target을 등록해 UTF8_STRING 텍스트를 셀 좌표와 함께 받는다. Widget의 `XDNDBegin`/`XDNDMotion`/`XDNDDrop`/`XDNDCancel`로 XDND source도 시작할 수 있다. `-xdndexport`가 켜지면 TixGrid 셀 드래그가 포인터 grab과 함께 XDND source로 외부에 텍스트를 export한다. Tix 원본 옵션인 `-itemtype`·`-floatingcols`·`-floatingrows`·`-sizecmd`·`-selectborderwidth`를 제공하고, `selection adjust`는 기존 범위를 대체하며 `selection clear x y`는 지정 셀·단위만 제거한다. 파괴 시 대기 편집 큐·스캔 타이머·indicator 상태를 정리한다.
- `Tree`는 `OpenCmd`·`CloseCmd`·모드·`add_pathimage` regex 기반 image indicator·text fallback·HList 이미지 indicator 렌더링, Up/Down/Left/Right/Return 키 탐색, `-opencmd` 동적 자식 추가·`-closecmd`·`-ignoreinvoke`를 제공한다. `-openwait`로 `-opencmd` 실행을 지연해 비동기 로딩 중복 실행을 막고, 대기 중 파괴·닫기 시 예약 작업을 취소한다. `OpenCmd`는 자식 추가·indicator·show를 묶어 한 번만 다시 그린다.
- `DirTree`·`Dirlist`는 디렉터리 탐색 기본 경로를 제공한다. `Dirlist`는 folder/act_fold/srcfile/textfile/file Photo 아이콘, HList image+text 렌더링, `/` separator 기반 계층, `-sort` name/size/date/type/none 정렬과 디렉터리 재로드를 제공한다. `DirTree`는 `-sort` name/size/date/type/none과 `sortmode`를 제공한다. `DirTreeDialog`는 mustexist·Return/Escape·선택 갱신·안전한 grab과 showhidden/sort/showsymlinks/dircmd 전달을 제공한다. `-showsymlinks`로 심볼릭 링크에 `@` marker를 표시할 수 있다. `-lazyload`와 `-batchsize`로 대량 디렉터리를 배치 단위로 지연 로딩하며, 각 배치는 한 번만 다시 그린다. 파괴·재로드 시 대기 배치를 취소한다.
- `Balloon`은 attach/message/show/hide 기본형, `-state`(both/balloon/status)·`-statusbar` 상태바 연동·`-balloonposition`(widget/mouse/cursor) 위치 지정과 가상 화면 전체 경계 보정을 제공한다. `Motion`/`SwitchToClient`/`Verify`/`grabBad` 공개 래퍼로 포인터 추적·지연 전환·표시 검증·grab 상태 판정을 제공한다.
- `NBFrame`은 tab font/gap/underline/page state, 페이지 삭제 후 선택 복구, `move`, `-dynamiclayout` 탭 폭 자동 축소와 `-tabscroll` 탭 스크롤·오버플로 시 자동 표시되는 `<`/`>` 버튼을 제공한다. `Pane`은 sticky→canvas anchor, scrollregion, 내부 Frame 레이아웃과 `-scrollbars`/`-autohidetime` 스크롤바 자동 숨김을 제공한다.
- `TextList`는 Text 기반 0기반 목록 API, selection, selectAll/getSelected/deleteSelected, clipboard copy/cut/paste, `SetList`, character-level get/index/insert/delete, element/character tag·mark API, selectionAnchor와 UpDown/Cntrl_Home/Cntrl_End alias를 제공한다. Text 클래스 바인딩 대신 Tk86TextList 바인딩을 사용한다. insert/delete가 커스텀 태그·마크·selection·active 인덱스를 함께 이동·정리하고 SetList가 selection/active 상태를 초기화한다.
- `Animation`은 Photo 프레임·재생·주기·중지와 GIF 다중 프레임 자동 분해(`add_gif`·`load_gif`·`clear_frames`)를 제공한다. GIF frame별 Graphic Control Extension의 delay·disposal·offset을 파싱하고, disposal 2/3·partial frame을 이전 frame 위에 over copy로 합성한다. NETSCAPE loop도 해석하며 partial-frame fixture 회귀를 포함한다.
- `Scrolled`와 `AddScrollbars`는 `o` 자동 숨김·재표시·배치 변경과 두 스크롤바가 동시에 보일 때의 코너 위젯을 지원한다. 코너 배경은 내부 scrolled 위젯 배경을 상속하고 `cornerBackground`·`sync_corner_color`로 갱신할 수 있다. `-autohidetime`은 자동 숨김 지연(ms)을 지정하며 지연 중 스크롤바가 다시 필요해지면 예약된 숨김을 취소한다.
- Canvas `group`/`grid`는 업스트림 Tcl/Tk 8.6에 없는 기존 Tk 사용자 정의 아이템이다. Tk86은 투명 앵커 아이템, 부품 추적, `type`/`coords`/`bbox`/`itemconfigure`/`find`/`move`/`scale`/`delete` 위임으로 호환 계층을 제공한다. compat item의 PostScript는 실제 부품 아이템으로 출력되고, `-autoscrollregion`·AutoScrollRegion·updateScrollRegion으로 스크롤 영역을 자동/수동 재계산할 수 있다.
- Tix 코어(HList·TList·TixGrid·TixPixmap·ItemStyle)와 Tixish 계열(Tree·DirTree·Balloon·NBFrame 등)은 기본 모듈·생성 경로를 제공한다. TixGrid는 GoState 상태 머신과 원본 옵션·선택·수명 의미를 보강했고, 9단계에서 HList·Tree·TList·DirTree·Balloon·BrowseEntry·NBFrame의 원본 옵션·이미지·상호작용·수명 의미를 추가 보강했다.
- 기존 `Tk.xs`·글루 함수가 제공하는 API를 Tk86에서 독립적으로 재현해야 하며, 기존 Tk 구현을 런타임에 호출하지 않는 것이 원칙이다.
- Perl/Tk의 컨텍스트별 리스트·배열 참조 반환과 모든 `Tk::Submethods` 이름은 필수 호환 항목이다.
- callback 명령의 외부 rename/delete는 command token 기반 삭제와 Tcl deleteProc로 dangling 없이 정리되고, 외부 Tcl after 취소는 registry prune으로 회수된다. 위젯 자동·외부 파괴와 Canvas·Text tagBind·배열 bind 정리, 외부 Tcl bind 교체·해제 감지와 stale callback 정리, Image·Font generation/reference 정리도 제공한다. Event::IO의 read/readline/getc는 PerlIO 버퍼를 공유해 혼합 읽기에서 데이터를 보존한다. `Tk86::IO` linecommand 예외는 Tcl channel·fileevent callback·pending 버퍼·child pid·Perl pipe handle을 정리하고 child TERM 후 wait 상태를 보존한다.
- 현재 Tk86은 Tcl/Tk stubs가 아니라 외부 8.6 라이브러리에 직접 링크하며 `DT_RUNPATH`로 빌드 시 `TK86_PREFIX/lib`를 가리킨다. prefix 이동·런타임 라이브러리 분리·fork/thread 정책과 8.6.0/8.6.17/8.6.18 검증 결과는 `TK86-PORTING.md`에 기록한다.

## 잔여 메서드 격차 분류 (2026-12-18)

기준: `Tk86/blib`의 모든 `Tk86::*` 모듈을 로드한 뒤 기존 `Tk` 804.036 각 모듈의 최상위 `sub` 이름을 `Tk86` 클래스의 `can()`으로 조회했다. 상속 메서드는 존재로 간주했으며, 기계적 결과는 **51개 모듈·235개 이름**이다. 이 목록에는 내부 helper·Tcl 브리지·AUTOLOAD 생성자와 다른 패키지에 정의된 `sub`까지 포함되므로 아래 등급으로 재분류하고, 2026-12-18 2단계에서 P2-1 37개 이름(FBox/FDialog 29, FileSelect 1, Menu::Cascade 7)을, 3단계에서 P2-2 TixGrid `GoState_*` 54개 이름을, 4단계에서 P2-3 Table 13·Pane 7·NoteBook 8 이름을 해소했다. 7단계에서 P3 후보 112개 중 84개를 공개 호환 helper로 보강하고 Tk.pm 공개 편의 API 32개를 추가했으며, 8단계에서 남은 P3 28개(`Tk_cmd`·`form`·`propertyRoot`·`Trace` 내부)까지 구현해 **기계적 잔여 0개 이름**이 되었다.

| 등급 | 영역 | 규모 | 판단 |
|---|---|---|---|
| P1 | 런타임·의미·수명 검증(완료) | 메서드 이름 수와 무관 | `Derived` 계약, 외부 `bind` 교체, `Tk86::IO` 예외 정리, Binary/UTF-8/taint 경계, 직접 링크·버전·prefix·fork/thread 검증 완료 |
| P2 | 공개 API·동작 보완 후보(잔여) | 0개 이름 | 남은 기계적 P2 이름 없음 |
| P3 | 내부·Tcl 브리지·범위 제외 후보(완료) | 0개 이름 | `Tk_cmd` 22개 위젯, `Widget`/`LabFrame`의 `form`, `Widget::propertyRoot`, `Trace`의 `destroy`/`fetch`/`store`까지 8단계에서 구현 |

### P2-1 공개 호환 완료 (2026-12-18)

- **FBox/FDialog(29)**: `ActivateEnt`, `CancelCmd`, `Done`, `EntFocusIn`, `EntFocusOut`, `GetFileTypes`, `InvokeBtn`, `JoinFile`, `ListBrowse`, `ListInvoke`, `OkCmd`, `ResolveFile`, `SetFilter`, `SetPath`, `SetPathSilently`, `TclFileJoin`, `TclFileSplit`, `UpDirCmd`, `Update`, `UpdateWhenIdle`, `VerifyFileName` 및 underscore helper를 구현하고 `-type`·`-force`·`-sortcmd`·`FDialog` 래퍼와 회귀 테스트를 추가했다.
- **FileSelect(1)**: `FDialog` 레거시 래퍼를 구현하고 Save의 `-create`·verify 처리와 새 파일 검증 경로를 보강했다.
- **Menu::Item(7)**: `cascade`·`checkbutton`·`command`·`menu`·`radiobutton`·`separator`는 원본에서 `Menu::Cascade` 패키지 소속이며 Tk86에도 이미 존재한다. 감사 스크립트가 같은 파일의 `sub`를 `Menu::Item`으로 귀속한 오탐이므로 기본 `Menu::Item`에는 추가하지 않았고, 원본과 같이 `Cascade`에 `pack` 무해 호환 메서드를 추가했다.

### P2-2 TixGrid 상태 머신·옵션 완료 (2026-12-18)

- **TixGrid(GoState 54)**: `GoState_0`~`GoState_22`, `GoState_s5`~`GoState_s10`, `GoState_b0`~`GoState_b10`, `GoState_m0`~`GoState_m9`, `GoState_e0`~`GoState_e10`, `GoState_xm7`·`GoState_xe7` 핸들러를 구현했다. `ChgState`가 상태별 핸들러를 실행하고, indicator 상태는 MainWindow Tix 데이터와 호환된다. `Tk`/`Tk_cmd`는 P3 Tcl 브리지로 분류한다.

### P2-3 geometry manager·Derived 호환 완료 (2026-12-18)

- **Table(13)**: `FocusChildren`, `Layout`, `LostSlave`, `QueueLayout`, `SlaveGeometryRequest`, `_ConfigEvent`, `_RowColCount`, `_ScrollBars`, `_SlaveChange`, `_SlaveSize`, `_ViewChange`, `_init`, `_view`를 구현했다. `Row`/`Width`/`Height`/`Slave` 호환 테이블, 배치 지연 플래그, 잃어버린 slave 정리와 `-takefocus` 기반 `FocusChildren`을 제공한다.
- **Pane(7)**: `AdjustXY`, `Layout`, `LostSlave`, `Manage`, `QueueLayout`, `SlaveGeometryRequest`, `xyview`를 구현했다. sticky 정렬 계산과 스크롤 콜백, 캔버스 기반 `xyview`를 제공한다.
- **NoteBook(8)**: `ClientGeomProc`, `InitTabSize`, `LostSlave`, `MasterGeomProc`, `QueueResize`, `Resize`, `SlaveGeometryRequest`, `TraverseToNoteBook`을 구현했다. 페이지·노트북 Configure 바인딩과 idle resize 정리를 추가했다.
- **Widget geometry 보조 계층**: `FocusChildren`, `ManageGeometry`, `UnmanageGeometry`, `GeometryRequest`, `MoveWindow`, `ResizeWindow`, `MapWindow`, `UnmapWindow` 호환 메서드를 추가했다.

### P2 공개 호환 잔여 후보

- 없음. P2 공개 API 항목과 DialogBox/Dialog/MsgBox 세부 공개 호환까지 완료했다. P1 런타임·수명 검증, P3 공개 호환 helper 정리와 8단계 잔여 P3 구현까지 완료해 모듈·Tk.pm 공개 API 기계적 잔여는 0개다.

### P3 내부·공개 호환 정리 완료 (2026-12-18)

- **Widget 공개 surface**: 22개 기본 위젯 생성자와 `ScrlText`·`ScrlROText`·`ScrlTiler`·`SrclTixGrid`를 명시 메서드로 노출하고 `Construct`·`Delegates`·`DelegateFor`·`_AutoloadTkWidget`·`_busy`를 추가했다. `LabFrame`·`Scrolled`·`BrowseEntry`·`LabEntry`·`LabRadiobutton`의 자체 `AUTOLOAD` 위임은 명시 생성자에서도 유지된다.
- **Derived 호환**: `Advertise`·`Subconfigure`·`_makelist`·`_alias`·`_cget`·`_configure`·`_callback`를 구현하고 `Configure`의 옵션 인자 정규화로 `PASSIVE`/`CALLBACK`/`METHOD`/`SETMETHOD`/`SELF`/`CHILDREN`/`ADVERTISED` 대상을 조회·설정할 수 있게 했다.
- **MainWindow·Tk 편의 API**: `command`·`CmdLine`·`InitBindings`·`WMSaveYourself`·`apply_command_line`과 `TraverseToMenu`·`FirstMenu`를 구현했다. 기존 Tk.pm의 공개 편의 API 32개(`SplitString`, `TranslateFileName`, `findINC`, `getEncoding`, `ImageNames`/`ImageTypes`, `FocusOK`·focus 순회, `InitClass`, `Methods`, `Selection*`, `DialogWrapper`·`FDialog`·`ColorDialog`·`DirDialog`·`MessageBox`·`messageBox`, 파일·색상 대화상자 래퍼, `BackTrace`·`backtrace`·`die_with_trace` 등)를 Tk86 패키지와 위젯 메서드로 제공한다.
- **지원 계층 호환**: `After::_cancelAll`/`submit`, `Animation` GIF helper, `Balloon::_destroyed`와 OnDestroy 정리, `Canvas::CreatePostscriptEncoding`, `Clipboard` 클래스 메서드, `ColorSelect::_rgbTxtPath`, `DummyEncode` 최상위 encode/decode, `Event::IO::PrintArgs`, `Font::_xonly`, `Frame::ConfigDelegate`, `Image`/`ItemStyle` ClassInit/Install/Construct, `MsgBox::_tk_messageBox`, `ProgressBar` layout/ConfigChanged/Destroyed, `Reindex` helper와 `ReindexedText` 인덱스 변환, `Tree::_get_childinfos`, `Wm::Populate`를 구현했다.
- **11단계 업스트림 Tk 생성 메서드·옵션·반환형 패리티(2026-12-18)**: 원본 `Tk::Methods`/`Tk::Submethods`가 생성하는 공개 alias를 `Button`·`Canvas`·`Entry`·`Listbox`·`Text`·`Menu`·`Scale`·`Scrollbar`·`Spinbox`·`Panedwindow`·`HList`·`TList`·`TixGrid`·`Wm`/`MainWindow`/`Toplevel`·`Tk`에 보강하고 `Submethods`가 기존 custom 메서드를 덮어쓰지 않도록 수정했다. `Optionmenu`는 `-variable`만 지정할 때 text/value 스칼라 ref를 공유하고 배열 옵션에서는 textvariable을 분리해 초기 값을 보존하며 `cget('-textvariable')`가 스칼라 ref를 반환한다. `Menu`는 PathName 문자열화와 `0+` refaddr identity를 제공하고 위젯 `-menu` cget/configure 행은 `Tk86::Menu` 객체로 변환한다. `Image`/`Photo` configure는 5필드 행 목록과 단일 옵션 list/arrayref 반환을 지원하고 `inuse`·`image`·`transparencyGet`/`Set`, `Widget::exists`/`image`/`fontSubfonts`, `Scrolled`의 소문자 Subwidget alias, Wm mixin의 unprefixed 메서드와 protocol callback cleanup, `Tk` 클래스 clipboard/option/mwm helper를 추가했다. HList/TList는 `select`·`index`·delete variants·selectionClear 범위·siblings/offsprings 삭제를 보강했다. 회귀 `t/stage11-compat.t` 454건을 추가했다.
- **10단계 업스트림 Tk 동작·반환형 패리티(2026-12-18)**: 원본 Tk 8.4 테스트 시나리오를 기준으로 `Widget::cget`·`configure`의 `-font`/`-image` 반환형을 각각 `Tk86::Font`/`Tk86::Image` 객체로 변환하고 `Image` 문자열화를 추가했으며, `pathname`은 위젯 객체 대신 PathName 문자열을, `bindDump`는 `has these bindings` 형식의 상세 덤프를 반환한다. `Widget::after`/`Tk86::after`는 콜백 없는 지연 대기, `'cancel'` 목록, 추가 인자, 객체·메서드 배열 콜백, `afterIdle` 배열 콜백을 지원하고 `afterCancel`은 객체 취소를 지원한다. `Tk86::ListVariable`에 `EXTEND`를 추가해 tied 배열 전체 대입을 허용했고, `Tk86::Trace` 전체 `traceVdelete`는 최종 write·undef trace를 실행한다. `-cursor` 파일 스펙 cget은 `[ '@file', color ]` 배열로 반환하고, `wmTracing`·`Labelframe::CreateOptions`·`Optionmenu` configure 커스텀 행·기본 Checkbutton/Radiobutton Perl 변수와 `{Value}` 동기화·스크립트 기반 `appname`을 보강했다. 회귀 `t/stage10-compat.t` 55건을 추가했다.
- **9단계 Tix 코어·Tixish 패리티 보강(2026-12-18)**: HList에 원본 옵션(`-dragcmd`/`-dropcmd`·`-drawbranch`·`-gap`·`-padx`/`-pady`·`-selectborderwidth`·`-sizecmd`·`-wideselection`·`-font`/`-foreground`)과 `info item`의 indicator/column 판별, indicator `<Arm>`/`<Disarm>`/`<Activate>` 콜백 상태 머신, `-sizecmd` Configure 호출을 추가했다. Tree는 기본 `IndicatorCmd`와 지연 indicator 활성화를 연결했고, TList는 원본 옵션·drag/drop 별칭·disabled 상태 차단·`-sizecmd`를, NBFrame은 페이지/탭 옵션(`-anchor`·`-bitmap`·`-image`·`-justify`·`-state`·`-underline`·`-wraplength`)과 위젯 옵션(`-backpagecolor`·`-disabledforeground`·`-focuscolor`·`-foreground`·`-inactivebackground`·`-slave`·`-tabpadx`/`-tabpady`)을 지원한다. Balloon은 arrow 이미지·pointer 배치·postcommand 위치/중단·statusbar textvariable·attach 시 client OnDestroy detach·Deactivate/Subclient 정리를, BrowseEntry는 `-colorstate`·`-buttontakefocus`·choices textvariable 보정·listheight/listbox 동기화·popup focus를, DirTree는 slash separator 경로 계층·`-image` 적용·`-value` 별칭·`chdir`/`opencmd`·`-dircmd` 콜백·showhidden/dircmd 재로드를 구현했다. 회귀 `t/stage9-tix-parity.t` 134건을 추가했다.
- **8단계 P3 잔여 구현(2026-12-18)**: 22개 위젯 `Tk_cmd`를 공통 위젯 생성 팩토리로 제공하고, `form` geometry manager를 `place` 기반 attachment 계산·`formConfigure`/`formCheck`/`formForget`/`formGrid`/`formInfo`/`formSlaves`·`LabFrame` 위임과 함께 구현했다. `property`/`propertyRoot`는 Xlib `XListProperties`·`XGetWindowProperty`·`XChangeProperty`·`XDeleteProperty`를 사용하는 XS 브리지로 format 8/16/32·ATOM·STRING·root/명시 window id를 지원한다. `Trace`의 `fetch`/`store`/`destroy`도 Tie::Watch 호환 메서드로 제공한다. 모듈 감사와 Tk.pm 공개 API 감사 모두 잔여 0개 이름이다.

### P1 런타임·수명 검증 완료 (2026-12-18)

- **Derived 계약**: `InitObject`가 `OnDestroy` cleanup hook을 등록하고 `_cleanup_derived_state`가 pending `ConfigChanged` after를 취소·상태 삭제한다. `ConfigChanged`는 idle 병합 시 최신 옵션 값을 전달하고 부모/직접 파괴에서 취소된다. `Callback` array는 CODE head, `Call` 객체, 대상-메서드·메서드-대상·위젯 메서드·Tcl 명령 form을 지원하고 위젯을 첫 인자로 전달한다.
- **외부 bind 교체**: `Widget::bind`/`unbind`와 Canvas·Text `tagBind`가 실제 Tcl bind 스크립트와 registry를 대조해 외부 교체·해제·실패 시 stale callback 명령을 정리한다.
- **IO linecommand 예외**: `Tk86::IO::_dispatch_lines`가 예외 시 channel/fileevent/callback/pending buffer/child pid/Perl handle을 정리하고 child TERM·wait 상태를 보존해 재조회 가능하게 한다.
- **경계 변환**: XS `TclObjToSV`는 bytearray를 unflagged raw bytes로, Tcl string은 유효 UTF-8일 때만 `SvUTF8_on`으로 반환한다. `SVToTclObj`는 비UTF-8 바이트를 bytearray로 전달한다. NUL·non-BMP·invalid UTF-8·bytearray·taint(`perl -T`) 경계를 callback·bind·variable trace에서 검증했다.
- **직접 링크·버전**: 8.6.0·8.6.17·8.6.18 실행 매트릭스, prefix 이동과 런타임 라이브러리 분리, `DT_RUNPATH` 정책, fork/thread 정책을 문서화·검증했다.
- **Tk 8.6.0 호환**: 업스트림 8.6.0 `ttk::label`의 `-anchor`/`-justify` `cget` 빈 값 문제를 `Tk86::Ttk::Label`이 기본값 `w`/`left`로 정규화해 옵션 왕복을 맞춘다.
- **번들 JPEG 6b**: `TK86_BUNDLED_JPEG=1` 전체 회귀를 최신 기준으로 재검증했고 동적 `libjpeg` 의존성이 없음을 확인했다.
- **GUI 플레이크**: `t/balloon-screen.t`의 motion/cancel 테스트가 위젯 매핑·표시 상태를 기다린 뒤 `-when now` 이벤트를 보내도록 동기화했고 반복 실행에서 통과했다.

## 런타임 호환성 필수 검증

- callback 명령의 외부 rename/delete와 저수준 `callbackDelete` 조합에서 token 기반 삭제로 dangling `ClientData`가 없음을 검증했다.
- 마지막 Perl 참조 해제·외부 Tcl `destroy`·부모 파괴 경로에서 위젯·callback·variable·자식 훅이 일관되게 정리됨을 검증했다.
- widget별 `after`는 위젯 파괴 시 취소되고, 외부 Tcl 취소 시 Perl callback registry도 정리됨을 검증했다.
- `tagBind`·item callback은 위젯 파괴 시 추적·정리됨을 검증했다.
- `Event::IO`의 read/readline/getc 혼합 읽기는 PerlIO 버퍼를 공유해 데이터를 보존함을 검증했다.
- `Tk86::IO`의 linecommand 예외는 채널·callback·버퍼·자식 프로세스 상태를 정리함을 검증했다.
- 배열·해시 변수 동기화 실패 시 Perl/Tcl 상태가 일치해야 한다. 배열·해시의 STORE·PUSH·Set·Clear 등에서 Perl 상태 롤백을 구현했고, Tcl write trace 오류 뒤 값 객체 참조계수를 안전하게 정리했다. 중첩 컨테이너를 직접 수정하면 Tcl에 자동 반영되지 않으며, `Sync`를 호출해 현재 Perl 상태를 명시적으로 푸시한다.
- Binary·bytearray·invalid UTF-8·NUL·non-BMP·taint 경계를 callback·bind·variable trace까지 검증했다.
- Image·Font wrapper는 백엔드 generation을 기록해 이전 세대 자원 접근을 거부한다. 외부 Tcl `image delete`·`font delete`도 감지하고 `delete`는 idempotent하게 동작한다.
- Tcl/Tk 직접 링크 방식에서 8.6.0/8.6.17/8.6.18·prefix 이동·런타임 라이브러리 분리·fork/thread 정책을 검증했다.
- Text/Canvas 계열의 `-xscrollcommand`·`-yscrollcommand` 설정 후 `update`/`update idletasks`가 멈추던 문제는 `invoke`의 배열 인자 변환과 callback 배열 순서를 수정해 해결했다. 회귀 방지를 위해 `AddScrollbars`와 `Scrolled`의 실제 `update` 테스트를 포함한다.

## 후속 일정 및 우선순위 (2026-12-18)

1. **(완료) 잔여 격차 재분류·문서 최신화**: 위 기계적 gap audit를 공개/레거시/범위 제외로 분류하고 테스트 수치·로드맵을 현재 기준으로 정리.
2. **(완료) P1 런타임·수명 안전성 검증**: `Derived` 계약, 외부 bind 교체, `Tk86::IO` 예외 정리, Binary/UTF-8/taint 경계, 직접 링크/버전·prefix·fork/thread 매트릭스, 번들 JPEG 재검증, GUI 플레이크 안정화까지 완료했다.
3. **(완료) P2-1 대화상자·메뉴 공개 호환**: FBox/FDialog 공개 메서드 29개, `FileSelect::FDialog`, `Menu::Cascade` `pack`·편의 메서드, DialogBox/Dialog/MsgBox의 옵션·색상 전파·focus/grab 복원·global grab·버튼/키보드 세부를 완료했다.
4. **(완료) P2-2 TixGrid·Tix 의미 보완**: 레거시 `GoState_*` 상태 머신 핸들러 54개와 Tix 원본 옵션·선택·수명 의미를 보완했다.
5. **(완료) P2-3 geometry manager·Derived 호환**: Table/Pane/NoteBook의 geometry 관리 훅 28개와 Widget geometry 보조 계층을 구현했다.
6. **(완료) P3 내부·공개 호환 정리**: 7단계에서 P3 후보 112개 중 84개와 Tk.pm 공개 편의 API 32개를, 8단계에서 남은 `Tk_cmd` 22개·`form` 2개·`propertyRoot`·`Trace` 3개를 구현해 기계적 잔여 0개를 달성했다.
7. **(완료) 최종 검증**: 8.6.18·8.6.17·8.6.0·ASan/UBSan·`make distcheck`/`disttest`·Tk 8.4 기준선·DESTDIR 설치/병행 스모크를 실행하고 문서·MANIFEST를 갱신했다.
8. **(완료) Tix 코어·Tixish 패리티 보강**: HList·Tree·TList·DirTree·Balloon·BrowseEntry·NBFrame의 원본 옵션·이미지·상호작용·수명 의미를 보강하고 `t/stage9-tix-parity.t` 134건을 추가했다.
9. **(완료) 업스트림 Tk 동작·반환형 패리티**: 원본 Tk 8.4 테스트 시나리오의 font/image 객체 반환, pathname/bindDump/cursor, after/afterIdle/afterCancel, Trace 전체 삭제, ListVariable 전체 배열 대입, wmTracing, Optionmenu/Labelframe configure, Checkbutton/Radiobutton 기본 변수, appname을 보강하고 `t/stage10-compat.t` 55건을 추가했다.
10. **(완료) 업스트림 Tk 생성 메서드·옵션·반환형 패리티**: `Tk::Methods`/`Tk::Submethods` 공개 alias를 위젯·Wm·Tk 클래스에 보강하고 기존 custom 메서드를 보호했으며, Optionmenu 변수 공유/분리, Menu 문자열화와 `-menu` 객체 반환, Photo configure 행·inuse/image/transparency, Widget exists/image/fontSubfonts, Scrolled 소문자 Subwidget alias, Wm unprefixed 메서드·protocol 정리, HList/TList 선택·삭제 범위를 보강하고 `t/stage11-compat.t` 454건을 추가했다.

## 검증

- Tcl/Tk 8.6.18 참조 빌드: **103개 프로그램·8468건 통과**
- 시스템 Tcl/Tk 8.6.17 런타임(`LD_LIBRARY_PATH` 분리): **103개 프로그램·8468건 통과**
- Tcl/Tk 8.6.0 최소 목표 런타임(분리 실행): **103개 프로그램·8465건 통과** (버전별 선택 테스트 3건 차이)
- Tk86 ASan/UBSan: **103개 프로그램·8468건 통과**, 오류 보고 0건
- Tk86 `make disttest`: **103개 프로그램·8468건 통과**
- Tk86 `make distcheck`: MANIFEST 검사 통과
- 번들 JPEG 6b(`TK86_BUNDLED_JPEG=1`) 시스템 JPEG 비활성 폴백: **103개 프로그램·8468건 통과**, 동적 `libjpeg` 의존성 없음
- prefix 이동 검증: 8.6.0 prefix를 다른 경로로 이동한 뒤 `LD_LIBRARY_PATH`·`TCL_LIBRARY`·`TK_LIBRARY` 명시 실행으로 `basic.t`·`ttk-options.t` 746건 통과, 환경 미지정 시 시스템 8.6.17 폴백 기동 확인
- 런타임 라이브러리 분리: 8.6.0으로 빌드한 모듈을 8.6.18 런타임에서 `basic.t`·`ttk-options.t` 746건 통과
- fork 검증: `t/basic.t`에서 자식 `_exit` 후 부모 Tcl interpreter·callback·종료 정상 동작 확인
- 기존 Tk 8.4 기준선: **76개 프로그램·4370건 통과**
- DESTDIR 스테이징 설치본만으로 Tk86·기존 Tk 별도 프로세스 스모크 통과, 같은 프로세스 혼용은 배타성 가드로 차단
- `Tk86`·`Tk86::TixGrid` POD man page, 데모 2개, 이미지 6개와 `Tk86::Resources` 경로 조회를 패키징·설치 검증
- GCC 15.2.0 `-std=gnu11 -Wall -Wextra -Werror -O2` 빌드 및 `-fanalyzer` 정적 분석 경고 0건

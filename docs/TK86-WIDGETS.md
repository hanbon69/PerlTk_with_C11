# Tk86 전체 위젯 인벤토리

> 기준: 기존 `Tk` 804.036 패키지와 `Tk86` 구현
> 완료 조건: 기존 Tk의 모든 위젯·복합 위젯·관련 지원 모듈을 `Tk86`에서 독립 제공
> 주의: 아래 “기본 구현”은 모듈과 주요 생성 경로가 있다는 뜻이며, 전체 Perl/Tk API 패리티를 입증했다는 뜻이 아니다.

## 1. 모듈·기본 API 존재

### 핵심 위젯

- Button, Canvas, Checkbutton, Entry, Frame, Label, Labelframe, Listbox
- Menu, Menubutton, Message, Panedwindow, Radiobutton, Scale
- Scrollbar, Spinbox, Text, Toplevel

native Tcl 명령 위에 CamelCase API·공개 이벤트 래퍼·클래스 바인딩·옵션 노출·수명 정리를 보강했다. 남은 공개 메서드/동작 격차는 `TK86-PARITY.md`의 잔여 격차 분류를 따른다.

### 복합·파생 위젯

- BrowseEntry, FBox, FDialog, FileSelect
- ColorDialog, ColorSelect, Dialog, DialogBox, ErrorDialog
- LabEntry, LabFrame, LabRadiobutton
- MsgBox, NoteBook, NBFrame, Pane
- Adjuster, ColorEditor, FloatEntry, HList, IconList, Optionmenu, ProgressBar, ROText,
  Scrolled, Table, TextEdit, TextList, TextUndo, Tiler, TList
- TixGrid, ItemStyle, Pixmap, TixPixmap
- Tree, DirTree, Dirlist, DirTreeDialog
- Balloon, Animation

LabEntry·LabFrame·LabRadiobutton은 생성·옵션 위임·이벤트/수명 경로를 제공하며 `LabFrame`은 `place` 기반 `acrosstop` 배치와 label/option 매핑을 지원한다. 복잡한 `ConfigSpecs`·`Delegates` 조합과 파괴 수명은 `TK86-PARITY.md`의 P1 검증에서 완료했다. 기본 Frame은 `-label`·`-labelVariable`·`-labelPack` 라벨 유틸리티를 제공한다.

### ttk

- Button, Checkbutton, Combobox, Entry, Frame, Label, Labelframe
- Menubutton, Notebook, Panedwindow, Progressbar, Radiobutton
- Scale, Scrollbar, Separator, Sizegrip, Spinbox, Treeview
- Style, Widget

### 이미지·기반 클래스

- Image, Photo, Bitmap
- Font, FontChooser
- Binary, Variable(ListVariable/HashVariable tie 연산·trace 인덱스/키·Perl/Tcl rollback), Event::IO, IO

## 2. 선행 호환 계층 — P1 계약 검증 완료

기존 파생 위젯 이식에 필요한 공통 계층은 기본 구현을 완료했다.

- `Derived`의 `InitObject`·`Populate`·`ConfigSpecs`·`ConfigDefault`·`ConfigAlias`·`Configured`
- `Configure`·`Submethods`의 옵션 조회·CamelCase 메서드 생성
- `Component`·`Delegates`·`Advertise`/`Subwidget`, widget-first callback, `Tk86::Callback`/`Tk86::Ev`, 배열 callback
- `MainWindow`/`MainLoop` 진입점과 `Tk86::Wm`·`winfo` 편의 API
- 컨텍스트별 리스트·배열 참조·위젯 객체 반환 기반

`ConfigSpecs` 조합·`ConfigChanged` 계약·callback widget-first 경계·외부 bind 교체 통지·P3 공개 호환 helper와 8단계 잔여 P3(`Tk_cmd`·`form`·`propertyRoot`·`Trace`), 9단계 Tix/Tixish 옵션·이미지·상호작용·수명, 10단계 업스트림 Tk 반환형·타이머·변수·위젯 옵션, 11~13단계 메서드·리스트·콜백 패리티, 14단계 옵션 별칭·레거시/파생 옵션 노출 패리티, 15단계 파생·복합 위젯 색상 옵션 전파·생성자 적용 패리티, 16단계 Optionmenu·Menu·ROText 옵션·메뉴·바인딩 패리티, 17단계 Text·Menubutton 클래스 바인딩·클립보드·메뉴 입력 패리티, 18단계 Canvas·Entry·Spinbox 클래스 바인딩 패리티, 19단계 ReindexedText 인덱스 변환·별칭 위임 패리티, 20단계 MainWindow 초기 바인딩·Button/TextUndo/TextEdit 클래스 바인딩 패리티, 21단계 HList·TList 키보드/마우스/휠·선택/앵커 패리티, 22단계 TixGrid 공개 이벤트 바인딩·상태 전이 패리티, 23단계 NoteBook configure 반환형·NBFrame 옵션 위임·기본값 패리티, 24단계 IconList 기본 옵션·캔버스 bindtags·이벤트 바인딩 패리티, 25단계 Balloon 옵션 메타데이터·전역 바인딩·상태/수명 패리티, 26단계 ProgressBar Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티, 27단계 Table Tk 8.4 기본값·ClassInit·스크롤바 배치 패리티, 28단계 Pane·Tiler Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티, 29단계 Adjuster Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티, 30단계 Dirlist·DirTree Tk 8.4 기본값·옵션 메타데이터 패리티, 31단계 BrowseEntry Tk 8.4 기본값·옵션 메타데이터·bindtags 패리티, 32단계 ColorSelect·ColorEditor Tk 8.4 기본값·옵션 메타데이터·기본 위젯 대상 패리티, 33단계 DialogBox·MsgBox·ErrorDialog Tk 8.4 기본값·옵션 메타데이터 패리티, 34단계 Scrolled·AddScrollbars Tk 8.4 기본값·옵션 메타데이터·대상 위젯 위임 패리티, 35단계 FileSelect·FBox Tk 8.4 기본값·옵션 메타데이터 패리티, 36단계 ColorDialog·FloatEntry·LabEntry·LabFrame·LabRadiobutton Tk 8.4 기본값·옵션 메타데이터 패리티, 37단계 NoteBook·NBFrame Tk 8.4 기본값·옵션 메타데이터 패리티, 38단계 Optionmenu Tk 8.4 기본값·옵션 메타데이터 패리티, 39단계 Tree Tk 8.4 기본값·옵션 메타데이터 패리티, 40단계 TextList·ReindexedText Tk 8.4 기본값·옵션 메타데이터·configure 위임 패리티, 41단계 HList Tk 8.4 기본값·옵션 메타데이터 패리티, 42단계 TList Tk 8.4 기본값·옵션 메타데이터 패리티, 43단계 Menu Tk 8.4 기본값·옵션 메타데이터 패리티, 44단계 TixGrid Tk 8.4 기본값·옵션 메타데이터 패리티, 45단계 ItemStyle Tk 8.4 타입별 기본값·옵션 메타데이터 패리티, 46단계 Dialog Tk 8.4 기본값·옵션 메타데이터·라벨 위임 패리티, 47단계 Menubutton Tk 8.4 기본값·옵션 메타데이터 패리티, 48단계 Photo·Image Tk 8.4 옵션 메타데이터 패리티, 49단계 Button·Label·Checkbutton·Radiobutton·Message Tk 8.4 기본값·옵션 메타데이터 패리티, 50단계 Entry·Spinbox Tk 8.4 기본값·옵션 메타데이터 패리티, 51단계 Scale·Scrollbar·Listbox Tk 8.4 기본값·옵션 메타데이터 패리티, 52단계 Canvas·Text Tk 8.4 기본값·옵션 메타데이터 패리티, 53단계 Frame·Labelframe·Panedwindow·Toplevel Tk 8.4 기본값·옵션 메타데이터 패리티, 54단계 MainWindow Tk 8.4 기본값·옵션 메타데이터·생성자 옵션 패리티, 55단계 Text 파생 위젯 Tk 8.4 기본값·옵션 메타데이터 패리티, 56단계 DirTreeDialog Tk 8.4 옵션·트리/버튼·Show 수명 패리티, 57단계 Animation Tk 8.4 GIF 자동 분해·프레임/재생 수명 패리티, 58단계 Menubar Tk 8.4 계약 패리티, 59단계 Font Tk 8.4 actual/metrics/configure 패리티, 60단계 FontChooser Tk 8.6 옵션·콜백·수명 패리티, 61단계 DialogWrapper·FDialog Tk 8.4 재사용·popover 계약 패리티, 62단계 X11Font Tk 8.4 계약 패리티, 63단계 Trace Tk 8.4 콜백·`traceVinfo`·반환 계약 패리티, 64단계 Region Tk 8.4 접근자·configure·bbox·root 좌표 패리티, 65단계 Wm Post·protocol·FullScreen·WmDeleteWindow Tk 8.4 계약 패리티, 66단계 Clipboard·Pretty·Stats Tk 8.4 지원 계층 패리티, 67단계 ttk theme/style/layout·widget state·Entry/Combobox/Spinbox·Treeview/Notebook/Panedwindow/Scale 계약 패리티, 68단계 Canvas·Text Tk 8.4 alias·조회 반환·스크롤 설정자 패리티, 69단계 Tk86::Tk appname 동기화·Tk86::After 수명·콜백 계약 패리티, 70단계 Variable·ListVariable·HashVariable tie 연산·trace·rollback 패리티, 71단계 Xrm 자원 패턴·우선순위·clear와 eventInfo/caret 문맥 계약 패리티, 72단계 HList 삽입·addchild와 Dirlist·DirTree 파일 분류·경로 패리티, 73단계 Menu 편의 메서드 반환·Menu::Item·Cascade 옵션 계약 패리티, 74단계 Widget focus traversal·grabCurrent·focus/grab 저장 복원 계약 패리티, 75단계 Widget bind/event 반환·조회와 Callback Tcl script 계약 패리티, 76단계 Widget geometry manager subcommand dispatch·반환·조회 계약 패리티, 77단계 Widget selection·clipboard·busy·bell·scaling/useinputmethods 공통 편의 계약 패리티, 78단계 Widget winfo·갱신·After 객체·Wm 반환 계약 패리티, 79단계 Tk 공통 유틸리티·Widget 보조 메서드 계약 패리티, 80단계 Listbox·Entry·Spinbox·Scale·Scrollbar·Canvas·Text 위젯 메서드 반환·조회 계약 패리티, 81단계 Tree·DirTree·Dirlist Tk 8.4 모드·인디케이터·정렬·콜백 계약 패리티, 82단계 HList·TList·TixGrid 반환·조회·DItem 옵션·format·selection 계약 패리티, 83단계 ItemStyle·FloatEntry·Balloon·BrowseEntry, 84단계 NBFrame·NoteBook·LabFrame·DialogBox, 85단계 Pane·Tiler·ProgressBar·Table, 86단계 LabEntry·LabRadiobutton·Dialog·MsgBox·ErrorDialog, 87단계 Scrolled·AddScrollbars·Adjuster·IconList, 88단계 ColorSelect·ColorDialog·ColorEditor, 89단계 FileSelect·FBox, 90단계 Image·Photo·Bitmap, 91단계 Button·Checkbutton·Radiobutton·Label·Message, 92단계 Menubutton·Optionmenu, 93단계 Animation, 94단계 TextEdit, 95단계 Table, 96단계 TextList, 97단계 Text 파생 읽기전용·재인덱스 위젯, 98단계 TextUndo, 99단계 Tk86::IO, 100단계 Tk86::Tk·Tk86 공개 유틸리티, 101단계 Tk86::Wm 공개 조회·반환, 102단계 Tk86::MainWindow·Toplevel 공개 편의 API, 103단계 Tk86::Event::IO, 104단계 Tk86::Configure·Submethods·WidgetOptions, 105단계 Tk86::Variable 공개 생명주기·trace, 106단계 Tk86::Derived 공개 위젯 계층, 107단계 Tk86::Text::Tag·XEvent·Ev, 108단계 Ttk 위젯·Style 공개 메서드 계약 패리티, 109단계 Reindex 콜백·인덱스 계약 패리티, 110단계 Canvas 아이템 focus·목록 옵션·configure 행 계약 패리티, 111단계 Image·Photo·Pixmap XPM 파싱·공개 메서드 계약 패리티, 112단계 Panedwindow mouse binding·sash/proxy 계약 패리티, 113단계 Frame Default·ConfigDelegate 계약 패리티, 114단계 누락 Tk 호환 모듈 English·CmdLine·LabRadio 계약 패리티, 115단계 빌드 호환 모듈 Config·MMtry·install·MainWindow CmdLine CreateArgs 통합, 116단계 Canvas PostScript glyph 테이블 계약 패리티, 117단계 빌드 모듈 MakeDepend·MMutil 호환 추가, 118단계 ErrorDialog import·직접 ROText·deiconify 계약 패리티, 119단계 Tix Mwm decorations/ismwmrunning/protocol/transientfor 확장 호환 계층, 120단계 누락 Tk 코어 호환 모듈 Event·InputO, 121단계 Text 검색 순환·치환 mark/insert 상태 계약 패리티, 122단계 JPEG·PNG 로더 호환 모듈, 123단계 Tk86::Compound 복합 이미지 호환 계층까지 완료했다. 상세 근거는 `TK86-PARITY.md`에 있다.

- 옵션 노출 패리티: Widget 전체 configure의 Tcl synonym 별칭 행(`-bd`/`-bg`/`-fg`/`-vcmd`/`-invcmd`)을 5필드 행으로 보존하고, Frame/Labelframe/LabEntry/FileSelect의 `-label*` 위임·MainWindow 27개 Tk 8.4 옵션·생성자 옵션·파생 앱 클래스/title·Toplevel title/foreground·Menu/Canvas/ProgressBar 레거시 옵션·주요 파생 위젯 foreground/FileSelect/HList/Dirlist/TList 옵션을 노출한다.
- Widget selection·공통 편의 계약: SelectionOwn/Clear/Handle은 옵션/위치 인자와 undef 반환, SelectionOwn -command lost callback, SelectionOwner/Exists는 owner widget 또는 undef(외부 XID), SelectionGet은 UTF8_STRING→STRING fallback, SelectionHandle은 -format·빈 callback 제거를 지원한다. clipboardClear/Append/Set, bell, Busy/Unbusy, busyHold/busyForget은 undef, scaling setter는 undef, useinputmethods setter는 결과 상태, inactive는 query/reset 인자를 반환·전달한다.
- Widget winfo·갱신·After·Wm 계약: winfo parent/toplevel/containing은 widget 객체, cells는 scalar, update/idletasks/updateIdletasks는 undef를 반환하고 Tk idletasks는 undef·updateWidgets는 widget을 반환한다. Widget after/afterIdle은 `Tk86::After` 객체를 반환하고 afterInfo는 mode/time/Callback 및 무인자 문맥을 제공하며 Receive는 send를 거부한다. Wm은 빈 결과를 undef로 정규화하되 title/iconname 빈 query 문자열은 보존하고 protocol/command 목록·stackorder arrayref·protocol getter undef/명시적 clear·attributes 단일 옵션 scalar를 제공한다.
- Tk 유틸리티·Widget 보조 계약: `lsearch`는 arrayref-first 정확 비교를 수행하고 `SplitString`/`splitList`은 interpreter 초기화 전 pure-Perl fallback을 제공한다. `interps`는 scalar arrayref·list 이름 목록, `Time_So_Far`는 high-resolution 경과 시간을 반환하며 Widget/Tk `send` 래퍼를 제공한다. `SetAmpText`·`AddBindTag`·`SetBindtags`·스크롤 바인딩 헬퍼·`AltKeyInDialog`·`Wm::SetBindtags`는 undef를 반환한다.
- Widget geometry manager 계약: pack/grid/place가 configure/forget/info/propagate/slaves 및 grid bbox/location/size/remove/rowconfigure/columnconfigure 하위 명령을 디스패치한다. 정상 배치는 widget을, configure/propagate/forget/remove는 undef를 반환하며 info/slaves/bbox/size/location은 list/arrayref와 widget 객체 변환을 제공한다. grid column/rowconfigure는 단일 옵션 조회 scalar·전체 조회 list_result, placeConfigure 무인자 조회는 11개 5필드 행을 반환한다.
- Widget bind·event 계약: bind query는 추적 콜백과 외부 Tcl script를 `Tk86::Callback` 객체로 반환하고 바인딩이 없으면 undef를 반환한다. bind setter/clear/unbind/eventAdd/eventDelete/eventGenerate/bindtags setter는 undef를 반환한다. `Tk86::Callback`은 Tcl script 모드의 `as_string`/`Call`과 빈 script·저장 인자 오류를 지원하며 CanvasBind도 동일한 계약을 따른다.
- Widget focus·grab 계약: focusNext/focusPrev가 실제 focus를 이동하고 undef를 반환하며 tabFocus/focus/focusForce/grab/grabSet/grabGlobal/grabRelease/focusFollowsMouse도 undef를 반환한다. focusLastfor/grabCurrent는 widget 객체 또는 undef, grabSave는 객체 기반 local/global 복원 closure, SaveGrabInfo는 상태 문자열 또는 빈 문자열과 grab 객체/상태를 제공한다. SetFocusGrab/RestoreFocusGrab·Busy·Balloon·MainWindow Tab dispatch가 객체 grab을 사용한다.
- Menu 반환·Cascade 패리티: `command`/`cascade`/`checkbutton`/`radiobutton`/`separator`가 Menu::Item wrapper를 반환하고 `separator`는 인자를 받는다. `add`/`insert`/`entryconfigure` setter·`activate`·비활성 `invoke`는 `undef`를 반환하며 `Menu::Item::configure`도 `undef`를 반환한다. `Cascade`는 `-postcommand`·`Name`·`-menuvar`를 서브메뉴에 전달하고 파괴된 서브메뉴를 경고와 함께 재생성한다.
- HList·Dir 리소스 패리티: HList `add`가 `-before`/`-after`/`-at` 삽입 위치와 부모·중복·숫자 검증을 수행하고 생성 전용 옵션을 항목에 남기지 않는다. `addchild`는 `parent.0`/최상위 숫자 이름과 빈 기본 텍스트를 사용하며 삭제 후 번호를 재사용하지 않는다. 슬래시 separator의 `/` 루트 부모·깊이를 해석하고, Dirlist는 파일 종류별 folder/textfile/srcfile/file 아이콘을, DirTree는 `/` 루트/전체 경로 체인·초기 close 모드·정렬 `add_to_tree`를 지원한다.
- 색상 옵션 전파 패리티: `Tk86::Derived::ConfigDefault` 자동 background/foreground ConfigSpecs와 `-bg`/`-fg` ConfigAlias를 복원하고 LabEntry·Pane·ColorSelect·FileSelect·BrowseEntry·IconList·ErrorDialog·ColorEditor·ColorDialog·Optionmenu·HList·TList·Dirlist의 직계 자식에 생성자/런타임 색상 옵션을 전파한다. Frame·Tiler 등 구성 시 자식이 없는 위젯은 후속 자식에 자동 전파하지 않는다.
- Optionmenu·Menu·ROText 패리티: Optionmenu Tk 8.4 기본값(`-relief`/`-highlightthickness`/`-takefocus`/`-borderwidth`)과 `-font`의 메뉴 전파, Menu `entrycget`/`entryconfigure` `-menu`의 Menu 객체 반환, ROText Search Replace 제거·Copy-only Edit 메뉴·Next/space·Prior/BackSpace 페이지 스크롤 재매핑·`<<Copy>>`·편집/Paste/Cut/Clear 차단을 지원한다.
- Text·Menubutton 클래스 바인딩 패리티: Text F1/F2/F3 컬럼 클립보드·ButtonRelease-2 PRIMARY·Button-3 컨텍스트 메뉴·Destroy 태그 캐시 정리와 문자열 디스패처를 Text 계열에 적용하고 ReindexedROText read-only ClassInit을 상속한다. Menubutton/Optionmenu `<Return>` 게시·Menubutton `PostFirst`의 `FirstEntry` 위임·좌표 이벤트와 `XMouseWheelBind` Tk 8.6 호환을 지원한다.
- Canvas·Entry·Spinbox 클래스 바인딩 패리티: Canvas `ClassInit`의 `XYscrollBind` 키보드·휠 스크롤, Entry `ClassInit`의 Escape selection clear와 PRIMARY Insert, Spinbox `ClassInit`의 Entry 바인딩 상속·`<4>`/`<5>` wheel invoke를 지원한다.
- ReindexedText 인덱스·별칭 패리티: ReindexedText의 tag/mark/dump/search 위치 인자 변환과 tagAdd/markSet/imageCreate/imageCget/dLineInfo 등 편의 별칭 위임, Text tagNextrange/tagPrevrange/tagNames tag 경유를 지원한다.

## 3. 우선순위 1 완료

기존 우선순위 1의 복합 위젯은 모두 기본 모듈·API가 추가되었다. 각 위젯의 세부 옵션과 수명 보완은 `TK86-PARITY.md`의 알려진 격차를 따른다.

## 4. 우선순위 2 완료

Tix·파생 트리·파일 UI·특수 위젯의 기본 모듈과 주요 생성·조회 경로를 추가했다.

| 영역 | 패키지 | 상태 |
|---|---|---|
| Tix | `Tk86::TixGrid`(드래그/드롭·GoState 상태 머신·Tk 8.4 옵션 메타데이터 포함), `Tk86::ItemStyle`(text/image/imagetext/window 타입별 Tk 8.4 옵션 메타데이터), `Tk86::Pixmap`, `Tk86::TixPixmap` | 기본 구현 |
| Tree/Dir | `Tk86::Tree`, `Tk86::DirTree`, `Tk86::Dirlist`, `Tk86::DirTreeDialog` | 기본 구현 · HList 삽입/addchild·Dirlist 파일별 아이콘·DirTree `/` 루트/초기 close 모드 |
| File UI | `Tk86::FBox`, `Tk86::FDialog`, `Tk86::FileSelect` 레거시 래퍼 | 공개 메서드·FDialog 래퍼 보강 |
| Legacy composite | `Tk86::Balloon`, `Tk86::NBFrame`, `Tk86::Pane`, `Tk86::TextList`, `Tk86::Reindex*` | 기본 구현 |
| Animation | `Tk86::Animation` | 기본 구현 |
| 기타 | `Tk86::Menu::clone` Perl 래퍼, `Tk86::AddScrollbars` 모듈 | 기본 구현 |

## 4.1 Tcl/Tk 8.6 고수준 계층

- `Tk86::Tk` — scaling, appname(Tcl `tk appname` 동기화), windowingsystem, inactive, caret(list/scalar 문맥),
  useinputmethods, setPalette, tk 대화상자 래퍼
- FontChooser — Tk 8.6 `tk fontchooser` 옵션·콜백·수명 래퍼
- DialogWrapper — Tk 8.4 toplevel `$kind` 캐시 재사용·`-parent`→`-popover`·FDialog/FileSelect::FDialog/ColorDialog/DirDialog 래퍼
- MainWindow/Widget — `tk`, `event`, `option`, `grab`, `Busy`/`Unbusy`, `Getimage`, `tkwait`·`waitVariable`·`focusSave`·`grabSave`, `UnderlineAmpersand`·`SetAmpText`·`AddBindTag`·`SetBindtags`·`Walk`·`Descendants`, `MouseWheelBind`·`XscrollBind`·`YscrollBind`·`XYscrollBind`, `ColorOptions`·`BalloonInfo`·`FindAltKeyTarget`·`Popwidget`·`SaveGrabInfo`·`SetFocusGrab`·`RestoreFocusGrab`·`AmpWidget`·`menu`·`PostPopupMenu`·`Palette`·`Darken`·`setPalette`·`bisque`·`clipboardKeysyms`·`pathname`·`ScrlListbox`·`ScrlHList`·`ScrlTree`·`EventType`·`bindDump`·`XEvent`·`True`/`False`·`FindMenu`/`MasterMenu`·`Callback`·`privateData`·`TkHash`·`IS`·`atom`·`atomname`·`containing`·`RecolorTree`·`PrintConfig`·`ConfigSpecs`·`OnDestroy`·`ImageMethod`·`ClassInit`/`Install`/`CreateOptions`/`CreateArgs`/`gridAdjust`, focus 순회,
  wm manage/forget/stackorder/iconphoto
- ttk — theme/style/element/layout 계약(테마 옵션·style lookup/layoutTree·element)과 위젯별 고수준 하위 명령, state/instate/identify, Entry/Combobox/Spinbox, Treeview/Notebook/Panedwindow/Scale 계약
- Canvas·Text — 전체 주요 Tcl 하위 명령과 Perl/Tk식 별칭, Canvas `CanvasBind`/`CanvasFocus`, Text 일반 `tag`/`mark`/`image`/`window`/`peer` 조회 문맥·빈 결과·`xview`/`yview` 설정자 반환 계약
- Photo — get/put/copy/transparency/blank/redither/read/write/data
- 상세 계획·검증: [`TK86-HIGHLEVEL-PLAN.md`](TK86-HIGHLEVEL-PLAN.md)
- 위젯 옵션 노출 정책: [`TK86-OPTIONS.md`](TK86-OPTIONS.md)

## 5. 공통 지원 모듈

- `Tk86::Configure`, `Submethods` — 기본형 추가
- `Tk86::Derived`, `ConfigSpecs`, `Delegates`, `Component` — `PASSIVE`·`METHOD`·`SETMETHOD`·`SELF`·`CHILDREN`·다중 대상·`ConfigDefault`·`Configured`와 P1 수명 계약 검증 완료
- `Tk86::Wm`(Post/FullScreen/protocol/WmDeleteWindow), `Pretty`(Tk 8.4 스칼라 인용·컨테이너/blessed 출력·PrintArgs), `Stats`(Tk 8.4 dt/du/ds/t/u/s CPU 시간·import), `Clipboard`(빈 클립보드 paste 안전·Set/Copy/Cut 반환형), `Trace`(Tk 8.4 callback/Info/반환 뷰), `Region`(configure 전체/단일 행·bbox/root 좌표), `X11Font`(XLFD/Name/elem/Clone), `Xrm`(wildcard/class 패턴·숫자/약어 priority·동일 priority 최신·패턴/전체 clear 후 Tcl 재등록·raw Tcl fallback)
- `Tk86::AddScrollbars`, `widgets`
- `Tk86::Widget::_dispatch_void` — Listbox·Entry·Spinbox·Scale·Scrollbar·Canvas·Text setter·action undef 반환과 빈 조회 정규화
- `Tk86::Tree`·`Tk86::DirTree`·`Tk86::Dirlist` — Tk 8.4 open/close·`+`/`-` 인디케이터·코드포인트 정렬·custom callback 소유권 계약
- `Tk86::HList`·`Tk86::TList`·`Tk86::TixGrid` — Tk 8.4 DItem 옵션 행·configure/cget·setter/조회 반환·anchor/selection/site·format/bdtype 계약
- `Tk86::ItemStyle`·`Tk86::FloatEntry`·`Tk86::Balloon`·`Tk86::BrowseEntry` — Tk 8.4 configure/query·setter/action 반환·callback/사이트/상태 계약
- `Tk86::After` 객체(위젯 파괴 후 재예약 차단·array/method-object/위젯 method/`Callback` callback), `Tk86::Callback`, `Tk86::Ev`
- `Tk86` 전용 POD·데모·이미지 자원

## 6. 완료 판정

- 기존 `Tk` 패키지 목록과 1:1 대응표가 모두 `구현` 상태
- 각 위젯의 생성·옵션·오류·파괴 회귀 테스트 존재
- Tk86 단독 설치와 두 백엔드 병행 설치에서 별도 프로세스 실행 통과
- 기존 Tk 테스트에서 재사용 가능한 시나리오를 호환 계층으로 통과

## 7. 현재 검증

- Tcl/Tk 8.6.18: **215개 프로그램·43664건 통과**
- 시스템 Tcl/Tk 8.6.17: **215개 프로그램·43664건 통과**
- 기존 Tk 8.4 기준선: **76개 프로그램·4370건 통과**

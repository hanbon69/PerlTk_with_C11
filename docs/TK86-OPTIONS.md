# Tk86 위젯 옵션 노출 정책

> 목표: `Tk86`의 모든 위젯이 자신의 옵션을 `configure`·`cget`·생성자에서
> 일관되게 노출한다.

## 1. 노출 규칙

- Tcl/Tk 네이티브 옵션은 Tcl `configure`/`cget` 결과를 그대로 노출한다.
- `configure` 별칭(`-bg`, `-bd`, `-fg`, `-vcmd`, `-invcmd` 등)은 정식 5필드 옵션 행으로 보존하고 원본 canonical 옵션 행과 함께 노출한다.
- 복합·파생 위젯의 Tk86 전용 옵션은 `Tk86::WidgetOptions`에 등록한다.
- 등록된 옵션은 다음 경로에서 모두 보여야 한다.
  - `$widget->configure` 결과
  - `$widget->configure($option)` 결과
  - `$widget->cget($option)`
  - `$widget->configure($option => $value)`

## 2. 구현

- `Tk86::WidgetOptions`
  - 클래스별 옵션 이름 등록
  - `@ISA`를 따라 상속된 옵션 수집
- `Tk86::Widget`
  - 네이티브 옵션 목록과 등록 옵션 병합
  - 복합 위젯 색상 옵션 전파 helper(`_propagate_color_options`)와 자식 대상 훅(`_composite_color_children`), `-background`/`-bg`·`-foreground`/`-fg` 정규화
  - Tcl synonym 짧은 별칭 행을 canonical 행 메타데이터·현재 값으로 5필드 정규화해 중복 없이 보존
  - `-vcmd`/`-invcmd` callback의 canonical validatecommand/invalidcommand 추적과 Entry/Spinbox 기본값(`undef`/`''`) 정규화
  - 네이티브에 없는 등록 옵션의 저장 fallback과 단일 옵션 조회
- `Tk86::Derived`
  - Tcl 네이티브 background/foreground 지원과 구성 시 자식 존재로 `SELF`/`PASSIVE`+`CHILDREN` ConfigSpecs·`-bg`/`-fg` ConfigAlias를 자동 구성하고 색상 옵션을 채널별 자식에 전파
- 복합 위젯
  - 기존 `configure`/`cget`을 유지하면서 등록 옵션을 목록·조회에 병합
  - 처리되지 않는 등록 옵션은 `_exposed_options`에 보존
  - Frame/Labelframe/LabEntry/FileSelect의 전체 `-label*` 위임, Toplevel/MainWindow title·foreground·Wm popup 옵션, Menu popup anchor과 entry `-menu` Menu 객체 반환, Optionmenu Tk 8.4 기본값·`-font` 메뉴 전파, Canvas/ProgressBar legacy tile/activegroup 및 파생 위젯 foreground/FileSelect·HList·Dirlist·TList 옵션 노출

## 3. 검증

- `t/widget-options.t`
  - 대표 위젯 20종의 등록 옵션이 `configure` 목록에 존재
  - 각 옵션의 `configure($option)` 조회
  - 각 옵션의 `cget`
  - 현재 값으로 재설정
  - 네이티브 Frame 옵션과 5필드 행 구조 검증
- `t/stage15-compat.t` 177건: Derived 색상 ConfigSpecs, 생성자/런타임 색상 전파, 별칭, 기본값, 생성 시 자식 유무 경계
- `t/stage16-compat.t` 78건: Optionmenu Tk 8.4 기본값·`-font` 메뉴 전파, Menu `-menu` 객체 반환, ROText 메뉴/바인딩/편집 차단, Clipboard `clipboardOperations` 형식
- `t/stage17-compat.t` 57건: Text 컬럼 클립보드·PRIMARY 붙여넣기·컨텍스트 메뉴·Destroy 강제 정리·ReindexedText/ROText 계열 ClassInit, Menubutton/Optionmenu Return·PostFirst·입력 이벤트, XMouseWheelBind
- `t/stage18-compat.t` 48건: Canvas XYscrollBind 키보드/휠 스크롤, Entry Escape selectionClear·PRIMARY Insert, Spinbox Entry 바인딩·휠 invoke
- `t/stage19-compat.t` 28건: ReindexedText 인덱스 변환(tag/mark/dump/search/embed image), 별칭 위임, Text 태그 편의 메서드 경유
- `t/stage20-compat.t` 59건: MainWindow 자동 InitBindings·문자열 디스패처, Button Return invoke, TextUndo/TextEdit Undo/Redo·F5~F8 클래스 바인딩
- `t/stage21-compat.t` 74건: HList/TList 키보드·마우스·휠·AutoScan 바인딩, selection/anchor 분리, TList 선행 디스패처·KeyboardBrowse/KeyboardActivate·disabled·image 모드
- `t/stage22-compat.t` 68건: TixGrid 공개 이벤트 메서드 바인딩·Control-B1-Motion·AutoScan leave/enter·anchor 우선 키보드 활성 셀·disabled 차단·Canvas 스크롤
- `t/stage23-compat.t` 119건: NoteBook configure list/scalar 반환형, NBFrame 옵션 노출·탭/본문 스타일 전파, NoteBook/NBFrame Tk 8.4 기본값
- `t/stage24-compat.t` 80건: IconList Tk 8.4 기본 옵션, Canvas bindtags, 마우스·키보드·스캔·Home/End 바인딩, CancelRepeat
- `t/stage25-compat.t` 156건: Balloon Tk 8.4 기본값·configure 메타데이터, ClassInit all 태그 전역 바인딩, Motion/Popup/Deactivate/Subclient/Verify/타이머/파괴 정리
- `t/stage26-compat.t` 149건: ProgressBar Tk 8.4 기본값·configure DB/class/default 행, ClassInit XYscrollBind/Configure 바인딩, 0 크기 자동 기하, 미설정 value의 from 추적, 색상/전경 별칭
- `t/stage27-compat.t` 106건: Table Tk 8.4 기본값·configure DB/class/default 행, ClassInit Configure/FocusIn/XYscrollBind 바인딩, 네이티브 Frame 옵션, scrollbars n/s·e/w 방향 재배치
- `t/stage28-compat.t` 127건: Pane·Tiler Tk 8.4 기본값·configure DB/class/default 행, ClassInit Configure/FocusIn/YscrollBind 바인딩, 네이티브 Frame 옵션, 생성자 옵션 추출
- `t/stage29-compat.t` 77건: Adjuster Tk 8.4 기본값·configure DB/class/default 행, ClassInit Configure/Unmap/Map 바인딩, widget/side/delay/restore 상태 동기화, background/foreground 전파
- `t/stage30-compat.t` 106건: Dirlist·DirTree Tk 8.4 기본값·configure DB/class/default 행, directory/value/dircmd/image 옵션 동기화, dircmd undef 해제
- `t/stage31-compat.t` 145건: BrowseEntry Tk 8.4 기본값·configure DB/class/default 행, `-command`/`-options` 별칭 행, `SetBindings` bindtags
- `t/stage32-compat.t` 147건: ColorSelect·ColorEditor Tk 8.4 configure DB/class/default 행, ColorEditor 부모 Descendants 기본 widgets·left_ptr 기본 커서
- `t/stage33-compat.t` 194건: DialogBox·MsgBox·ErrorDialog Tk 8.4 configure DB/class/default 행, MsgBox 기본값, ErrorDialog cleanupcode undef 해제
- `t/stage34-compat.t` 96건: Scrolled Tk 8.4 configure DB/class/default 행·대상 위젯 옵션 행 위임, AddScrollbars 초기 배치 default/current 행
- `t/stage35-compat.t` 254건: FileSelect Tk 8.4 configure DB/class/default 행·`-width`/`-height` 목록 전달, FBox title/type/force/sortcmd 행·type별 title
- `t/stage36-compat.t` 384건: ColorDialog Tk 8.4 configure DB/class/default·기본 title, FloatEntry value/command/highlightthickness 행, LabEntry label METHOD/packInfo·Frame 위임, LabFrame labelside/borderwidth/relief/background 행, LabRadiobutton radiobuttons/variable/value·기본 scalar ref/default 추적
- `t/stage37-compat.t` 608건: NoteBook Tk 8.4 ipadX/dynamicGeometry/backPageColor/tabPadX/tabPadY/borderWidth/relief/foreground 행, NBFrame `-borderwidth 2`·`-relief sunken` 기본값·Tk 8.4/확장 17개 옵션 행 메타데이터
- `t/stage38-compat.t` 251건: Optionmenu Tk 8.4 command/options/variable/textvariable/font/foreground/takefocus/highlightthickness/relief/borderwidth configure 행, `-bd` canonical `-borderwidth` 조회, 전체 행 5필드·고유성
- `t/stage39-compat.t` 310건: Tree Tk 8.4 ignoreInvoke/openCmd/indicatorCmd/closeCmd/indicator/indent/width/height/itemtype/foreground/separator/browseCmd/command/openwait configure 행, 기본 문자열 콜백·HList 문자열 메서드 콜백, 전체 행 5필드·고유성
- `t/stage40-compat.t` 374건: ReindexedText 단일 configure SUPER 위임, TextList Tk 8.4 selectmode/takefocus/spacing3/insertwidth/borderwidth/background/foreground/selectbackground/selectforeground/highlightthickness/exportselection/state/width/height 행·전체 행 5필드/고유성
- `t/stage41-compat.t` 632건: HList Tk 8.4 기본값(10/0/#ececec/Black/20/10/5/2/1/1)·separator/selectMode/selectBackground/selectForeground/itemType/columns/browseCmd/command/dragCmd/dropCmd/drawBranch/gap/padX/padY/selectBorderWidth/sizeCmd/wideSelection/indicatorCmd/exportSelection/foreground/xScrollCommand/yScrollCommand/ignoreInvoke/openCmd/closeCmd configure 행, 단일 configure 오류 해소
- `t/stage42-compat.t` 540건: TList Tk 8.4 기본값(selectbackground #ececec/selectforeground Black/foreground Black/height 10/width 20/selectborderwidth 1/padx·pady 2)·selectMode/selectBackground/selectForeground/itemType/separator/indent/indicator/browseCmd/command/orient/state/selectBorderWidth/padX/padY/sizeCmd/data/xScrollCommand/yScrollCommand configure 행, 텍스트/이미지 모드 전체 행 5필드·고유성
- `t/stage43-compat.t` 310건: Menu Tk 8.4 기본값(borderwidth 2/selectcolor #b03060)·borderwidth/selectcolor/foreground configure 5필드 DB/class/default 행·`-bd` canonical `-borderwidth` 조회·생성자 `-bd` 별칭 보존·전체 행 5필드·고유성·현재값 갱신
- `t/stage44-compat.t` 862건: TixGrid Tk 8.4 기본값(selectunit row/selectbackground #ececec/selectforeground Black/selectborderwidth 1/leftmargin·topmargin 1/width 4/height 10/font Helvetica -12 bold/borderwidth 2/relief sunken)·Tk 8.4 및 확장 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-format` canonical 조회·5필드 별칭 행·`-xscrollcommand`/`-yscrollcommand` 콜백·`-font` Font 객체 반환·전체 행 5필드·고유성·현재값 갱신
- `t/stage45-compat.t` 886건: ItemStyle Tk 8.4 text/image/imagetext/window 타입별 기본값·configure 5필드 DB/class/default 행·`-bg`/`-fg` 5필드 별칭 행·canonical 조회·`-refwindow`/`-stylename` 생성자 옵션·Font 객체 반환·미지원 타입/옵션 오류·HList style 적용·delete 수명
- `t/stage46-compat.t` 863건: Dialog Tk 8.4 기본값(borderwidth 2/background #d9d9d9/foreground black/font 기본 패턴/justify center·left/wraplength 0·3i/anchor center/padx·pady 1/highlightcolor Black)·메시지·아이콘 라벨 위임 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·배경/전경 전파·미지원 옵션 오류
- `t/stage47-compat.t` 791건: Menubutton Tk 8.4 기본값(borderwidth 2/activeforeground·foreground·highlightcolor Black/font Helvetica -12 bold)·전체 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·빈 bitmap·cursor·image·menu·textvariable undef 반환·Menu 객체 반환
- `t/stage48-compat.t` 266건: Photo·Image Tk 8.4 옵션 메타데이터(`-data`/`-format`/`-file` undef·`-gamma` gamma/Gamma/1·`-height`/`-width` undef/undef/0·`-palette` palette/Palette/'')·빈 값 undef 반환·gamma 정규화·생성자/configure 갱신·Pixmap/TixPixmap 공유 메타데이터
- `t/stage49-compat.t` 3116건: Button·Label·Checkbutton·Radiobutton·Message Tk 8.4 기본값(borderwidth 2/activeforeground·foreground·highlightcolor Black/font Helvetica -12 bold/Checkbutton·Radiobutton selectcolor #b03060)·전체 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·빈 bitmap·command·cursor·image·selectimage·takefocus·textvariable undef 반환·기본 variable scalar ref·Tk 8.6 tristate 옵션 노출
- `t/stage50-compat.t` 1597건: Entry·Spinbox Tk 8.4 기본값(background #d9d9d9/borderwidth 2/foreground Black/font Helvetica -12/highlightcolor·insertbackground Black/selectborderwidth 1/selectforeground Black)·전체 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg`/`-vcmd`/`-invcmd` 별칭 행·canonical 조회·빈 show/takefocus/textvariable/validatecommand/invalidcommand/xscrollcommand/buttoncursor/command/format/values undef 반환·Spinbox Button.* 메타데이터와 -from/-to/-increment 정수 정규화
- `t/stage51-compat.t` 1513건: Scale·Scrollbar·Listbox Tk 8.4 기본값(Scale borderwidth 2/font Helvetica -12 bold/foreground·highlightcolor Black/sliderlength 10m/troughcolor #c3c3c3/width 5m, Scrollbar borderwidth 2/highlightcolor Black/highlightthickness 1/troughcolor #c3c3c3/width 4m, Listbox activestyle underline/background #d9d9d9/borderwidth 2/font Helvetica -12 bold/foreground·highlightcolor·selectforeground Black/selectborderwidth 1)·전체 옵션 configure 5필드 DB/class/default 행·별칭 행·canonical 조회·빈 값 undef 반환·Scale 정수 정규화·Tk 8.6 Listbox -justify 노출
- `t/stage52-compat.t` 1323건: Canvas·Text Tk 8.4 기본값(Canvas highlightcolor/insertbackground/selectforeground Black, Text background #d9d9d9/borderwidth 2/font Courier -12/foreground Black/highlightcolor·insertbackground·selectforeground Black/selectborderwidth 1)·전체 옵션 configure 5필드 DB/class/default 행·Canvas -bd/-bg·Text -bd/-bg/-fg 별칭 행·canonical 조회·빈 값 undef 반환·Canvas offset 목록화·closeenough 정수 정규화·Tk 8.6 Text 확장 옵션 노출
- `t/stage53-compat.t` 1703건: Frame·Labelframe·Panedwindow·Toplevel Tk 8.4 기본값(Frame foreground/highlightcolor Black, Labelframe borderwidth 2/font Helvetica -12 bold/foreground·highlightcolor Black/relief groove, Panedwindow borderwidth 2/opaqueresize 0/sashpad 2/sashrelief raised/sashwidth 2/showhandle 1, Toplevel foreground/highlightcolor Black)·전체 옵션 configure 5필드 DB/class/default 행·별칭 행·canonical 조회·빈 값 undef 반환·Tk 8.6 Panedwindow proxy 옵션 노출
- `t/stage54-compat.t` 582건: MainWindow Tk 8.4 기본값(background #d9d9d9/borderwidth 0/foreground·highlightcolor Black/relief flat/container 0/screen $DISPLAY/파생 앱 클래스 title)·27개 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 5필드 별칭 행·canonical 조회·빈 colormap/cursor/menu/use/visual undef 반환·생성자 네이티브/생성 전용 옵션·`-name`·생성 후 생성 전용 옵션 거부·`class`/`winfo class`·`Tk86::MainWindow,.,all` bindtags
- `t/stage55-compat.t` 4727건: ROText·TextUndo·TextEdit·ReindexedText·ReindexedROText·TextList Tk 8.4 Text 기본값·35개 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·빈 tabs/xscrollcommand/yscrollcommand undef 반환·ROText/ReindexedROText/TextList `-background`/`-foreground` DB/class/default undef 행·ReindexedROText `-state disabled`·TextList `-selectmode browse`/`-takefocus 1`/`-spacing3 3`/`-insertwidth 0`/`-selectforeground Black`/`-font Courier -12`·reindex 옵션 행·단일/전체 configure 정합
- `t/stage56-compat.t` 385건: DirTreeDialog Tk 8.4 class `DirTreeDialog`·title 기본값 `Choose directory:`·parent toplevel transient·23개 Toplevel 옵션 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·빈 colormap/cursor/menu/screen/use/visual undef 반환·Tk86 확장 `-title`/popup 행·Scrolled DirTree `-scrollbars osoe`/width 35/height 20/selectmode browse/exportselection 1/browsecmd/command·Ok/Cancel left 배치·Show focus/grab 복원 후 파괴·OnDestroy cancel 상태·`-mustexist` 검증
- `t/stage57-compat.t` 174건: Animation Photo/Image 옵션 메타데이터 상속·7행 configure 5필드·기본값, `-format gif` 생성자 `-file`/`-data` 자동 프레임 분해, Tk 8.4 호환 `_frames_`/`_frame_index_`/`_period_`/`_loop_`/`_blank_`/`_delta_`/`_playing_`/`_NextId_` 상태와 `Tk86::Animation` 프레임·`Tk86::After` 재생 반환 계약, frame_count -1/list context, set_image 범위 초과 처리, next_image/prev_image boolean 반환, next_image_in_animation 반환형, disposal/재생/정지/fast_forward/set_period·load_gif/add_gif/gif_sequence/clear_frames 수명
- `t/stage58-compat.t` 38건: MainWindow/Toplevel Menubar `-type menubar` Menu 생성·`.menu`/`<top>.menu` 경로·`-menu` 옵션 연결/조회·`Subwidget('menubar')` advertise·재호출 재사용·인자 configure(`-tearoff`)·미리 설정된 Toplevel `-menu` 재사용·Frame Menubar 확장·`Tk86::Menubar` 호환 클래스·menubar entry 추가/조회
- `t/stage59-compat.t` 142건: Font configure 12항목 목록/스칼라 arrayref/단일 옵션·쌍 호출 undef, Tk 8.4 `actual -size` 음수 실제 픽셀 정규화(point scaling 변환·negative pixel 유지·기본/픽셀/포인트/패밀리 전용), actual 전체/단일/스칼라 arrayref, metrics 목록/스칼라 arrayref/단일 옵션, ascent/descent/measure/Pixel/Point, Clone 실제 pixel size 상속/override, X field getter·Pattern·Name·families/names/create
- `t/stage60-compat.t` 133건: FontChooser `-parent`/`-title`/`-font`/`-command`/`-visible` 옵션 목록/스칼라 configure·단일 조회·read-only/unknown/odd 오류, CODE·ARRAY·객체·`Tk86::Callback` 콜백 변환·Tcl 명령명 제외·추가 인자·선택 글꼴 스펙·raw script, 콜백 교체/실패 롤백/외부 교체/파괴 토큰 정리, 비루트 부모 show/hide·reparent·부모 파괴·destroy 수명, Tk 8.6.0 옵션 보존·롤백
- `t/stage61-compat.t` 90건: DialogWrapper `-parent`→`-popover`, 부모 toplevel `$kind` 슬롯 캐시·같은 kind FBox/FileSelect/ColorDialog 재사용·configure·Show, 다른 kind/부모별 분리, FDialog open/save/directory·MotifFDialog 별칭·목록 컨텍스트, FileSelect Save `-create`/`-verify`, DirTreeDialog Show 파괴 후 캐시 제거·재생성, 캐시 정리 콜백 해제
- `t/stage62-compat.t` 109건: X11Font 14필드 XLFD 파싱·0/빈 필드 wildcard 정규화·부분 XLFD XListFonts 필드 해석, Name 스칼라/리스트 XListFonts 해석·최대 개수, elem/필드 accessor 이전 값 반환·Name 슬롯 필드 고정, Clone Name 보존·override 누락/홀수 오류, as_string/Pattern/ascent/descent
- `t/stage63-compat.t` 65건: Trace 다중 write/read callback 원본 값·역순 실행·가장 오래된 반환 값, read trace 결과 저장·Tcl 동기화, array/hash index/key trace·`-ptr`, traceVariable CODE/ARRAY 정규화·반환 뷰·활성 flag, traceVinfo 8키·`-legible`·부분/전체 delete, 전체 delete 최종 write/undo 값 보존, ProgressBar 내부 trace 값 보존
- `t/stage64-compat.t` 99건: Region widget/x/y/width/height·configure 전체/단일 list 행/scalar arrayref·cfgName/cfgClass/cfgDefault, bbox list/scalar·배열/다중 인자/공백 문자열·역순 정규화, rootx/rooty/rootxy 설정자·X/Y/Width/Height 별칭·rootbbox list/scalar
- `t/stage65-compat.t` 57건: Wm Post positionfrom user·정수 좌표, FullScreen 화면 크기·origin·over 비트 1/2, protocol CODE/ARRAY/Callback 변환·getter·교체·raw Tcl script·외부 교체 stale token 정리·destroy 정리, WmDeleteWindow 인자 없는 callback/raw script/no-protocol destroy·child 위임
- `t/stage66-compat.t` 51건: Pretty 스칼라 작은따옴표 인용·숫자/식별자 판별·배열/해시/중첩/스칼라 참조/blessed 객체·다중 인자·PrintArgs, Stats dt/du/ds/t/u/s CPU 시간 행·레이블·import, Clipboard 빈 클립보드 paste 안전 무시·Set/Copy/Cut 반환형·선택 없음 동작
- `t/stage67-compat.t` 187건: ttk themes 패턴·themeCreate -parent/-settings·themeSettings·Style configure/map/lookup 상태·기본값·layoutTree 중첩 `-children`/다중 요소·element names/options·Widget state 목록/변경 목록·instate script 결과/CODE callback token 정리·identify·Treeview children setter/set/tag/selection/xview/yview/다중 item·Entry/Combobox/Spinbox entry 명령 상속·Scale get 좌표·Notebook tab 상태/select/forget·Panedwindow pane/sashpos·Progressbar value/step
- `t/stage68-compat.t` 71건: CanvasBind 등록/조회/unbind callback 정리·CanvasFocus alias·Canvas item type/coords/gettags/find/tagBind, Text generic tag names/ranges/nextrange/prevrange/configure/cget/bind, mark names/gravity/set/unset/next/previous, image/window names/configure/cget·생성/해제, peer names/create/destroy, xview/yview query 문맥·설정자 빈 문자열
- `t/stage69-compat.t` 50건: Tk86::Tk/MainWindow/Widget appname setter·external Tcl appname 동기화·restore, After object-first/method-first/widget method/code/Callback callback 인자, Widget repeat object-first/method-first/Callback 반복·취소, After time/once/repeat/cancel/submit 반환, 위젯 파괴 후 time/submit 재예약 차단·registry 정리, one-shot/repeat callback token 정리
- `t/stage70-compat.t` 115건: ListVariable push/pop/shift/unshift/splice 음수 길이·대체·큰 음수·scalar 반환·STORESIZE·delete/exists/clear/Set/Get, Tcl 쓰기 trace index 전달·반환값 저장, List/Hash 변이 rollback 시 Perl·Tcl 복원, HashVariable keys/values/scalar/store/delete/clear/Set/Get 및 Tcl 쓰기 trace key 전달·rollback, ScalarVariable rollback
- `t/stage71-compat.t` 38건: Xrm wildcard/class 패턴 매칭·widgetDefault/startupFile/userDefault/interactive 숫자/약어 priority·동일 priority 최신·invalid priority 거부·raw Tcl option DB fallback·패턴/전체 clear 후 남은 자원 Tcl 재등록, Tk/Widget optionAdd/optionGet/optionClear 호환 인자, Tk caret·Widget eventInfo list/scalar 문맥 반환
- `t/stage72-compat.t` 91건: HList `-before`/`-after`/`-at` 삽입 순서·동일 부모/중복/누락 부모/비숫자 오류·생성 옵션 비저장·`addchild` 옵션/명명/삭제 후 번호·slash 루트 경로, Dirlist `choose_image`별 folder/textfile/srcfile/file 아이콘·루트 경로 체인, DirTree `/` 루트/경로 체인·초기 close 모드·정렬 `add_to_tree`
- `t/stage73-compat.t` 59건: Menu command/cascade/checkbutton/radiobutton/separator Menu::Item wrapper 반환·separator 인자·add/insert/entryconfigure/activate/비활성 invoke undef·Menu::Item configure undef/separator index/label 추적·Cascade -postcommand/Name/-menuvar/파괴 재생성
- `t/stage74-compat.t` 63건: focusNext/focusPrev 실제 focus 이동·undef 반환, focus/tabFocus/focusForce/grab/grabSet/grabGlobal/grabRelease/focusFollowsMouse undef, focusLastfor/grabCurrent widget 객체/undef, grabSave local/global closure, SaveGrabInfo 상태/객체, SetFocusGrab/RestoreFocusGrab·Busy·Balloon·MainWindow dispatch
- `t/stage75-compat.t` 32건: Callback Tcl script as_string/Call/빈 script 오류, bind setter/clear/unbind/eventAdd/eventDelete/eventGenerate/bindtags setter undef, bind query Tk86::Callback 객체(코드/배열/외부 Tcl script)와 미바인딩 undef, CanvasBind 계약
- `t/stage76-compat.t` 77건: Widget pack/grid/place 하위 명령 dispatch(configure/forget/info/propagate/slaves/grid bbox·location·size·remove·rowconfigure·columnconfigure), 정상 배치 widget 반환·configure/propagate/forget/remove undef, info/slaves/bbox/size/location list_result·widget 변환, grid column/rowconfigure 옵션/전체 조회, placeConfigure 11개 5필드 행·setter undef
- `t/stage77-compat.t` 69건: SelectionOwn/Clear/Handle 옵션·위치 인자·undef 반환, SelectionOwn -command lost callback 수명, SelectionOwner/SelectionExists widget/외부 XID/undef, SelectionGet UTF8_STRING→STRING fallback, SelectionHandle -format/빈 callback 제거, clipboard 옵션/반환, bell/Busy/Unbusy/busyHold/busyForget undef, scaling setter undef, useinputmethods 결과 상태, inactive query/reset
- `t/stage78-compat.t` 137건: winfo parent/toplevel/containing widget 객체·cells scalar, update/idletasks/updateIdletasks undef·Tk idletasks undef/updateWidgets widget, After 객체/afterInfo mode·time·Callback/무인자 문맥, Receive 거부, Wm 빈 결과 undef·title/iconname 빈 query 보존·protocol/command 목록·stackorder arrayref·protocol getter undef/clear·MainWindow/Toplevel wm delegate·attributes 단일 옵션 scalar
- `t/stage79-compat.t` 51건: lsearch arrayref-first 정확 비교, pre-init SplitString/splitList quotes·braces·backslash fallback, interps scalar arrayref/list, Time_So_Far high-resolution monotonic, send/Receive 래퍼, SetAmpText/AddBindTag/SetBindtags/스크롤 바인딩 헬퍼/AltKeyInDialog undef 반환
- `t/stage123-compat.t` 118건: Tk86::Compound VERSION·Widget/Image types/imageTypes 등록·positional/-name/-window 생성, 12개 5필드 option row/aliases/defaults·setter/검증/오류·`-window` 변경 거부, Line/Text/Space/Bitmap/Image/add·자동 line·Tk 8.4 geometry(4x2→37x15→47x15→64x19→69x19)·multiline/wraplength/underline·XBM builtin/file 차원·
  background/image/bitmap pixel 렌더링·위젯 `-image` 연동·delete 수명
- `t/stage122-compat.t` 47건: Tk86::JPEG/Tk86::PNG VERSION·XS_VERSION·DynaLoader ISA·재로드, Photo format 목록 list/scalar/class 호출, JPEG file/raw/base64/data/write/read·base64 SOI/EOI, PNG put/data/write/read/pixel/alpha, GIF/PPM 유지 계약
- `t/stage121-compat.t` 74건: Text FindNext forward/backward 경계 순환·current mark·same-match 0 반환·nocase/regexp 순환·no match insert 보존, FindAll 비순환 범위·개수, ReplaceSelectionsWith 다중/멀티문자/빈 문자열/no selection·insert 마지막 치환 끝·mark_sel_* 정리, FindAndReplaceAll 치환어 포함 검색어 bounded 완료·TextUndo 1 change·undo 복원
- `t/stage120-compat.t` 77건: Tk86::Event VERSION/XS_VERSION·6개 이벤트 상수 export·Tk86::Event::IO 로드, Tk86::InputO Widget `InputO` 팩토리·Tcl class/bindtags·`-cursor`/`-height`/`-width` configure row/접두어·픽셀 변환·GeometryRequest·생성자/direct constructor·미지원 옵션·홀수 인자 오류
- `t/stage119-compat.t` 101건: Tk86::Mwm Widget/Toplevel 메서드 노출·decorations 기본/조회/설정/`-all`/접두어/불리언·`_MOTIF_WM_HINTS` 보존, ismwmrunning 루트 `_MOTIF_WM_INFO`, protocol add/중복/activate/deactivate/delete·property 동기화·위젯별 격리, transientfor `WM_TRANSIENT_FOR`·오류, mwm 디스패처·Tk86::Tk 위임
- `t/stage118-compat.t` 39건: ErrorDialog import -buttons/-bitmap 사용자화·기본값 복원, inner Dialog 제목 `Error in <appname>`, 직접 ROText text subwidget·전용 Scrollbar·iconname·ltb mark, ShowError withdrawn MainWindow deiconify·singleton appendtraceback·cleanup callback
- `t/stage117-compat.t` 24건: Tk86::MakeDepend command_line include·#if/#else/#ifdef 조건 의존성·parse_gcc_inc_search_list, Tk86::MMutil abspath/relpath/findINC/arch_prune/mTk_postamble/ExtUtils helper 존재·upgrade_pic obsolete 오류
- `t/stage116-compat.t` 53건: Canvas::Postscript 1051 glyph 테이블·glyph helper ASCII/Latin-1/Greek/Euro/FB4B/unknown fallback, CreatePostscriptEncoding default/iso8859-1/canvas-instance/custom encoding decode mapping·undef/empty/exception space fallback, 결정성·34줄 header/32 glyph lines/footer 레이아웃
- `t/stage115-compat.t` 30건: Tk86::Config export/$win_arch, Tk86::MMtry try_compile/try_run valid·invalid C, Tk86::install installbin shebang/body/0555·missing source 오류, MainWindow CmdLine CreateArgs -name/-class/-title 기본값 병합·명시 인자 우선 격리 프로세스 검증
- `t/stage114-compat.t` 60건: Tk86::English 261 상수 export·lowercase 반환·예약어 export 목록, Tk86::LabRadio shim·LabRadiobutton 로드, Tk86::CmdLine new/SetArguments/GetArguments/cget/CreateArgs/process/aliases/--option=value/flags/unknown skip/missing arg, SetResources/LoadResources comments/continuation/echo/missing, apply_to interactive options/resources/geometry/protocol/command·MainWindow apply_command_line 위임
- `t/stage113-compat.t` 79건: Frame Default Delegates DEFAULT 임의 메서드 위임·기본 위젯 옵션 cget/configure/row/all row·Frame 로컬 background/foreground/label/scrollbars 보존·selection 위임, ConfigDelegate Tk86::Configure 로드/undef 반환/비-Derived 직접 위임 옵션 cget/configure/row/all row·skip 옵션, label/labelVariable/labelPack 계약
- `t/stage112-compat.t` 79건: Panedwindow ClassInit Button/Motion/Release/Leave 바인딩·eventGenerate sash drag, MarkSash/DragSash/ReleaseSash/Motion/Cursor/Leave void 반환, add/forget/proxy/sash void setter, panes/proxy coord/sash coord/identify list/scalar arrayref, 빈 panes undef/empty·잘못된 subcommand 오류
- `t/stage111-compat.t` 121건: Image names/types list/scalar arrayref·new_existing wrapper 캐시/파괴 후 교체·delete 멱등/파괴 후 차단·Photo formats list/scalar arrayref·get/data/copy/transparency/submethod/write/read·Bitmap/Pixmap type/metadata·XPM 고정폭 cpp 공백/다중 문자 key·None 투명 mask·#RGB/#RRGGBB/rgb: 색상·XPM 오류·TixPixmap alias
- `t/stage110-compat.t` 115건: Canvas focus/focusItem·CanvasFocus 위젯 focus 분리·type 빈 결과 undef/empty·get_corners 빈 scrollregion 0·표준/grid/group itemcget `-tags`/`-dash`/`-offset`/`-outlineoffset`/`-members`/`-state` list/scalar 문맥·itemconfigure row DB/class/default undef·목록 옵션 current arrayref
- `t/stage109-compat.t` 86건: Reindex _count_options --·import/_reindexbase/_tk86_reindexbase/_callbase, ReindexedText/RO to_index/from_index·기본 변환·search/tagNextrange Tk 8.4 native 결과, CODE/ARRAY/객체/Callback/문자열 callback widget 미주입 인자·명시적 undef 비활성화/복구, RO Copy-only clipEvents
- `t/stage108-compat.t` 144건: Ttk theme/themeNames/setTheme·Button/Checkbutton/Radiobutton invoke/identify/state·Label 옵션 정규화·Entry/Combobox/Spinbox/Scale/Progressbar 반환·Notebook/Panedwindow/Treeview collection/option·Style configure/map/lookup/layout/layoutTree·8.6.0 Progressbar start 반환 차이
- `t/stage107-compat.t` 92건: Ev format/callback kind/name/format/parts/as_string/오류, XEvent fields/Info/xy/@/%x/W/AUTOLOAD/DESTROY/as_string PathName/오류, Text::Tag name/widget/overload/cget/configure/add/_apply/bind(tagBind 위임)/clear/생성자/Tag 캐시/Tags/이름 오류
- `t/stage106-compat.t` 56건: Derived Component Name 소문자화·Subwidget 다중/무인자 scalar/list·ConfigSpecs setter hashref·ConfigAlias unknown/odd 오류/반환·ConfigDefault alias args-key 처리·Advertise/Delegate/DelegateFor/Subconfigure/Configured/ConfigChanged/Callback/destroy 정리
- `t/stage105-compat.t` 89건: Variable new/Lookup/Name/Ref/Get/Set/Sync/Acquire/Release/Detach/ResetAll·scalar Set trace 결과 반환·AddTrace/RemoveTrace/TraceInfo·read/write/unset trace·List/Hash Get/Set copy/Detach/Sync/odd 오류
- `t/stage104-compat.t` 57건: Configure default/fixed alias cget/configure option key·scalar/list 조회·오류 전파·scalar/hash tie FETCH/STORE, Submethods import/Direct 접미사·지정 이름·custom 보존, WidgetOptions register 검증·names 상속/중복/다중 상속 visited-class·registered
- `t/stage103-compat.t` 87건: Event::IO handle/unwatch·PrintArgs 반환·close 후 FILENO -1/EOF true·FindByFd undef 안전·TIEHANDLE lifecycle·READ/READLINE/GETC/BINMODE/SEEK/TELL/STAT·PRINT/PRINTF/WRITE·handler/fileevent query/set/clear·Callback dispatch·wait/is_readable/is_writable/has_exception/FindByFd/ResetAll
- `t/stage102-compat.t` 68건: MainWindow command setter undef·getter arrayref·CmdLine 공유·apply_command_line 초기 command/undef·InitBindings undef·WMSaveYourself undef/인자 정리·Existing scalar/list, Toplevel menu/Menubar Menu 반환·Icon 반환/재사용/label·safeGrab/safeGrabRelease self·FG_* self/callback/오류
- `t/stage101-compat.t` 150건: Wm protocol 빈 결과 undef/등록 목록·protocol raw script Callback wrapper·wm command raw 문자열/undef·wm stackorder 빈 결과 undef·wm transient master 위젯 객체·geometry/aspect/wmGrid/resizable/minsize/maxsize/positionfrom/sizefrom/focusmodel/title/iconname/iconposition/overrideredirect/client/colormapwindows/attributes/icon*/group·MainWindow/Toplevel wm delegate·wmManage/wmForget/wmIconphoto
- `t/stage100-compat.t` 102건: Tk/Widget optionAdd/Clear/Readfile undef·optionGet/option get 미존재 undef·Widget option get 경로 자동 삽입·getEncoding font_encoding 매핑·catch SIG DIE 억제·Exists 안전 호출·darken Widget 계산식·SplitString/TranslateFileName/findINC/backtrace/Receive/Selection/ImageNames/ImageTypes/idletasks/updateWidgets/interps·Tk 클래스 scaling/appname/inactive/useinputmethods/caret/fontchooser/clipboard
- `t/stage99-compat.t` 56건: Tk86::IO configure ''·command scalar/list·kill/killpg signal count·pending/cget/pid/close, exec pid·channel/channelCget/channelConfigure, wait status/repeat/childcommand, line buffer/nonzero status/missing child/no-linecommand exec
- `t/stage98-compat.t` 103건: TextUndo PushUndo/PushRedo/AddOperation stack size, OperationMode(undef), CheckForRedoShuffle/dump_array, addGlobStart/GlobStart count·addGlobEnd undef·GlobEnd count, Insert/Delete/Replace/InsertKeypress/EmptyDocument, lowercase insert/delete, redo normal, Column_Copy_or_Cut/clipboardColumnCut/Paste, MarkSelectionsSavePositions, Load/IncludeFile/clipboardCut 확장
- `t/stage97-compat.t` 66건: ROText/ReindexedText/ReindexedROText configure setter []/empty·ROText/ReindexedText cget undef, ReindexedText/RRO linestart/toindexcmd/fromindexcmd setter/row, RRO Copy-only clipEvents·Replace 제거 menu, TextList 상속 검증
- `t/stage96-compat.t` 107건: TextList configure setter []/empty·미지원 cget undef, SetList/insert 0, get list/scalar count·index 무인자/음수, curselection scalar count/list, getSelected empty undef, selectionClear range, selectAll/unselectAll/deleteSelected/Cancel/SelectAll/Cntrl_backslash, clipboardCopy/Cut value, void char/tag/mark setter, event helper 반환 계약
- `t/stage95-compat.t` 78건: Table Posn list/scalar/undef, Layout undef, QueueLayout pending bits, _init 0·compatibility 초기화, SlaveGeometryRequest undef, LostSlave pending bits, see visible/offscreen/widget/invalid 1/0/undef, FocusChildren·sizeN/total/constrain, Tk86 put/Create/clear extension 반환
- `t/stage94-compat.t` 92건: TextEdit 기본 GUI 콜백 undef·NoMore 안전 가드, SetGUICallbacks/SetGUICallbackIndex/CallNextGUICallback 반환, schedule/cancel/restart Tk86::After 반환·저장, insert/delete/SetCursor/OverstrikeMode queue restart, GetScreenWindowCoordinates yview·window 기반 top/bottom 좌표와 bottom 반환, IndicesLookGood·선택 줄 편집 helper·searchForBaseCharacterInPair 반환
- `t/stage93-compat.t` 112건: Animation GIF 프레임 Tk86::Animation class·list context, set_disposal_method 입력값 보존 반환, `_next_image` `>` 경계·delta 0 fallback·`next_image_in_animation` ''/undef, start/resume/pause Tk86::After 반환·`_NextId_`·resume 기존 `_period_` 유지·start truthy period, stop frame index 반환, fast_forward `_playing_` marker/toggle·timer 반환, fast_reverse alias, repeat 타이머 통합
- `t/stage92-compat.t` 44건: Menubutton configure/AddItems/Enter/Leave·menu/command/cascade/checkbutton/radiobutton/separator/entry query, Optionmenu configure/cget·addOptions/options/setOption
- `t/stage91-compat.t` 47건: CoreWidget configure setter, Button/Checkbutton/Radiobutton invoke/flash/select/deselect/toggle, Label/Message configure/cget
- `t/stage90-compat.t` 44건: Image/Photo configure/cget·put/get/put/read/write/copy/blank/redither/transparency·Image names/types, Bitmap/Pixmap configure/cget
- `t/stage89-compat.t` 41건: FileSelect configure/cget·defaultextension·validateDir/validateFile·Cancel·filter/regexp/reread, FBox/FileSelect static helper TclFileJoin/TclFileSplit/JoinFile/ResolveFile/GetFileTypes/translate/glob_to_re
- `t/stage88-compat.t` 62건: ColorSelect configure/cget·scale_changed/Hex/rgb/set_scales/color_space, ColorDialog configure/cget·Accept/Cancel·color/color_space, ColorEditor configure/cget·set_title/delete_widgets/menu/widget helper·color accessor
- `t/stage87-compat.t` 73건: Scrolled configure/cget·scrollbars, AddScrollbars return, Adjuster configure/cget·packed/gridded/packAfter/packAdjust·SizeChange/Mapped/slave_expand_off/Restore/packForget/delta, IconList configure/cget·browsecmd/Add/Get/Index/Selection/Curselection/See/Invoke/DeleteAll
- `t/stage86-compat.t` 76건: LabEntry configure/cget·label, LabRadiobutton configure/cget·buttons/radiobuttons/variable/value, Dialog configure/cget·message/bitmap, MsgBox configure/cget·message/detail/title/type, ErrorDialog configure/cget·cleanupcode/appendtraceback/title
- `t/stage85-compat.t` 85건: Tiler Configure/update 안정화·QueueLayout pending bits·Manage/moveto/scroll/LostSlave/FocusIn/change_size·configure/cget, Pane configure/cget·xview/yview list/scalar·Layout/QueueLayout/Manage/SlaveGeometryRequest/LostSlave, ProgressBar configure/cget·ConfigChanged/Destroyed·variable, Table configure/cget/clear
- `t/stage84-compat.t` 223건: NBFrame configure/pagecget/pageconfigure 탭 옵션·info·focus/activate/move·geometryinfo·identify, NoteBook configure/add/pagecget/pageconfigure/page_widget/info/focus/activate/raise/delete, LabFrame label subwidget·labelside·configure/cget, DialogBox title/background·configure·SelectButton/Exit·호환 필드
- `t/stage83-compat.t` 164건: ItemStyle configure setter·FloatEntry value/post/unpost/configure/invoke/manager·Balloon configure/attach/detach/GetOption/Subclient/SetStatus/ClearStatus/Button/Motion·BrowseEntry choices/state/configure/insert/delete/limitheight/shrinkwrap/updateListWidth/Popdown/LbClose/LbCopySelection/BtnDown/ButtonHack/space/LbChoose
- `t/stage82-compat.t` 298건: HList/TList/TixGrid DItem 옵션 행·configure/cget·setter/생성/삭제/anchor/site 반환 undef, itemDelete column 0 오류·header/indicator/geometry size list/arrayref, TList insert index·nearest(x,y)·range delete·selection get/info dragsite/dropsite 오류, TixGrid raw size·clear [-1,-1]·selection/info anchor 제거·format callback 전용·bdtype 좌표 필수
- `t/stage81-compat.t` 103건: Tree open/close/`+`/`-` 모드·setmode/autosetmode·직접 _open/_close·custom callback·add_pathimage 반환/이미지 매핑·LeftRight, DirTree/Dirlist 코드포인트 정렬·dirnames scalar count·DirTree close/open 모드 전환
- `t/stage80-compat.t` 390건: Listbox·Entry·Spinbox·Scale·Scrollbar·Canvas·Text setter·action undef 반환, 빈 itemcget/tagCget/search/mark/identify 조회 undef 정규화, Scrollbar delta/fraction 수치 인자 절단·%g 형식
- Tcl/Tk 8.6.18: **215개 프로그램·43664건 통과**
- 시스템 Tcl/Tk 8.6.17: **215개 프로그램·43664건 통과**

## 4. 적용 위젯

Balloon, BrowseEntry, ColorDialog, ColorEditor, ColorSelect, Dialog, DialogBox,
DirTree, Dirlist, ErrorDialog, FBox, FDialog, FileSelect, FloatEntry, Frame,
HList, IconList, LabEntry, LabFrame, LabRadiobutton, Menu, MsgBox, NBFrame, NoteBook,
Optionmenu, Pane, ProgressBar, Scrolled, TList, Table, Tiler, TixGrid, Tree 등.

## 5. 후속 보완

- 생성 시점에만 설정 가능한 Tcl 옵션(`-class`, `-visual`, `-colormap` 등)은
  조회·노출만 하고 생성 후 변경 오류는 Tcl 의미를 유지한다.
- Tix 원본의 일부 옵션은 현재 값 보존 fallback으로 노출하며, 실제 렌더링·동작
  연결은 위젯별 세부 이식에서 계속 보완한다.

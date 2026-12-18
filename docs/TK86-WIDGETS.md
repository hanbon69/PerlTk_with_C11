# Tk86 전체 위젯 인벤토리

> 기준: 기존 `Tk` 804.036 패키지와 `Tk86` 구현
> 완료 조건: 기존 Tk의 모든 위젯·복합 위젯·관련 지원 모듈을 `Tk86`에서 독립 제공
> 주의: 아래 “기본 구현”은 모듈과 주요 생성 경로가 있다는 뜻이며, 전체 Perl/Tk API 패리티를 입증했다는 뜻이 아니다.

## 1. 모듈·기본 API 존재

### 핵심 위젯

- Button, Canvas, Checkbutton, Entry, Frame, Label, Labelframe, Listbox
- Menu, Menubutton, Message, Panedwindow, Radiobutton, Scale
- Scrollbar, Spinbox, Text, Toplevel

대부분 native Tcl 명령 래퍼다. 기존 Perl/Tk의 전체 CamelCase API·클래스 바인딩·문맥별 반환은 별도 보강이 필요하다.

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

LabEntry·LabFrame·LabRadiobutton은 기본 생성과 옵션 위임까지만 구현됐다. `ConfigSpecs`·`Delegates` 기반 전체 동작은 아직 아니다. 기본 Frame은 `-label`·`-labelVariable`·`-labelPack` 라벨 유틸리티를 제공한다.

### ttk

- Button, Checkbutton, Combobox, Entry, Frame, Label, Labelframe
- Menubutton, Notebook, Panedwindow, Progressbar, Radiobutton
- Scale, Scrollbar, Separator, Sizegrip, Spinbox, Treeview
- Style, Widget

### 이미지·기반 클래스

- Image, Photo, Bitmap
- Font, FontChooser
- Binary, Variable, Event::IO, IO

## 2. 선행 호환 계층 — 최우선

기존 파생 위젯을 이식하려면 위젯 개별 추가보다 먼저 다음 기반이 필요하다.

- `Tk::Derived`에 대응하는 `Populate`·`InitObject`·`ConfigSpecs`·`ConfigDefault`
- `Tk::Configure`에 대응하는 옵션 조회·설정·기본값 처리
- `Tk::Submethods`에 대응하는 CamelCase 메서드 생성
- `Construct`, `Component`, `Delegates`, `Advertise`/`Subwidget`의 완전한 의미
- widget-first callback 인자, `Tk86::Callback`, `Tk86::Ev`, 배열 callback
- 컨텍스트별 리스트·배열 참조·위젯 객체 반환
- `MainWindow`/`MainLoop` export와 `Tk86::Wm`·`winfo` 편의 API

## 3. 우선순위 1 완료

기존 우선순위 1의 복합 위젯은 모두 기본 모듈·API가 추가되었다. 각 위젯의 세부 옵션과 수명 보완은 `TK86-PARITY.md`의 알려진 격차를 따른다.

## 4. 우선순위 2 완료

Tix·파생 트리·파일 UI·특수 위젯의 기본 모듈과 주요 생성·조회 경로를 추가했다.

| 영역 | 패키지 | 상태 |
|---|---|---|
| Tix | `Tk86::TixGrid`(드래그/드롭 포함), `Tk86::ItemStyle`, `Tk86::Pixmap`, `Tk86::TixPixmap` | 기본 구현 |
| Tree/Dir | `Tk86::Tree`, `Tk86::DirTree`, `Tk86::Dirlist`, `Tk86::DirTreeDialog` | 기본 구현 |
| File UI | `Tk86::FBox`, `Tk86::FDialog`, `Tk86::FileSelect` 레거시 래퍼 | 기본 구현 |
| Legacy composite | `Tk86::Balloon`, `Tk86::NBFrame`, `Tk86::Pane`, `Tk86::TextList`, `Tk86::Reindex*` | 기본 구현 |
| Animation | `Tk86::Animation` | 기본 구현 |
| 기타 | `Tk86::Menu::clone` Perl 래퍼, `Tk86::AddScrollbars` 모듈 | 기본 구현 |

## 4.1 Tcl/Tk 8.6 고수준 계층

- `Tk86::Tk` — scaling, appname, windowingsystem, inactive, caret,
  useinputmethods, setPalette, tk 대화상자 래퍼
- MainWindow/Widget — `tk`, `event`, `option`, `grab`, `Busy`/`Unbusy`, `Getimage`, `tkwait`·`waitVariable`·`focusSave`·`grabSave`, `UnderlineAmpersand`·`SetAmpText`·`AddBindTag`·`SetBindtags`·`Walk`·`Descendants`, `MouseWheelBind`·`XscrollBind`·`YscrollBind`·`XYscrollBind`, `ColorOptions`·`BalloonInfo`·`FindAltKeyTarget`·`Popwidget`·`SaveGrabInfo`·`SetFocusGrab`·`RestoreFocusGrab`·`AmpWidget`·`menu`·`PostPopupMenu`·`Palette`·`Darken`·`setPalette`·`bisque`·`clipboardKeysyms`·`pathname`·`ScrlListbox`·`ScrlHList`·`ScrlTree`·`EventType`·`bindDump`·`XEvent`·`True`/`False`·`FindMenu`/`MasterMenu`·`Callback`·`privateData`·`TkHash`·`IS`·`atom`·`atomname`·`containing`·`RecolorTree`·`PrintConfig`·`ConfigSpecs`·`OnDestroy`·`ImageMethod`·`ClassInit`/`Install`/`CreateOptions`/`CreateArgs`/`gridAdjust`, focus 순회,
  wm manage/forget/stackorder/iconphoto
- ttk — theme/style/element/layout와 위젯별 고수준 하위 명령
- Canvas·Text — 전체 주요 Tcl 하위 명령과 Perl/Tk식 별칭
- Photo — get/put/copy/transparency/blank/redither/read/write/data
- 상세 계획·검증: [`TK86-HIGHLEVEL-PLAN.md`](TK86-HIGHLEVEL-PLAN.md)
- 위젯 옵션 노출 정책: [`TK86-OPTIONS.md`](TK86-OPTIONS.md)

## 5. 공통 지원 모듈

- `Tk86::Configure`, `Submethods` — 기본형 추가
- `Tk86::Derived`, `ConfigSpecs`, `Delegates`, `Component` — `PASSIVE`·`METHOD`·`SETMETHOD`·`SELF`·`CHILDREN`·다중 대상·`ConfigDefault`·`Configured`까지 추가, 전체 수명 의미 미완
- `Tk86::Wm`, `Trace`, `Region`(configure 전체/단일 옵션 행), `X11Font`(Clone/elem), `Xrm`
- `Tk86::AddScrollbars`, `widgets`
- `Tk86::After` 객체, `Tk86::Callback`, `Tk86::Ev`
- `Tk86` 전용 POD·데모·이미지 자원

## 6. 완료 판정

- 기존 `Tk` 패키지 목록과 1:1 대응표가 모두 `구현` 상태
- 각 위젯의 생성·옵션·오류·파괴 회귀 테스트 존재
- Tk86 단독 설치와 두 백엔드 병행 설치에서 별도 프로세스 실행 통과
- 기존 Tk 테스트에서 재사용 가능한 시나리오를 호환 계층으로 통과

## 7. 현재 검증

- Tcl/Tk 8.6.18: **98개 프로그램·6852건 통과**
- 시스템 Tcl/Tk 8.6.17: **98개 프로그램·6852건 통과**
- 기존 Tk 8.4 기준선: **76개 프로그램·4370건 통과**

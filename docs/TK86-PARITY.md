# Tk86 API 패리티 현황

> 기준: `tk86-porting` Phase 17
> 공개 네임스페이스: `Tk::Tk86`
> `Tk::Tk86`은 기존 `Tk`를 대체하지 않는 영구 병렬 백엔드다.
> 완성 조건은 기존 Tk의 모든 위젯·API·자원을 독립적으로 제공하는 것이다.

## 공존과 독립성 전제

- 같은 설치본에 `Tk`와 `Tk::Tk86`가 포함된다.
- 두 백엔드는 서로 다른 프로세스에서 각각 독립적으로 사용한다.
- Tk86은 기존 Tk 모듈을 런타임에 로드하거나 호출하지 않고 독립 동작해야 한다.
- 같은 프로세스 혼용은 지원하지 않으며, `TkBackendGuard`는 미지원 혼용 방지용 안전장치로 유지한다.
- 기존 Tk의 Tix·파생 위젯·Canvas 사용자 정의 아이템·문서·이미지 자원도 Tk86의 필수 이식 대상이다.
- 전체 위젯 1:1 목록과 남은 항목은 [`TK86-WIDGETS.md`](TK86-WIDGETS.md)에서 관리한다.

## 구현 범위

| 영역 | 상태 | 비고 |
|---|---|---|
| MainWindow·Widget | 부분 구현 | 창 생성·파괴, pack/grid/place, bind, 변수·콜백, winfo 일부. `Derived`/`ConfigSpecs`/`Delegates` 없음 |
| 공통 호환 계층 | 부분 구현 | `Configure`·`Submethods`·`winfo*`·`Derived` 확장. `PASSIVE`·`METHOD`·`SETMETHOD`·`SELF`·`CHILDREN`·다중 대상·`ConfigDefault`·`ConfigAlias`·`Configured` 지원, 복잡한 ConfigSpecs·파괴 수명은 미완 |
| 핵심 위젯 | 부분 구현 | native Tcl 기본 동작은 가능하나 Button·Entry·Text 등의 전체 Perl/Tk API·클래스 바인딩은 미완 |
| Toplevel·Wm | 부분 구현 | title/geometry/attributes, protocol, 주요 wm 하위 명령 |
| Menu | 부분 구현 | `Menu::Item`, 항목 추가·삽입·삭제·콜백·invoke, Tcl 기본 키보드 동작 유지 |
| Menubutton·Optionmenu | 부분 구현 | 메뉴 생성·항목 추가, 선택 값·라벨·콜백·옵션 교체. Menubutton의 전체 Perl API는 미완 |
| Scrolled | 부분 구현 | 파생 프레임, 가로·세로 스크롤바, 배치 변경, 내부 위젯 메서드 위임 |
| DialogBox·Dialog | 부분 구현 | 버튼·메시지·grab·선택 대기·명령 콜백 |
| ErrorDialog | 부분 구현 | 오류 대화상자·스택 추적·싱글톤·정리 콜백 |
| ColorSelect·ColorDialog | 부분 구현 | named color, RGB/HSB/CMY 스케일, 미리보기, Accept/Cancel |
| FileSelect | 부분 구현 | 디렉터리·파일 목록, 글로브/정규식 필터, 생성·검증·모달 선택 |
| BrowseEntry | 부분 구현 | LabEntry·Button·popup Listbox, choices·insert/get·listcmd·browsecmd·variable·state |
| ProgressBar | 부분 구현 | Canvas 기반 값·variable·from/to·길이/폭·색상 구간·블록 기본 경로 |
| MsgBox | 부분 구현 | 4개 icon·6개 type·message/detail/title·modal Show·Subwidget 버튼 |
| Table | 부분 구현 | Frame+grid 셀, put/get·totalRows/Columns·Posn·see·clear·지연 스크롤바 |
| NoteBook | 부분 구현 | 탭 Button·페이지 Frame, add/pages/page_widget/pageconfigure/raise/delete/FindMenu |
| TextEdit | 부분 구현 | TextUndo 상속, 선택 줄 indent/unindent/comment/uncomment, GUI callback queue |
| Tiler | 부분 구현 | Frame+grid 행/열 배치, Manage·Layout·scroll·moveto·yview 기본 |
| Adjuster | 부분 구현 | separator·button, packAdjust·slave·side·vert 기본. 드래그 크기 조절은 미완 |
| IconList | 부분 구현 | Canvas+스크롤바, Add/Get/Delete/DeleteAll/Size/Selection/Curselection/Index/See/Arrange |
| ColorEditor | 부분 구현 | Toplevel+ColorSelect, color/highlight/widgets/command·Apply/Close/Show |
| TList | 부분 구현 | Listbox 기반 엔트리 insert/delete/entrycget/selection/anchor/see 기본 |
| HList | 부분 구현 | Canvas 기반 add/info/entrycget/hide/show/selection/anchor/header 기본 |
| FloatEntry | 부분 구현 | Entry 기반 value·invoke·post/unpost·FocusIn 기본 |
| LabEntry·LabFrame·LabRadiobutton | 부분 구현 | 기본 Label+Entry, Label+내부 Frame, 다중 Radiobutton. `ConfigSpecs`·조회·acrosstop 배치는 미완 |
| Font | 부분 구현 | 생성·설정·metrics·measure 기본 경로. `Pattern`·X11 field·리스트 문맥은 미완 |
| Clipboard·After | 부분 구현 | Widget 메서드와 함수형 타이머. `Tk::After` 객체·`repeat`·자동 취소는 없음 |
| ttk | 부분 구현 | 18개 위젯 기본 생성·일부 동작. 전체 옵션·수명 의미는 미검증 |
| Photo·Bitmap | 부분 구현 | 공통 Image 기반, PNG/GIF/PPM, libjpeg JPEG 읽기·쓰기, XBM Bitmap |
| Canvas | 부분 구현 | 표준 아이템·태그·8.6 `imove`/`moveto`/`rChars`, scan/select/raise/lower |
| Text·Entry | 부분 구현 | Tcl 8.6 명령, ROText 읽기 전용 바인딩, TextUndo 기본 undo/redo |
| 이벤트·타이머 | 부분 구현 | `fileevent`, `doOneEvent`, `after`, 가상 이벤트. 외부 취소·widget별 자동 취소·tagBind 정리는 미완 |
| 변수 | 부분 구현 | 스칼라·배열·해시, 중첩 리스트·딕셔너리, `REF` 스칼라. 실패 롤백·중첩 직접 수정은 미완 |
| IO | 부분 구현 | Tcl 채널 기반 자식 출력, 줄 버퍼, 종료 상태, 반복 wait. linecommand 예외 정리는 미완 |

JPEG는 시스템 libjpeg을 우선 사용하고, 없으면 C11/PIC로 빌드한 번들 JPEG 6b로
폴백한다. `Photo::data(-format => 'jpeg')`는 base64 JPEG을 반환하고 `write`는 raw
JPEG 파일을 기록한다. `read`·`put`은 JPEG 경로에서 raw·base64·`Tk::Tk86::Binary`
입력을 내용으로 자동 감지하며, 그 외 형식은 Tcl/Tk에 위임한다. `-fast` 읽기 옵션과
`-quality`·`-smooth`·`-optimize`·`-progressive`·`-grayscale`·`-from`·`-background`
쓰기 옵션을 지원한다. Tcl 옵션 약어, 1~4개 좌표, Tcl 정수 표기, 중복 `-format`의
마지막 값 선택도 따른다.

## 알려진 격차

- `Tk::Tk86::Derived`는 `PASSIVE`·`METHOD`·`SETMETHOD`·`SELF`·`CHILDREN`·다중 대상·`ConfigDefault`·`ConfigAlias`·`Configured`까지 시험했지만, 원본의 전체 파괴 수명·복잡한 ConfigSpecs 조합은 아직 완전히 재현하지 못했다.
- `Menu::add`와 소문자 helper는 Tcl 숫자 인덱스를 반환하고, `Menu::insert`는 현재 `undef`를 반환한다. Perl 스타일 항목은 `Command`·`Cascade` 등만 `Menu::Item` 객체로 반환한다.
- `Menu::clone`은 Tcl 경로 문자열을 반환하며 Perl 메뉴 항목 래퍼가 없다.
- `DialogBox`·`Dialog`는 기본 버튼·메시지·grab 흐름만 제공하며 원본의 모든 팝업·포커스 저장 옵션은 필수 이식 항목이다.
- `ColorSelect`는 named color·RGB/HSB/CMY·미리보기 하위 집합을 제공하며 원본의 모든 색상 변환·팔레트 기능은 아니다.
- `FileSelect`는 엔트리·목록 선택과 기본 필터·검증 일부를 제공하며 `FDialog`·`FBox` 래퍼와 모든 선택 동기화 의미는 아직 필수 이식 항목이다.
- `Tk::After` 객체 스타일 API는 제공하지 않고 Widget·전역 함수 스타일만 지원한다.
- `ROText`는 읽기 전용 키·붙여넣기 바인딩과 복사만 제공하며 기존 Perl 메뉴 통합은 없다.
- `TextUndo`는 텍스트 스냅샷 기반 기본 undo/redo이며 태그·마크 보존과 원본의 모든 편집 메서드는 필수 이식 항목이다.
- `BrowseEntry`는 choices·목록 선택·listcmd/browsecmd·variable·state 기본 경로를 제공한다. grab·키보드 탐색·autolimitheight의 전체 의미·레거시 style 세부는 남아 있다.
- `ProgressBar`는 값·variable·길이/폭·색상 구간·기본 블록을 제공한다. 원본의 세밀한 블록·해상도·음수 범위·자동 크기 계산은 추가 검증이 필요하다.
- `MsgBox`는 icon·type·message/detail·modal Show·버튼 Subwidget을 제공한다. 원본의 bitmap 아이콘·키보드 가속기·focus/grab 세부는 아직 단순화되어 있다.
- `Table`은 셀 widget 배치와 기본 조회·스크롤바 생성만 제공한다. 고정 행/열, 실제 스크롤 연동, 가상 셀·대량 셀 최적화는 아직 아니다.
- `NoteBook`은 탭 버튼과 페이지 전환 기본형을 제공한다. 키보드 탐색·동적 탭 크기·createcmd/raisecmd의 완전한 콜백 의미는 추가 보완이 필요하다.
- `TextEdit`은 들여쓰기·주석·GUI callback queue 기본형을 제공한다. 원본의 괄호 쌍 하이라이트·커서 강조·전체 편집 메뉴 통합은 아직 단순화되어 있다.
- `Tiler`는 Frame+grid 기반 행/열 배치와 기본 스크롤 이동을 제공한다. 원본의 geometry manager 요청·동적 셀 크기·`ScrlTiler` 통합은 아직 아니다.
- `Adjuster`는 기본 separator·button과 `packAdjust`를 제공한다. 드래그에 따른 pane 크기 조절·지연 drag·restore 동작은 아직 단순화되어 있다.
- `IconList`는 아이콘/텍스트 목록과 선택의 기본 경로를 제공한다. 이미지 아이콘·마우스/키보드 탐색·자동 스캔·다중 선택 세부는 아직 단순화되어 있다.
- `ColorEditor`는 ColorSelect 내장과 color/highlight/widgets/command·Apply/Close 기본 경로를 제공한다. 원본의 팔레트 메뉴·상태 창·전체 색상 attribute 메뉴는 아직 단순화되어 있다.
- `TList`는 Listbox 기반의 평면 목록 API를 제공한다. Tix TList의 계층 entry·drag/drop·entry type·세밀한 selection 의미는 아직 아니다.
- `HList`는 Canvas 기반의 평면 행 목록과 header 기본형을 제공한다. 계층형 자식 배치·column resize·drag/drop·indicator·entry style 전체는 아직 아니다.
- `FloatEntry`는 Entry 기반 value·invoke·post/unpost를 제공한다. 원본의 focus/grab·selection 세부와 TixGrid 통합은 추가 보완이 필요하다.
- `Scrolled`는 기본 스크롤바 배치와 내부 위젯 위임만 제공하며 `o` 자동 숨김은 필수 이식 항목이다. 기존 위젯에 붙는 `AddScrollbars`는 기본 부착·재배치까지 구현했고 자동 숨김·코너 처리는 남아 있다.
- Canvas `group`/`grid`는 기존 Tk 8.4 포크의 사용자 정의 아이템이며 업스트림 Tcl/Tk 8.6에는 없다. 별도 이식이나 호환 에뮬레이션이 필요하다.
- Tix 코어(HList·TList·TixGrid·TixPixmap·ItemStyle 등)는 아직 이식하지 않았다. Tixish 계열 중 LabFrame·DialogBox만 부분 제공한다.
- 기존 `Tk.xs`·글루 함수가 제공하는 API를 Tk86에서 독립적으로 재현해야 하며, 기존 Tk 구현을 런타임에 호출하지 않는 것이 원칙이다.
- Perl/Tk의 컨텍스트별 리스트·배열 참조 반환과 모든 `Tk::Submethods` 이름은 필수 호환 항목이다.
- callback 명령의 외부 rename/delete, 위젯 자동·외부 파괴, widget별 after 취소, tagBind 정리, PerlIO 버퍼링, IO 예외 정리는 별도 회귀 검증이 필요하다.
- 현재 Tk86은 Tcl/Tk stubs가 아니라 외부 8.6 라이브러리에 직접 링크하므로, 8.6.x 간 이동·재배포 정책을 명시해야 한다.

## 런타임 호환성 필수 검증

- callback 명령의 외부 rename/delete와 저수준 `callbackDelete` 조합에서 dangling `ClientData`가 없어야 한다.
- 마지막 Perl 참조 해제·외부 Tcl `destroy`·부모 파괴 경로에서 위젯·callback·variable·자식 훅이 일관되게 정리되어야 한다.
- widget별 `after`는 위젯 파괴 시 취소되고, 외부 Tcl 취소 시 Perl callback registry도 정리되어야 한다.
- `tagBind`·item callback은 위젯 파괴 시 추적·정리되어야 한다.
- `Event::IO`는 원본 PerlIO 버퍼와 혼합 읽기·재진입 읽기에서 블록하거나 데이터를 놓치지 않아야 한다.
- `Tk::Tk86::IO`의 linecommand 예외는 채널·callback·버퍼·자식 프로세스 상태를 정리해야 한다.
- 배열·해시 변수 동기화 실패 시 Perl/Tcl 상태가 일치해야 하고, 중첩 컨테이너의 직접 수정 정책을 명확히 해야 한다.
- Binary·bytearray·invalid UTF-8·NUL·non-BMP·taint 경계를 callback·bind·variable trace까지 검증해야 한다.
- Image·Font wrapper는 백엔드 세대 교체 후 이전 자원을 새 자원으로 착각하지 않아야 한다.
- Tcl/Tk 직접 링크 방식에서 8.6.0/8.6.17/8.6.18·prefix 이동·런타임 라이브러리 분리·fork/thread 정책을 검증해야 한다.
- Text/Canvas 계열의 `-xscrollcommand`·`-yscrollcommand` 설정 후 `update`/`update idletasks`가 멈추던 문제는 `invoke`의 배열 인자 변환과 callback 배열 순서를 수정해 해결했다. 회귀 방지를 위해 `AddScrollbars`와 `Scrolled`의 실제 `update` 테스트를 포함한다.

## 필수 이식 우선순위

1. `Derived` 원본 의미 완성: 복잡한 ConfigSpecs 조합·파괴 수명·`ConfigChanged` 전체 계약
2. callback widget-first 인자, `Tk::Callback`/`Tk::Ev`, 배열 callback·tagBind 추적
3. 컨텍스트별 리스트·배열 참조와 위젯 객체 반환, 전역 `MainWindow`/`MainLoop`/Exporter
4. 핵심 위젯 옵션·오류 행렬과 WM·geometry manager 회귀
5. 누락 위젯·Tix/TixPixmap·Canvas `group`/`grid`
6. callback·widget·after·fileevent·IO·변수·이미지 수명과 실패 경로 회귀
7. Tk86 단독 설치·실행과 두 백엔드 병행 설치에서의 별도 프로세스 검증
8. Tk86 전용 POD·데모·이미지 리소스 정비

## 검증

- Tcl/Tk 8.6.18: **20개 프로그램·581건 통과**
- 시스템 Tcl/Tk 8.6.17: **20개 프로그램·581건 통과**
- 번들 JPEG 6b: **20개 프로그램·581건 통과**, 동적 libjpeg 의존성 없음
- Tk86 ASan/UBSan: **20개 프로그램·581건 통과**
- Tk86 GCC `-fanalyzer`: 진단 0건
- 위젯 공통 호환성·Lab/BrowseEntry/ProgressBar/MsgBox/Table/NoteBook/TextEdit/Tiler/Adjuster/IconList/ColorEditor/TList/HList/FloatEntry 추가 후 8.6.18 빌드: **38개 프로그램·803건 통과**
- 기존 Tk 8.4 기준선: **76개 프로그램·4309건 통과**

# Perl/Tk C11 포팅 프로젝트

Perl::Tk **804.036(Tk 8.4 계열)**를 최신 **C11(ISO/IEC 9899:2011)** 기준으로
현대화하는 프로젝트입니다. 기존에 개발된 Perl/Tk API·위젯·스크립트 자원을
최대한 보존하면서, **Perl 5.44 최신 기반**·GCC 15·Unix/X11 환경에서 빌드하고 동작시키는 것을 목표로 합니다.

## 목표

- Tk 8.4.036 소스를 C11 문법과 최신 컴파일러에 맞게 정리
- 기존 Perl/Tk API와 사용자 코드의 호환성 유지
- Unix/X11 우선 지원(Windows/MSWin32는 현재 범위에서 제외)
- 시스템 jpeg/png/zlib 우선 사용, 내부 번들 라이브러리는 폴백으로 유지
- `-Wno-*` 같은 경고 은폐 플래그 없이 소스 수준에서 문제 해결
- Tcl/Tk 8.6.x 기반 포팅은 독립 가지 `tk86-porting`에서 진행

## 현재 상태

| Phase | 상태 | 주요 결과 |
|---|---|---|
| 0 준비 | 완료 | 업스트림 소스 확보 및 인벤토리 정리 |
| 1 빌드 시스템 | 완료 | 검출 로직 수정, 시스템 라이브러리 우선, `.gitignore` 정리 |
| 2 C 표준 현대화 | 완료 | K&R 함수 정의 변환, 암시적 `int` 제거 |
| 3 Perl API 호환 | 완료 | Perl 5.44 정규식 API 단일화, int↔pointer 캐스트 정리 |
| 4 X11 호환 | 완료 | `KeyCode` 시그니처, Xkb 키맵 래퍼, Xlib vtable 타입 정리 |
| 5 클린 빌드 | 완료 | `-std=gnu11 -Wall`, `-Wno-*`·`-fcommon` 제거, 전체 경고 0 |
| 6 테스트/검증 | 완료 | 일반·ASan/UBSan 환경에서 4370건 통과 + GUI·이미지 스모크 |
| 7 패키징 | 완료 | 재현 빌드 스크립트와 최종 이식 문서 정리 |
| 8 메모리 안전 | 완료 | ASan/UBSan + Clang/GCC 정적 분석, 발견 결함 수정 |
| 9 코드 스타일 | 완료 | C/H·Perl·셸 스타일 통일, 포맷/검사 도구와 가이드 추가 |

자세한 Phase별 변경 사항은 [`Tk/PORTING-PLAN.md`](Tk/PORTING-PLAN.md)에 기록되어 있습니다.

## 빌드 방법

`Tk`와 `Tk86`은 서로 다른 배포판으로 분리되어 있다.

### 기존 Tk (Tk 8.4 계열)

```bash
cd Tk

/home/jtkim/localperl/bin/perl Makefile.PL \
  CCFLAGS="-std=gnu11 -Wall"

make
```

### Tk86 (Tcl/Tk 8.6.x)

```bash
cd Tk86

TK86_PREFIX=/path/to/tcltk-8.6.18 \
  /home/jtkim/localperl/bin/perl Makefile.PL

TK86_PREFIX=/path/to/tcltk-8.6.18 make
DISPLAY=:0 TK86_PREFIX=/path/to/tcltk-8.6.18 make test
```

`Tk86` 빌드는 기존 `Tk` 소스나 설치본에 의존하지 않는다.

클린 재현 빌드는 다음 스크립트를 사용할 수 있습니다.

```bash
Tk/tools/build-c11.sh --clean
```

엄격한 `-std=c11`은 `strncasecmp`, `fd_mask` 등 POSIX 선언을 숨기므로,
C11 문법을 유지하는 실제 빌드 표준으로 `-std=gnu11`을 사용합니다.

## 검증

```bash
# GUI 스모크
DISPLAY=:0 /home/jtkim/localperl/bin/perl \
  -Iblib/arch -Iblib/lib -MTk -e \
  'my $mw=MainWindow->new; my $b=$mw->Button(-text=>"ok")->pack; $mw->update; $mw->destroy; print "SMOKE OK\n"'

# 전체 테스트
DISPLAY=:0 make test
```

현재 검증 결과:

- `-Wno-*` 및 `-fcommon` 없는 클린 빌드 성공, **오류·경고 0건**
- 전체 `-Wall` 미사용 경고 252건을 제거해 레거시 dead-code·XSUB 생성물 경고도 0건
- ASan/UBSan에서 주 테스트 **4370건**, Event·JPEG·PNG 하위 **53건**, GUI·한글·이미지 스모크 통과
- Clang 정적 분석 46개 번역 단위와 GCC `-fanalyzer` 18개 번역 단위를 검토해
  조치 가능한 메모리 안전 경고 0건으로 정리
- 발견한 XS 이중 mortal화, BMP 헤더 미초기화, Tix/HList 수명·null 접근,
  Photo 0크기 재할당, Frame 길이 타입 혼동 등을 수정
- 32비트는 배제하지 않았지만 현재 검증은 x86_64 환경에서만 수행
- 코드 스타일 검사: C/H 483개, Perl 385개, 셸 2개 파일 통과
- `t/unicode.t`의 동기 키 이벤트 처리와 `Tk::Frame::AddScrollbars` 구현 복구로
  기존 실패·데모 실행 제한 해결
- XBM 데이터의 C 주석 파싱과 명시적 오류 메시지 지원
- TixGrid 편집 데모의 빈 색상 처리로 인한 검은색 배경·색상 오류 제거
- JPEG/PNG 하위 테스트 52건 통과
- 한글 Xft 글꼴, 정규식, 키보드 이벤트, Entry/Text/Canvas 스모크 통과

## 저장소 구조

```text
.
├── README.md
├── docs/
│   └── ENVIRONMENT.md          # 기존 개발환경·Emacs 설정 문서
├── setup-env.sh                # Ubuntu/WSL 부트스트랩
├── perl-tk-porting.md           # Tk 이식 문제·해결 기록
├── Tk/                          # Tk 8.4 C11 배포판
│   ├── Makefile.PL              # Tk 빌드 진입점
│   ├── Tk.pm
│   ├── pTk/                     # Tcl/Tk 코어와 XS
│   ├── INVENTORY.md             # 기존 Tk 소스 inventory
│   ├── PORTING-PLAN.md          # 기존 Tk Phase 계획
│   ├── TEST-REPORT.md           # 기존 Tk 검증 보고서
│   └── tools/                   # K&R 변환·포맷 등 포팅 도구
└── Tk86/                        # 독립 Tcl/Tk 8.6 배포판
    ├── lib/Tk86.pm              # Tk86 본체·진입점과 POD
    ├── lib/Tk86/                # Tk86 위젯·지원 모듈
    ├── demos/                   # 실행 가능한 데모
    ├── images/                  # 데모·아이콘 이미지 자원
    ├── t/                       # Tk86 회귀 테스트
    └── JPEG/jpeg/               # 번들 JPEG 폴백
```

## 주요 설계 결정

- `pTk/*.c`는 대부분 `pTk/mTk/**`에서 생성되므로 **mTk 원본을 우선 수정**합니다.
- `_ANSI_ARGS_`는 `pTk/mkVFunc`가 파싱하는 마커이므로 유지합니다.
- 공식 빌드·검증 기준은 **Perl 5.44 최신 버전**입니다. Perl 5.30+의
  `pregcomp(SV*, U32)` 및 `REGEXP*` 경로는 보조 호환성으로만 유지합니다.
- 새 Perl 코드는 `use v5.44`, 서명, `say`, `builtin::true/false` 등을 사용하고,
  OOP는 Moose/Moo 없이 Perl 코어 `bless`·메서드 방식으로 구현합니다.
- Tcl/Tk 호환성 기준은 **8.6 제품군 전체**이며, 특정 패치 버전에 고정하지 않는다.
  8.6.18은 참조 빌드 버전으로만 사용한다.
- X11 키보드 처리는 deprecated `XKeycodeToKeysym` 대신 Xkb API 래퍼를 사용합니다.
- D2Coding 전역 적용은 보류하고, Tcl/Tk 8.6 포팅 시 글꼴 fallback·고정폭과 함께 재검토합니다.

## Tk86 공존 전제

- 같은 설치본에 `Tk`와 `Tk86`를 함께 제공한다.
- 두 백엔드는 서로 다른 프로세스에서 각각 독립적으로 사용한다.
- `Tk86`은 영구 백엔드이며 최종적으로 `Tk`로 승격하지 않는다.
- Tk86의 완성 조건은 기존 Tk의 모든 위젯·API·자원을 독립적으로 제공하는 것이다.
- 같은 프로세스 혼용은 지원하지 않으며, 기존 배타성 가드는 미지원 사용을 조기에 차단하는 안전장치로만 유지한다.

## 가지 전략

- `tk-porting`
  - 현재 Tk 8.4.036의 C11 현대화 작업 브랜치
- `tk86-porting` **진행 중**
  - `/home/jtkim/tk86-porting`의 독립 저장소에서 운영
  - Tcl/Tk 8.6.x 업스트림 기반으로 Perl/Tk 브리지를 재설계
  - 8.6.18은 참조 빌드 버전이며, 8.6 제품군 전체를 지원 대상으로 함
  - `Tk`와 별도 배포판인 `Tk86` 패키지를 제공하고 같은 설치본에서 별도 프로세스로 사용
  - `use Tk86;` 진입점과 실제 `Tk86::*` 네임스페이스를 제공
  - Phase 2: Perl 위젯·Photo·ttk 18개 위젯과 Tcl/Tk 8.6 신규 기능 구현
  - Phase 3: Perl 스칼라·배열·해시 참조와 Tcl 변수 양방향 동기화
  - Phase 4: `fileevent`·`doOneEvent` 기반 파일 이벤트 연동
  - Phase 5: 파일핸들 자동 취소·`Tk86::IO` 고수준 IO 계층
  - Phase 6: 중첩 Perl 리스트·딕셔너리와 Tcl 리스트·딕셔너리 구조 변환
  - Phase 7: Tcl 채널 기반 비블로킹 버퍼 IO와 구세대 채널·콜백 정리
  - Phase 8: Toplevel·Menu·Bitmap·Image 기반 API와 Canvas 하위 명령 패리티
  - Phase 9: `Menu::Item`, Menubutton·Optionmenu과 메뉴 콜백 수명
  - Phase 10: ROText 읽기 전용 바인딩과 TextUndo 기본 undo/redo
  - Phase 11: `Scrolled` 파생 프레임·스크롤바 배치·내부 위젯 위임
  - Phase 12: DialogBox·Dialog, Font, Clipboard·After 래퍼
  - Phase 13: ErrorDialog·스택 추적·오류 리포터·정리 콜백
  - Phase 14: ColorSelect·ColorDialog와 RGB/HSB/CMY 색상 편집
  - Phase 15: FileSelect 디렉터리·파일 목록·필터·생성·모달 선택
  - Phase 16: 시스템 libjpeg 기반 JPEG 파일·바이너리 읽기
  - Phase 17: JPEG 쓰기·base64 입출력·투명 배경 병합과 시스템/번들 libjpeg 폴백
  - 8.6.18·8.6.17·ASan/UBSan·`make disttest` 기준 Tk86 전체 회귀 170개 프로그램·39396건 통과, 8.6.0 최소 목표 170개 프로그램·39393건 통과, 번들 JPEG 6b 경로도 최신 170개 프로그램·39396건 통과
  - P1 런타임·수명 검증 완료: Derived cleanup/callback array, 외부 bind 교체 stale callback 정리, IO linecommand 예외 cleanup, bytearray/invalid UTF-8/NUL/non-BMP/taint 경계, 직접 링크 8.6.0/8.6.17/8.6.18·prefix 이동·런타임 분리·fork/thread 정책, Balloon GUI 플레이크 안정화
  - P3 공개 호환 정리 완료: Widget 명시 생성자·Construct/Delegates, Derived Subconfigure/helper, MainWindow InitBindings/WMSaveYourself, Tk.pm 편의 API 32개, Clipboard/ProgressBar/ReindexedText/Animation/Balloon/Canvas/Image/ItemStyle/MsgBox/Wm 호환 helper 추가
  - P3 잔여 0개 달성: `Tk_cmd` 22개 위젯, `form` geometry manager와 LabFrame 위임, X11 `property`/`propertyRoot` XS 브리지(format 8/16/32·ATOM·STRING), `Trace` fetch/store/destroy 호환 구현 및 회귀 `t/stage8-compat.t` 77건 추가
  - 업스트림 Tk 동작·반환형 패리티 보강: `Widget::cget`/`configure`의 `-font`·`-image` 객체 반환과 `Image` 문자열화, `pathname` 문자열 반환, `bindDump` 상세 형식, `after`/`afterIdle`/`afterCancel` 콜백 형식과 bare delay, `ListVariable::EXTEND`, `Trace` 전체 삭제 semantics, `-cursor` 배열 cget, `wmTracing`, `Labelframe::CreateOptions`, `Optionmenu` configure 행, Checkbutton/Radiobutton 기본 변수·`{Value}`, 스크립트 기반 `appname` 보강 및 회귀 `t/stage10-compat.t` 55건 추가
  - 업스트림 Tk 생성 메서드·옵션·반환형 패리티 보강: `Tk::Methods`/`Tk::Submethods` 공개 alias를 Button·Canvas·Entry·Listbox·Text·Menu·Scale·Scrollbar·Spinbox·Panedwindow·HList·TList·TixGrid·Wm·Tk에 보강하고 기존 custom 메서드 보호, Optionmenu `-variable` 공유·배열 옵션 textvariable 분리, Menu 문자열화와 `-menu` Menu 객체 반환, Photo configure 5필드 행·`inuse`/`image`/`transparencyGet`/`Set`, Widget `exists`/`image`/`fontSubfonts`, Scrolled 소문자 Subwidget alias, Wm mixin unprefixed 메서드·protocol 정리, HList/TList 선택·삭제 범위 보강 및 회귀 `t/stage11-compat.t` 454건 추가
  - 컨텍스트별 Tcl 리스트·옵션 행 반환 패리티 보강: XS `invoke_list_obj`와 `Tk86::invoke_list`/`list_result`로 Tcl 리스트를 scalar context arrayref·list context 목록·빈 목록 undef/empty semantics로 변환하고 `splitList`를 문자열·arrayref·다중 인자·undef 수용으로 확장, Widget/Entry/Listbox/Text/Canvas/Image/Menu/Panedwindow/HList/TList/TixGrid/NBFrame/NoteBook/TextList의 목록·geometry·winfo·font·wm·configure/entryconfigure/pageconfigure/itemconfigure/tagConfigure 단일 옵션 행을 list/arrayref 양쪽에서 일관되게 반환하도록 보강, 회귀 `t/stage12-compat.t` 535건 추가
  - 콜백 인자·`Tk86::Ev`·`Tk86::XEvent`·`bindDump` 패리티 보강: 위젯 옵션 콜백에서 Tcl command name 누출을 제거하고 CODE·ARRAY·객체 메서드·`Tk86::Callback` 호출 규약, Entry validate/invalidcommand 5인자·Tk 8.4 type 매핑, Spinbox value/direction, Text dump 3인자, Listbox/Scale/Menu 콜백 인자를 맞췄다. 바인드 CODE는 이벤트 위젯을 첫 인자로 받고 `Ev`의 field·`%` format·arrayref/nested callback·다중 인자 호출을 지원하며, 이벤트 필드로 구성한 `Tk86::XEvent`와 `bindDump` 상세 콜백/Ev 출력을 제공한다. 옵션 callback cget/configure 행은 `Tk86::Callback` 객체로 반환하고 회귀 `t/stage13-compat.t` 73건을 추가
  - 옵션 별칭·Tk 8.4 레거시/파생 옵션 노출 패리티 보강: Widget 전체 configure의 Tcl synonym 행을 5필드 별칭 행으로 보존하고 `-bd`/`-bg`/`-fg`/`-vcmd`/`-invcmd` configure/cget를 정규화했다. Entry/Spinbox `-vcmd`/`-invcmd` callback 연결과 빈 validate/invalidcommand 기본값을 맞추고 Frame/Labelframe foreground·label, Labelframe 레거시 label, Toplevel/MainWindow title·foreground·popup, Menu popup anchor, Canvas/ProgressBar legacy 레이어, LabEntry/FileSelect 전체 `-label*`·버튼·listbox 위임, ColorSelect/ColorEditor/Pane/Table/Tiler/IconList/Adjuster/ErrorDialog/MsgBox/HList/Dirlist/TList 파생 옵션을 보강했다. 회귀 `t/stage14-compat.t` 704건 추가
  - 파생·복합 위젯 색상 옵션 전파·생성자 적용 패리티 보강: `Tk86::Derived::ConfigDefault`의 자동 background/foreground ConfigSpecs·`ConfigAlias`를 복원하고 LabEntry·Pane·ColorSelect·FileSelect·BrowseEntry·IconList·ErrorDialog·ColorEditor·ColorDialog·Optionmenu·HList·TList·Dirlist에 생성자·런타임 background/foreground·`-bg`/`-fg` 전파를 추가했다. Labelframe 생성자 foreground/fg 전달과 Pane/FileSelect/HList 내부 위젯 색상 적용을 정리하고, Frame/Tiler 등 구성 시 자식이 없는 위젯의 후속 자식 비전파 규칙을 유지했다. 회귀 `t/stage15-compat.t` 177건 추가
  - Optionmenu·Menu·ROText 옵션·메뉴·바인딩 패리티 보강: Optionmenu Tk 8.4 기본값(`-relief raised`·`-highlightthickness 1`·`-takefocus 1`·`-borderwidth 2`)과 생성자/런타임 `-font` 메뉴 전파, Menu `entrycget`/`entryconfigure` `-menu` `Tk86::Menu` 객체 반환, ROText Search 메뉴 Replace 제거·Copy-only Edit 메뉴·ClassInit Next/space·Prior/BackSpace 페이지 스크롤 재매핑·`<<Copy>>`·편집/Paste 차단, Clipboard `clipboardOperations` 클래스/위젯 형식 호환을 구현하고 회귀 `t/stage16-compat.t` 78건 추가
  - Text·Menubutton 클래스 바인딩·클립보드·메뉴 입력 패리티 보강: `Tk86::Text` F1/F2/F3 컬럼 클립보드·ButtonRelease-2 PRIMARY 붙여넣기·Button-3 컨텍스트 메뉴·Destroy 태그 캐시 정리와 문자열 디스패처(`::tk86TextAction`)로 Perl callback 누수 없이 Text·TextUndo·TextEdit·ReindexedText에 적용하고 read-only 계열은 편집 바인딩을 제외했다. ReindexedText 태그 편의 메서드 `tag` 경유 인덱스 변환, ReindexedROText ROText ClassInit 상속, Menubutton Return/Motion/좌표 이벤트·`PostFirst`의 `Menu::FirstEntry` 위임, Optionmenu Return 게시, `XMouseWheelBind` Tk 8.6 미지원 Button-6/7 제거를 구현하고 회귀 `t/stage17-compat.t` 57건 추가
  - Canvas·Entry·Spinbox 클래스 바인딩 패리티 보강: `Canvas::ClassInit`이 Tk 8.4 `XYscrollBind`를 통해 Up/Down/Left/Right/Prior/Next/Home/End·휠 `<4>`/`<5>`·Shift-휠 X 스크롤을 등록하고 Canvas 생성 시 적용되도록 했다. `Entry::ClassInit`의 `<Escape>` selection clear와 `Spinbox::ClassInit`의 Entry 바인딩 상속·`<4>` buttonup/`<5>` buttondown 휠 invoke를 구현하고 회귀 `t/stage18-compat.t` 48건 추가
  - ReindexedText 인덱스 변환·별칭 위임 패리티 보강: `ReindexedText`의 `tag`/`mark`/`dump`/`search` CODE 인자 핸들러가 반환한 arrayref를 역참조하도록 수정해 인덱스 변환이 실제 적용되게 했다. `Widget::_install_aliases`가 별칭 대상 메서드를 경유하도록 개선해 `markSet`·`tagAdd`·`imageCreate`·`imageCget`·`dLineInfo`·`xviewMoveto`·`selectionRange` 등 편의 별칭이 ReindexedText 변환과 일관되도록 했고, Text `tagNextrange`/`tagPrevrange`/`tagNames`도 `tag` 메서드를 경유하게 했다. 회귀 `t/stage19-compat.t` 28건 추가
  - MainWindow 초기 바인딩·Button/TextUndo/TextEdit 클래스 바인딩 패리티 보강: `Tk86::MainWindow->new`가 Tk 8.4처럼 `InitBindings`를 자동 실행해 `<<Cut>>`/`<<Copy>>`/`<<Paste>>`/`<<PasteSelection>>`/`<<Undo>>`/`<<Redo>>` 확장 매핑과 `<Tab>`/`<<LeftTab>>` 포커스 이동·`<Alt-KeyPress>`/`<F10>` 메뉴 탐색을 설치하도록 했다. `::tk86MainWindowAction` 문자열 디스패처로 Perl callback 누수 없이 반복 호출에도 안전하게 동작하며, `Tk86::Button` ClassInit/new의 `<Return>` invoke와 `Tk86::TextUndo`/`Tk86::TextEdit`의 `<<Undo>>`/`<<Redo>>`·F5~F8 클래스 디스패처 바인딩을 보강했다. 회귀 `t/stage20-compat.t` 59건 추가
  - HList·TList 키보드/마우스/휠·선택/앵커 패리티 보강: HList Canvas에 Shift/Control 클릭·AutoScan·Home/End·MouseWheel·space/Return(`KeyboardBrowse`/`KeyboardActivate`) 바인딩을 추가하고 공개 메서드 경유로 통일했다. HList/TList `selection set`이 anchor를 덮어쓰지 않게 하고 Control 클릭은 anchor를 보존하며, anchor 없는 Shift 클릭은 클릭 항목을 anchor로 선택한다. TList 내부 Listbox에 `Tk86::TList::Listbox` bindtag와 `::tk86TListAction` 문자열 디스패처를 추가해 Shift/Control 클릭을 네이티브 클래스보다 먼저 처리하고 `break`로 이중 토글을 막았으며, Left/Right·space·Return·Control release/motion·B1-Enter와 KeyboardBrowse/KeyboardActivate anchor 선택·disabled 차단·image 모드 anchor 보존을 보강했다. 회귀 `t/stage21-compat.t` 74건 추가 및 `t/tix-behavior.t` 기대값 갱신
  - TixGrid 공개 이벤트 바인딩·상태 전이 패리티 보강: TixGrid Canvas 이벤트를 Tk 8.4 공개 메서드(`Button_1`/`Shift_Button_1`/`Control_Button_1`/`ButtonRelease_1`/`Button_Motion`/`Control_Button_Motion`/`Double_1`/`Button_Leave`/`B1_Enter`/`Control_Button_Leave`/`Control_B1_Enter`/`DirKey`/`Space`/`Return`) 경유로 연결하고 Control-B1-Motion·B1-Leave/Enter·Control-B1-Leave/Enter AutoScan 바인딩을 추가했다. 키보드 Space/Return/DirKey가 anchor를 우선하는 `_keyboard_active_cell`을 사용하도록 맞춰 Tk 8.4 state machine 규칙과 일치시키고 disabled 차단·Canvas 상속 Prior/Next·휠 스크롤을 검증했다. 회귀 `t/stage22-compat.t` 68건 추가
  - NoteBook configure 반환형·NBFrame 옵션 위임·기본값 패리티 보강: NoteBook list context configure가 단일 arrayref를 반환하던 문제를 수정하고 Tk 8.4 기본값(`-borderwidth 2`·`-relief raised`·`-takefocus 1`·`-ipadx/-ipady 0`·NBFrame 색상·폰트·탭 패딩)을 정렬했다. `-backpagecolor`·`-disabledforeground`·`-focuscolor`·`-font`·`-inactivebackground`·`-slave`·`-tabpadx`·`-tabpady`를 NoteBook에 노출해 body와 기존·신규 탭에 전파하고 configure/cget/기본값 행을 보강했다. 회귀 `t/stage23-compat.t` 119건 추가
  - IconList 기본 옵션·캔버스 bindtags·이벤트 바인딩 패리티 보강: Tk 8.4 기본값(`-multiple 0`·`-selectmode browse`·`-selectbackground #a0a0ff`·`-autocenter 0`·`-anchor w`·undef 계열)을 적용하고 내부 Canvas bindtags를 `[canvas, toplevel, all]`로 정리해 표준 Canvas 클래스 바인딩을 제거했다. Control/Shift-B1-Motion·Double-ButtonRelease-1·B1-Leave/Enter·KeyPress no-op·Button-2 scan·Home/End xview 등 Tk 8.4 이벤트 바인딩과 `CancelRepeat`를 보강했다. 회귀 `t/stage24-compat.t` 80건 추가
  - Balloon 옵션 메타데이터·전역 바인딩·상태/수명 패리티 보강: Tk 8.4 기본값(`-font` 패턴·`-statusbar undef`·`-background #C0C080`·`-foreground undef`·`-borderwidth 1`·`-numscreens 1` 등 15개 옵션)을 적용하고 `configure` 5필드 행의 DB/class/default와 `-borderwidth`의 네이티브 toplevel 반영, 라벨·포인터 색상·폰트 전파를 정렬했다. `ClassInit`이 `all` 태그에 `<Motion>`/`<Leave>`/`<Button>`/`<ButtonRelease>` 전역 바인딩을 설치하고 생성 시 적용하도록 하며, `clients`/`client`/`delay`/`location`/`subclient`/`popped` 등 Tk 8.4 상태 필드와 호환 별칭을 유지했다. `Motion`의 전역/인스턴스 처리·balloon 자신 무시·`-state none`·`motioncommand`·ButtonRelease 억제, `Popup`의 스칼라 ref 메시지 역참조·빈 메시지 차단·잘못된 `-balloonposition` 오류·화면 경계 슬라이드 시 `img_no`·`numscreens` 구간 보정, `Deactivate`의 `cancelcommand` 반환값 의미·상태바 정리·`Subclient` 전환·`Verify`·반복 `Verify` 타이머·`grabBad`·파괴 시 이미지 정리를 보강했다. 회귀 `t/stage25-compat.t` 156건 추가
  - ProgressBar Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티 보강: Tk 8.4 ConfigSpecs 기본값(`-width 0`·`-length 0`·`-from 0`·`-to 100`·`-blocks 10`·`-padx/-pady 0`·`-gap 1`·`-colors undef`·`-relief sunken`·`-anchor w`·`-resolution 1.0`·`-highlightthickness 0`·`-troughcolor grey55`·`-foreground Black`·`-borderwidth 0`)을 적용하고 0 크기 자동 계산 시 값 범위 기반 길이와 기본 두께를 유지하도록 했다. `configure` 5필드 행의 DB/class/default 메타데이터(`padX`/`padY`·`relief`·`anchor`·`highlightThickness`·`troughColor`·`foreground`/`-fg`)와 목록 행 값을 정렬하고, 미설정 `-value`가 `-from`을 따라가도록 했다. `ClassInit`이 Canvas `XYscrollBind`로 `<Up>`/`<Down>`/`<Left>`/`<Right>`/`<Prior>`/`<Next>`/`<Home>`/`<End>`/`<4>`/`<5>`/Shift-휠을 `Tk86::ProgressBar` 클래스 태그에 설치하고 `<Configure>`를 `_layoutRequest(1)`에 연결하며 생성 시 호출하도록 했다. `-highlightthickness`/`-borderwidth` 변경 시 기하 재계산·재그리기와 `-fg`/`-foreground` 별칭 동기화를 보강했다. 회귀 `t/stage26-compat.t` 149건 추가
  - Table Tk 8.4 기본값·ClassInit·스크롤바 배치 패리티 보강: Tk 8.4 ConfigSpecs 기본값(`-rows 10`·`-columns 10`·`-scrollbars nw`·`-fixedrows 0`·`-fixedcolumns 0`·`-takefocus 1`·`-highlightthickness 2`·확장 `-lazycells 0`)을 적용하고 `-takefocus`/`-highlightthickness`를 네이티브 Frame에도 반영했다. `configure` 5필드 행의 DB/class/default(`rows`/`Rows`·`fixedRows`/`FixedRows`·`fixedColumn`/`FixedColumns`·`takeFocus`/`TakeFocus`·`highlightThickness`/`HighlightThickness`·`scrollbars`/`Scrollbars`)와 목록 행 값을 정렬했다. `ClassInit`이 `<Configure>`를 `QueueLayout(_ConfigEvent)`에, `<FocusIn>`을 no-op에 연결하고 `XYscrollBind`로 클래스 태그 키·휠 스크롤을 설치하며 생성 시 호출하도록 했다. `-scrollbars` 변경 시 기존 x/y 스크롤바를 n/s·e/w 방향에 맞춰 top/bottom·left/right로 재배치하도록 보강했다. 회귀 `t/stage27-compat.t` 106건 추가
  - Pane·Tiler Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티 보강: Pane에 Tk 8.4 기본값(`-sticky undef`·`-gridded undef`·`-xscrollcommand/-yscrollcommand undef`·`-scrollbars se`·`-autohidetime 0`)과 `configure` DB/class/default 행(`sticky`/`Sticky`·`xScrollCommand`/`XScrollCommand`·`scrollbars`/`Scrollbars`·`autoHideTime`/`AutoHideTime`), 생성자 사용자 옵션 추출, `<Configure>` `QueueLayout(4)`·`<FocusIn>` no-op `ClassInit`을 추가했다. Tiler에 Tk 8.4 기본값(`-rows 10`·`-columns 5`·`-takefocus 1`·`-highlightthickness 2`·`-yscrollcommand undef`·`-propagate 1`)을 적용하고 네이티브 Frame 옵션 동기화·`configure` 메타데이터·생성자 옵션 추출·`YscrollBind` 기반 Up/Down/Prior/Next·휠 `<4>`/`<5>` 클래스 바인딩을 보강했다. 회귀 `t/stage28-compat.t` 127건 추가
  - Adjuster Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티 보강: Tk 8.4 ConfigSpecs 기본값(`-widget` 부모 위젯·`-side top`·`-delay 1`·`-restore 1`·`-foreground black`·`-background #d9d9d9`)과 `configure` 5필드 행의 DB/class/default(`widget`/`Widget`·`side`/`Side`·`delay`/`Delay`·`restore`/`Restore`·`background`/`Background`·`foreground`/`Foreground`)를 정렬했다. `ClassInit`이 `<Configure>`→`SizeChange`, `<Unmap>`→`Restore`, `<Map>`→`Mapped`를 클래스 바인딩하고 생성 시 호출하도록 했다. `configure`/`cget`에서 `-widget`/`-side`/`-delay`/`-restore`를 실제 상태와 동기화하고, `-background`를 separator/button에, `-foreground`/`-fg`를 드래그 가이드 선에 전파하도록 보강했다. 회귀 `t/stage29-compat.t` 77건 추가
  - Dirlist·DirTree Tk 8.4 기본값·옵션 메타데이터 패리티 보강: Dirlist에 Tk 8.4 `-directory` 기본값 `.`과 `configure` DB/class/default(`directory`/`Directory`·`sort`/`Sort`·`showsymlinks`/`Showsymlinks`·`lazyload`/`Lazyload`·`batchsize`/`Batchsize`), `_options{-directory}` 동기화·단일/전체 configure 행 값을 정렬했다. DirTree에 Tk 8.4 기본값(`-directory .`·`-value` 별칭·`-showhidden 0`·`-dircmd undef`·`-image folder`)과 `configure` DB/class/default(`dirCmd`/`DirCmd`·`directory`/`Directory`·`-value`→`-directory`·`showHidden`/`ShowHidden`·`image`/`Image`·`sort`/`Sort`·`showsymlinks`/`Showsymlinks`)를 정렬하고 `configure -dircmd undef`로 콜백을 해제하도록 보강했다. `size`/`date` 정렬의 undef 비교 경고도 정리했다. 회귀 `t/stage30-compat.t` 106건 추가
  - BrowseEntry Tk 8.4 기본값·옵션 메타데이터·bindtags 패리티 보강: Tk 8.4 ConfigSpecs 기본값(`-autolimitheight 0`·`-state normal`·`-buttontakefocus 1`·`-colorstate undef` 등)과 `configure` 5필드 DB/class/default(`font`/`Font`·`listWidth`/`ListWidth`·`listHeight`/`ListHeight`·`listCmd`/`ListCmd`·`autoListWidth`/`AutoListWidth`·`autoLimitHeight`/`AutoLimitHeight`·`browseCmd`/`BrowseCmd`·`browse2Cmd`/`Browse2Cmd`·`choices`/`Choices`·`state`/`State`·`arrowImage`/`ArrowImage`·`textvariable`/`Variable`·`colorState`/`ColorState`·`buttonTakefocus`/`ButtonTakefocus`·`style`/`Style`·`labelFont` 계열)을 정렬하고 `-command`/`-options` 별칭 행을 보강했다. `SetBindings`가 bindtags를 `[widget path, Tk86::BrowseEntry, toplevel, all]`로 설정하도록 맞췄다. 회귀 `t/stage31-compat.t` 145건 추가
  - ColorSelect·ColorEditor Tk 8.4 기본값·옵션 메타데이터·기본 위젯 대상 패리티 보강: ColorSelect `configure` 5필드 DB/class/default(`-color`/`-initialcolor`→`background`/`Background`/`#d9d9d9`, `-color_space`→`color_space`/`ColorSpace`/`hsb`, `-palette`→`palette`/`Palette`/undef, `-selectmode`→`selectmode`/`Selectmode`/undef)를 정렬하고 palette/color/color_space 별칭 왕복을 검증했다. ColorEditor에 `color`/`initialcolor`/`color_space`/`highlight`/`widgets`/`command`/`title`/`displayStatus`/`cursor` 메타데이터 행을 보강하고 기본 `-widgets`를 부모 `Descendants`, 기본 `-cursor`를 `left_ptr`로 맞췄다. 회귀 `t/stage32-compat.t` 147건 추가
  - DialogBox·MsgBox·ErrorDialog Tk 8.4 기본값·옵션 메타데이터 패리티 보강: DialogBox `configure` 5필드 DB/class/default(`title`/`Title`/`Dialog`·`buttons`/`Buttons`·`default_button`/`Default_button`/`OK`·`cancel_button`/`Cancel_button`·`command`/`Command`·`showCommand`/`ShowCommand`·`focus`/`Focus`·`foreground`/`Foreground`/`black`·`background`/`Background`/undef)를 정렬했다. MsgBox `message`/`detail`/`title`/`default`/`icon`/`type`/`separator`/`justify`/`wraplength` 메타데이터 행과 Tk 8.4 기본값을 정렬하고, ErrorDialog `cleanupcode`/`appendtraceback`/`title` 메타데이터 행과 `configure -cleanupcode undef` 해제를 보강했다. 회귀 `t/stage33-compat.t` 194건 추가
  - Scrolled·AddScrollbars Tk 8.4 기본값·옵션 메타데이터·대상 위젯 위임 패리티 보강: Scrolled `configure` 5필드 DB/class/default(`-scrollbars`→`scrollbars`/`Scrollbars`/`sw` 현재 `se`, `-autohidetime`→`autoHideTime`/`AutoHideTime`/0, `-background`/`-foreground`/`-fg`→대상 위젯 행)를 정렬하고, 단일·전체 configure가 내부 Text/Listbox 등 대상 위젯의 옵션 행(`-width`/`-height`/`-background`/`-foreground`)을 위임하도록 보강했다. AddScrollbars Frame은 초기 배치를 `_scrollbars_default`로 보존해 `-scrollbars` 행 default/current를 정확히 노출하고 배치 변경 시 current가 따라가도록 했다. 회귀 `t/stage34-compat.t` 96건 추가
  - FileSelect·FBox Tk 8.4 기본값·옵션 메타데이터 패리티 보강: FileSelect `configure` 5필드 DB/class/default(`-width`→`width`/`Width`/14, `-height`→`height`/`Height`/14, `-directory`→`directory`/`Directory`/`.`, `-initialdir`→`-directory`/`.` 별칭, `-filelabel`→`fileLabel`/`FileLabel`/`File`, `-initialfile`→`initialfile`/`Initialfile`/`''`, `-filelistlabel`→`filelistlabel`/`Filelistlabel`/`Files`, `-filter`/`Filter`/undef, `-defaultextension`/`Defaultextension`/undef, `-regexp`/`Regexp`/undef, `-dirlistlabel`/`Dirlistlabel`/`Directories`, `-dirlabel`/`Dirlabel`/`Directory`, `-accept`/`Accept`/undef, `-command`/`Command`/undef, `-transient`/`Transient`/1, `-verify`/`Verify`/`['!-d']`, `-create`/`Create`/0, `-acceptlabel`/`-cancellabel`/`-resetlabel`/`-homelabel` 기본값, `-scrollbars`/`Scrollbars`/`se`, `-filetypes`/`Filetypes`/undef, `-selectmode`→`selectMode`/`SelectMode`/`browse`, `-multiple`/`Multiple`/0, `-confirmoverwrite`/`Confirmoverwrite`/0, `-directoryonly`/`Directoryonly`/0, `-typevariable`/`Typevariable`/undef, `-title`/`Title`/`FileSelect`) 행을 정렬하고, `-width`/`-height` 생성자·configure 값을 파일·디렉터리 목록 Listbox에 전달하도록 보강했다. FBox는 `-title`→`title`/`Title`/`Open` 행과 `-type`/`Type`/`open`·`-force`/`Force`/0·`-sortcmd`/`Sortcmd`/undef 행 및 type별 현재 title(`Open`/`Save As`/`Choose Directory`)을 제공한다. 회귀 `t/stage35-compat.t` 254건 추가
  - ColorDialog·FloatEntry·LabEntry·LabFrame·LabRadiobutton Tk 8.4 기본값·옵션 메타데이터 패리티 보강: ColorDialog `configure` 5필드 DB/class/default(`-color`/`-initialcolor`→`background`/`Background`/`#d9d9d9`, `-color_space`→`color_space`/`ColorSpace`/`hsb`, `-title`→`undef`/`undef`/`ColorDialog`)와 기본 title `ColorDialog`를 정렬하고 ColorSelect 위임을 유지했다. FloatEntry는 `-value`/`Value`/undef·`-command`/`Command`/undef·`-highlightthickness`/`HighlightThickness`/0 행을 정렬했다. LabEntry는 `-label`/`-labelPack`/`-labelVariable` METHOD 행 DB/class/default undef, `labelPack` packInfo 조회, Frame 메타데이터 위임(`-foreground`/`-fg`/`-scrollbars`)을 보강했다. LabFrame은 `-labelside`→`labelSide`/`LabelSide`/`acrosstop`, `-borderwidth`→`borderWidth`/`Border`/2, `-relief`→`relief`/`Relief`/`groove`, `-background` default undef, `-labelVariable` METHOD 행을 정렬하고 단일·전체 configure 행을 맞췄다. LabRadiobutton은 `-radiobuttons`/`-variable`/`-value` 행 DB/class undef와 기본 scalar ref·마지막 라벨 default를 정렬하고 기본/명시 variable 및 configure `-value` 추적을 보강했다. 회귀 `t/stage36-compat.t` 384건 추가
  - NoteBook·NBFrame Tk 8.4 기본값·옵션 메타데이터 패리티 보강: NoteBook `configure` 5필드 DB/class/default(`-ipadx`→`ipadX`/`Pad`/0, `-ipady`→`ipadY`/`Pad`/0, `-takefocus`→`takeFocus`/`TakeFocus`/0, `-dynamicgeometry`→`dynamicGeometry`/`DynamicGeometry`/0, `-backpagecolor`→`backPageColor`/`BackPageColor`/`#d9d9d9`, `-disabledforeground`→`disabledForeground`/`DisabledForeground`/`#a3a3a3`, `-focuscolor`→`focusColor`/`FocusColor`/`Black`, `-font`→`font`/`Font`/`TkDefaultFont`, `-inactivebackground`→`inactiveBackground`/`Background`/`#c3c3c3`, `-slave`→`slave`/`Slave`/1, `-tabpadx`→`tabPadX`/`Pad`/6, `-tabpady`→`tabPadY`/`Pad`/5, `-borderwidth`→`borderWidth`/`BorderWidth`/2, `-relief`→`relief`/`Relief`/`sunken`, `-foreground`→`foreground`/`Foreground`/`#000000`)를 정렬하고 `-borderwidth`/`-relief`를 노출해 단일·전체 configure 행을 맞췄다. NBFrame은 Tk 8.4 기본값(`-borderwidth 2`·`-relief sunken`)과 `configure` 5필드 DB/class/default(`backPageColor`/`BackPageColor`/`#d9d9d9`·`disabledForeground`/`DisabledForeground`/`#a3a3a3`·`focusColor`/`FocusColor`/`Black`·`foreground`/`Foreground`/`Black`·`inactiveBackground`/`Background`/`#c3c3c3`·`takeFocus`/`TakeFocus`/1·`tabPadX`/`Pad`/6·`tabPadY`/`Pad`/5·`borderWidth`/`BorderWidth`/2·`relief`/`Relief`/`sunken`·`font`/`Font`/`TkDefaultFont`·`slave`/`Slave`/1) 및 Tk86 확장 `gap`/`Gap`/1·`underline`/`Underline`/undef·`dynamiclayout`/`Dynamiclayout`/0·`tabscroll`/`Tabscroll`/0 행을 정렬했다. 회귀 `t/stage37-compat.t` 608건 추가
  - Optionmenu Tk 8.4 기본값·옵션 메타데이터 패리티 보강: Optionmenu `configure` 5필드 DB/class/default(`-command`/`-options`/`-variable`→undef/undef/undef, `-textvariable`→`textVariable`/`Variable`/`''`, `-font`→undef/undef/undef, `-foreground`→undef/undef/undef, `-takefocus`→`takefocus`/`Takefocus`/1, `-highlightthickness`→`highlightThickness`/`HighlightThickness`/1, `-relief`→`relief`/`Relief`/`raised`, `-borderwidth`→`borderWidth`/`BorderWidth`/2)를 정렬하고 `-bd` 단일 조회가 canonical `-borderwidth` 행(기본 2/현재값)을 반환하도록 하며 전체 configure 행의 5필드·고유성·현재값 갱신을 검증했다. `-font`는 Font 객체 반환을 유지하도록 커스텀 등록에서 제외했다. 회귀 `t/stage38-compat.t` 251건 추가
  - Tree Tk 8.4 기본값·옵션 메타데이터 패리티 보강: Tree `configure` 5필드 DB/class/default(`-ignoreinvoke`→`ignoreInvoke`/`IgnoreInvoke`/0, `-opencmd`→`openCmd`/`OpenCmd`/`OpenCmd`, `-indicatorcmd`→`indicatorCmd`/`IndicatorCmd`/`IndicatorCmd`, `-closecmd`→`closeCmd`/`CloseCmd`/`CloseCmd`, `-indicator`/`Indicator`/1, `-indent`/`Indent`/20, `-width`/`Width`/20, `-height`/`Height`/10, `-itemtype`/`Itemtype`/`imagetext`, `-foreground`→undef/undef/undef, `-separator`/`Separator`/`.`, `-browsecmd`→`browseCmd`/`BrowseCmd`/`''`, `-command`/`Command`/`''`, `-openwait` extension 0)를 정렬하고 기본 `-opencmd`/`-closecmd`/`-indicatorcmd` 문자열과 Tk 8.4 `-width 20`·`-height 10`·`-itemtype imagetext` 기본값을 적용했다. HList `_call_callback`이 문자열 메서드 콜백을 처리하도록 보강하고 Tree의 기본 OpenCmd/CloseCmd 중복 호출을 방지했으며, 전체 configure 행 5필드·고유성·현재값 갱신을 검증했다. 회귀 `t/stage39-compat.t` 310건 추가
  - TextList·ReindexedText Tk 8.4 기본값·옵션 메타데이터·configure 위임 패리티 보강: `ReindexedText::configure`가 단일 네이티브 옵션을 SUPER로 위임하도록 수정해 ReindexedText/ReindexedROText/TextList 계열의 `configure('-state')` 등 오류를 해소했다. TextList는 Tk 8.4 기본값(`-selectmode browse`·`-takefocus 1`·`-spacing3 3`·`-insertwidth 0`·`-borderwidth 2`·`-background '#d9d9d9'`)과 `configure` 5필드 DB/class/default(`selectMode`/`SelectMode`/browse·`takeFocus`/`TakeFocus`/1·`spacing3` undef/3·`insertwidth` undef/0·`borderWidth`/`BorderWidth`/2·`background` undef·`foreground` undef·`selectBackground`/`Foreground`/`#c3c3c3`·`selectForeground`/`Background`/`#000000`·`highlightThickness`/`HighlightThickness`/1·`exportSelection`/`ExportSelection`/1·`state`/`State`/normal·`width`/`Width`/80·`height`/`Height`/24) 행을 정렬하고 전체 configure 행 5필드·고유성·현재값 갱신을 검증했다. 회귀 `t/stage40-compat.t` 374건 추가
  - HList Tk 8.4 기본값·옵션 메타데이터 패리티 보강: HList 기본값을 Tk 8.4(`-indent 10`·`-indicator 0`·`-selectbackground '#ececec'`·`-selectforeground Black`·`-width 20`·`-height 10`·`-gap 5`·`-padx/-pady 2`·`-selectborderwidth 1`·`-wideselection 1`·`-foreground Black`)로 정렬하고 `configure` 5필드 DB/class/default(`separator`/`Separator`/`.`·`indent`/`Indent`/10·`indicator`/`Indicator`/0·`selectMode`/`SelectMode`/browse·`selectBackground`/`Foreground`/`#ececec`·`selectForeground`/`Background`/`Black`·`header`/`Header`/0·`itemType`/`ItemType`/text·`width`/`Width`/20·`height`/`Height`/10·`columns`/`Columns`/1·`browseCmd`/`BrowseCmd`/`''`·`command`/`Command`/`''`·`dragCmd`/`DragCmd`/`''`·`dropCmd`/`DropCmd`/`''`·`drawBranch`/`DrawBranch`/true·`gap`/`Gap`/5·`padX`/`padY`/`Pad`/2·`selectBorderWidth`/`BorderWidth`/1·`sizeCmd`/`SizeCmd`/`''`·`wideSelection`/`WideSelection`/true·`indicatorCmd`/`IndicatorCmd`/`''`·`exportSelection`/`ExportSelection`/0·`foreground`/`Foreground`/Black·`xScrollCommand`/`yScrollCommand`/`ScrollCommand`/`''`·`ignoreInvoke`/`IgnoreInvoke`/0·`openCmd`/`OpenCmd`/undef·`closeCmd`/`CloseCmd`/undef) 행을 정렬하고 `-ignoreinvoke`/`-opencmd`/`-closecmd` 단일 configure 오류를 등록으로 해소했다. Tree는 HList 변경 위에서 Tk 8.4 Tree 기본값 `-indicator 1`·`-indent 20`을 유지하도록 보강했다. 회귀 `t/stage41-compat.t` 632건 추가
  - TList Tk 8.4 기본값·옵션 메타데이터 패리티 보강: TList 기본값을 Tk 8.4(`-selectbackground '#ececec'`·`-selectforeground Black`·`-foreground Black`·`-height 10`·`-width 20`·`-selectborderwidth 1`·`-padx/-pady 2`)로 정렬하고 `configure` 5필드 DB/class/default(`selectMode`/`SelectMode`/browse·`selectBackground`/`Foreground`/`#ececec`·`selectForeground`/`Background`/`Black`·`foreground`/`Foreground`/`Black`·`height`/`Height`/10·`width`/`Width`/20·`itemType`/`ItemType`/text(현재 imagetext)·`separator`/`Separator`/`.`·`indent`/`Indent`/2·`indicator`/`Indicator`/1·`browseCmd`/`BrowseCmd`/`''`·`command`/`Command`/`''`·`orient`/`Orient`/vertical·`state` undef/normal·`selectBorderWidth`/`BorderWidth`/1·`padX`/`padY`/`Pad`/2·`sizeCmd`/`SizeCmd`/`''`·`data`/`Data`/undef·`xScrollCommand`/`yScrollCommand`/`ScrollCommand`/`''`) 행을 정렬하고 x/y scrollcommand 기본 cget을 undef로 맞추며 생성자에서 selectborderwidth·padx/pady·itemtype를 내부 Listbox/HList에 전달하도록 보강했다. 텍스트/이미지 모드 전체 configure 행 5필드·고유성·현재값 갱신을 검증하고, Tk 버전별 Listbox 행 높이 차이에 견고하도록 `tlist.t` 좌표 계산을 실제 bbox 기반으로 정리했다. 회귀 `t/stage42-compat.t` 540건 추가
  - Menu Tk 8.4 기본값·옵션 메타데이터 패리티 보강: Menu 기본값을 Tk 8.4(`-borderwidth 2`·`-selectcolor '#b03060'`)로 정렬하고 `configure` 5필드 DB/class/default(`-borderwidth`→`borderWidth`/`BorderWidth`/2·`-selectcolor`→`selectColor`/`Background`/`#b03060`·`-foreground`→`foreground`/undef/undef, 현재값 `#000000`) 행과 `-bd` 단일 조회의 canonical `-borderwidth` 행 반환을 보강했다. `-bd` 생성자 별칭은 기본값 덮어쓰기 없이 보존하고 `-activebackground #ececec`·`-activeforeground #000000`·`-background #d9d9d9`·`-disabledforeground #a3a3a3`·`-relief raised`·`-takefocus 0`·`-tearoff 1`·`-type normal`·`-cursor arrow`·`-font TkMenuFont` 등 Tk 8.4 기본값·메타데이터와 전체 configure 행 5필드·고유성·현재값 갱신을 검증했다. 회귀 `t/stage43-compat.t` 310건 추가
  - TixGrid Tk 8.4 기본값·옵션 메타데이터 패리티 보강: TixGrid 기본값을 Tk 8.4(`-selectunit row`·`-selectmode single`·`-selectbackground '#ececec'`·`-selectforeground Black`·`-selectborderwidth 1`·`-font 'Helvetica -12 bold'`·`-foreground Black`·`-background '#d9d9d9'`·`-height 10`·`-width 4`·`-leftmargin/-topmargin 1`·`-borderwidth 2`·`-relief sunken`·`-padx/-pady 2`·`-highlightthickness 2`·`-highlightcolor Black`·`-takefocus 1` 등)로 정렬하고 `configure` 5필드 DB/class/default(`selectUnit`/`SelectUnit`/row·`selectMode`/`SelectMode`/single·`selectBackground`/`Foreground`/`#ececec`·`selectForeground`/`Background`/`Black`·`selectBorderWidth`/`BorderWidth`/1·`font`/`Font`/Helvetica -12 bold(현재 Font 객체)·`foreground`/`Foreground`/`Black`·`background`/`Background`/`#d9d9d9`·`height`/`Height`/10·`width`/`Width`/4·`leftMargin`/`LeftMargin`/1·`topMargin`/`TopMargin`/1·`browseCmd`/`BrowseCmd`/`''`·`command`/`Command`/`''`·`itemType`/`ItemType`/text·`floatingCols`/`FloatingCols`/0·`floatingRows`/`FloatingRows`/0·`sizeCmd`/`SizeCmd`/`''`·`editNotifyCmd`/`EditNotifyCmd`/`''`·`editDoneCmd`/`EditDoneCmd`/`''`·`formatCmd`/`FormatCmd`/`''`·`state` undef/normal·`padX`/`padY`/`Pad`/2·`relief`/`Relief`/sunken·`highlightThickness`/`HighlightThickness`/2·`highlightColor`/`HighlightColor`/Black·`highlightBackground`/`HighlightBackground`/`#d9d9d9`·`takeFocus`/`TakeFocus`/1·`cursor`/`Cursor`/`''`(현재 undef)·`xScrollCommand`/`yScrollCommand`/`ScrollCommand`/`''`) 행과 `-bd`/`-bg`/`-format` canonical 조회·5필드 별칭 행을 정렬하고 Tk86 확장 옵션 메타데이터·`-xscrollcommand`/`-yscrollcommand` 콜백·`-font` Font 객체 반환·`-width`/`-height` canvas 반영을 검증했다. 회귀 `t/stage44-compat.t` 862건 추가
  - ItemStyle Tk 8.4 타입별 기본값·옵션 메타데이터 패리티 보강: ItemStyle을 Tk 8.4 `text`/`image`/`imagetext`/`window` 타입별 기본값과 `configure` 5필드 DB/class/default(`anchor`/`Anchor`/w·`font`/`Font`/Helvetica -12 bold(현재 Tk86::Font)·`justify`/`Justyfy`/left·`padX`/`padY`/`Pad`/2(text·imagetext)·0(image·window)·`wrapLength`/`WrapLength`/0·`background`/`Background`/`#d9d9d9`·`foreground`/`Foreground`/`Black`·`activeBackground`/`ActiveBackground`/`#ececec`·`activeForeground`/`ActiveForeground`/`Black`·`selectBackground`/`SelectBackground`/`#c3c3c3`·`selectForeground`/`SelectForeground`/`Black`·`disabledBackground`/`DisabledBackground`/`#a3a3a3`·`disabledForeground`/`DisabledForeground`/`Black`·`gap`/`Gap`/4·`textAnchor`/`TextAnchor`/e) 행으로 정리하고 `-bg`/`-fg` 5필드 별칭 행·canonical 조회·`-refwindow`/`-stylename` 생성자 옵션·미지원 타입/옵션 오류·HList style 기본값 적용·delete 수명을 검증했다. 회귀 `t/stage45-compat.t` 886건 추가
  - Dialog Tk 8.4 기본값·옵션 메타데이터·라벨 위임 패리티 보강: Dialog 기본값을 Tk 8.4(`-borderwidth 2`·`-background '#d9d9d9'`·`-foreground black`·`-font '-*-Times-Medium-R-Normal--*-180-*-*-*-*-*-*'`·`-justify center/left`·`-wraplength 0/3i`·`-anchor center`·`-padx/-pady 1`·`-highlightcolor Black` 등)로 정렬하고 `configure` 5필드 DB/class/default(`activeBackground`/`Foreground`/`#ececec`·`activeForeground`/`Background`/`Black`·`anchor`/`Anchor`/center·`background`/`Background`/undef(현재 #d9d9d9)·`bitmap`/`image` undef·`borderwidth`/`BorderWidth`/2·`command`/`focus`/`showcommand` undef·`compound`/`Compound`/none·`cursor`/`Cursor`/''(현재 undef)·`disabledForeground`/`DisabledForeground`/`#a3a3a3`·`font`/`Font`/기본 패턴(현재 Tk86::Font)·`foreground`/`Foreground`/black·`height`/`Height`/0·`highlightBackground`/`HighlightBackground`/`#d9d9d9`·`highlightColor`/`HighlightColor`/Black·`highlightThickness`/`HighlightThickness`/0·`justify`/`Justify`/center·`padX`/`padY`/`Pad`/1·`relief`/`Relief`/flat·`state`/`State`/normal·`takeFocus`/`TakeFocus`/0·`text`/`Text`/''·`textVariable`/`Variable`/''(현재 undef)·`title`/undef/undef/Dialog·`underline`/`Underline`/-1·`width`/`Width`/0·`wrapLength`/`WrapLength`/0·popup 옵션) 행을 정렬하고 메시지 라벨(`activebackground`/`activeforeground`/`anchor`/`compound`/`cursor`/`disabledforeground`/`font`/`height`/`highlight*`/`justify`/`padx`/`pady`/`relief`/`state`/`takefocus`/`text`/`textvariable`/`underline`/`width`/`wraplength`)과 아이콘 라벨(`bitmap`/`image`) 위임, `-bd`/`-bg`/`-fg` 별칭 5필드 행과 canonical 조회, 배경/전경 전파, 미지원 옵션 오류를 검증했다. 회귀 `t/stage46-compat.t` 863건 추가
  - Menubutton Tk 8.4 기본값·옵션 메타데이터 패리티 보강: Menubutton 기본값을 Tk 8.4(`-borderwidth 2`·`-activeforeground Black`·`-foreground Black`·`-highlightcolor Black`·`-font 'Helvetica -12 bold'` 등)로 정렬하고 `configure` 5필드 DB/class/default(`activeBackground`/`Foreground`/`#ececec`·`activeForeground`/`Background`/`Black`·`anchor`/`Anchor`/center·`background`/`Background`/`#d9d9d9`·`bitmap`/`Bitmap`/''·`borderwidth`/`BorderWidth`/2·`compound`/`Compound`/none·`cursor`/`Cursor`/''·`direction`/`Direction`/below·`disabledForeground`/`DisabledForeground`/`#a3a3a3`·`font`/`Font`/Helvetica -12 bold(현재 Tk86::Font)·`foreground`/`Foreground`/Black·`height`/`Height`/0·`highlightBackground`/`HighlightBackground`/`#d9d9d9`·`highlightColor`/`HighlightColor`/Black·`highlightThickness`/`HighlightThickness`/0·`image`/`Image`/undef·`indicatorOn`/`IndicatorOn`/0·`justify`/`Justify`/center·`menu`/`Menu`/''·`padX`/`padY`/`Pad`/4p·3p(현재 6·4)·`relief`/`Relief`/flat·`state`/`State`/normal·`takeFocus`/`TakeFocus`/0·`text`/`Text`/''·`textVariable`/`Variable`/''·`underline`/`Underline`/-1·`width`/`Width`/0·`wrapLength`/`WrapLength`/0) 행을 정렬하고 `-bd`/`-bg`/`-fg` 5필드 별칭 행과 canonical 조회, 빈 `bitmap`/`cursor`/`image`/`menu`/`textvariable`의 undef 반환, Menu 객체 `-menu` 반환을 검증했다. 회귀 `t/stage47-compat.t` 791건 추가
  - Photo·Image Tk 8.4 옵션 메타데이터 패리티 보강: `Tk86::Image`의 `configure`/`cget`에서 Photo/Pixmap/TixPixmap 공유 옵션을 Tk 8.4 5필드 DB/class/default(`-data`/`-format`/`-file`→undef/undef/undef, `-gamma`→gamma/Gamma/1, `-height`/`-width`→undef/undef/0, `-palette`→palette/Palette/'')로 정리하고 빈 `data`/`format`/`file` 값과 gamma `1.0` 표기를 정규화했다. `configure` 5필드·고유성, 생성자 width/height/gamma, configure width/height/gamma/palette 갱신, 데이터 로드 후 metadata, Pixmap/TixPixmap 공유 메타데이터를 검증했다. 회귀 `t/stage48-compat.t` 266건 추가
  - Button·Label·Checkbutton·Radiobutton·Message Tk 8.4 기본값·옵션 메타데이터 패리티 보강: 공통 `Tk86::CoreWidget`을 추가해 다섯 위젯의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg` 5필드 별칭 행·canonical 조회를 제공했다. 기본값은 `borderwidth 2`·`activeforeground`/`foreground`/`highlightcolor Black`·`font 'Helvetica -12 bold'`이며 Checkbutton·Radiobutton은 `selectcolor '#b03060'`과 기본 variable scalar ref(`''`/`selectedButton` default)를 유지한다. 빈 bitmap·command·cursor·image·selectimage·takefocus·textvariable의 undef 반환, 생성자·configure 옵션 갱신, Tk 8.6 tristate 옵션 노출을 검증하고 LabFrame 기본 foreground를 Tk 8.4 literal `black`으로 정렬했다. 회귀 `t/stage49-compat.t` 3116건 추가
  - Entry·Spinbox Tk 8.4 기본값·옵션 메타데이터 패리티 보강: 공통 `Tk86::CoreWidget`의 별칭·값 정규화 훅을 확장해 Entry 31개·Spinbox 44개 옵션의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg`/`-vcmd`/`-invcmd` 5필드 별칭 행·canonical 조회를 제공했다. 기본값은 `background #d9d9d9`·`borderwidth 2`·`foreground Black`·`font 'Helvetica -12'`·`highlightcolor`/`insertbackground Black`·`selectborderwidth 1`·`selectforeground Black`이며 Spinbox는 `Button.background`/`Button.cursor`/`Button.relief` 메타데이터와 `-from`/`-to`/`-increment` 정수 정규화를 유지한다. Entry/Spinbox의 빈 show·takefocus·textvariable·validatecommand·invalidcommand·xscrollcommand와 Spinbox buttoncursor·command·format·values의 undef 반환, 생성자·configure 갱신, validation callback alias를 검증했다. 회귀 `t/stage50-compat.t` 1597건 추가
  - Scale·Scrollbar·Listbox Tk 8.4 기본값·옵션 메타데이터 패리티 보강: Scale 30개·Scrollbar 18개·Listbox 24개 옵션의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg`(Scrollbar는 `-bd`/`-bg`) 별칭 행·canonical 조회를 제공했다. 기본값은 Scale `borderwidth 2`·`font 'Helvetica -12 bold'`·`foreground`/`highlightcolor Black`·`sliderlength 10m`·`troughcolor #c3c3c3`·`width 5m`, Scrollbar `borderwidth 2`·`highlightcolor Black`·`highlightthickness 1`·`troughcolor #c3c3c3`·`width 4m`, Listbox `activestyle underline`·`background #d9d9d9`·`borderwidth 2`·`font 'Helvetica -12 bold'`·`foreground`/`highlightcolor`/`selectforeground Black`·`selectborderwidth 1`이다. 빈 command·cursor·label·takefocus·variable·xscrollcommand·yscrollcommand·listvariable의 undef 반환, Scale `-bigincrement`/`-from`/`-resolution`/`-tickinterval`/`-to` 정수 정규화, callback 메타데이터, Tk 8.6 Listbox `-justify` 노출을 검증했다. 회귀 `t/stage51-compat.t` 1513건 추가
  - Canvas·Text Tk 8.4 기본값·옵션 메타데이터 패리티 보강: Canvas 30개·Text 34개 옵션의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 Canvas `-bd`/`-bg`(=`-fg` 제외)·Text `-bd`/`-bg`/`-fg` 별칭 행·canonical 조회를 제공했다. Canvas 기본값은 `highlightcolor`/`insertbackground`/`selectforeground Black`, Text는 `background #d9d9d9`·`borderwidth 2`·`font 'Courier -12'`·`foreground Black`·`highlightcolor`/`insertbackground`/`selectforeground Black`·`selectborderwidth 1`이다. Canvas 빈 cursor·scrollregion·xscrollcommand·yscrollcommand와 Text 빈 tabs·xscrollcommand·yscrollcommand의 undef 반환, Canvas `-offset` 2요소 목록화·`-closeenough` 정수 정규화, Tk 8.6 Text 확장 옵션 6개 노출을 검증했다. 회귀 `t/stage52-compat.t` 1323건 추가
  - Frame·Labelframe·Panedwindow·Toplevel Tk 8.4 기본값·옵션 메타데이터 패리티 보강: Frame 20개·Labelframe 24개·Panedwindow 15개·Toplevel 24개 Tk 8.4 옵션의 `configure`/`cget`을 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg` 별칭 행·canonical 조회와 Frame/Labelframe/Toplevel의 `-fg` 별칭 행을 제공했다. 기본값은 Frame `foreground`/`highlightcolor Black`, Labelframe `borderwidth 2`·`font 'Helvetica -12 bold'`·`foreground`/`highlightcolor Black`·`relief groove`, Panedwindow `borderwidth 2`·`opaqueresize 0`·`sashpad 2`·`sashrelief raised`·`sashwidth 2`·`showhandle 1`, Toplevel `foreground`/`highlightcolor Black`이다. Frame/Labelframe의 빈 cursor·colormap·visual·text·labelwidget, Panedwindow의 빈 cursor·height·sashcursor·width, Toplevel의 빈 colormap·cursor·menu·screen·use·visual undef 반환과 Tk 8.6 Panedwindow proxy 옵션 노출을 검증했다. 회귀 `t/stage53-compat.t` 1703건 추가
  - MainWindow Tk 8.4 기본값·옵션 메타데이터·생성자 옵션 패리티 보강: MainWindow 27개 옵션의 `configure`/`cget`을 Tk 8.4 행 순서와 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg` 5필드 별칭 행·canonical 조회를 제공했다. 기본값은 background `#d9d9d9`, borderwidth 0, foreground/highlightcolor `Black`, relief `flat`, container 0, screen `$DISPLAY`, title은 스크립트 파생 앱 클래스(첫 글자 대문자)이며 빈 colormap·cursor·menu·use·visual은 undef로 반환한다. 생성자에서 background·borderwidth·cursor·foreground·height·highlight*·menu·overanchor·pad*·popanchor·popover·relief·takefocus·title·width 등 네이티브 옵션을 적용하고 `-class`·`-colormap`·`-container`·`-screen`·`-use`·`-visual` 생성 전용 옵션과 `-name` 앱 이름 변경을 지원하며 생성 후 변경은 Tk 8.4처럼 거부한다. `class`/`winfo class`·기본 title·appname 변경 후 클래스 유지·`Tk86::MainWindow,.,all` bindtags를 검증하고 회귀 `t/stage54-compat.t` 582건 추가. Menubutton Tk 8.4 `4p`/`3p` 기본 padx·pady 회귀 기대값을 Tk scaling 기반으로 정리해 96/100 DPI 모두 통과하도록 보강
  - Text 파생 위젯 Tk 8.4 기본값·옵션 메타데이터 패리티 보강: 공통 `_normalize_text_args`로 Text 생성자 별칭(`-bd`/`-bg`/`-fg`)·기본값(`background #d9d9d9`, `foreground Black`, `borderwidth 2`, `font Courier -12`, `highlightcolor`/`insertbackground`/`selectforeground Black`, `selectborderwidth 1`)·빈 tabs/xscrollcommand/yscrollcommand undef 정규화를 ROText·TextUndo·TextEdit·ReindexedText·ReindexedROText·TextList 생성자에 적용했다. ROText·ReindexedROText·TextList의 `-background`/`-foreground` configure DB/class/default 행을 Tk 8.4 ConfigSpecs SELF처럼 undef로 정렬하고 ReindexedROText state disabled, TextList selectmode/takefocus/spacing3/insertwidth 행과 selectforeground Black·font Courier -12 기본값을 정렬했다. TextList `_custom_option_row` fallback과 전체 configure 병합을 CoreWidget Text 메타데이터 경유로 통일해 단일·전체 configure 행을 일치시켰다. 회귀 `t/stage55-compat.t` 4727건 추가 및 기존 `t/stage40-compat.t` TextList 기대값을 Tk 8.4 값(Black/Courier -12)으로 갱신
  - DirTreeDialog Tk 8.4 옵션·트리/버튼·Show 수명 패리티 보강: `-class DirTreeDialog`, title 기본 `Choose directory:`, transient parent toplevel, 23개 Tk 8.4 Toplevel 옵션 5필드 DB/class/default 행과 `-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·빈 colormap/cursor/menu/screen/use/visual undef 반환을 정렬했다. `Scrolled DirTree`(`-scrollbars osoe`, `-width 35`, `-height 20`, `-selectmode browse`, `-exportselection 1`, `-browsecmd`/`-command`)와 하단 `Ok`/`Cancel` 버튼(left pack)을 Tk 8.4 구성에 맞추고 showhidden/sort/showsymlinks/dircmd 전달을 유지했다. `Show`는 focus/grab 저장·복원 후 현재 디렉터리 또는 undef를 반환하고 대화상자를 파괴하며 OnDestroy cancel 상태를 반영한다. Tk86 확장 `-mustexist`·`-title`·`tree`/`directory` 접근자·Return/Escape 바인딩을 유지하고 회귀 `t/stage56-compat.t` 385건 추가
  - Animation Tk 8.4 GIF 자동 분해·프레임/재생 수명 패리티 보강: `-format gif` 생성자에서 `-file`/`-data`(raw/base64) GIF를 자동 분해해 프레임을 적재하도록 `load_gif`·`load_gif_data`와 `_gif_photo_frames`를 정리하고 `_get_gif_info`·`_apply_gif_bytes`가 `_frames_`·`_frame_index_`·`_period_`·`_loop_`·`_blank_`·`_delta_`·`_playing_`·`_NextId_` Tk 8.4 호환 상태를 유지하도록 했다. 빈 Animation `frame_count -1`·list context frame 목록 반환·`set_image` 범위 초과 시 첫 프레임·`next_image`/`prev_image` boolean 1 반환·`next_image_in_animation` 반환형·`set_disposal_method` blank 동기화·재생/일시정지/재개/정지/`fast_forward`/`set_period` 상태 동기화를 Tk 8.4에 맞췄다. 회귀 `t/stage57-compat.t` 169건 추가 및 기존 `t/animation.t`·`t/widgets2.t`·`t/p3-compat.t` 기대값을 Tk 8.4 반환형으로 갱신
  - Menubar Tk 8.4 계약 패리티 보강: `MainWindow`·`Toplevel`에 `Menubar`를 추가하고 Tk 8.4처럼 `-type menubar` Menu(`.menu`/`<top>.menu`)를 생성해 `-menu` 옵션에 연결·`Subwidget('menubar')`로 advertise하며 재호출 시 기존 menu를 재사용하고 인자 configure를 적용하도록 했다. 기존 `-menu`가 미리 설정된 Toplevel에서도 해당 menu를 재사용하며 `Frame::Menubar` 확장과 `Tk86::Menubar` 호환 클래스를 유지했다. `t/widgets2.t` MainWindow Menubar 기대값을 Tk 8.4 `Tk86::Menu`/`-type menubar`로 갱신하고 회귀 `t/stage58-compat.t` 38건 추가
  - Font Tk 8.4 actual/metrics/configure 패리티 보강: `Font::actual`의 `-size`를 Tk 8.4처럼 실제 픽셀 크기(음수)로 정규화하고 전체 actual 결과·단일 `-size` 조회·스칼라 문맥 arrayref 반환을 정렬했다. 설정된 음수 pixel size는 그대로, 양수 point size는 `tk scaling` 기반 `-int(size*scaling+0.5)`로 변환하며 기본/픽셀/포인트/패밀리 전용 폰트를 검증했다. `metrics` 스칼라 문맥 arrayref 반환, `configure` 옵션 쌍 호출 undef 반환, `Clone`의 실제 pixel size 상속·override를 Tk 8.4에 맞췄다. 회귀 `t/stage59-compat.t` 142건 추가
  - FontChooser Tk 8.6 옵션·콜백·수명 패리티 보강: `Tk86::FontChooser`가 `-parent`·`-title`·`-font`·`-command`·`-visible` 옵션과 목록/스칼라 configure 반환을 유지하고, CODE·ARRAY·객체·`Tk86::Callback` 콜백을 Tcl 명령명 없이 선택 글꼴 스펙과 추가 인자로 호출하도록 정렬했다. 콜백 교체·실패·외부 교체·파괴 시 Perl 콜백 토큰을 정리하고, 비루트 부모 경로의 `show`/`hide`·부모 파괴 후 hide·reparent 후 hide·destroy 후 메서드 차단을 검증했다. Tk 8.6.0의 `tclParseConfigSpec` 기본값 초기화 문제를 옵션 스냅샷·복원과 병합으로 보완해 8.6.18과 동일한 옵션 보존·롤백을 제공한다. 회귀 `t/stage60-compat.t` 133건 추가
  - DialogWrapper·FDialog Tk 8.4 재사용·popover 계약 패리티 보강: `Tk86::DialogWrapper`가 `-parent`를 `-popover`로 변환하고 부모 toplevel의 `$kind` 슬롯에 대화상자를 캐시해 같은 kind 호출 시 기존 객체를 `configure`한 뒤 `Show`하도록 정렬했다. `FDialog`·`FBox::FDialog`·`FileSelect::FDialog`·`ColorDialog`·`DirDialog`가 공통 경로를 사용하고, `FileSelect::FDialog`의 Save `-create`/`-verify` 조정과 목록 컨텍스트 반환을 유지한다. `DirTreeDialog`처럼 Show가 객체를 파괴하는 경우 캐시를 제거하고 다음 호출에서 재생성하며, created parent는 Show 후 정리한다. 회귀 `t/stage61-compat.t` 90건 추가 및 `t/fileselect.t` 캐시 키 기반 콜백/정리로 갱신
  - X11Font Tk 8.4 계약 패리티 보강: `Tk86::X11Font` 생성자에서 14필드 XLFD 파싱과 `0`/빈 필드의 `*` 정규화, 부분 XLFD 패턴의 XListFonts 필드 해석을 구현하고 `Name`을 스칼라 1건·리스트 최대 개수(XListFonts) 문맥으로 정렬했다. `elem`과 필드 accessor가 이전 값을 반환하고 `Name` 슬롯 존재 시 필드 조회·변경을 차단하도록 했으며, `Clone`은 `Name` 슬롯을 보존·무시하고 필드 객체의 override 누락 값·홀수 인자를 오류 처리한다. `ascent`/`descent`는 해석된 스칼라 `Name` 기반 font metrics를 사용한다. 회귀 `t/stage62-compat.t` 109건 추가
  - Trace Tk 8.4 콜백·`traceVinfo`·반환 계약 패리티 보강: `traceVariable`이 CODE/ARRAY 콜백을 정규화하고 Tk 8.4식 `[ $variable, { -fetch, -store, -destroy } ]` 반환 뷰를 유지하도록 했으며, 다중 trace callback이 이전 결과가 아닌 원본 값을 역순으로 받고 가장 오래된 콜백의 반환 값이 최종 값이 되도록 `Variable::_run_trace`를 정렬했다. read trace 반환 값은 스칼라·배열·해시 저장 값에 반영하고 Tcl 변수로 동기화하며, `traceVinfo`는 `-variable`·`-debug`·`-shadow`·`-value`/`-ptr`·`-fetch`·`-store`·`-destroy`·`-legible` 8키 구조를 제공한다. 전체 `traceVdelete`는 최종 write callback 결과를 undo callback에 전달하면서 원래 저장 값을 보존하고, 부분 삭제 확장과 반환 뷰 갱신을 유지한다. ProgressBar 내부 write trace가 값을 보존하도록 반환 값을 보강했다. 회귀 `t/stage63-compat.t` 65건 추가
  - Region Tk 8.4 접근자·configure·bbox·root 좌표 패리티 보강: `Tk86::Region`에서 단일 옵션 `configure`를 list 문맥 5필드 행·scalar arrayref로 반환하고, `bbox`는 list/scalar 반환을 문맥화하고 배열·다중 인자·공백 문자열(선행/후행 공백 포함) 좌표를 수용하도록 정렬했다. `rootbbox`도 scalar arrayref를 반환하며, `rootx`/`rooty`/`rootxy` 설정자를 추가하고 `X`/`Y`/`Width`/`Height` 별칭이 rootx/rooty·width/height에 연동되도록 했다. 회귀 `t/stage64-compat.t` 99건 추가
  - Wm Post·protocol·FullScreen·WmDeleteWindow Tk 8.4 계약 패리티 보강: `Wm::Post`가 Tk 8.4처럼 `positionfrom user`를 설정하고 좌표를 정수화하며, `FullScreen`은 화면 크기 설정 후 `Post(0,0)`·update·over 비트 2 보정으로 origin/size/override를 정렬했다. `protocol`은 CODE·ARRAY·`Tk86::Callback`을 Tcl callback으로 변환하고 getter에서 외부 Tcl protocol 교체를 감지해 stale 토큰을 정리하며 raw Tcl script를 반환한다. `WmDeleteWindow`는 protocol callback을 인자 없이 호출하고 raw Tcl script를 실행하며 protocol이 없을 때만 창을 파괴하도록 정렬했다. Toplevel protocol을 Wm 공통 구현에 위임했다. 회귀 `t/stage65-compat.t` 57건 추가
  - Clipboard·Pretty·Stats Tk 8.4 지원 계층 패리티 보강: `Tk86::Pretty`가 Tk 8.4처럼 스칼라 숫자·식별자 판별과 작은따옴표 인용, 다중 인자 `pretty_list`, 배열·해시·스칼라 참조·blessed 배열/해시 컨테이너 `bless(...)` 출력, `PrintArgs` 호출자 이름·인자 포맷을 정렬했다. `Tk86::Stats`는 `dt/du/ds/t/u/s` CPU 시간 통계 행과 레이블·`import` 출력을 Tk 8.4 형식으로 맞췄다. Widget `clipboardPaste`는 빈 CLIPBOARD처럼 조회·삽입이 실패하는 경우 예외 없이 무시해 기존 내용을 보존하고, Clipboard `clipboardSet`·`clipboardCopy`·`clipboardCut`의 반환형과 선택 없음 동작을 검증했다. 회귀 `t/stage66-compat.t` 51건 추가
  - ttk theme/style/layout·widget state·Entry/Combobox/Spinbox·Treeview/Notebook/Panedwindow/Scale 계약 패리티 보강: `Tk86::Ttk`의 `themes` 패턴 조회와 `themeCreate` `-parent`/`-settings` 옵션, `Style::lookup` 기본값·상태 처리, `Style::layoutTree`의 중첩 `-children` 및 다중 요소 트리 파싱, style `configure`/`map` 홀수 인자 오류, 직접 `Style` 생성 시 ttk 로드, 전역 `layout` 문맥 반환을 정렬했다. `Ttk::Widget` `state` 목록 문맥 반환과 `instate` script 결과·CODE callback 토큰 정리, `identify`를 보강했다. `Ttk::Entry`에 `get`·`insert`·`delete`·`index`·`icursor`·`bbox`·`selection`·`validate`·`xview`를 추가해 `Combobox`·`Spinbox`가 상속하도록 하고, `Scale::get` 좌표 인자, `Treeview` `children` 설정자·`set`/`tag`/`selection`/`xview`/`yview` 반환과 다중 항목 처리, `Panedwindow::sashpos`를 정렬했다. 회귀 `t/stage67-compat.t` 187건 추가
  - Canvas·Text Tk 8.4 alias·조회 반환·스크롤 설정자 패리티 보강: `Tk86::Text`의 일반 `tag`/`mark`/`image`/`window`/`peer` 조회에서 `names`/`ranges`/`nextrange`/`prevrange`/`configure`/`bind` 목록 결과를 list/arrayref 문맥과 빈 결과 undef/empty로 정규화하고 `xview`/`yview` 설정자 호출이 빈 문자열을 반환하도록 정렬했다. `Tk86::Canvas`에 Tk 8.4 alias `CanvasBind`(Widget bind 위임)·`CanvasFocus`를 추가하고 CanvasBind callback 등록·조회·해제 토큰 정리를 검증했다. 회귀 `t/stage68-compat.t` 71건 추가
  - Tk86::Tk appname 동기화·Tk86::After 수명·콜백 계약 패리티 보강: `Tk86::Tk::appname` setter가 Tcl `tk appname`을 갱신하고 getter가 현재 Tcl application name을 읽어 외부 변경까지 동기화하도록 정렬했다. `Tk86::After`는 위젯 `_destroyed`/`Exists` 확인으로 파괴 후 `time`/`submit` 재예약을 차단하고, 배열 콜백의 object-method·method-object·위젯 method와 `Tk86::Callback` 객체를 `Tk86::_after_callback` 규약으로 처리하며, `Tk86::Widget::repeat`가 배열·`Callback` form을 그대로 After에 전달하도록 정리했다. 회귀 `t/stage69-compat.t` 50건 추가
  - 78단계 Widget winfo·갱신·After 객체·Wm 반환 계약 패리티 보강: `Tk86::Widget::winfo`의 `parent`/`toplevel`은 widget 객체를 반환하고 `cells`는 scalar 셀 수로 유지하며, `containing`/`Containing`은 widget 객체를 반환하도록 정렬했다(Panedwindow Cursor 포함). Widget·MainWindow·Toplevel `update`/`updateIdletasks`/`idletasks`는 `undef`를 반환하고 `Tk86::idletasks`도 `undef`, `Tk86::updateWidgets`는 widget 반환을 유지한다. Widget `after`/`afterIdle`은 `Tk86::After` 객체를 반환하고 `afterInfo`는 After 객체의 mode/time/callback과 무인자 목록/scalar 문맥을 Tk 8.4처럼 처리하며 `Receive` 별칭으로 send를 거부한다. `Tk86::Wm::wm`은 빈 Tcl 결과를 `undef`로 정규화하되 title/iconname의 빈 query 문자열은 보존하고, `protocol`/`command` 목록 조회와 `stackorder` arrayref, 미설정·해제 protocol getter `undef`, protocol setter `undef`/명시적 undef clear를 정렬했다. MainWindow·Toplevel의 title/geometry/wmAttributes/wmManage/wmForget/wmStackorder/wmIconphoto와 Toplevel WM `_dispatch`가 공통 wm 계약을 따르며 attributes 단일 옵션 조회는 scalar를 유지한다. 기존 widget/parity86/widget-api/p3 기대값을 Tk 8.4 계약으로 갱신하고 회귀 `t/stage78-compat.t` 137건 추가
  - Widget selection·clipboard·busy·bell·scaling/useinputmethods 공통 편의 계약 패리티 보강: `SelectionOwn`/`SelectionClear`/`SelectionHandle`이 Tk 8.4처럼 `-selection`/`-command`/`-type`/`-format` 옵션과 기존 위치 인자를 함께 수용하고 `undef`를 반환하도록 정렬했다. `SelectionOwner`/`SelectionExists`는 소유 위젯 또는 `undef`를 반환하고 X11 `XGetSelectionOwner` XS 브리지로 외부 소유자 XID/없음까지 판정하며 `SelectionOwn -command` lost callback과 핸들러 토큰을 수명 주기에 맞춰 정리한다. `SelectionGet`은 Tk 8.4식 `UTF8_STRING`→`STRING` fallback과 `-selection`/`-type`/target 파싱을 지원하고 Text `ButtonRelease-2` 바인딩에 `break`를 추가해 중복 붙여넣기를 막았다. widget `clipboardClear`/`Append`/`Set`·`bell`·`Busy`/`Unbusy`·`busyHold`/`busyForget`은 `undef`, `scaling` setter는 `undef`, `useinputmethods` setter는 결과 상태, `inactive`는 query/reset 인자를 전달하도록 정렬했다. 회귀 `t/stage77-compat.t` 69건 추가
  - Widget geometry manager subcommand dispatch·반환·조회 계약 패리티 보강: `Tk86::Widget::pack`/`grid`/`place`가 Tk 8.4처럼 `configure`/`forget`/`info`/`propagate`/`slaves` 및 grid의 `bbox`/`location`/`size`/`remove`/`rowconfigure`/`columnconfigure` 하위 명령을 직접 디스패치하도록 정렬했다. 정상 배치 호출은 widget을 반환하고 configure/propagate/forget/remove 및 `packForget`/`gridForget`/`placeForget`/`gridRemove`는 `undef`를 반환한다. `pack`/`grid`/`place`의 info·slaves·bbox·size·location은 list/arrayref 문맥과 widget 객체 변환을 유지하고, `gridColumnconfigure`/`gridRowconfigure`는 옵션 단일 조회는 scalar·전체 조회는 list_result로 반환한다. `placeConfigure` 무인자 조회는 11개 5필드 옵션 행을 반환하고 setter·`packConfigure`/`gridConfigure`는 `undef`를 반환한다. 회귀 `t/stage76-compat.t` 77건 추가
  - Widget bind/event 반환·조회와 Callback Tcl script 계약 패리티 보강: `Tk86::Callback`이 Tcl script를 래핑해 `as_string`과 `Call`로 평가하고 빈 script·저장 인자 오류를 처리하도록 확장했다. `Tk86::Widget::bind` query는 추적 콜백과 외부 Tcl script 모두 `Tk86::Callback` 객체로 반환하고 바인딩이 없으면 `undef`를 반환하며, `bind` setter·clear·`unbind`·`eventAdd`·`eventDelete`·`eventGenerate`·`bindtags` setter가 `undef`를 반환하도록 정렬했다. CanvasBind alias도 같은 계약을 따르고 기존 callback-lifecycle·tagbind-lifecycle·stage68 테스트를 Tk 8.4 반환 계약으로 갱신했으며 회귀 `t/stage75-compat.t` 32건 추가
  - Widget focus traversal·grabCurrent·focus/grab 저장 복원 계약 패리티 보강: `Tk86::Widget::focusNext`/`focusPrev`가 `getNextFocus`/`getPrevFocus` 대상으로 `tabFocus`를 수행해 실제로 focus를 이동하고 `undef`를 반환하도록 Tk 8.4 계약으로 정렬했다. `tabFocus`·`focus`·`focusForce`·`grab`·`grabSet`·`grabGlobal`·`grabRelease`·`focusFollowsMouse`는 `undef`를 반환하고, `focusLastfor`·`grabCurrent`는 widget 객체 또는 `undef`를 반환한다. `grabSave`는 객체 기반 local/global 복원 closure를 제공하고 `SaveGrabInfo`는 상태 문자열 또는 빈 문자열을 반환하며 grab 객체/상태를 보관한다. `SetFocusGrab`/`RestoreFocusGrab`·`Busy`·`Balloon` grab 검사와 MainWindow Tab dispatch를 객체 기반 계약에 맞추고, Entry `tabFocus` 반환형을 정렬했다. 기존 focus/grab 테스트를 Tk 8.4 반환·객체 계약으로 갱신하고 headless X용 focus 강제를 보강했으며 회귀 `t/stage74-compat.t` 63건 추가
  - Menu 편의 메서드 반환·Menu::Item·Cascade 옵션 계약 패리티 보강: `Tk86::Menu`의 하위 호환 편의 메서드 `command`/`cascade`/`checkbutton`/`radiobutton`/`separator`가 Tk 8.4처럼 `Tk86::Menu::Button`/`Cascade`/`Checkbutton`/`Radiobutton`/`Separator` wrapper를 반환하고 `separator`가 인자를 수용하도록 정렬했다. `add`/`insert`/`entryconfigure` setter·`activate`는 `undef`를 반환하고 비활성 `invoke`의 빈 결과도 `undef`로 정규화했다. `Menu::Item::configure`의 `undef` 반환·separator 인덱스·label 기반 이동 추적을 정리하고, `Cascade`가 `-postcommand`·`Name`·`-menuvar`를 서브메뉴에 전달하며 파괴된 서브메뉴를 Tk 8.4식 경고와 함께 재생성하도록 보강했다. 기존 `menu-clone.t`·`parity86.t`·`menubutton.t`·`stage11-compat.t` 기대값을 Tk 8.4 계약으로 갱신하고 회귀 `t/stage73-compat.t` 59건 추가
  - HList 삽입 순서·addchild 계약과 Dirlist·DirTree Tk 8.4 파일 분류·경로 패리티 보강: `Tk86::HList::add`가 `-before`/`-after`/`-at` 삽입 위치와 동일 부모 검증, 누락 부모·중복 항목·비숫자 위치 오류를 처리하고 생성 전용 옵션을 항목에 저장하지 않도록 정렬했다. `addchild`가 옵션을 받아 `parent.0`/최상위 숫자 이름과 빈 기본 텍스트를 생성하며 삭제 후에도 자식 번호를 재사용하지 않는다. 슬래시 separator의 루트 `/` 부모·깊이 해석을 보강했다. `Tk86::Dirlist`는 디렉터리·텍스트·C 소스·일반 파일에 `choose_image`별 아이콘을 적용하고, `Tk86::DirTree`는 `/` 루트와 전체 경로 체인, 대상 디렉터리의 초기 close 모드·indicator, 부모 기준 정렬 삽입, 기존 항목 표시를 Tk 8.4 의미로 정렬했다. 회귀 `t/stage72-compat.t` 91건 추가
  - Xrm 자원 패턴·우선순위·clear 및 eventInfo/caret 문맥 계약 패리티 보강: `Tk86::Xrm`이 와일드카드·클래스 패턴을 평가하고 `widgetDefault`/`startupFile`/`userDefault`/`interactive` 숫자·약어 우선순위와 동일 우선순위 최신 항목을 선택하도록 정렬했다. `clear`는 패턴/전체 삭제 후 남은 자원을 Tcl 옵션 DB에 우선순위와 함께 재등록하며, 잘못된 우선순위를 거부하고 raw Tcl 옵션 DB fallback을 유지한다. `Tk86::Tk::caret`과 `Widget::eventInfo`는 list 문맥에서 Tcl 리스트를 분리해 반환하고 scalar 문맥은 raw 값을 유지하며, `Tk`·Widget `optionClear`가 호환 패턴 인자를 수용한다. 회귀 `t/stage71-compat.t` 38건 추가
  - Variable·ListVariable·HashVariable tie 연산·trace·rollback 패리티 보강: `Tk86::ListVariable`의 `SPLICE` 음수 길이를 Perl 의미론에 맞게 수정하고, `ListVariable`·`HashVariable` 변이 연산에 syncing/destroyed 가드를 추가했다. Tcl 쓰기 trace가 리스트 원소 인덱스·해시 키를 전달하고 반환값으로 저장 값을 갱신하도록 `_store_from_tcl`을 정렬했으며, Perl-side sync 실패 시 Perl 값과 Tcl 변수 값을 모두 이전 상태로 복원하도록 scalar·array·hash `STORE`/`FETCH`/`Set`·목록 변이 rollback을 보강했다. 회귀 `t/stage70-compat.t` 115건 추가
  - Tix 코어·Tixish 패리티 보강: HList 원본 옵션·`info item` indicator/column 판별·indicator `<Arm>`/`<Disarm>`/`<Activate>` 상태 머신·`sizecmd`, Tree `IndicatorCmd`, TList 옵션·disabled 상태·`sizecmd`, NBFrame 페이지/탭 옵션·스타일, Balloon arrow 이미지·pointer·postcommand·statusbar textvariable·client 수명, BrowseEntry colorstate/buttontakefocus/choices, DirTree 경로 계층·`-image`·`-value`·`dircmd` 보강 및 회귀 `t/stage9-tix-parity.t` 134건 추가
  - 위젯 공통 호환성·Lab/BrowseEntry/ProgressBar/MsgBox/Table/NoteBook/TextEdit/Tiler/Adjuster/IconList/ColorEditor/TList/HList/FloatEntry/TixGrid/Pixmap/Tree/DirTree/Dirlist/Balloon/NBFrame/Pane/TextList/Animation/FBox와 After/Wm/Trace/Region/X11Font/Xrm/Callback/Ev 추가
  - Tcl/Tk 8.6 고수준 `tk`·`wm`·`event`·`option`·`grab`, ttk theme/style/element/layout, Canvas·Text 전체 명령, Photo 고수준 API, tk 대화상자 래퍼 추가
  - 모든 위젯의 네이티브·Tk86 전용 옵션을 `configure`·`cget`에 노출하고 별칭 행을 정규화한 뒤 현재 8.6.18 빌드에서 170개 프로그램·39396건 통과
  - TixGrid·TList·HList 실제 드래그/드롭 이벤트, POD·데모·이미지 패키징, Tk86 단독 설치, ASan/UBSan·disttest와 GCC 15 경고·정적 분석 재검증 완료
  - 기존 Tk 8.4 기준선: 76개 프로그램·4370건 통과
  - 기존 Tk 8.4 API·자원 보존과 8.6 엔진을 분리하고, Tk86 전체 위젯·API·자원 패리티를 완성 목표로 검증

## 사용 LLM

| LLM | 제공자 / 모델 ID | 역할 |
|---|---|---|
| **HungerG Free** | `opencode-go` / `hungerg-free` | 코드베이스 분석, C11 포팅, 빌드·테스트 자동화, Tk86 구현·검증, 문서 작성 |
| **DeepSeek V4.1 Flash Free** | `opencode` / `deepseek-v4.1-flash-free` | Tk86 Phase 5 파일 이벤트·IO 계층 구현, 회귀 테스트·문서 검증 |

세션 기록에서 확인된 기여 모델은 위 두 개이며, 그 밖의 LLM은 확인되지 않았다.
LLM은 보조 도구이며 최종 판단은 GCC 빌드, Perl/X11 실행 테스트, 원본 Tk와의
비교 결과를 기준으로 한다.

## 관련 문서

- [`Tk/PORTING-PLAN.md`](Tk/PORTING-PLAN.md)
- [`Tk/TEST-REPORT.md`](Tk/TEST-REPORT.md)
- [`docs/CODE-STYLE.md`](docs/CODE-STYLE.md)
- [`docs/TK86-PORTING.md`](docs/TK86-PORTING.md)
- [`docs/TK86-INSTALL.md`](docs/TK86-INSTALL.md)
- [`Tk86/README.md`](Tk86/README.md)
- [`docs/TK86-PARITY.md`](docs/TK86-PARITY.md)
- [`docs/TK86-WIDGETS.md`](docs/TK86-WIDGETS.md)
- [`Tk/INVENTORY.md`](Tk/INVENTORY.md)
- [`perl-tk-porting.md`](perl-tk-porting.md)
- [`setup-env.sh`](setup-env.sh)
- [`docs/ENVIRONMENT.md`](docs/ENVIRONMENT.md)

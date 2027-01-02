# Tcl/Tk 8.6 포팅 조사

> 대상 브랜치: `tk86-porting`
> 기준선: `tk84-c11-baseline` (`c71bcf9`)
> 조사일: 2026-11-28
> 최종 갱신: 2026-12-18
>
> **기본 전제:** 공식 빌드·검증 대상 Perl은 **5.44 최신 버전**이다.
> 새 Perl 코드는 5.44 문법과 Perl 코어 OOP를 사용한다.

> 이 문서의 Phase별 테스트 수치는 각 Phase 완료 당시 기록이다. 현재 전체 회귀 기준과 잔여 백로그는 [`TK86-PARITY.md`](TK86-PARITY.md) 및 §24를 참조한다.

## 0. 현재 확정 전제

- `Tk`와 `Tk86`은 같은 설치본에 공존한다.
- 사용은 서로 다른 프로세스에서 독립적으로 수행한다.
- `Tk86`은 영구 네임스페이스이며 `Tk`로 승격하지 않는다.
- Tk86에는 기존 Tk의 모든 위젯·API·자원이 포함되어야 한다.
- 동일 프로세스 혼용은 미지원이며, 기존 가드는 안전장치로 유지한다.

## 1. 호환성 목표

- 대상 제품군: **Tcl/Tk 8.6.x**
- 최소 목표: 8.6.0
- 참조 빌드: 8.6.18(2026-05-11)
- 8.5.x와 9.x는 별도 포팅 대상으로 한다.
- 현재 빌드는 `USE_TCL_STUBS`/`USE_TK_STUBS` 없이 외부 `libtcl8.6`/`libtk8.6`에 직접 링크한다.
- `Tcl_InitStubs`/`Tk_InitStubs` 호출은 비stub 모드에서 패키지 버전 검사로 치환되며, stub table dispatch는 사용하지 않는다.
- 8.6.x 지원은 8.6.0·8.6.17·8.6.18 실제 실행 매트릭스와 심볼·런타임 경로 검증으로 입증했다.
- 이후 마이너 버전에서 추가된 API는 기능 검출로 처리하고, 필요한 최소 버전을 조용히 올리지 않는다.

참조용 8.6.18 소스의 SHA-256:

```text
tcl8.6.18-src.tar.gz  14f9af32b1767ff718477a8f974ad03c34341097e6b43f4ce54644ee974e268e
tk8.6.18-src.tar.gz    95cd528a80f5e4bdb557af9b14a7197d6860793a3894e25e7c9fad2ed05d4c3c
```

검증 매트릭스는 최소 8.6.x, 시스템 8.6.x, 참조 8.6.18로 운영한다.

## 2. Phase 0 결과

### 업스트림 독립 빌드

- Tcl 8.6.18: 공유 라이브러리 빌드·설치 성공
- Tk 8.6.18: X11 공유 라이브러리 빌드·설치 성공
- `wish8.6`: `info patchlevel`이 `8.6.18` 반환
- 외부 `libtcl8.6.so`/`libtk8.6.so`에 링크한 C 프로토타입 성공
- 한글 Label 생성·갱신·종료 스모크 통과
- Perl 5.44 XS 프로토타입에서 실제 `Tcl_Obj`/`Tcl_Interp` 사용
- Perl `SV` 문자열을 Tcl 명령으로 전달하고, Tcl 명령에서 Perl 콜백을 호출한 뒤
  결과를 Perl로 반환하는 왕복 경로 통과

### 현재 Perl/Tk와의 ABI 충돌

현재 Perl/Tk는 `tkGlue.def`에서 다음 타입을 Perl 내부 타입으로 치환한다.

```c
#define Tcl_Interp  HV
#define Tcl_Command struct Lang_CmdInfo *
#define Tcl_Obj     SV
#define Tcl_DString SV *
```

업스트림 Tcl/Tk 8.6은 각각의 실제 C 구조체를 사용한다. 따라서 현재 헤더와
업스트림 헤더를 함께 포함하면 `Tcl_Interp`, `Tcl_Command`, `Tcl_Obj`,
`Tcl_DString` 충돌이 발생한다.

이것은 단순한 선언 차이가 아니라 다음 코드 전체에 걸친 소유권·레이아웃 차이다.

- `objGlue.c`는 `Tcl_Obj` API를 Perl `SV` 위에 구현
- `tkGlue.c`는 `Tcl_Interp`를 `HV`로 취급
- Tcl 명령·이벤트·DString도 Perl/Tk 전용 구조체를 사용

결론적으로 **기존 코드에 `-ltcl8.6 -ltk8.6`만 추가하는 방식은 불가능**하다.

## 3. 아키텍처 선택

### A. 업스트림 Tcl/Tk 8.6 완전 이식 — 선택됨

- 실제 `Tcl_Obj`, `Tcl_Interp`, `Tcl_Command`를 사용
- Perl/Tk 브리지를 새로 작성하거나 대규모로 개조
- XS 경계에서 `SV`와 `Tcl_Obj` 변환·참조계수 관리 필요
- 가장 크지만 실제 업스트림 8.6 기반이라는 목표에 부합

### B. SV 기반 호환 코어 유지

- 현재 Tcl/Tk 커스텀 코어의 구조는 유지
- 8.6 API·기능·보안 수정을 선별 적용
- 변경 범위와 회귀 위험은 작음
- 업스트림 8.6 바이너리 기반이라고 부르기 어려움

### C. 외부 8.6 래퍼

- 외부 라이브러리는 유지하고 Perl/Tk 내부에서 변환 계층을 제공
- A/B의 중간이나 양쪽 복잡도가 모두 필요
- 성능과 소유권 관리 문제가 커 실용성이 낮음

## 4. 확정 방향

**A안인 업스트림 Tcl/Tk 8.6 완전 이식**으로 진행한다. Phase 0의 Perl 5.44 XS
프로토타입으로 실제 `Tcl_Obj`/`Tcl_Interp`와 Perl 콜백의 기본 왕복은 확인했다.
Phase 1에서는 이 프로토타입의 타입·소유권 경계를 실제 Perl/Tk 브리지로 확장한다.

## 5. Phase 1 결과

> 2026-12-05 계획 변경: `Tk86`은 이제 `Tk`와 분리된 독립 배포판
> (`Tk86/`)이다. 아래 `WITH_TK86` 설명은 초기 통합 빌드 이력으로만 남긴다.
> 현재 빌드·설치 방법은 [`TK86-INSTALL.md`](TK86-INSTALL.md)를 따른다.

선택적 외부 백엔드 모듈 `Tk86`을 추가했다.

- `WITH_TK86=1`과 `TK86_PREFIX`가 있을 때만 빌드 대상에 포함
- 기본 Tk 8.4 빌드 설정은 그대로 유지
- 외부 Tcl/Tk 8.6.x에 실제 `Tcl_Interp`/`Tcl_Obj`로 연결
- `Tk86::eval`, `Tk86::call` 제공
- Perl `SV` ↔ Tcl UTF-8 문자열 변환과 콜백 결과 변환
- `TkBackendGuard`의 Perl BEGIN + XS BOOT 2단계 배타성 가드 적용
- `Tk` 로드 후 `Tk86`, `Tk86` 로드 후 `Tk`/`Tk::Event`를 모두 차단
- 같은 백엔드의 반복 로드는 허용
- 백엔드 테스트 5개 프로그램·16건 통과
- 기존 Tk 8.4 클린 빌드·전체 테스트 통과
- 참조 Tcl/Tk 8.6.18과 시스템 Tcl/Tk 8.6.17에서 각각 기본·콜백 테스트 통과

`Tk86`은 기존 Tk와 별도 프로세스에서 독립 동작하는 백엔드의 출발점이다.

### 배타성

`Tk`와 `Tk86`은 한 Perl 프로세스에서 함께 사용할 수 없다. 이 제한은 설치 공존을 막는 정책이 아니라, 검증되지 않은 혼용을 조기에 차단하기 위한 안전장치다.

- `Tk.pm`와 `Event.pm`는 XS 로드 전에 `TkBackendGuard::claim('Tk')` 호출
- `Tk86`은 XS 로드 전에 `claim('Tk86')` 호출
- `Tk.xs`, `Event.xs`, `Tk86.xs`의 BOOT 단계에서도 C 가드 실행
- 일반 `use`/`require`와 저수준 XS 부트 모두 차단
- 충돌 시 백엔드 초기화 전에 명확한 예외 발생

### 8.6.x 호환성

- 런타임 버전 검사는 비stub 모드의 `Tcl_PkgInitStubsCheck`/`Tk_PkgInitStubsCheck` 경로로 수행
- 현재 XS는 외부 Tcl/Tk 8.6 심볼에 직접 링크하므로 stub table 기반 패치 호환성은 사용하지 않는다
- 참조 8.6.18과 시스템 8.6.17, 최소 목표 8.6.0에서 각각 전체 회귀 검증 통과
- 8.5/9.x는 지원 대상이 아님

### 직접 링크·prefix 이동·런타임 분리·fork/thread 정책

- `Tk86/Makefile.PL`은 `TK86_PREFIX/lib`를 `DT_RUNPATH`에 기록하고
  `-ltk8.6 -ltcl8.6`에 직접 링크한다. Tcl/Tk stubs는 사용하지 않으며
  `Tcl_InitStubs`/`Tk_InitStubs`는 비stub 패키지 버전 검사 경로로만 호출한다.
- `TK86_PREFIX`는 빌드 시 헤더·라이브러리·RUNPATH를 결정한다. 빌드 후 prefix를
  이동했다면 `LD_LIBRARY_PATH=<new>/lib`, `TCL_LIBRARY=<new>/lib/tcl8.6`,
  `TK_LIBRARY=<new>/lib/tk8.6`을 지정하거나 새 prefix로 다시 빌드한다. 환경을
  지정하지 않고 기존 prefix가 사라지면 동적 로더가 시스템의 ABI 호환 8.6 런타임으로
  폴백할 수 있으므로 재현성을 위해 런타임 경로를 고정한다.
- **검증 결과**: 8.6.0 설치 prefix를 다른 경로로 이동한 뒤 위 환경 변수로
  `basic.t`·`ttk-options.t` 746건이 통과했고, 환경 없이 실행하면 시스템 8.6.17로
  폴백해 기동함을 확인했다. 8.6.0 헤더로 빌드한 모듈을 8.6.18 런타임에서 실행한
  `basic.t`·`ttk-options.t` 746건도 통과했다.
- **런타임 라이브러리 분리**: 8.6.18 헤더로 빌드한 모듈을 시스템 8.6.17 런타임과
  이동한 8.6.0 런타임에서 각각 전체 회귀 실행해 통과했다. `libtcl8.6.so`/
  `libtk8.6.so` SONAME은 ABI 호환 8.6 제품군이지만 재배포 시에는 대상 런타임으로
  전체 회귀를 다시 확인한다.
- **fork/thread 정책**: 공식 Perl 5.44 빌드는 ithreads가 꺼져 있고(`useithreads`
  미설정), Tcl/Tk는 thread-enabled 빌드이지만 Tk86은 단일 Tcl 인터프리터에
  스레드 친화적이지 않다. 모든 Tk86/Tk 호출은 생성 스레드에서만 수행하며 다른
  스레드에서의 사용은 지원하지 않는다. `fork` 이후 자식 프로세스는 Tcl/Tk/Perl
  이벤트 상태를 건드리지 말고 즉시 `exec` 또는 `POSIX::_exit`로 종료해야 한다.
  부모 프로세스는 자식 종료 후 `update`·callback·종료가 계속 동작함을
  `Tk86/t/basic.t`에서 검증한다.
- **8.6.0 호환 보정**: 업스트림 8.6.0 `ttk::label`은 `-anchor`/`-justify` 조회가
  빈 값을 반환하는 알려진 문제가 있다. `Tk86::Ttk::Label`은 이 빈 값을 각각
  기본값 `w`/`left`로 정규화해 8.6.0에서도 `configure`/`cget` 왕복이 8.6.x
  이후와 같은 값을 유지하도록 한다.

## 6. Phase 2 결과

`Tk86`은 영구 공개 네임스페이스로 유지한다. 기존 `Tk`와는 같은 설치본에 공존하되 서로 다른 프로세스에서 독립적으로 사용하며, Perl 위젯 객체와 Tcl 8.6 기능은 이 네임스페이스에서 바로 사용할 수 있다.

### 8.6 브리지

- `eval`, `invoke`, `binaryInvoke`, `list`, `splitList` 제공
- Perl 콜백을 Tcl 명령으로 등록하고 인자·결과를 UTF-8 문자열로 변환
- 콜백 안에서 발생한 Perl 예외를 Tcl 오류로 변환해 호출자에게 전달
- 콜백·타이머·이벤트 루프 안의 `MainWindow` 파괴를 Tcl 평가 종료 후로 지연
- `call`, 일회성 `after`, 위젯 옵션·바인딩의 교체형 콜백을 사용 후 정리
- `configure`·`bind` 교체 실패 시 기존 콜백을 보존하고 `<Destroy>` 이벤트는 실행 후 정리
- `Tk86::binary`로 PNG 같은 바이너리를 UTF-8 변환 없이 전달
- `after`, `afterCancel`, `afterInfo`, `mainLoop`로 기본 타이머와 이벤트 루프 진입 API 제공
- `splitList` 결과는 문맥에 따라 Perl 리스트 또는 배열 참조로 반환

### Perl 위젯 API

- `MainWindow`, `Widget`, `Button`, `Checkbutton`, `Entry`, `Frame`, `Label`,
  `Labelframe`, `Listbox`, `Message`, `Panedwindow`, `Radiobutton`, `Scale`,
  `Scrollbar`, `Spinbox`, `Text`, `Canvas` 구현
- `configure`, `cget`, `pack`, `grid`, `place`, `bind`, `eventGenerate`,
  `busyHold`, `busyForget`, `destroy` 등 공통 메서드 제공
- Canvas의 `createLine`·`createText`, Text의 `tagAdd`·`tagConfigure`처럼
  Perl/Tk식 이름을 Tcl 하위 명령으로 변환
- `Photo`의 `put`, `data`, `read`, `write`, `copy`, `transparency` 구현
- `FontChooser`와 `tk busy` 래퍼 제공

### ttk 위젯

Ttk 자체는 Tk 8.5에서 도입됐다. 8.4에서 8.6으로 올라오는 사용 경험을 위해
8.6의 전체 ttk 위젯을 제공한다.

- `Button`, `Checkbutton`, `Combobox`, `Entry`, `Frame`, `Label`, `Labelframe`,
  `Menubutton`, `Notebook`, `Panedwindow`, `Progressbar`, `Radiobutton`,
  `Scale`, `Scrollbar`, `Separator`, `Sizegrip`, `Spinbox`, `Treeview`
- `Tk86::Ttk`의 테마·스타일 API와 `Tk86::Ttk::Style` 제공
- `ttk::spinbox`는 Tk 8.6에서 추가된 위젯이다
- Treeview의 `tag names/add/remove`는 Tk 8.6에서 추가된 하위 명령이다

### 8.6에서 추가된 기능

- Photo의 기본 PNG 읽기·쓰기와 알파 채널
- `tk busy`, `tk fontchooser`
- Canvas `moveto`, `imove`, `rchars`와 Canvas 텍스트 항목의 `-angle`
- Text `-insertunfocussed`
- `wm attributes -type`
- Tcl 8.6의 `dict map`, `lmap`, `try`, `tailcall`, `coroutine`, `oo::class`,
  `zlib`, `chan pipe`

### 사용 예

```perl
use v5.44;
use Tk86::MainWindow;
use Tk86::Ttk;

my $mw = Tk86::MainWindow->new(-title => 'Tk 8.6');
my $button = $mw->TtkButton(-text => '한글')->pack;
my $combo = $mw->TtkCombobox(-values => ['하나', '둘'])->pack;
my $spin = $mw->TtkSpinbox(-from => 0, -to => 10)->pack;

my $photo = $mw->Photo(-file => 'icon.png');
$button->configure(-image => $photo);
$mw->update;
$mw->destroy;
```

### 검증과 현재 제한

- Tcl/Tk 8.6.18 참조 빌드: **14개 프로그램·275건 통과**
- 시스템 Tcl/Tk 8.6.17: **14개 프로그램·275건 통과**
- Tk86 ASan/UBSan: **14개 프로그램·275건 통과**, 오류 보고 0건
- 기본 Tk 8.4 클린 빌드·전체 회귀: **76개 프로그램·4370건 통과**
- ttk 18개 위젯 생성·조작, PNG 바이너리 왕복, 한글 인자·콜백, 콜백 예외,
  Canvas/Text 8.6 API, Tcl 8.6 언어 기능 검증
- raw PGM 그라데이션 읽기·확대 복사와 Tk84/Tk86 화면 캡처에서 R/G/B·회색 표시 검증
- Phase 3에서 Perl 스칼라·배열·해시 참조 기반 Tcl 변수 동기화를 구현했다
- Phase 6에서 중첩 리스트·딕셔너리와 `REF` 스칼라의 구조 변환을 완성했다
- 파일 핸들러와 Perl/Tk 이벤트 모델은 이후 Phase에서 구현했고, 현재 잔여 과제는 §24와 `TK86-PARITY.md`를 따른다
- `Tk86`은 영구 병렬 네임스페이스이며, 기존 Tk와 별도 프로세스에서 독립 동작하도록 API 패리티를 완성하는 중이다

## 7. Phase 3 결과

`Tk86::Variable`을 추가해 Perl 스칼라·배열·해시 참조와 Tcl 변수를
양방향으로 연결했다.

- `-textvariable`, `-variable`, `-listvariable` 등 `variable`로 끝나는 옵션에
  Perl 스칼라·배열·해시 참조를 전달하면 내부 Tcl 변수를 자동 생성
- 스칼라는 Tcl 문자열, 배열은 Tcl 리스트, 해시는 Tcl 딕셔너리로 변환
- Tcl 쓰기 추적이 Perl 컨테이너를 갱신하고, Perl `tie` 변경이 Tcl 변수를 갱신
- `cget`은 관리 중인 변수 옵션에 대해 원래 Perl 참조를 반환
- 여러 위젯이 같은 참조를 공유할 수 있으며, 마지막 사용자가 해제될 때 정리
- `configure` 교체 실패 시 기존 변수 연결을 유지하고 새 연결만 해제
- 수동 Tcl `unset` 후에도 undefined 변수에 추적을 다시 등록해 재생성 시 동기화 복구
- 위젯·MainWindow·직접 백엔드 파괴 시 추적·Tcl 변수·tie를 정리하고 공개 변수 객체를 무효화
- 공개 API: `Tk86::variable`, `variableGet`, `variableSet`
- 변수 객체 API: `Name`, `Ref`, `Get`, `Set`, `Acquire`, `Release`, `Detach`

```perl
my $text = '초기';
my $entry = $mw->TtkEntry(-textvariable => \$text)->pack;

my @items = ('하나', '둘');
my $list = $mw->Listbox(-listvariable => \@items)->pack;

my %options = (mode => 'fast');
my $variable = Tk86::variable(\%options);
```

`-listvariable`는 Tcl 리스트 문자열을 담은 스칼라 참조와 배열 참조를 모두 지원한다.
해시 참조는 공개 변수 API와 Tcl 딕셔너리 동기화에 사용한다.

## 8. Phase 4 결과

Tcl 파일 처리기를 Perl/Tk 스타일 `fileevent` API로 연결했다.

- `fileevent(filehandle, readable|writable|exception, callback)` 지원
- 파일핸들 참조와 숫자 파일 디스크립터를 모두 수용
- CODE 콜백과 `[$object, 'method', @args]` 형태 콜백 지원
- 같은 fd의 읽기·쓰기·예외 마스크를 하나의 Tcl 처리기로 통합 관리
- 콜백 조회·교체·취소와 `fileeventInfo` 제공
- 교체 실패 시 기존 콜백을 유지하고 새 콜백만 정리
- 콜백 오류는 해당 모드를 제거하고 Tcl `bgerror`로 전달
- `doOneEvent`와 `DONT_WAIT`, `WINDOW_EVENTS`, `FILE_EVENTS`,
  `TIMER_EVENTS`, `IDLE_EVENTS`, `ALL_EVENTS` 상수 제공
- MainWindow·위젯·백엔드 파괴 시 파일 처리기와 콜백을 정리

```perl
pipe(my $reader, my $writer) or die $!;
$mw->fileevent($reader, 'readable', sub {
    my $buffer;
    sysread($reader, $buffer, 1024);
    say "받은 데이터: $buffer";
});
syswrite($writer, "hello\n");
$mw->doOneEvent(Tk86::FILE_EVENTS);
$mw->fileeventCancel($reader);
```

Unix raw fd 기반이지만 파일핸들을 `Tk86::Event::IO`로 tie해 닫기를 감지하고
처리기를 자동 취소한다.

## 9. Phase 5 결과

파일핸들 수명과 고수준 IO를 `Tk86::Event::IO`·`Tk86::IO`로 분리했다.

- `fileevent`에 전달한 파일핸들을 자동으로 tie하고 `close`·`untie`·`DESTROY`에서
  처리기와 복제 fd를 정리
- 원본 fd와 `<&`·`>&`로 복제한 이벤트 fd를 분리해 Perl 핸들 수명과 Tcl 처리기를
  독립적으로 관리
- 마지막 처리기가 취소되면 자동 untie하고, 닫힌 뒤에는 `fileno`가 `undef` 반환
- 백엔드 파괴 시 남은 tie·복제 fd를 정리하고 원본 파일핸들은 열어 둠
- `Tk86::Event::IO::fileevent`·`FindByFd`·`handler`와 `is_readable`,
  `is_writable`, `has_exception`, `wait` 호환 API 제공
- `Tk86::IO`의 `exec`·`wait`·`close`·`kill`·`killpg`와 `-linecommand`,
  `-childcommand`, `pending` 구현
- IO 종료 상태를 보존해 반복 `wait`가 가능하고 종료된 자식 PID는 즉시 제거
- 콜백이 자신을 교체한 뒤 예외를 던져도 새 콜백을 보존
- `PerlFileHandler`의 `PUSHMARK`·`PUTBACK`·`SPAGAIN` 누락으로 인한 Perl 스택
  오염 수정
- Tcl/Tk 8.6.18 참조 빌드: **15개 프로그램·324건 통과**
- 시스템 Tcl/Tk 8.6.17: **15개 프로그램·324건 통과**
- Tk86 ASan/UBSan: **15개 프로그램·324건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 10. Phase 6 결과

Perl 배열·해시와 Tcl 리스트·딕셔너리를 중첩 구조까지 보존하며 변환한다.

- `Tk86::list`·`dict`에서 중첩 Perl 배열·해시·스칼라 참조를 재귀 변환
- Tcl 리스트·딕셔너리 객체를 Perl 배열·해시 참조로 재귀 복원
- 스칼라 변수에 담긴 구조화된 값은 Perl `REF` 참조로도 동기화
- 해시 키를 정렬해 Tcl 딕셔너리 문자열을 결정적으로 생성
- Perl·Tcl 양쪽 중첩 깊이 제한과 Tcl 객체 참조계수·키 수명 검증
- Tcl/Tk 8.6.18 참조 빌드: **15개 프로그램·333건 통과**
- 시스템 Tcl/Tk 8.6.17: **15개 프로그램·333건 통과**
- Tk86 ASan/UBSan: **15개 프로그램·333건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 11. Phase 7 결과

`Tk86::IO`의 자식 표준출력을 Tcl 파일 채널로 읽도록 전환했다.

- 원본 Perl 파이프는 자식 상태·PID 관리에 유지하고, 복제 fd는 Tcl 채널이 소유
- `-blocking 0`, `-buffering none`, `-translation binary`로 비블로킹 바이트 읽기
- Tcl `fileevent`와 Perl 콜백을 연결하고 EOF·오류·수동 close에서 채널·콜백 정리
- `channel`, `channelConfigure`, `channelCget` API 제공
- 바이너리 줄은 UTF-8 플래그 없이 원본 바이트 보존
- 백엔드 파괴 시 활성 IO 채널을 무효화하고 새 인터프리터의 콜백을 보호
- 콜백 ID를 인터프리터 간 단조 증가시켜 구세대 명령 충돌 방지
- Tcl/Tk 8.6.18 참조 빌드: **15개 프로그램·348건 통과**
- 시스템 Tcl/Tk 8.6.17: **15개 프로그램·348건 통과**
- Tk86 ASan/UBSan: **15개 프로그램·348건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 12. Phase 8 결과

Toplevel·Menu·Bitmap와 공통 Image 기반을 추가하고 Canvas 하위 명령 패리티를
보완했다.

- `Tk86::Toplevel`과 주요 Wm 하위 명령·`WM_DELETE_WINDOW` 콜백 관리
- `Tk86::Menu`의 항목 추가·삽입·삭제·콜백 교체·invoke와 수명 정리
- `Tk86::Image` 공통 기반과 `Tk86::Bitmap`의 XBM 데이터·위젯 이미지 연동
- Photo를 Image 기반으로 통합하고 `imageNames`·`imageTypes` 제공
- Canvas `raise`/`lower`, `scan mark`/`scan dragto`, `select` 하위 명령 매핑 수정
- API 패리티 현황과 남은 격차를 `docs/TK86-PARITY.md`로 분리
- Tcl/Tk 8.6.18 참조 빌드: **16개 프로그램·376건 통과**
- 시스템 Tcl/Tk 8.6.17: **16개 프로그램·376건 통과**
- Tk86 ASan/UBSan: **16개 프로그램·376건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 13. Phase 9 결과

메뉴를 Perl/Tk 스타일 항목 객체와 복합 위젯까지 확장했다.

- `Tk86::Menu::Item`와 Button·Command·Separator·Cascade·Checkbutton·
  Radiobutton 항목 클래스 구현
- 삽입·삭제로 항목 인덱스가 바뀌어도 라벨을 추적하는 `Menu::Item` 수명 관리
- Cascade 하위 메뉴 생성·조회와 항목별 콜백 교체·정리
- `Tk86::Menubutton`의 메뉴 생성·`-menuitems`·invoke 지원
- `Tk86::Optionmenu`의 선택 라벨·값·명령·옵션 교체 구현
- Tcl/Tk 8.6.18 참조 빌드: **16개 프로그램·400건 통과**
- 시스템 Tcl/Tk 8.6.17: **16개 프로그램·400건 통과**
- Tk86 ASan/UBSan: **16개 프로그램·400건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 14. Phase 10 결과

Text 파생 위젯의 기본 API를 추가했다.

- `Tk86::ROText`의 읽기 전용 편집 키·붙여넣기 바인딩과 복사 정책
- `Tk86::TextUndo`의 삽입·삭제·교체 기록과 기본 undo/redo
- `ResetUndo`, `numberChanges`, `SizeRedo`, 가상 이벤트 바인딩 제공
- Tcl/Tk 8.6.18 참조 빌드: **16개 프로그램·414건 통과**
- 시스템 Tcl/Tk 8.6.17: **16개 프로그램·414건 통과**
- Tk86 ASan/UBSan: **16개 프로그램·414건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 15. Phase 11 결과

`Scrolled` 파생 프레임으로 스크롤 가능한 위젯을 구성하는 공통 API를 추가했다.

- `Tk86::Scrolled`의 내부 위젯·가로·세로 스크롤바 생성
- `Subwidget`, `Advertise`, `scrollbars`, `configure`, `cget` 지원
- `n`/`s`/`e`/`w` 배치 변경과 스크롤바 숨김
- Text 등 내부 위젯 메서드·옵션 위임
- Tcl/Tk 8.6.18 참조 빌드: **16개 프로그램·422건 통과**
- 시스템 Tcl/Tk 8.6.17: **16개 프로그램·422건 통과**
- Tk86 ASan/UBSan: **16개 프로그램·422건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 16. Phase 12 결과

대화상자와 Font·Clipboard·After 래퍼를 추가했다.

- `Tk86::DialogBox`의 버튼·서브위젯·grab·선택 대기·명령 콜백
- `Tk86::Dialog`의 메시지·비트맵·이미지·글꼴 표시
- `Tk86::Font` 생성·설정·actual·metrics·measure·위젯 옵션
- Widget `clipboard*`·`SelectionGet`·`after`·`afterCancel`·`afterInfo`
- Tcl/Tk 8.6.18 참조 빌드: **16개 프로그램·439건 통과**
- 시스템 Tcl/Tk 8.6.17: **16개 프로그램·439건 통과**
- Tk86 ASan/UBSan: **16개 프로그램·439건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 17. Phase 13 결과

오류 보고 전용 `ErrorDialog`와 스택 추적 창을 추가했다.

- `Tk86::ErrorDialog`의 오류 메시지 Dialog·스택 추적 Text·닫기 버튼
- `Tk86::Error` 진입점과 MainWindow별 싱글톤 재사용
- `-cleanupcode`, `-appendtraceback`, `Subwidget` 지원
- 모달 Dialog 대기를 `DONT_WAIT` 이벤트 루프로 안정화
- Tcl/Tk 8.6.18 참조 빌드: **17개 프로그램·446건 통과**
- 시스템 Tcl/Tk 8.6.17: **17개 프로그램·446건 통과**
- Tk86 ASan/UBSan: **17개 프로그램·446건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 18. Phase 14 결과

색상 선택 위젯과 모달 대화상기를 추가했다.

- `Tk86::ColorSelect`의 named color 목록·RGB/HSB/CMY 스케일·미리보기
- `rgb`, `Hex`, `hsvToRgb`, `rgbToHsv`, `color`, `color_space` API
- `Tk86::ColorDialog`의 Accept·Cancel·grab·선택 대기
- Tcl/Tk 8.6.18 참조 빌드: **18개 프로그램·458건 통과**
- 시스템 Tcl/Tk 8.6.17: **18개 프로그램·458건 통과**
- Tk86 ASan/UBSan: **18개 프로그램·458건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 19. Phase 15 결과

파일 선택 대화상기를 추가했다.

- `Tk86::FileSelect`의 디렉터리·파일 목록과 홈·리셋·탐색
- 글로브·정규식 필터, `-create`, `-verify`, `-accept`, `-command`
- Accept·Cancel·Create 모달 선택과 스칼라/리스트 컨텍스트 반환
- Tcl/Tk 8.6.18 참조 빌드: **19개 프로그램·469건 통과**
- 시스템 Tcl/Tk 8.6.17: **19개 프로그램·469건 통과**
- Tk86 ASan/UBSan: **19개 프로그램·469건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 20. Phase 16 결과

시스템 libjpeg를 이용한 JPEG 읽기 경로를 추가했다.

- `Tk86::jpegToPpm`으로 JPEG를 RGB PPM으로 디코딩
- `Tk86::Photo`의 `-file`, `-data -format jpeg`, `read` 경로 연동
- 그레이스케일 확장, 크기·오버플로 검사, libjpeg 오류 전달
- 기존 PNG·PGM Photo 읽기 회귀 유지
- Tcl/Tk 8.6.18 참조 빌드: **20개 프로그램·480건 통과**
- 시스템 Tcl/Tk 8.6.17: **20개 프로그램·480건 통과**
- Tk86 ASan/UBSan: **20개 프로그램·480건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 21. Phase 17 결과

JPEG 읽기·쓰기와 libjpeg 폴백을 완성했다.

- `Tk86::jpegEncode`과 PPM 파서·메모리 source/destination manager 추가
- `Photo::data(-format => 'jpeg')`는 base64 JPEG을 반환하고 `write`는 raw JPEG 파일을 기록
- `read`·`put`의 raw·base64·Binary 자동 감지와 `-fast` 읽기 옵션
- quality·smooth·optimize·progressive·grayscale·from·background 쓰기 옵션
- 표준 `read`의 from·to·shrink와 Tcl list 형식 문자열 지원
- Tcl 옵션 약어·1~4좌표·Tcl 정수 표기·중복 `-format`의 마지막 값 호환
- 임시 PPM의 성공·오류 경로 즉시 정리
- 투명 픽셀의 배경색 병합, 그레이스케일 확장, 8-bit libjpeg 요구
- `Tk86::Binary`가 raw 바이트를 보존하고 Tcl bytearray로 전달
- 시스템 libjpeg 검사와 번들 JPEG 6b의 C11/PIC 폴백 빌드
- Tcl/Tk 8.6.18 참조 빌드: **20개 프로그램·581건 통과**
- 시스템 Tcl/Tk 8.6.17: **20개 프로그램·581건 통과**
- 번들 JPEG 6b: **20개 프로그램·581건 통과**, 동적 libjpeg 의존성 없음
- Tk86 ASan/UBSan: **20개 프로그램·581건 통과**, 오류 보고 0건
- Tk86 GCC `-fanalyzer`: 진단 0건
- 기존 Tk 8.4 기준선: **76개 프로그램·4370건 통과**
- `Require.t`가 `Tk86`의 의도적인 배타성 오류를 정상적으로 검증
- Tk86 빌드: 오류·경고 0건

## 22. 재현 방법

```bash
# 업스트림 Tcl/Tk 8.6.x 독립 빌드(기본 참조 버전 8.6.18)
TCLTK_VERSION=8.6.18
TK86_PREFIX="$HOME/.local/tcltk-$TCLTK_VERSION"
Tk/tools/build-tcltk86.sh --jobs 2

# Tk86 독립 배포판 빌드
cd Tk86
TK86_PREFIX="$TK86_PREFIX" \
  /home/jtkim/localperl/bin/perl Makefile.PL CCFLAGS="-std=gnu11 -Wall"
make -j2
TK86_PREFIX="$TK86_PREFIX" DISPLAY=:0 make test

# Tk86에서 시스템 libjpeg 강제
# (기본 탐색 순서: pkg-config → TK86_JPEG_PREFIX/lib64·lib → Tcl/Tk prefix → 시스템)
make clean
TK86_SYSTEM_JPEG=1 TK86_PREFIX="$TK86_PREFIX" \
  /home/jtkim/localperl/bin/perl Makefile.PL CCFLAGS="-std=gnu11 -Wall"
make -j2
TK86_PREFIX="$TK86_PREFIX" DISPLAY=:0 make test

# 시스템 libjpeg 부재 환경을 재현하는 번들 폴백 강제
make clean
TK86_BUNDLED_JPEG=1 TK86_PREFIX="$TK86_PREFIX" \
  /home/jtkim/localperl/bin/perl Makefile.PL CCFLAGS="-std=gnu11 -Wall"
make -j2
TK86_PREFIX="$TK86_PREFIX" DISPLAY=:0 make test

# 독립 XS 왕복 프로브
cd ../Tk/tools/tk86-probe
TK86_PREFIX="$TK86_PREFIX" /home/jtkim/localperl/bin/perl Makefile.PL
make
TK86_PREFIX="$TK86_PREFIX" DISPLAY=:0 \
  /home/jtkim/localperl/bin/perl -Iblib/arch -Iblib/lib smoke.pl
```

프로브는 입력 스크립트를 `Tcl_EvalEx()`로 평가하고 결과를 실제 `Tcl_Obj`에서
Perl `SV`로 변환한다. Tcl 명령에서는 Perl CV를 `ClientData`로 보관해 콜백을
호출한다. Phase 2에서는 Tcl 리스트와 PNG 바이너리의 기본 왕복도 검증했다.

## 23. Tix·파생·지원 계층 기본 이식 완료

Tix 계열의 `TixGrid`·`ItemStyle`·`Pixmap`·`TixPixmap`, Tixish 계열의
`Tree`·`DirTree`·`Dirlist`·`DirTreeDialog`·`Balloon`·`NBFrame`, 레거시 복합
위젯 `Pane`·`TextList`·`Reindex*`·`Animation`, 파일 UI `FBox`·`FDialog`의 기본
모듈을 추가했다. 공통 지원 계층도 `After` 객체, `Wm`, `Trace`, `Region`,
`X11Font`, `Xrm`, `AddScrollbars`, `widgets`, `Callback`, `Ev`, `Menu::clone`으로
확장했다. 이어서 Tcl/Tk 8.6 고수준 계층으로 `Tk86::Tk`, `tk`·`wm`·`event`·
`option`·`grab`, ttk theme/style/element/layout, Canvas·Text 전체 주요 명령,
Photo get/copy/transparency/blank/redither, tk 대화상자 래퍼를 추가했다. FBox/FDialog 공개 UI·콜백 메서드 29개, FileSelect::FDialog, Menu::Cascade pack 호환,
TixGrid `GoState_*` 상태 머신 핸들러 54개·원본 옵션, Table/Pane/NoteBook geometry
호환 훅, DialogBox/Dialog/MsgBox 옵션·focus/grab·버튼 세부를 추가했다. 현재
Tk86 회귀는 8.6.18과 시스템 8.6.17에서 각각 **215개 프로그램·43664건 통과**, 8.6.0에서 Listbox `-justify` 미지원 3건을 skip한 **215개 프로그램·43661건 통과**한다. DESTDIR 스테이징 설치본만으로 Tk86과 기존 Tk를 각각 별도 프로세스로 실행하고, 같은 프로세스 혼용은 배타성 가드로 차단되는 것까지 확인했다.

7단계 P3 정리에서는 Widget 명시 생성자·Scrl* 메서드·`Construct`/`Delegates`/`DelegateFor`, Derived `Subconfigure`/helper 7개, MainWindow `CmdLine`·`InitBindings`·`WMSaveYourself`·`apply_command_line`, Tk.pm 공개 편의 API 32개, 나머지 지원 계층 호환 helper를 추가했다. 남은 P3는 `Tk_cmd` 22개 위젯, `form` 2개(Widget/LabFrame), `propertyRoot`, `Trace` 내부 3개뿐이다.

8단계 P3 잔여 구현에서는 22개 위젯 `Tk_cmd` 공통 팩토리, `place` 기반 `form` geometry manager(`formConfigure`/`Check`/`Forget`/`Grid`/`Info`/`Slaves`, `LabFrame` 위임), Xlib 기반 XS `property`/`propertyRoot`(format 8/16/32·ATOM·STRING, root·명시 window id), `Trace` `fetch`/`store`/`destroy` 호환 메서드를 추가했다. 모듈 및 Tk.pm 공개 API 기계적 잔여는 0개다.

9단계 Tix 코어·Tixish 패리티 보강에서는 HList 원본 옵션·`info item` component 판별·indicator `<Arm>`/`<Disarm>`/`<Activate>` 상태 머신·`-sizecmd`, Tree 기본 `IndicatorCmd`, TList 원본 옵션·disabled 상태·drag/drop 별칭, NBFrame 위젯/탭 옵션·스타일, Balloon arrow 이미지·pointer 배치·postcommand 위치/중단·statusbar textvariable·client OnDestroy detach, BrowseEntry `-colorstate`·`-buttontakefocus`·choices textvariable 보정, DirTree slash 경로 계층·`-image`·`-value` 별칭·`dircmd` 콜백을 보강했다.

10단계 업스트림 Tk 동작·반환형 패리티 보강에서는 원본 Tk 8.4 테스트 시나리오를 기준으로 `cget`/`configure`의 font/image 객체 반환, `Image` 문자열화, `pathname` 문자열 반환, `bindDump` 상세 형식, `after`/`afterIdle`/`afterCancel`의 bare delay·추가 인자·배열/객체 콜백(Widget afterIdle 포함), `ListVariable::EXTEND`, `Trace` 전체 삭제 semantics, `-cursor` 배열 반환, `wmTracing`, `Labelframe::CreateOptions`, `Optionmenu` configure 행, Checkbutton/Radiobutton 기본 Perl 변수·`{Value}`, 스크립트 기반 `appname`을 보강했다.
11단계 업스트림 Tk 생성 메서드·옵션·반환형 패리티 보강에서는 원본 `Tk::Methods`/`Tk::Submethods` 공개 alias를 Button·Canvas·Entry·Listbox·Text·Menu·Scale·Scrollbar·Spinbox·Panedwindow·HList·TList·TixGrid·Wm·Tk에 보강하고 `Submethods`가 기존 custom 메서드를 덮어쓰지 않도록 했다. Optionmenu `-variable` 스칼라 ref 공유와 배열 옵션 textvariable 분리·초기 값 보존, Menu PathName 문자열화와 `0+` refaddr identity·`-menu` Menu 객체 반환, Photo configure 5필드 행·단일 옵션 list/arrayref, Image/Photo `inuse`·`image`·`transparencyGet`/`Set`, Widget `exists`/`image`/`fontSubfonts`, Scrolled 소문자 Subwidget alias, Wm mixin unprefixed 메서드·protocol callback 정리, Tk clipboard/option/mwm helper, HList/TList `select`·`index`·delete variants·selectionClear 범위를 보강했다. 회귀 `t/stage11-compat.t` 454건을 추가했다.
12단계 컨텍스트별 Tcl 리스트·옵션 행 반환 패리티 보강에서는 XS `invoke_list_obj`와 Perl `invoke_list`/`list_result`로 Tcl list 객체를 scalar context arrayref·list context 목록·빈 목록 undef/empty semantics로 변환하고 `splitList`를 문자열·arrayref·다중 인자·undef 수용으로 확장했다. Widget `_invoke_parts`와 Entry·Listbox·Text·Canvas·Image dispatch를 list 반환 기반으로 전환하고 Widget/Canvas/Text/Listbox/Image/Menu/Panedwindow/Tix 계열의 목록·geometry·winfo·font·wm 조회와 단일 옵션 `configure`/`entryconfigure`/`pageconfigure`/`itemconfigure`/`tagConfigure` 5필드 행 반환을 list/arrayref 양쪽에서 통일했다. 파생 위젯 `_custom_option_row`도 `list_result`를 사용하도록 정리하고 회귀 `t/stage12-compat.t` 535건을 추가했다.
13단계 콜백 인자·Ev·XEvent·bindDump 패리티 보강에서는 Widget 옵션 callback wrapper가 Tcl command name을 제거하고 CODE·ARRAY·객체 메서드·`Tk86::Callback`을 Tk 8.4 규약대로 호출하도록 했다. Entry `-validatecommand`/`-invalidcommand`는 Tk 8.6 placeholder script로 5인자를 전달하며 Tk 8.4 type enum을 복원하고, Spinbox value/direction·Text dump 3인자·Listbox scroll·Scale·Menu callback 인자를 맞췄다. `Tk86::Ev`는 field·format·arrayref/multi-arg nested callback을 지원하고 bind script의 `%` 필드로 `Tk86::XEvent` 객체를 구성해 위젯 우선 인자와 `Ev` 치환·`$w->XEvent` 필드를 제공한다. `cget`/configure callback 행은 `Tk86::Callback` 객체로 반환하고 `bindDump`가 callback 인자와 Ev를 상세히 출력하며, `Text::dump -command`와 `_find_widget` 객체 경로도 정리했다. 회귀 `t/stage13-compat.t` 73건을 추가했다.
14단계 옵션 별칭·Tk 8.4 레거시/파생 옵션 노출 패리티 보강에서는 `Widget::configure` 전체 조회의 Tcl synonym 2필드 행을 정식 5필드 별칭 행으로 보존하고 `-bd`/`-bg`/`-fg`/`-vcmd`/`-invcmd` alias configure/cget/조회를 정규화했다. Entry/Spinbox의 `-vcmd`/`-invcmd` callback을 canonical validatecommand/invalidcommand로 연결하고 빈 기본값을 Tk 8.4(`undef`/`''`/`undef`)에 맞췄다. Frame/Labelframe foreground/fg와 전체 `-label*` 위임, Labelframe 레거시 label 자식, Toplevel/MainWindow `-title`·foreground/fg·Wm popup 옵션, Menu `-overanchor`/`-popanchor`/`-popover`, Canvas·ProgressBar `-activegroup`/`-tile`/`-disabledtile`을 추가했다. ColorSelect/ColorEditor/Pane/Table/Tiler/IconList/Adjuster/ErrorDialog/MsgBox/FileSelect 파생 옵션과 FileSelect 버튼·파일 레이블·listbox 위임·scrollbars·popup, HList/Dirlist exportselection/fg, TList fg를 보강하고 Pane/Table 등 단일 configure 조회를 정리했다. 회귀 `t/stage14-compat.t` 704건을 추가했다.
15단계 파생·복합 위젯 색상 옵션 전파·생성자 적용 패리티 보강에서는 `Tk86::Derived::ConfigDefault`에 Tk 8.4의 자동 background/foreground ConfigSpecs와 `ConfigAlias(-bg/-fg)` 규칙을 복원하고, 공통 색상 전파 계층으로 LabEntry·Pane·ColorSelect·FileSelect·BrowseEntry·IconList·ErrorDialog·ColorEditor·ColorDialog·Optionmenu·HList·TList·Dirlist의 생성자·런타임 배경/전경 옵션과 별칭을 직계 자식에 반영했다. Labelframe 생성자 foreground/fg 전달, LabEntry 라벨 색상, Pane 내부 위젯, FileSelect/FBox 목록, HList/TList/Dirlist 내부 Canvas/Listbox 배경을 정리하고 Frame/Tiler 등은 후속 자식에 자동 전파하지 않는 Tk 8.4 규칙을 유지했다. 회귀 `t/stage15-compat.t` 177건을 추가했다.
16단계 Optionmenu·Menu·ROText 옵션·메뉴·바인딩 패리티 보강에서는 Tk 8.4 Optionmenu 기본값(`-relief`/`-highlightthickness`/`-takefocus`/`-borderwidth`)과 생성자·런타임 `-font`의 자식 메뉴 전파, `Menu::entrycget`/`entryconfigure`의 `-menu` `Tk86::Menu` 객체 반환, ROText의 Search Replace 제거·Copy-only Edit 메뉴·Next/space·Prior/BackSpace 페이지 스크롤 재매핑·`<<Copy>>` 복사·KeyPress/Paste/Cut/Clear 차단, `Clipboard::clipboardOperations` 위젯/클래스 호출 형식을 구현했다. 회귀 `t/stage16-compat.t` 78건을 추가했다.
17단계 Text·Menubutton 클래스 바인딩·클립보드·메뉴 입력 패리티 보강에서는 `Tk86::Text`에 F1/F2/F3 컬럼 클립보드, ButtonRelease-2 PRIMARY 붙여넣기, Button-3 컨텍스트 메뉴, Destroy 태그 캐시 정리와 문자열 디스패처(`::tk86TextAction`)를 추가해 Perl callback 누수 없이 Text·TextUndo·TextEdit·ReindexedText에 적용하고 read-only 계열은 편집 바인딩을 제외했다. `ReindexedROText`는 ROText ClassInit을 상속하고 Text 태그 편의 메서드가 `tag`를 경유해 ReindexedText 인덱스 변환을 따르도록 했으며, Menubutton Return/Motion/좌표 이벤트와 `PostFirst`의 `Menu::FirstEntry` 위임, Optionmenu Return 게시, `Widget::XMouseWheelBind` Button-6/7 제거를 구현했다. 회귀 `t/stage17-compat.t` 57건을 추가했다.
18단계 Canvas·Entry·Spinbox 클래스 바인딩 패리티 보강에서는 `Canvas::ClassInit`이 `XYscrollBind`로 Up/Down/Left/Right/Prior/Next/Home/End·X11 휠 `<4>`/`<5>`·Shift-휠 `<Shift-4>`/`<Shift-5>` 스크롤을 클래스 태그에 설치하고 Canvas 생성 시 적용하도록 했다. `Entry::ClassInit`은 `<Escape>` selection clear를 등록하고, `Spinbox::ClassInit`은 Entry 바인딩을 상속하며 `<4>` buttonup·`<5>` buttondown invoke를 추가했다. 회귀 `t/stage18-compat.t` 48건을 추가했다.
19단계 ReindexedText 인덱스 변환·별칭 위임 패리티 보강에서는 ReindexedText의 tag/mark/dump/search CODE 인자 핸들러가 반환한 arrayref를 역참조해 인덱스 변환이 실제 적용되도록 수정하고, `Widget::_install_aliases`가 별칭 대상 메서드를 경유하도록 개선해 markSet·tagAdd·imageCreate·imageCget·dLineInfo·xviewMoveto·selectionRange 등 편의 별칭이 ReindexedText 변환과 일치하도록 했다. Text tagNextrange/tagPrevrange/tagNames도 tag 메서드를 경유하게 했다. 회귀 `t/stage19-compat.t` 28건을 추가했다.
20단계 MainWindow 초기 바인딩·Button/TextUndo/TextEdit 클래스 바인딩 패리티 보강에서는 `Tk86::MainWindow->new`가 Tk 8.4처럼 `InitBindings`를 자동 호출하도록 하고, `<Tab>`/`<<LeftTab>>` 포커스 이동·`<Alt-KeyPress>`/`<F10>` 메뉴 탐색과 `<<Cut>>`/`<<Copy>>`/`<<Paste>>`/`<<PasteSelection>>`/`<<Undo>>`/`<<Redo>>` 확장 키 매핑을 설치했다. 클래스 바인딩은 `::tk86MainWindowAction` 문자열 디스패처로 구성해 Perl callback 누수 없이 반복 호출에도 안전하게 동작한다. `Tk86::Button` ClassInit/new의 `<Return>` invoke와 `Tk86::TextUndo`/`Tk86::TextEdit`의 `<<Undo>>`/`<<Redo>>`·F5~F8 `::tk86TextAction` 클래스 바인딩을 보강했다. 회귀 `t/stage20-compat.t` 59건을 추가했다.
21단계 HList·TList 키보드/마우스/휠·선택/앵커 패리티 보강에서는 HList 내부 Canvas에 Shift/Control 클릭·Control release/motion·Double release no-op·B1-Leave/Enter AutoScan·Home/End·MouseWheel·space/Return(`KeyboardBrowse`/`KeyboardActivate`) 바인딩을 추가하고 ButtonPress/Motion/Release/Double을 공개 메서드 경유로 통일했다. HList/TList의 `selection set`이 anchor를 덮어쓰지 않게 하고 Control 클릭은 anchor를 보존하며 anchor 없는 Shift 클릭은 클릭 항목을 anchor로 선택하게 했다. TList 내부 Listbox에 `Tk86::TList::Listbox` bindtag와 `::tk86TListAction` 문자열 디스패처를 추가해 Shift/Control 클릭을 네이티브 Listbox 클래스보다 먼저 처리하고 `break`로 이중 토글을 막았으며, Left/Right·space·Return·Control release/motion·B1-Enter 바인딩과 KeyboardBrowse/KeyboardActivate의 anchor 선택·browsecmd/command 호출·disabled 차단·listbox active 동기화·image 모드 HList anchor 보존을 보강했다. 회귀 `t/stage21-compat.t` 74건을 추가하고 `t/tix-behavior.t`의 TList 선택/앵커 기대값을 Tk 8.4 의미로 갱신했다.
22단계 TixGrid 공개 이벤트 바인딩·상태 전이 패리티 보강에서는 TixGrid 내부 Canvas 이벤트를 Tk 8.4 `TixGrid::ClassInit` 공개 메서드(`Button_1`, `Shift_Button_1`, `Control_Button_1`, `ButtonRelease_1`, `Button_Motion`, `Control_Button_Motion`, `Double_1`, `Button_Leave`, `B1_Enter`, `Control_Button_Leave`, `Control_B1_Enter`, `DirKey`, `Space`, `Return`) 경유로 연결하고 Shift/Control 클릭, Control-B1-Motion, B1-Leave/Enter·Control-B1-Leave/Enter AutoScan 바인딩을 추가했다. 키보드 Space/Return/DirKey가 cursor보다 anchor를 우선하는 `_keyboard_active_cell`을 사용하도록 맞춰 Tk 8.4 state machine의 active anchor 규칙과 일치시키고, disabled 상태에서 클릭·키보드 동작을 차단하며 Canvas 상속 Prior/Next·휠 스크롤을 검증했다. 회귀 `t/stage22-compat.t` 68건을 추가했다.
23단계 NoteBook configure 반환형·NBFrame 옵션 위임·기본값 패리티 보강에서는 `Tk86::NoteBook`의 인자 없는 `configure`가 list context에서도 단일 arrayref를 반환하던 문제를 수정하고, Tk 8.4 NoteBook/NBFrame 기본값(`-borderwidth 2`·`-relief raised`·`-takefocus 1`·`-ipadx/-ipady 0`·`-backpagecolor #d9d9d9`·`-disabledforeground #a3a3a3`·`-focuscolor Black`·`-font TkDefaultFont`·`-inactivebackground #c3c3c3`·`-slave 1`·`-tabpadx 6`·`-tabpady 5`)을 정렬했다. NoteBook에 `-backpagecolor`·`-disabledforeground`·`-focuscolor`·`-font`·`-inactivebackground`·`-slave`·`-tabpadx`·`-tabpady`를 노출해 body와 기존·신규 탭에 전파하고 configure/cget/기본값 행을 보강했으며 NBFrame 기본 색상·폰트·takefocus도 정렬했다. 회귀 `t/stage23-compat.t` 119건을 추가했다.
24단계 IconList 기본 옵션·캔버스 bindtags·이벤트 바인딩 패리티 보강에서는 Tk 8.4 기본값(`-browsecmd`/`-command`/`-font`/`-foreground` undef, `-multiple 0`, `-selectmode browse`, `-selectbackground #a0a0ff`, `-itemwidth`/`-itemheight` undef, `-autocenter 0`, `-anchor w`)을 적용하고 `-foreground` 기본값 조회를 정렬했다. 내부 Canvas bindtags를 `[canvas, toplevel, all]`로 설정해 표준 Canvas 클래스 바인딩을 제거하고 Control/Shift-B1-Motion·Control/Shift-Double-ButtonRelease-1·Control/Alt/Meta-KeyPress no-op, Double-ButtonRelease-1 Double1, B1-Leave Leave1, B1-Enter CancelRepeat, Return ReturnKey, Button-2/B2-Motion scan, Home/End xview moveto 바인딩을 추가했다. `CancelRepeat`가 drag AutoScan을 취소하도록 보강하고 드래그·다중 선택·키보드 탐색·prefix 검색 이벤트를 검증했다. 회귀 `t/stage24-compat.t` 80건을 추가했다.
25단계 Balloon 옵션 메타데이터·전역 바인딩·상태/수명 패리티 보강에서는 Tk 8.4 ConfigSpecs 기본값 15개(`-installcolormap 0`, `-initwait 350`, `-state both`, `-statusbar undef`, `-statusmsg ''`, `-balloonmsg ''`, `-balloonposition widget`, 콜백 undef, `-background #C0C080`, `-foreground undef`, `-font` Helvetica 패턴, `-borderwidth 1`, `-numscreens 1`)를 적용하고 `configure` 5필드 행의 DB/class/default 메타데이터와 목록 행 값을 정렬했다. `-background`/`-foreground`/`-font`를 메시지·포인터 라벨에 전파하고 `-borderwidth`를 네이티브 toplevel에 반영하며 컨테이너 배경은 black으로 유지한다. `ClassInit`이 `all` 태그에 `<Motion>`/`<Leave>`(`%X`,`%Y`,`%s`)·`<Button>`/`<ButtonRelease>` 전역 바인딩을 설치하고 생성 시 호출하며, `clients`/`client`/`delay`/`location`/`subclient`/`popped`/`buttonDown`/`menu_index`/`canvas_tag`/`current_screen` 상태 필드와 기존 `_clients`/`_client`/`_after`/`_popped`/`_shown`/`_button_up` 호환 필드를 함께 유지했다. `attach`의 `-msg` 존재 기반 보완과 `GetOption` 존재 기반 조회, 전역/인스턴스 `Motion`의 balloon 자신 무시·`-state none`·`motioncommand`·ButtonRelease 억제·over-widget 탐색, `Popup`/`show`의 스칼라 ref 역참조·빈 메시지 차단·잘못된 `-balloonposition` 오류·postcommand 위치·화면 경계 슬라이드 시 `img_no`·`numscreens` 구간 보정을 구현했다. `Deactivate`의 `cancelcommand` false 시 중단과 성공 시 withdraw·상태바 정리·popped/menu_index/canvas_tag 초기화, `Subclient` 변경 시 Deactivate, `Verify`의 비대상 조기 반환, `SwitchToClient`의 반복 `Verify` 타이머와 취소, `grabBad`·`_destroyed` 이미지/타이머 정리를 보강했다. 회귀 `t/stage25-compat.t` 156건을 추가했다.
26단계 ProgressBar Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티 보강에서는 Tk 8.4 ConfigSpecs 기본값(`-width 0`, `-length 0`, `-from 0`, `-to 100`, `-blocks 10`, `-padx/-pady 0`, `-gap 1`, `-colors undef`, `-relief sunken`, `-anchor w`, `-resolution 1.0`, `-highlightthickness 0`, `-troughcolor grey55`, `-foreground Black`, `-borderwidth 0`)을 적용하고 `configure` 5필드 행의 DB/class/default 메타데이터와 목록 행 값을 정렬했다. 0 크기 자동 계산 시 값 범위 기반 길이와 기본 두께를 유지하고 미설정 `-value`가 `-from`을 따라가도록 했다. `ClassInit`이 `Tk86::Canvas::ClassInit`을 통해 `XYscrollBind`를 `Tk86::ProgressBar` 클래스 태그에 설치하고 `<Configure>`를 `_layoutRequest(1)`에 연결하며 생성 시 호출하도록 했다. `-highlightthickness`/`-borderwidth` 변경 시 기하 재계산·재그리기와 `-fg`/`-foreground` 별칭 동기화, 기본 `Black`/색상 구간 채움을 검증했다. 회귀 `t/stage26-compat.t` 149건을 추가했다.
27단계 Table Tk 8.4 기본값·ClassInit·스크롤바 배치 패리티 보강에서는 Tk 8.4 ConfigSpecs 기본값(`-rows 10`, `-columns 10`, `-scrollbars nw`, `-fixedrows 0`, `-fixedcolumns 0`, `-takefocus 1`, `-highlightthickness 2`, 확장 `-lazycells 0`)을 적용하고 `-takefocus`/`-highlightthickness`를 네이티브 Frame에도 반영했다. `configure` 5필드 행의 DB/class/default(`rows`/`Rows`·`fixedRows`/`FixedRows`·`fixedColumn`/`FixedColumns`·`takeFocus`/`TakeFocus`·`highlightThickness`/`HighlightThickness`·`scrollbars`/`Scrollbars`·`lazycells`/`Lazycells`)와 목록 행 값을 정렬했다. `ClassInit`이 `<Configure>`를 `QueueLayout(_ConfigEvent)`에, `<FocusIn>`을 no-op에 연결하고 `XYscrollBind`로 클래스 태그 키·휠 스크롤을 설치하며 생성 시 호출하도록 했다. `-scrollbars` 변경 시 기존 x/y 스크롤바를 n/s·e/w 방향에 맞춰 top/bottom·left/right로 재배치하도록 보강했다. 회귀 `t/stage27-compat.t` 106건을 추가했다.
28단계 Pane·Tiler Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티 보강에서는 `Tk86::Pane`에 Tk 8.4 기본값(`-sticky undef`, `-gridded undef`, `-xscrollcommand/-yscrollcommand undef`, `-scrollbars se`, `-autohidetime 0`)과 `configure` DB/class/default 행(`sticky`/`Sticky`·`gridded`/`Gridded`·`xScrollCommand`/`XScrollCommand`·`yScrollCommand`/`YScrollCommand`·`scrollbars`/`Scrollbars`·`autoHideTime`/`AutoHideTime`)을 정렬하고 생성자에서 사용자 옵션을 추출하도록 했다. `ClassInit`이 `<Configure>`를 `QueueLayout(4)`에, `<FocusIn>`을 no-op에 연결하며 생성 시 호출하고 `-sticky undef` 재설정 시 inner frame을 중앙 정렬하도록 했다. `Tk86::Tiler`에 Tk 8.4 기본값(`-rows 10`, `-columns 5`, `-takefocus 1`, `-highlightthickness 2`, `-yscrollcommand undef`, `-propagate 1`)을 적용하고 `-takefocus`/`-highlightthickness`를 네이티브 Frame에 동기화하며 `configure` DB/class/default 행과 생성자 옵션 추출을 보강했다. `ClassInit`은 Configure/FocusIn에 더해 `YscrollBind`로 Up/Down/Prior/Next·`<4>`/`<5>` 클래스 바인딩을 설치한다. 회귀 `t/stage28-compat.t` 127건을 추가했다.
29단계 Adjuster Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티 보강에서는 Tk 8.4 ConfigSpecs 기본값(`-widget` 부모 위젯, `-side top`, `-delay 1`, `-restore 1`, `-foreground black`, `-background #d9d9d9`)과 `configure` 5필드 행의 DB/class/default(`widget`/`Widget`·`side`/`Side`·`delay`/`Delay`·`restore`/`Restore`·`background`/`Background`·`foreground`/`Foreground`)를 정렬했다. `ClassInit`이 `<Configure>`→`SizeChange`, `<Unmap>`→`Restore`, `<Map>`→`Mapped`를 클래스 바인딩하고 생성 시 호출하도록 했다. `configure`/`cget`에서 `-widget`/`-side`/`-delay`/`-restore`를 실제 상태와 동기화하고, `-background`를 separator/button에, `-foreground`/`-fg`를 드래그 가이드 선에 전파하도록 보강했다. 회귀 `t/stage29-compat.t` 77건을 추가했다.
30단계 Dirlist·DirTree Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::Dirlist`에 Tk 8.4 `-directory` 기본값 `.`과 `configure` DB/class/default(`directory`/`Directory`·`sort`/`Sort`·`showsymlinks`/`Showsymlinks`·`lazyload`/`Lazyload`·`batchsize`/`Batchsize`)를 정렬하고 `_options{-directory}`를 현재 디렉터리와 동기화해 단일·전체 configure 행이 기본값과 현재값을 노출하도록 했다. `Tk86::DirTree`에 Tk 8.4 기본값(`-directory .`, `-value` 별칭, `-showhidden 0`, `-dircmd undef`, `-image folder`)과 `configure` DB/class/default(`dirCmd`/`DirCmd`·`directory`/`Directory`·`-value`→`-directory`·`showHidden`/`ShowHidden`·`image`/`Image`·`sort`/`Sort`·`showsymlinks`/`Showsymlinks`)를 정렬하고 `configure -dircmd undef`로 콜백을 해제하도록 했다. `size`/`date` 정렬의 undef 비교 경고도 정리했다. 회귀 `t/stage30-compat.t` 106건을 추가했다.
31단계 BrowseEntry Tk 8.4 기본값·옵션 메타데이터·bindtags 패리티 보강에서는 `Tk86::BrowseEntry`에 Tk 8.4 ConfigSpecs 기본값(`-autolimitheight 0`, `-state normal`, `-buttontakefocus 1`, `-colorstate undef` 등)과 `configure` 5필드 행의 DB/class/default(`font`/`Font`·`listWidth`/`ListWidth`·`listHeight`/`ListHeight`·`listCmd`/`ListCmd`·`autoListWidth`/`AutoListWidth`·`autoLimitHeight`/`AutoLimitHeight`·`browseCmd`/`BrowseCmd`·`browse2Cmd`/`Browse2Cmd`·`choices`/`Choices`·`state`/`State`·`arrowImage`/`ArrowImage`·`textvariable`/`Variable`·`colorState`/`ColorState`·`buttonTakefocus`/`ButtonTakefocus`·`style`/`Style`·`labelFont`/`labelForeground`/`labelBackground`)을 정렬하고 `-command`/`-options` 별칭 행을 보강했다. `SetBindings`가 bindtags를 `[widget path, Tk86::BrowseEntry, toplevel, all]`로 설정하도록 맞췄다. 회귀 `t/stage31-compat.t` 145건을 추가했다.
32단계 ColorSelect·ColorEditor Tk 8.4 기본값·옵션 메타데이터·기본 위젯 대상 패리티 보강에서는 `Tk86::ColorSelect`에 `configure` 5필드 DB/class/default(`-color`/`-initialcolor`→`background`/`Background`/`#d9d9d9`, `-color_space`→`color_space`/`ColorSpace`/`hsb`, `-palette`→`palette`/`Palette`/undef, `-selectmode`→`selectmode`/`Selectmode`/undef)를 정렬하고 palette/color/color_space 별칭 왕복을 검증했다. `Tk86::ColorEditor`에 `color`/`initialcolor`/`color_space`/`highlight`/`widgets`/`command`/`title`/`displayStatus`/`cursor` 메타데이터 행을 보강하고 기본 `-widgets`를 부모 `Descendants`, 기본 `-cursor`를 `left_ptr`로 맞췄다. 회귀 `t/stage32-compat.t` 147건을 추가했다.
33단계 DialogBox·MsgBox·ErrorDialog Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::DialogBox`에 `configure` 5필드 DB/class/default(`title`/`Title`/`Dialog`·`buttons`/`Buttons`·`default_button`/`Default_button`/`OK`·`cancel_button`/`Cancel_button`·`command`/`Command`·`showCommand`/`ShowCommand`·`focus`/`Focus`·`foreground`/`Foreground`/`black`·`background`/`Background`/undef)를 정렬했다. `Tk86::MsgBox`에 `message`/`detail`/`title`/`default`/`icon`/`type`/`separator`/`justify`/`wraplength` 메타데이터 행과 Tk 8.4 기본값을 정렬하고, `Tk86::ErrorDialog`에 `cleanupcode`/`appendtraceback`/`title` 메타데이터 행과 `configure -cleanupcode undef` 해제를 보강했다. 회귀 `t/stage33-compat.t` 194건을 추가했다.
34단계 Scrolled·AddScrollbars Tk 8.4 기본값·옵션 메타데이터·대상 위젯 위임 패리티 보강에서는 `Tk86::Scrolled`에 `configure` 5필드 DB/class/default(`-scrollbars`→`scrollbars`/`Scrollbars`/`sw` 현재 `se`, `-autohidetime`→`autoHideTime`/`AutoHideTime`/0, `-background`/`-foreground`/`-fg`→대상 위젯 행)를 정렬하고, 단일·전체 `configure`가 내부 Text/Listbox 등 대상 위젯의 옵션 행(`-width`/`-height`/`-background`/`-foreground`)을 위임하도록 보강했다. `Tk86::Frame`의 `AddScrollbars`는 초기 배치를 `_scrollbars_default`로 보존해 `-scrollbars` 행 default/current를 정확히 노출하고 배치 변경 시 current가 따라가도록 했다. 회귀 `t/stage34-compat.t` 96건을 추가했다.
35단계 FileSelect·FBox Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::FileSelect`에 `configure` 5필드 DB/class/default(`-width`/`Width`/14·`-height`/`Height`/14·`-directory`/`Directory`/`.`·`-initialdir`→`-directory` 별칭·`-filelabel`/`fileLabel`/`FileLabel`/`File`·`-initialfile`/`''`·`-filelistlabel`/`Files`·`-filter`/`Filter`/undef·`-defaultextension`/`Defaultextension`/undef·`-regexp`/`Regexp`/undef·`-dirlistlabel`/`Directories`·`-dirlabel`/`Directory`·`-accept`/`Accept`/undef·`-command`/`Command`/undef·`-transient`/`Transient`/1·`-verify`/`Verify`/`['!-d']`·`-create`/`Create`/0·`-acceptlabel`/`-cancellabel`/`-resetlabel`/`-homelabel` 기본값·`-scrollbars`/`Scrollbars`/`se`·`-filetypes`/undef·`-selectmode`/`selectMode`/`SelectMode`/`browse`·`-multiple`/0·`-confirmoverwrite`/0·`-directoryonly`/0·`-typevariable`/undef·`-title`/`FileSelect`)를 정렬하고, `-width`/`-height` 생성자·configure 값을 파일·디렉터리 목록 Listbox에 전달하도록 보강했다. `Tk86::FBox`는 `-title`→`title`/`Title`/`Open` 행과 `-type`/`Type`/`open`·`-force`/`Force`/0·`-sortcmd`/`Sortcmd`/undef 행 및 type별 현재 title(`Open`/`Save As`/`Choose Directory`)을 제공한다. 회귀 `t/stage35-compat.t` 254건을 추가했다.
36단계 ColorDialog·FloatEntry·LabEntry·LabFrame·LabRadiobutton Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::ColorDialog`에 `configure` 5필드 DB/class/default(`-color`/`-initialcolor`→`background`/`Background`/`#d9d9d9`, `-color_space`→`color_space`/`ColorSpace`/`hsb`, `-title`→`undef`/`undef`/`ColorDialog`)와 기본 title `ColorDialog`를 정렬하고 ColorSelect 위임을 유지했다. `Tk86::FloatEntry`는 `-value`/`Value`/undef·`-command`/`Command`/undef·`-highlightthickness`/`HighlightThickness`/0 행을 정렬했다. `Tk86::LabEntry`는 `-label`/`-labelPack`/`-labelVariable` METHOD 행 DB/class/default undef, `labelPack` packInfo 조회, Frame 메타데이터 위임(`-foreground`/`-fg`/`-scrollbars`)을 보강했다. `Tk86::LabFrame`은 `-labelside`→`labelSide`/`LabelSide`/`acrosstop`, `-borderwidth`→`borderWidth`/`Border`/2, `-relief`→`relief`/`Relief`/`groove`, `-background` default undef, `-labelVariable` METHOD 행을 정렬하고 단일·전체 configure 행을 맞췄다. `Tk86::LabRadiobutton`은 `-radiobuttons`/`-variable`/`-value` 행 DB/class undef와 기본 scalar ref·마지막 라벨 default를 정렬하고 기본/명시 variable 및 configure `-value` 추적을 보강했다. 회귀 `t/stage36-compat.t` 384건을 추가했다.
37단계 NoteBook·NBFrame Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::NoteBook`에 `configure` 5필드 DB/class/default(`-ipadx`/`ipadX`/`Pad`/0·`-ipady`/`ipadY`/`Pad`/0·`-takefocus`/`takeFocus`/`TakeFocus`/0·`-dynamicgeometry`/`dynamicGeometry`/`DynamicGeometry`/0·`-backpagecolor`/`backPageColor`/`BackPageColor`/`#d9d9d9`·`-disabledforeground`/`disabledForeground`/`DisabledForeground`/`#a3a3a3`·`-focuscolor`/`focusColor`/`FocusColor`/`Black`·`-font`/`font`/`Font`/`TkDefaultFont`·`-inactivebackground`/`inactiveBackground`/`Background`/`#c3c3c3`·`-slave`/`slave`/`Slave`/1·`-tabpadx`/`tabPadX`/`Pad`/6·`-tabpady`/`tabPadY`/`Pad`/5·`-borderwidth`/`borderWidth`/`BorderWidth`/2·`-relief`/`relief`/`Relief`/`sunken`·`-foreground`/`foreground`/`Foreground`/`#000000`)를 정렬하고 `-borderwidth`/`-relief`를 노출해 단일·전체 configure 행을 맞췄다. `Tk86::NBFrame`은 Tk 8.4 기본값(`-borderwidth 2`·`-relief sunken`)과 `configure` 5필드 DB/class/default(`backPageColor`/`BackPageColor`/`#d9d9d9`·`disabledForeground`/`DisabledForeground`/`#a3a3a3`·`focusColor`/`FocusColor`/`Black`·`foreground`/`Foreground`/`Black`·`inactiveBackground`/`Background`/`#c3c3c3`·`takeFocus`/`TakeFocus`/1·`tabPadX`/`Pad`/6·`tabPadY`/`Pad`/5·`borderWidth`/`BorderWidth`/2·`relief`/`Relief`/`sunken`·`font`/`Font`/`TkDefaultFont`·`slave`/`Slave`/1) 및 Tk86 확장 `gap`/`Gap`/1·`underline`/`Underline`/undef·`dynamiclayout`/`Dynamiclayout`/0·`tabscroll`/`Tabscroll`/0 행을 정렬했다. 회귀 `t/stage37-compat.t` 608건을 추가했다.
38단계 Optionmenu Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::Optionmenu`에 `configure` 5필드 DB/class/default(`-command`/`-options`/`-variable`→undef/undef/undef·`-textvariable`→`textVariable`/`Variable`/`''`·`-font`→undef/undef/undef·`-foreground`→undef/undef/undef·`-takefocus`→`takefocus`/`Takefocus`/1·`-highlightthickness`→`highlightThickness`/`HighlightThickness`/1·`-relief`→`relief`/`Relief`/`raised`·`-borderwidth`→`borderWidth`/`BorderWidth`/2)를 정렬하고 `-bd` 단일 조회가 canonical `-borderwidth` 행(기본 2/현재값)을 반환하도록 했다. 전체 configure 행의 5필드·고유성·현재값 갱신을 검증했고 `-font`는 Font 객체 반환을 유지하도록 커스텀 등록에서 제외했다. 회귀 `t/stage38-compat.t` 251건을 추가했다.
39단계 Tree Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::Tree`에 `configure` 5필드 DB/class/default(`-ignoreinvoke`→`ignoreInvoke`/`IgnoreInvoke`/0·`-opencmd`→`openCmd`/`OpenCmd`/`OpenCmd`·`-indicatorcmd`→`indicatorCmd`/`IndicatorCmd`/`IndicatorCmd`·`-closecmd`→`closeCmd`/`CloseCmd`/`CloseCmd`·`-indicator`/`Indicator`/1·`-indent`/`Indent`/20·`-width`/`Width`/20·`-height`/`Height`/10·`-itemtype`/`Itemtype`/`imagetext`·`-foreground`→undef/undef/undef·`-separator`/`Separator`/`.`·`-browsecmd`→`browseCmd`/`BrowseCmd`/`''`·`-command`/`Command`/`''`·`-openwait` extension 0)를 정렬하고 기본 `-opencmd`/`-closecmd`/`-indicatorcmd` 문자열과 Tk 8.4 `-width 20`·`-height 10`·`-itemtype imagetext` 기본값을 적용했다. `Tk86::HList::_call_callback`이 문자열 메서드 콜백을 처리하도록 보강하고 Tree의 기본 OpenCmd/CloseCmd 중복 호출을 방지했으며, 전체 configure 행 5필드·고유성·현재값 갱신을 검증했다. 회귀 `t/stage39-compat.t` 310건을 추가했다.
40단계 TextList·ReindexedText Tk 8.4 기본값·옵션 메타데이터·configure 위임 패리티 보강에서는 `Tk86::ReindexedText::configure`가 단일 네이티브 옵션을 `SUPER::configure`로 위임하도록 수정해 ReindexedText/ReindexedROText/TextList 계열의 `configure('-state')`·`configure('-width')` 등 오류를 해소했다. `Tk86::TextList`는 Tk 8.4 기본값(`-selectmode browse`·`-takefocus 1`·`-spacing3 3`·`-insertwidth 0`·`-borderwidth 2`·`-background '#d9d9d9'`)과 `configure` 5필드 DB/class/default(`selectMode`/`SelectMode`/browse·`takeFocus`/`TakeFocus`/1·`spacing3` undef/3·`insertwidth` undef/0·`borderWidth`/`BorderWidth`/2·`background` undef·`foreground` undef·`selectBackground`/`Foreground`/`#c3c3c3`·`selectForeground`/`Background`/`#000000`·`highlightThickness`/`HighlightThickness`/1·`exportSelection`/`ExportSelection`/1·`state`/`State`/normal·`width`/`Width`/80·`height`/`Height`/24) 행을 정렬하고 전체 configure 행 5필드·고유성·현재값 갱신을 검증했다. 회귀 `t/stage40-compat.t` 374건을 추가했다.
41단계 HList Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::HList` 기본값을 Tk 8.4(`-indent 10`·`-indicator 0`·`-selectbackground '#ececec'`·`-selectforeground Black`·`-width 20`·`-height 10`·`-gap 5`·`-padx/-pady 2`·`-selectborderwidth 1`·`-wideselection 1`·`-foreground Black`)로 정렬하고 `configure` 5필드 DB/class/default(`separator`/`Separator`/`.`·`indent`/`Indent`/10·`indicator`/`Indicator`/0·`selectMode`/`SelectMode`/browse·`selectBackground`/`Foreground`/`#ececec`·`selectForeground`/`Background`/`Black`·`header`/`Header`/0·`itemType`/`ItemType`/text·`width`/`Width`/20·`height`/`Height`/10·`columns`/`Columns`/1·`browseCmd`/`BrowseCmd`/`''`·`command`/`Command`/`''`·`dragCmd`/`DragCmd`/`''`·`dropCmd`/`DropCmd`/`''`·`drawBranch`/`DrawBranch`/true·`gap`/`Gap`/5·`padX`/`padY`/`Pad`/2·`selectBorderWidth`/`BorderWidth`/1·`sizeCmd`/`SizeCmd`/`''`·`wideSelection`/`WideSelection`/true·`indicatorCmd`/`IndicatorCmd`/`''`·`exportSelection`/`ExportSelection`/0·`foreground`/`Foreground`/Black·`xScrollCommand`/`yScrollCommand`/`ScrollCommand`/`''`·`ignoreInvoke`/`IgnoreInvoke`/0·`openCmd`/`OpenCmd`/undef·`closeCmd`/`CloseCmd`/undef) 행을 정렬하고 `-ignoreinvoke`/`-opencmd`/`-closecmd` 단일 configure 오류를 등록으로 해소했다. `Tk86::Tree`는 HList 변경 위에서 Tk 8.4 Tree 기본값 `-indicator 1`·`-indent 20`을 유지하도록 보강했다. 회귀 `t/stage41-compat.t` 632건을 추가했다.
42단계 TList Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::TList` 기본값을 Tk 8.4(`-selectbackground '#ececec'`·`-selectforeground Black`·`-foreground Black`·`-height 10`·`-width 20`·`-selectborderwidth 1`·`-padx/-pady 2`)로 정렬하고 `configure` 5필드 DB/class/default(`selectMode`/`SelectMode`/browse·`selectBackground`/`Foreground`/`#ececec`·`selectForeground`/`Background`/`Black`·`foreground`/`Foreground`/`Black`·`height`/`Height`/10·`width`/`Width`/20·`itemType`/`ItemType`/text(현재 imagetext)·`separator`/`Separator`/`.`·`indent`/`Indent`/2·`indicator`/`Indicator`/1·`browseCmd`/`BrowseCmd`/`''`·`command`/`Command`/`''`·`orient`/`Orient`/vertical·`state` undef/normal·`selectBorderWidth`/`BorderWidth`/1·`padX`/`padY`/`Pad`/2·`sizeCmd`/`SizeCmd`/`''`·`data`/`Data`/undef·`xScrollCommand`/`yScrollCommand`/`ScrollCommand`/`''`) 행을 정렬하고 x/y scrollcommand 기본 cget을 undef로 맞추며 생성자에서 selectborderwidth·padx/pady·itemtype를 내부 Listbox/HList에 전달하도록 보강했다. 텍스트/이미지 모드 전체 configure 행 5필드·고유성·현재값 갱신을 검증하고, Tk 버전별 Listbox 행 높이 차이에 견고하도록 `tlist.t` 좌표 계산을 실제 bbox 기반으로 정리했다. 회귀 `t/stage42-compat.t` 540건을 추가했다.
43단계 Menu Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::Menu` 기본값을 Tk 8.4(`-borderwidth 2`·`-selectcolor '#b03060'`)로 정렬하고 `configure` 5필드 DB/class/default(`-borderwidth`→`borderWidth`/`BorderWidth`/2·`-selectcolor`→`selectColor`/`Background`/`#b03060`·`-foreground`→`foreground`/undef/undef, 현재값 `#000000`) 행과 `-bd` 단일 조회의 canonical `-borderwidth` 행 반환을 보강했다. `-bd` 생성자 별칭은 기본값 덮어쓰기 없이 보존하고 `-activebackground #ececec`·`-activeforeground #000000`·`-background #d9d9d9`·`-disabledforeground #a3a3a3`·`-relief raised`·`-takefocus 0`·`-tearoff 1`·`-type normal`·`-cursor arrow`·`-font TkMenuFont` 등 Tk 8.4 기본값·메타데이터와 전체 configure 행 5필드·고유성·현재값 갱신을 검증했다. 회귀 `t/stage43-compat.t` 310건을 추가했다.
44단계 TixGrid Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::TixGrid` 기본값을 Tk 8.4(`-selectunit row`·`-selectmode single`·`-selectbackground '#ececec'`·`-selectforeground Black`·`-selectborderwidth 1`·`-state normal`·`-font 'Helvetica -12 bold'`·`-foreground Black`·`-background '#d9d9d9'`·`-height 10`·`-width 4`·`-leftmargin 1`·`-topmargin 1`·`-itemtype text`·`-floatingcols/-floatingrows 0`·`-borderwidth 2`·`-relief sunken`·`-padx/-pady 2`·`-highlightthickness 2`·`-highlightbackground '#d9d9d9'`·`-highlightcolor Black`·`-takefocus 1`·`-cursor undef` 등)로 정렬하고 `configure` 5필드 DB/class/default(`selectUnit`/`SelectUnit`/row·`selectMode`/`SelectMode`/single·`selectBackground`/`Foreground`/`#ececec`·`selectForeground`/`Background`/`Black`·`selectBorderWidth`/`BorderWidth`/1·`font`/`Font`/Helvetica -12 bold(현재 Font 객체)·`foreground`/`Foreground`/`Black`·`background`/`Background`/`#d9d9d9`·`height`/`Height`/10·`width`/`Width`/4·`leftMargin`/`LeftMargin`/1·`topMargin`/`TopMargin`/1·`browseCmd`/`BrowseCmd`/`''`·`command`/`Command`/`''`·`itemType`/`ItemType`/text·`floatingCols`/`FloatingCols`/0·`floatingRows`/`FloatingRows`/0·`sizeCmd`/`SizeCmd`/`''`·`editNotifyCmd`/`EditNotifyCmd`/`''`·`editDoneCmd`/`EditDoneCmd`/`''`·`formatCmd`/`FormatCmd`/`''`·`state` undef/normal·`padX`/`padY`/`Pad`/2·`relief`/`Relief`/sunken·`highlightThickness`/`HighlightThickness`/2·`highlightColor`/`HighlightColor`/Black·`highlightBackground`/`HighlightBackground`/`#d9d9d9`·`takeFocus`/`TakeFocus`/1·`cursor`/`Cursor`/`''`(현재 undef)·`xScrollCommand`/`yScrollCommand`/`ScrollCommand`/`''`) 행을 정렬하고 `-bd`/`-bg`/`-format` canonical 조회와 5필드 별칭 행을 보강했다. Tk86 확장 옵션(`gridded`/`bordercolor`/`dragCmd`/`dragCommand`/`dropCmd`/`dropCommand`/`editStartCmd`/`editClass`/`xdndCommand`/`xdndExport`) 메타데이터와 `-xscrollcommand`/`-yscrollcommand` 콜백 호출, `-font` Tk86::Font 객체 반환, `-width`/`-height` configure의 canvas 반영을 검증하고 전체 configure 행 5필드·고유성·현재값 갱신을 검증했다. 회귀 `t/stage44-compat.t` 862건을 추가했다.
45단계 ItemStyle Tk 8.4 타입별 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::ItemStyle`을 Tk 8.4 `text`/`image`/`imagetext`/`window` 디스플레이 타입별 기본값과 `configure` 5필드 DB/class/default 행으로 정리했다. `text`는 `anchor`/`Anchor`/w·`font`/`Font`/Helvetica -12 bold(현재 Tk86::Font)·`justify`/`Justyfy`/left·`padX`/`padY`/`Pad`/2·`wrapLength`/`WrapLength`/0·`background`/`Background`/`#d9d9d9`·`foreground`/`Foreground`/`Black`·`activeBackground`/`ActiveBackground`/`#ececec`·`activeForeground`/`ActiveForeground`/`Black`·`selectBackground`/`SelectBackground`/`#c3c3c3`·`selectForeground`/`SelectForeground`/`Black`·`disabledBackground`/`DisabledBackground`/`#a3a3a3`·`disabledForeground`/`DisabledForeground`/`Black`, `image`는 `anchor`/`padX`/`padY`/0과 색상 기본값, `imagetext`는 `font`·`gap`/`Gap`/4·`justify`·`padX`/`padY`/2·`textAnchor`/`TextAnchor`/e·`wrapLength`/0과 색상 기본값, `window`는 `anchor`/w·`padX`/`padY`/0만 노출하고 타입별 미지원 옵션은 unknown option으로 거부한다. `-bg`/`-fg` 별칭의 5필드 행과 canonical `-background`/`-foreground` 단일 조회를 보강하고 `-refwindow`/`-stylename` 생성자 전용 옵션 처리, Font 객체 반환, `configure()` scalar/list context, 타입별 전체 행 5필드·고유성·현재값 갱신, HList style 기본값/오버라이드, delete 수명을 검증했다. 회귀 `t/stage45-compat.t` 886건을 추가했다.
46단계 Dialog Tk 8.4 기본값·옵션 메타데이터·라벨 위임 패리티 보강에서는 `Tk86::Dialog` 기본값을 Tk 8.4(`-borderwidth 2`·`-background '#d9d9d9'`·`-foreground black`·`-font '-*-Times-Medium-R-Normal--*-180-*-*-*-*-*-*'`·`-justify center/left`·`-wraplength 0/3i`·`-anchor center`·`-padx/-pady 1`·`-highlightcolor Black` 등)로 정렬하고 `configure` 5필드 DB/class/default(`activeBackground`/`Foreground`/`#ececec`·`activeForeground`/`Background`/`Black`·`anchor`/`Anchor`/center·`background`/`Background`/undef(현재 #d9d9d9)·`bitmap`/`image` undef·`borderwidth`/`BorderWidth`/2·`command`/`focus`/`showcommand` undef·`compound`/`Compound`/none·`cursor`/`Cursor`/''(현재 undef)·`disabledForeground`/`DisabledForeground`/`#a3a3a3`·`font`/`Font`/기본 패턴(현재 Tk86::Font)·`foreground`/`Foreground`/black·`height`/`Height`/0·`highlightBackground`/`HighlightBackground`/`#d9d9d9`·`highlightColor`/`HighlightColor`/Black·`highlightThickness`/`HighlightThickness`/0·`justify`/`Justify`/center·`padX`/`padY`/`Pad`/1·`relief`/`Relief`/flat·`state`/`State`/normal·`takeFocus`/`TakeFocus`/0·`text`/`Text`/''·`textVariable`/`Variable`/''(현재 undef)·`title`/undef/undef/Dialog·`underline`/`Underline`/-1·`width`/`Width`/0·`wrapLength`/`WrapLength`/0·popup 옵션) 행을 정렬하고 메시지 라벨(`activebackground`/`activeforeground`/`anchor`/`compound`/`cursor`/`disabledforeground`/`font`/`height`/`highlight*`/`justify`/`padx`/`pady`/`relief`/`state`/`takefocus`/`text`/`textvariable`/`underline`/`width`/`wraplength`)과 아이콘 라벨(`bitmap`/`image`) 위임, `-bd`/`-bg`/`-fg` 별칭 5필드 행과 canonical 조회, 배경/전경 전파, 미지원 옵션 오류를 검증했다. 회귀 `t/stage46-compat.t` 863건을 추가했다.
47단계 Menubutton Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 `Tk86::Menubutton` 기본값을 Tk 8.4(`-borderwidth 2`·`-activeforeground Black`·`-foreground Black`·`-highlightcolor Black`·`-font 'Helvetica -12 bold'` 등)로 정렬하고 `configure` 5필드 DB/class/default(`activeBackground`/`Foreground`/`#ececec`·`activeForeground`/`Background`/`Black`·`anchor`/`Anchor`/center·`background`/`Background`/`#d9d9d9`·`bitmap`/`Bitmap`/''·`borderwidth`/`BorderWidth`/2·`compound`/`Compound`/none·`cursor`/`Cursor`/''·`direction`/`Direction`/below·`disabledForeground`/`DisabledForeground`/`#a3a3a3`·`font`/`Font`/Helvetica -12 bold(현재 Tk86::Font)·`foreground`/`Foreground`/Black·`height`/`Height`/0·`highlightBackground`/`HighlightBackground`/`#d9d9d9`·`highlightColor`/`HighlightColor`/Black·`highlightThickness`/`HighlightThickness`/0·`image`/`Image`/undef·`indicatorOn`/`IndicatorOn`/0·`justify`/`Justify`/center·`menu`/`Menu`/''·`padX`/`padY`/`Pad`/4p·3p(현재 6·4)·`relief`/`Relief`/flat·`state`/`State`/normal·`takeFocus`/`TakeFocus`/0·`text`/`Text`/''·`textVariable`/`Variable`/''·`underline`/`Underline`/-1·`width`/`Width`/0·`wrapLength`/`WrapLength`/0) 행을 정렬하고 `-bd`/`-bg`/`-fg` 5필드 별칭 행과 canonical 조회, 빈 `bitmap`/`cursor`/`image`/`menu`/`textvariable`의 undef 반환, Menu 객체 `-menu` 반환을 검증했다. 회귀 `t/stage47-compat.t` 791건을 추가했다.
48단계 Photo·Image Tk 8.4 옵션 메타데이터 패리티 보강에서는 `Tk86::Image`의 `configure`/`cget`에서 Photo/Pixmap/TixPixmap 공유 옵션을 Tk 8.4 5필드 DB/class/default(`-data`/`-format`/`-file`→undef/undef/undef, `-gamma`→gamma/Gamma/1, `-height`/`-width`→undef/undef/0, `-palette`→palette/Palette/'')로 정리하고 빈 `data`/`format`/`file` 값과 gamma `1.0` 표기를 정규화했다. `configure` 5필드·고유성, 생성자 width/height/gamma, configure width/height/gamma/palette 갱신, 데이터 로드 후 metadata, Pixmap/TixPixmap 공유 메타데이터를 검증했다. 회귀 `t/stage48-compat.t` 266건을 추가했다.
49단계 Button·Label·Checkbutton·Radiobutton·Message Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 공통 `Tk86::CoreWidget`을 추가해 다섯 위젯의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg` 5필드 별칭 행·canonical 조회를 제공했다. 기본값은 `borderwidth 2`·`activeforeground`/`foreground`/`highlightcolor Black`·`font 'Helvetica -12 bold'`이며 Checkbutton·Radiobutton은 `selectcolor '#b03060'`과 기본 variable scalar ref(`''`/`selectedButton` default)를 유지한다. 빈 bitmap·command·cursor·image·selectimage·takefocus·textvariable의 undef 반환, 생성자·configure 옵션 갱신, Tk 8.6 tristate 옵션 노출을 검증하고 LabFrame 기본 foreground를 Tk 8.4 literal `black`으로 정렬했다. 회귀 `t/stage49-compat.t` 3116건을 추가했다.
50단계 Entry·Spinbox Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 공통 `Tk86::CoreWidget`의 별칭·값 정규화 훅을 확장해 Entry 31개·Spinbox 44개 옵션의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg`/`-vcmd`/`-invcmd` 5필드 별칭 행·canonical 조회를 제공했다. 기본값은 `background #d9d9d9`·`borderwidth 2`·`foreground Black`·`font 'Helvetica -12'`·`highlightcolor`/`insertbackground Black`·`selectborderwidth 1`·`selectforeground Black`이며 Spinbox는 `Button.background`/`Button.cursor`/`Button.relief` 메타데이터와 `-from`/`-to`/`-increment` 정수 정규화를 유지한다. Entry/Spinbox의 빈 show·takefocus·textvariable·validatecommand·invalidcommand·xscrollcommand와 Spinbox buttoncursor·command·format·values의 undef 반환, 생성자·configure 갱신, validation callback alias를 검증하고 FloatEntry·LabEntry·BrowseEntry의 Tk 8.4 기본값/행 메타데이터를 함께 정리했다. 회귀 `t/stage50-compat.t` 1597건을 추가했다.
51단계 Scale·Scrollbar·Listbox Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 Scale 30개·Scrollbar 18개·Listbox 24개 옵션의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg`(Scrollbar는 `-bd`/`-bg`) 별칭 행·canonical 조회를 제공했다. 기본값은 Scale `borderwidth 2`·`font 'Helvetica -12 bold'`·`foreground`/`highlightcolor Black`·`sliderlength 10m`·`troughcolor #c3c3c3`·`width 5m`, Scrollbar `borderwidth 2`·`highlightcolor Black`·`highlightthickness 1`·`troughcolor #c3c3c3`·`width 4m`, Listbox `activestyle underline`·`background #d9d9d9`·`borderwidth 2`·`font 'Helvetica -12 bold'`·`foreground`/`highlightcolor`/`selectforeground Black`·`selectborderwidth 1`이다. 빈 command·cursor·label·takefocus·variable·xscrollcommand·yscrollcommand·listvariable의 undef 반환, Scale `-bigincrement`/`-from`/`-resolution`/`-tickinterval`/`-to` 정수 정규화, callback 메타데이터, Tk 8.6 Listbox `-justify` 노출을 검증했다. 회귀 `t/stage51-compat.t` 1513건을 추가했다.
52단계 Canvas·Text Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 Canvas 30개·Text 34개 옵션의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 Canvas `-bd`/`-bg`(=`-fg` 제외)·Text `-bd`/`-bg`/`-fg` 별칭 행·canonical 조회를 제공했다. Canvas 기본값은 `highlightcolor`/`insertbackground`/`selectforeground Black`, Text는 `background #d9d9d9`·`borderwidth 2`·`font 'Courier -12'`·`foreground Black`·`highlightcolor`/`insertbackground`/`selectforeground Black`·`selectborderwidth 1`이다. Canvas 빈 cursor·scrollregion·xscrollcommand·yscrollcommand와 Text 빈 tabs·xscrollcommand·yscrollcommand의 undef 반환, Canvas `-offset` 2요소 목록화·`-closeenough` 정수 정규화, Tk 8.6 Text 확장 옵션 6개 노출을 검증했다. 회귀 `t/stage52-compat.t` 1323건을 추가했다.
53단계 Frame·Labelframe·Panedwindow·Toplevel Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 Frame 20개·Labelframe 24개·Panedwindow 15개·Toplevel 24개 Tk 8.4 옵션의 `configure`/`cget`을 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg` 별칭 행·canonical 조회와 Frame/Labelframe/Toplevel의 `-fg` 별칭 행을 제공했다. 기본값은 Frame `foreground`/`highlightcolor Black`, Labelframe `borderwidth 2`·`font 'Helvetica -12 bold'`·`foreground`/`highlightcolor Black`·`relief groove`, Panedwindow `borderwidth 2`·`opaqueresize 0`·`sashpad 2`·`sashrelief raised`·`sashwidth 2`·`showhandle 1`, Toplevel `foreground`/`highlightcolor Black`이다. Frame/Labelframe의 빈 cursor·colormap·visual·text·labelwidget, Panedwindow의 빈 cursor·height·sashcursor·width, Toplevel의 빈 colormap·cursor·menu·screen·use·visual undef 반환과 Tk 8.6 Panedwindow proxy 옵션 노출을 검증했다. 회귀 `t/stage53-compat.t` 1703건을 추가했다.
54단계 MainWindow Tk 8.4 기본값·옵션 메타데이터·생성자 옵션 패리티 보강에서는 MainWindow 27개 옵션의 `configure`/`cget`을 Tk 8.4 행 순서와 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg` 5필드 별칭 행·canonical 조회를 제공했다. 기본값은 background `#d9d9d9`·borderwidth 0·foreground/highlightcolor `Black`·relief `flat`·container 0·screen `$DISPLAY`이며 title과 `-class` 현재값은 스크립트 이름에서 파생한 앱 클래스다. 빈 colormap·cursor·menu·use·visual은 undef로 반환한다. 생성자에서 background·borderwidth·cursor·foreground·height·highlight*·menu·overanchor·pad*·popanchor·popover·relief·takefocus·title·width 등 네이티브 옵션을 적용하고 `-class`·`-colormap`·`-container`·`-screen`·`-use`·`-visual` 생성 전용 옵션과 `-name` 앱 이름 변경을 지원하며 생성 후 변경은 Tk 8.4처럼 거부한다. `class`/`winfo class`·기본 title·appname 변경 후 클래스 유지·`Tk86::MainWindow,.,all` bindtags를 검증했다. 또한 Menubutton Tk 8.4 `4p`/`3p` 기본 padx·pady 회귀 기대값을 Tk scaling 기반으로 정리해 96/100 DPI 환경에서 모두 통과하도록 했다. 회귀 `t/stage54-compat.t` 582건을 추가했다.
55단계 Text 파생 위젯 Tk 8.4 기본값·옵션 메타데이터 패리티 보강에서는 공통 `Tk86::Text::_normalize_text_args`로 Text 생성자 별칭(`-bd`/`-bg`/`-fg`), Text 기본값(`background #d9d9d9`, `foreground Black`, `borderwidth 2`, `font Courier -12`, `highlightcolor`/`insertbackground`/`selectforeground Black`, `selectborderwidth 1`) 및 빈 tabs/xscrollcommand/yscrollcommand undef 정규화를 ROText·TextUndo·TextEdit·ReindexedText·ReindexedROText·TextList 생성자에 적용했다. ROText·ReindexedROText·TextList의 `-background`/`-foreground` configure DB/class/default 행을 Tk 8.4 ConfigSpecs SELF처럼 undef로 정렬하고 ReindexedROText `-state disabled`, TextList `-selectmode browse`·`-takefocus 1`·`-spacing3 3`·`-insertwidth 0`·`-selectforeground Black`·`-font Courier -12` 기본값과 reindex 옵션 행을 정렬했다. TextList `_custom_option_row` fallback과 전체 configure 병합을 CoreWidget Text 메타데이터 경유로 통일해 단일·전체 configure 행을 일치시켰다. 회귀 `t/stage55-compat.t` 4727건을 추가하고 기존 `t/stage40-compat.t` TextList 기대값 일부를 Tk 8.4 값(Black/Courier -12)으로 갱신했다.
56단계 DirTreeDialog Tk 8.4 옵션·트리/버튼·Show 수명 패리티 보강에서는 `Toplevel`의 Tk 8.4 메타데이터 활성화 훅을 확장해 `DirTreeDialog`에 `-class DirTreeDialog`, 기본 title `Choose directory:`, parent toplevel transient, 23개 Tk 8.4 Toplevel 옵션 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 별칭 행·빈 colormap/cursor/menu/screen/use/visual undef 반환을 적용했다. `Scrolled DirTree`(`-scrollbars osoe`, `-width 35`, `-height 20`, `-selectmode browse`, `-exportselection 1`, `-browsecmd`/`-command`)와 하단 `Ok`/`Cancel` 버튼(left pack)으로 Tk 8.4 구성을 맞추고 showhidden/sort/showsymlinks/dircmd 전달을 유지했다. `Show`는 focus/grab 저장·복원 후 현재 디렉터리 또는 undef를 반환하고 대화상자를 파괴하며 OnDestroy cancel 상태를 반영한다. Tk86 확장 `-mustexist`·`-title`·`tree`/`directory` 접근자·Return/Escape 바인딩을 유지했다. 회귀 `t/stage56-compat.t` 385건을 추가했다.
57단계 Animation Tk 8.4 GIF 자동 분해·프레임/재생 수명 패리티 보강에서는 `-format gif` 생성자에서 `-file`과 `-data`(raw/base64) GIF를 자동 분해해 프레임을 적재하도록 `load_gif`·`load_gif_data`와 `_gif_photo_frames`를 정리하고 `_get_gif_info`·`_apply_gif_bytes`가 `_frames_`·`_frame_index_`·`_period_`·`_loop_`·`_blank_`·`_delta_`·`_playing_`·`_NextId_` Tk 8.4 호환 상태를 유지하도록 했다. 빈 Animation `frame_count -1`·list context frame 목록 반환·`set_image` 범위 초과 시 첫 프레임·`next_image`/`prev_image` boolean 1 반환·`next_image_in_animation` 반환형·`set_disposal_method` blank 동기화·재생/일시정지/재개/정지/`fast_forward`/`set_period` 상태 동기화를 Tk 8.4에 맞췄다. 회귀 `t/stage57-compat.t` 169건을 추가하고 기존 `t/animation.t`·`t/widgets2.t`·`t/p3-compat.t` 기대값 일부를 Tk 8.4 반환형으로 갱신했다.
58단계 Menubar Tk 8.4 계약 패리티 보강에서는 `MainWindow`·`Toplevel`에 `Menubar`를 추가하고 Tk 8.4처럼 `-type menubar` Menu(`.menu`/`<top>.menu`)를 생성해 `-menu` 옵션에 연결하고 `Subwidget('menubar')`로 advertise하며, 재호출 시 기존 menu를 재사용하고 인자 configure를 적용하도록 했다. 기존 `-menu`가 미리 설정된 Toplevel에서도 해당 menu를 재사용하며 `Frame::Menubar` 확장과 `Tk86::Menubar` 호환 클래스를 유지했다. `t/widgets2.t` MainWindow Menubar 기대값을 Tk 8.4 `Tk86::Menu`/`-type menubar`로 갱신하고 회귀 `t/stage58-compat.t` 38건을 추가했다.
59단계 Font Tk 8.4 actual/metrics/configure 패리티 보강에서는 `Font::actual`의 `-size`를 Tk 8.4처럼 실제 픽셀 크기(음수)로 정규화하고 전체 actual 결과·단일 `-size` 조회·스칼라 문맥 arrayref 반환을 정렬했다. 설정된 음수 pixel size는 그대로 유지하고 양수 point size는 `tk scaling` 기반 `-int(size*scaling+0.5)`로 변환하며 기본/픽셀/포인트/패밀리 전용 폰트를 검증했다. `metrics` 스칼라 문맥 arrayref 반환, `configure` 옵션 쌍 호출 undef 반환, `Clone`의 실제 pixel size 상속·override를 Tk 8.4에 맞췄다. 회귀 `t/stage59-compat.t` 142건을 추가했다.
60단계 FontChooser Tk 8.6 옵션·콜백·수명 패리티 보강에서는 `Tk86::FontChooser`가 `-parent`·`-title`·`-font`·`-command`·`-visible` 옵션과 목록/스칼라 configure 반환을 유지하고, CODE·ARRAY·객체·`Tk86::Callback` 콜백을 Tcl 명령명 없이 선택 글꼴 스펙과 추가 인자로 호출하도록 정렬했다. 콜백 교체·실패·외부 교체·파괴 시 Perl 콜백 토큰을 정리하고, 비루트 부모 경로의 `show`/`hide`·부모 파괴 후 hide·reparent 후 hide·destroy 후 메서드 차단을 검증했다. Tk 8.6.0의 `tclParseConfigSpec` 기본값 초기화 문제를 옵션 스냅샷·복원과 병합으로 보완해 8.6.18과 동일한 옵션 보존·롤백을 제공한다. 회귀 `t/stage60-compat.t` 133건을 추가했다.
61단계 DialogWrapper·FDialog Tk 8.4 재사용·popover 계약 패리티 보강에서는 `Tk86::DialogWrapper`가 `-parent`를 `-popover`로 변환하고 부모 toplevel의 `$kind` 슬롯에 대화상자를 캐시해 같은 kind 호출 시 기존 객체를 `configure`한 뒤 `Show`하도록 정렬했다. `FDialog`·`FBox::FDialog`·`FileSelect::FDialog`·`ColorDialog`·`DirDialog`가 공통 경로를 사용하고, `FileSelect::FDialog`의 Save `-create`/`-verify` 조정과 목록 컨텍스트 반환을 유지한다. `DirTreeDialog`처럼 Show가 객체를 파괴하는 경우 캐시를 제거하고 다음 호출에서 재생성하며, created parent는 Show 후 정리한다. 회귀 `t/stage61-compat.t` 90건을 추가하고 `t/fileselect.t`를 캐시 키 기반 콜백/정리로 갱신했다.
62단계 X11Font Tk 8.4 계약 패리티 보강에서는 `Tk86::X11Font` 생성자에서 14필드 XLFD 파싱과 `0`/빈 필드의 `*` 정규화, 부분 XLFD 패턴의 XListFonts 필드 해석을 구현하고 `Name`을 스칼라 1건·리스트 최대 개수(XListFonts) 문맥으로 정렬했다. `elem`과 필드 accessor가 이전 값을 반환하고 `Name` 슬롯 존재 시 필드 조회·변경을 차단하도록 했으며, `Clone`은 `Name` 슬롯을 보존·무시하고 필드 객체의 override 누락 값·홀수 인자를 오류 처리한다. `ascent`/`descent`는 해석된 스칼라 `Name` 기반 font metrics를 사용한다. 회귀 `t/stage62-compat.t` 109건을 추가했다.
63단계 Trace Tk 8.4 콜백·traceVinfo·반환 계약 패리티 보강에서는 `traceVariable`이 CODE/ARRAY 콜백을 정규화하고 Tk 8.4식 `[ $variable, { -fetch, -store, -destroy } ]` 반환 뷰를 유지하도록 했으며, 다중 trace callback이 이전 결과가 아닌 원본 값을 역순으로 받고 가장 오래된 콜백의 반환 값이 최종 값이 되도록 `Variable::_run_trace`를 정렬했다. read trace 반환 값은 스칼라·배열·해시 저장 값에 반영하고 Tcl 변수로 동기화하며, `traceVinfo`는 `-variable`·`-debug`·`-shadow`·`-value`/`-ptr`·`-fetch`·`-store`·`-destroy`·`-legible` 8키 구조를 제공한다. 전체 `traceVdelete`는 최종 write callback 결과를 undo callback에 전달하면서 원래 저장 값을 보존하고, 부분 삭제 확장과 반환 뷰 갱신을 유지한다. ProgressBar 내부 write trace가 값을 보존하도록 반환 값을 보강했다. 회귀 `t/stage63-compat.t` 65건을 추가했다.
64단계 Region Tk 8.4 접근자·configure·bbox·root 좌표 패리티 보강에서는 `Tk86::Region`의 단일 옵션 `configure`를 list 문맥 5필드 행·scalar arrayref로 반환하고, `bbox`는 list/scalar 반환을 문맥화하고 배열·다중 인자·공백 문자열(선행/후행 공백 포함) 좌표를 수용하도록 정렬했다. `rootbbox`도 scalar arrayref를 반환하며, `rootx`/`rooty`/`rootxy` 설정자를 추가하고 `X`/`Y`/`Width`/`Height` 별칭이 rootx/rooty·width/height에 연동되도록 했다. 회귀 `t/stage64-compat.t` 99건을 추가했다.
65단계 Wm Post·protocol·FullScreen·WmDeleteWindow Tk 8.4 계약 패리티 보강에서는 `Post`가 Tk 8.4처럼 `positionfrom user`를 설정하고 좌표를 정수화해 이동하도록 수정했고, `FullScreen`은 화면 크기 설정 후 `Post(0,0)`·update·`over & 2` 보정으로 origin/size/override를 정렬했다. `protocol`은 CODE·ARRAY·`Tk86::Callback`을 Tcl callback으로 변환하고 getter에서 외부 Tcl protocol 교체를 감지해 stale 토큰을 정리하며 raw Tcl script를 반환한다. `WmDeleteWindow`는 protocol callback을 인자 없이 호출하고 raw Tcl script를 실행하며 protocol이 없을 때만 창을 파괴하도록 정렬했다. Toplevel protocol을 Wm 공통 구현에 위임했다. 회귀 `t/stage65-compat.t` 57건을 추가했다.
66단계 Clipboard·Pretty·Stats Tk 8.4 지원 계층 패리티 보강에서는 `Tk86::Pretty`가 Tk 8.4처럼 스칼라 숫자·식별자 판별과 작은따옴표 인용, 다중 인자 `pretty_list`, 배열·해시·스칼라 참조·blessed 배열/해시 컨테이너 `bless(...)` 출력, `PrintArgs` 호출자 이름·인자 포맷을 정렬하도록 했다. `Tk86::Stats`는 `dt/du/ds/t/u/s` CPU 시간 통계 행과 레이블·`import` 출력을 Tk 8.4 형식으로 맞췄다. Widget `clipboardPaste`는 빈 CLIPBOARD처럼 조회·삽입이 실패하는 경우 예외 없이 무시해 기존 내용을 보존하고, Clipboard `clipboardSet`·`clipboardCopy`·`clipboardCut`의 반환형과 선택 없음 동작을 검증했다. 회귀 `t/stage66-compat.t` 51건을 추가했다.
67단계 ttk theme/style/layout·widget state·Entry/Treeview 계약 패리티 보강에서는 `Tk86::Ttk`의 `themes` 패턴 조회와 `themeCreate` `-parent`/`-settings` 옵션, `Style::lookup` 기본값·상태 처리, `Style::layoutTree`의 중첩 `-children` 및 다중 요소 트리 파싱, style `configure`/`map` 홀수 인자 오류, 직접 `Style` 생성 시 ttk 로드, 전역 `layout` 문맥 반환을 정렬했다. `Ttk::Widget` `state` 목록 문맥 반환과 `instate` script 결과·CODE callback 토큰 정리, `identify`를 보강했다. `Ttk::Entry`에 `get`·`insert`·`delete`·`index`·`icursor`·`bbox`·`selection`·`validate`·`xview`를 추가해 `Combobox`·`Spinbox`가 상속하도록 하고, `Scale::get` 좌표 인자, `Treeview` `children` 설정자·`set`/`tag`/`selection`/`xview`/`yview` 반환과 다중 항목 처리, `Panedwindow::sashpos`를 정렬했다. 회귀 `t/stage67-compat.t` 187건을 추가했다.
68단계 Canvas·Text Tk 8.4 alias·조회 반환·스크롤 설정자 패리티 보강에서는 `Tk86::Text`의 일반 `tag`/`mark`/`image`/`window`/`peer` 조회에서 `names`/`ranges`/`nextrange`/`prevrange`/`configure`/`bind` 목록 결과를 list/arrayref 문맥과 빈 결과 undef/empty로 정규화하고 `xview`/`yview` 설정자 호출이 빈 문자열을 반환하도록 정렬했다. `Tk86::Canvas`에 Tk 8.4 alias `CanvasBind`(Widget bind 위임)·`CanvasFocus`를 추가하고 CanvasBind callback 등록·조회·해제 토큰 정리를 검증했다. 회귀 `t/stage68-compat.t` 71건을 추가했다.
69단계 Tk86::Tk appname 동기화·Tk86::After 수명·콜백 계약 패리티 보강에서는 `Tk86::Tk::appname` setter가 Tcl `tk appname`을 갱신하고 getter가 현재 Tcl application name을 읽어 외부 변경까지 동기화하도록 정렬했다. `Tk86::After`는 위젯 `_destroyed`/`Exists` 확인으로 파괴 후 `time`/`submit` 재예약을 차단하고, 배열 콜백의 object-method·method-object·위젯 method와 `Tk86::Callback` 객체를 `Tk86::_after_callback` 규약으로 처리하며, `Tk86::Widget::repeat`가 배열·`Callback` form을 그대로 After에 전달하도록 정리했다. 회귀 `t/stage69-compat.t` 50건을 추가했다.
123단계 Tk86::Compound 복합 이미지 호환 계층 추가에서는 `Tk86::Compound`($VERSION 4.004)을 Tk86::Image 파생 photo 기반 복합 이미지로 구현했다. Widget `Compound` 팩토리와 Image types/imageTypes `Compound` 노출, 12개 5필드 configure row·옵션 검증·`-window` 변경 오류, `Line`/`Text`/`Space`/`Bitmap`/`Image`/`add`·자동 line 생성·font/pixel/bitmap/image geometry·builtin/file XBM bitmap 차원·background/image/bitmap 렌더링·위젯 `-image` 연동·삭제 수명을 검증하고 회귀 `t/stage123-compat.t` 118건을 추가했다.

122단계 JPEG·PNG 로더 호환 모듈 추가에서는 `Tk86::JPEG`($VERSION 4.003·$XS_VERSION=Tk86 버전)와 `Tk86::PNG`($VERSION 4.004)를 DynaLoader ISA·Tk86::Image/Photo 로드 계약으로 추가해 기존 `use Tk::JPEG`/`use Tk::PNG` 코드를 수용하고, `Tk86::Photo`의 JPEG/PNG 파일·raw/base64 데이터·write/read·alpha 옵션·format 목록 및 GIF/PPM 유지 계약을 검증했다. 회귀 `t/stage122-compat.t` 47건을 추가했다.

121단계 Text 검색 순환·치환 상태 계약 패리티에서는 `Tk86::Text::FindNext`의 forward/backward 문서 경계 순환·`current` mark 갱신·동일 insert 위치 0 반환을 Tk 8.4에 맞추고, `FindAndReplaceAll`의 비순환 bounded 검색과 `ReplaceSelectionsWith`의 `mark_sel_*` 기반 다중 치환·마지막 치환 끝 insert 이동·임시 mark 정리를 정렬했다. 회귀 `t/stage121-compat.t` 74건을 추가했다.

120단계 누락 Tk 코어 호환 모듈 Event·InputO 추가에서는 `Tk86::Event`에 Tk 8.4 Event 상수 export와 `Tk86::Event::IO` 로드를 추가하고, `Tk86::InputO`에 Tix InputOnly 위젯 호환 계층(`-cursor`/`-height`/`-width` configure 5필드 row·접두어·픽셀 변환·GeometryRequest·생성자 오류)을 구현해 Widget `InputO` 팩토리를 연결했다. 회귀 `t/stage120-compat.t` 77건을 추가했다.

119단계 Tix Mwm 확장 호환 계층 추가에서는 `Tk86::Mwm`으로 Tix 기반 `mwm` 확장을 X11 property 계층에 구현했다. `mwmDecorations`의 `_MOTIF_WM_HINTS` decoration 비트mask·옵션 접두어·`-all`·함수/입력모드 보존, `mwmIsmwmrunning`의 루트 `_MOTIF_WM_INFO`, `mwmProtocol`의 `_MOTIF_WM_MESSAGES`/`_MOTIF_WM_MENU` property 동기화, `mwmTransientfor`의 `WM_TRANSIENT_FOR` 설정과 비-toplevel 검증을 Tk 8.4 계약에 맞추고 `t/stage119-compat.t` 101건을 추가했다.

118단계 ErrorDialog 오류 대화상자 공개 계약 패리티에서는 `Tk86::ErrorDialog` import의 `-buttons`/`-bitmap` 옵션과 기본값 복원, `Subwidget('text')`를 직접 `ROText` + 전용 `Scrollbar`로 구성, 내부 Dialog 제목 `Error in <appname>`, ShowError의 grabCurrent Unbusy·withdrawn MainWindow deiconify·`ltb` mark/yview·초기 traceback 개행을 Tk 8.4 계약에 맞췄다. 회귀 `t/stage118-compat.t` 39건을 추가했다.

117단계 나머지 Tk 빌드 모듈 MakeDepend·MMutil 호환 추가에서는 `Tk86::MakeDepend`의 C include·전처리 조건부 의존성 스캔과 `Tk86::MMutil`의 ExtUtils::MakeMaker 확장 helper를 Tk86 이름공간으로 이식해 기존 Tk 배포판 모듈 목록을 완성했다. MakeDepend include 조건·명령행 출력, MMutil arch_prune·relpath·findINC·mTk_postamble 계약을 검증하고 회귀 `t/stage117-compat.t` 24건을 추가했다.

116단계 Canvas PostScript 인코딩 glyph 테이블 계약 패리티에서는 Tk 8.4 Canvas의 1051개 `%psglyphs` 테이블을 `Tk86::Canvas::Postscript`로 이식하고 `Canvas::CreatePostscriptEncoding`이 encoding decode 결과를 전체 glyph 테이블로 매핑하도록 정렬했다. ASCII·Latin-1·Greek·Euro·FB4B와 decode undef/빈 문자열/예외 fallback, 클래스/캔버스 인스턴스 인자, 34줄 레이아웃을 검증하고 회귀 `t/stage116-compat.t` 53건을 추가했다.

115단계 Tk 빌드 호환 모듈 Config·MMtry·install 및 MainWindow CmdLine CreateArgs 통합에서는 `Tk86::Config` 빌드 변수 export, `Tk86::MMtry` C 컴파일·실행 검사, `Tk86::install::installbin` shebang·권한 처리를 추가하고, `Tk86::MainWindow::new`가 CmdLine 로드 시 `CreateArgs` 기본값을 생성자 인자에 병합하되 명시 인자가 우선하도록 연결해 격리 프로세스로 검증했다. 회귀 `t/stage115-compat.t` 30건을 추가했다.

114단계 누락 Tk 호환 모듈 English·CmdLine·LabRadio 추가에서는 `Tk86::English`에 Tk 8.4 261개 상수 export를 이식하고 `Tk86::LabRadio`가 `LabRadiobutton`을 로드하는 shim을 제공했으며, `Tk86::CmdLine`에 standard X11 옵션 파싱과 aliases, `--option=value`, flags, `GetArguments`/`cget`/`CreateArgs`/`process`/`SetResources`/`LoadResources`/`apply_to`를 구현했다. `Tk86::MainWindow::apply_command_line`은 CmdLine 로드 시 `apply_current`로 위임하도록 연결하고 회귀 `t/stage114-compat.t` 60건을 추가했다.

113단계 Frame Default·ConfigDelegate 공개 계약 패리티에서는 `Tk86::Frame::Default`가 `Delegates(DEFAULT=>$widget)`를 등록해 기본 위젯 메서드와 옵션 조회/설정/configure row를 위임하도록 정렬하고 Frame 로컬 background/foreground/label/scrollbars 옵션을 보존했다. `selection`은 기본 위젯 selection 메서드로 위임하고, `ConfigDelegate`는 `Tk86::Configure`를 로드해 undef를 반환하며 비-Derived Frame에서도 직접 위임 옵션의 cget/configure/row/all row와 skip 옵션을 지원하도록 보강했다. 회귀 `t/stage113-compat.t` 79건을 추가했다.

112단계 Panedwindow 공개 mouse binding·sash/proxy 메서드 계약 패리티에서는 `Tk86::Panedwindow::ClassInit`에 Tk 8.4 mouse·motion·release·leave 클래스 바인딩을 설치하고 생성자에서 ClassInit을 호출하도록 정렬했다. MarkSash/DragSash/ReleaseSash/Motion/Cursor/Leave와 add/forget/proxy/sash void setter 반환, panes/proxy/sash coord/identify의 list/scalar arrayref 문맥과 빈 panes undef/empty 계약을 검증하고 회귀 `t/stage112-compat.t` 79건을 추가했다.

111단계 Image·Photo·Bitmap·Pixmap 공개 메서드·XPM 파싱 계약 패리티에서는 `Tk86::Image->types`와 `Tk86::Photo::formats`에 list/scalar arrayref 문맥을 적용하고 `new_existing`의 살아 있는 wrapper 캐시 재사용·파괴 후 교체, Pixmap `type` 'pixmap' 반환을 정렬했다. `Tk86::Pixmap` XPM 파서를 고정폭 cpp key 기반으로 고쳐 공백·다중 문자 key와 `None` 투명 마스크를 처리하고 색상 파싱·잘못된 XPM 오류를 검증했으며 회귀 `t/stage111-compat.t` 121건을 추가했다.

110단계 Canvas 공개 메서드·아이템 옵션 계약 패리티에서는 Canvas `focus`를 아이템 focus 조회·설정자로 정렬하고 HList·TixGrid 내부 키보드 focus 호출을 `CanvasFocus`로 분리했다. `type` 빈 결과 undef/empty 목록, `get_corners` 빈 scrollregion 0 반환, 표준·grid·group `itemcget`의 `-tags`/`-dash`/`-offset`/`-outlineoffset`/`-members`/`-state` list/scalar 문맥과 빈 값 계약, 표준 `itemconfigure` row DB/class/default undef와 목록 옵션 current arrayref를 정렬하고 회귀 `t/stage110-compat.t` 115건을 추가했다.

109단계 Reindex·ReindexedText·ReindexedROText 공개 콜백·인덱스 계약 패리티에서는 `Tk86::Reindex::import`이 `_tk86_reindexbase`와 Tk 8.4 호환 `_reindexbase`를 함께 설치하고 `_callbase`가 기반 클래스 메서드를 실제 디스패치하도록 수정했으며 `_count_options`가 `--` 종료 인자를 소비하도록 정렬했다. ReindexedText/RO의 `_call_reindex`가 CODE·ARRAY·객체 메서드·Callback·위젯 메서드 문자열 콜백을 Tk 8.4 규약대로 위젯 주입 없이 호출하고, 명시적 undef 콜백은 비활성화·재설정 가능하게 했으며, 기본 to_index/from_index 변환·Tk 8.4 native search/tagNextrange 결과 유지·RO Copy-only `clipEvents`를 검증했다. 회귀 `t/stage109-compat.t` 86건을 추가했다.

108단계 Ttk 위젯·Style 공개 메서드 반환·조회 계약 패리티에서는 `Ttk` theme/themeNames/setTheme, Button/Checkbutton/Radiobutton invoke·identify·state, Label 옵션 정규화·configure row, Entry/Combobox/Spinbox/Scale/Progressbar get/set/insert/delete/current/values/coords/value/step/start/stop 반환, Notebook add/insert/select/tab/index/enable/disable/hide/show/forget, Panedwindow add/insert/pane/panes/sashpos/forget, Treeview children/item/column/heading/set/get/bbox/move/parent/next/prev/focus/see/exists/index/selection/tag/xview/yview, Ttk::Style configure/map/lookup/layout/layoutTree 계약을 검증하고 Tcl 8.6.0 Progressbar start 반환 차이를 수용했다. 회귀 `t/stage108-compat.t` 144건을 추가했다.

107단계 Tk86::Text::Tag·XEvent·Ev 보조 객체 공개 계약 패리티에서는 `Tk86::XEvent::as_string`이 해석된 W 위젯을 `PathName` 문자열로 반환하도록 수정하고, `Tk86::Text::Tag::bind`가 `Text::tagBind`에 위임해 원래 callback 반환·callback 수명 추적을 유지하도록 정렬했다. Ev format/callback kind·name/format/parts/as_string·생성 오류, XEvent fields/Info/xy/@/%x/W 위젯·미존재 field undef·AUTOLOAD/DESTROY·생성 오류, Text::Tag name/widget/overload/cget/configure/add/_apply/bind/clear/생성자/Tag 캐시/Tags/Tag 이름 오류 계약을 검증하고 회귀 `t/stage107-compat.t` 92건을 추가했다.

106단계 Tk86::Derived 공개 위젯 계층 계약 패리티에서는 `Component`가 `-Name` 미지정 시 이름 첫 글자를 소문자로 만들고 name undef를 허용하며 `Subwidget`이 여러 이름 조회·무인자 scalar 첫 advertised 위젯·list 전체 목록을 반환하도록 정렬했다. `ConfigSpecs` setter가 spec hashref를 반환하고 `ConfigAlias`가 unknown/홀수 인자를 오류 처리하며 성공 시 undef를 반환하도록 정렬했다. `ConfigDefault` alias 사전 처리를 실제 args 키 기준으로 수정해 scalar alias 기본값 undef가 빈 foreground 색상으로 전파되던 Tcl 8.6.0 문제를 해결했다. Advertise/Delegate/DelegateFor/Subconfigure/Configured/ConfigChanged/Callback/destroy 정리 계약을 검증하고 회귀 `t/stage106-compat.t` 56건을 추가했다.

105단계 Tk86::Variable 공개 생명주기·조회·trace 계약 패리티에서는 `Tk86::Variable`의 new/`Lookup`/`Name`/`Ref`/`Get`/`Set`/`Sync`/`Acquire`/`Release`/`Detach`/`ResetAll` 계약을 검증하고 scalar `Set`이 write trace 적용 후 실제 저장값을 반환하도록 수정했다. `AddTrace`/`RemoveTrace` self 반환·invalid operation 오류·`TraceInfo` list/scalar 조회·read/write/unset trace와 Detach/Release 수명, `ListVariable`·`HashVariable` Get/Set copy·Detach·Sync·odd key/value 오류·`ResetAll` 다중 변수 정리를 검증하고 회귀 `t/stage105-compat.t` 89건을 추가했다.

104단계 Tk86::Configure·Submethods·WidgetOptions 보조 계층 공개 계약 패리티에서는 `Tk86::Configure`의 기본/fixed option alias에서 `new`·`cget`·`configure` option key 처리·scalar/list 조회 반환·대상 오류 전파·scalar/hash tie FETCH/STORE 계약을 검증했다. `Tk86::Submethods` import/Direct가 접미사 기반 메서드와 지정 메서드명을 생성하고 기존 custom 메서드를 보존하도록 검증했다. `Tk86::WidgetOptions`는 register 반환·옵션명 dash 검증·상속 순회·중복 제거·`registered` 조회를 검증하고 다중 상속 공통 base 재방문을 막는 visited-class 가드를 추가했다. 회귀 `t/stage104-compat.t` 57건을 추가했다.

103단계 Tk86::Event::IO 공개 메서드 반환·수명 계약 패리티에서는 `Tk86::Event::IO`에 Tk 8.4 호환 `handle`·`unwatch`를 추가하고 `PrintArgs`가 print 성공값을 반환하도록 정렬했다. `CLOSE` 후 `FILENO` -1·`EOF` true, `FindByFd(undef)`·`_forget`의 undef 키 안전 처리를 보강했다. TIEHANDLE/`handle`/`unwatch`/`FILENO`/`EOF`/`CLOSE` 수명, READ/READLINE/GETC/BINMODE/SEEK/TELL/STAT, PRINT/PRINTF/WRITE 반환, handler/fileevent query·set·clear·Callback dispatch, `wait`/`is_readable`/`is_writable`/`has_exception`/`FindByFd`/`ResetAll` 계약을 검증하고 회귀 `t/stage103-compat.t` 87건을 추가했다.

102단계 Tk86::MainWindow·Toplevel 공개 편의 API 반환·조회 계약 패리티에서는 MainWindow `command` setter가 undef·getter가 arrayref를 반환하고 `CmdLine`이 같은 command 배열을 공유하며 `apply_command_line`이 undef를 반환하면서 초기 command를 `$0,@ARGV`로 채우도록 정렬했다. `InitBindings`·`WMSaveYourself`는 undef를 반환하고 WMSaveYourself가 기존 geometry/iconposition/iconic 값을 정리해 현재 geometry를 기록하도록 검증했으며, `Existing`은 scalar 문맥 live count·list 문맥 live MainWindow 목록을 반환한다. Toplevel `menu`/`Menubar`가 Menu를 반환·재사용하고 configure 인자를 전달하며, `Icon`은 icon Toplevel을 반환·재사용하고 label을 갱신하며 `safeGrab`/`safeGrabRelease`는 toplevel을 반환한다. `FG_Create`/`FG_BindIn`/`FG_BindOut`/`FG_In`/`FG_Out`/`FG_Destroy`가 toplevel을 반환하고 FocusIn/Out callback·중복/무시 detail·focus group 누락 오류를 검증하며 회귀 `t/stage102-compat.t` 68건을 추가했다.

101단계 Tk86::Wm 공개 조회·반환과 protocol·command 계약 패리티에서는 `wm protocol` 무인자 조회가 등록 protocol이 없을 때 undef/빈 목록을, 있을 때 arrayref/목록을 반환하고 raw Tcl script getter는 `Tk86::Callback`으로 감싸 문자열화 시 script를 반환하도록 정렬했다. `wm command` 조회는 arrayref 대신 raw script 문자열 또는 undef를 반환하고, `wm stackorder`는 withdrawn/빈 결과에 undef/빈 목록을 반환하며 `wm transient` 조회는 master 위젯 객체를 반환한다. geometry/aspect/wmGrid/resizable/minsize/maxsize/positionfrom/sizefrom/focusmodel/title/iconname/iconposition/overrideredirect/client/colormapwindows/attributes/icon*/group과 MainWindow·Toplevel wm delegate·wmManage/wmForget/wmIconphoto 반환 계약을 검증하고 회귀 `t/stage101-compat.t` 150건을 추가했다.

100단계 Tk86::Tk·Tk86 공개 유틸리티 반환·조회 계약 패리티에서는 `Tk86::Tk`와 Widget의 `optionAdd`/`optionClear`/`optionReadfile`이 undef를 반환하고 `optionGet`·Widget `option('get', ...)`이 없는 자원에 undef를 반환하며 Widget `option get`이 창 경로를 자동 삽입하고 비-get `option` 호출도 undef를 반환하도록 정렬했다. `Tk86::getEncoding`에 Tk 8.4 `%font_encoding` 매핑(jis0208/jis0212/ksc5601/gb2312/unicode)을 적용하고 접미사 fallback·X11ControlChars DummyEncode를 유지했다. `Tk86::catch`는 사용자 `SIG{__DIE__}`를 억제하고 `Exists`는 시그니처 오류 없이 함수/클래스 호출을 안전 처리하며 `Tk86::Tk::darken`은 Widget `Darken` 계산식과 일치한다. SplitString·TranslateFileName·findINC·NoOp·break·backtrace·die_with_trace·Selection·Receive·idletasks·updateWidgets·interps·ImageNames/ImageTypes와 Tk 클래스 scaling/appname/inactive/useinputmethods/caret/fontchooser/clipboard 계약을 검증하고 회귀 `t/stage100-compat.t` 102건을 추가했다.

99단계 Tk86::IO 공개 수명·파이프·시그널 메서드 반환·조회 계약 패리티에서는 `configure`가 빈 문자열을 반환하고 `command` scalar 미실행 시 undef·list 빈 목록·실행 후 argv/scalar arrayref를 반환하며 `kill`/`killpg`가 signal count를 반환하도록 정렬했다. `pending`·미지원 `cget` undef·`pid`·`close`, `exec` pid·`channel`/`channelCget`/`channelConfigure`, `wait` status·repeat wait·childcommand 1회·pid/channel/descriptor 정리, 줄 버퍼링·nonzero status·missing child 오류·no-linecommand exec 사전 거부 등 Tk86 안전 개선을 검증하고 회귀 `t/stage99-compat.t` 56건을 추가했다.

98단계 TextUndo 공개 스택·편집·파일 보조 메서드 반환·조회 계약 패리티에서는 `PushUndo`/`PushRedo`/`AddOperation`이 stack size를 반환하고 `OperationMode(undef)`·`CheckForRedoShuffle`·`dump_array`가 undef를 반환하도록 정렬했다. `addGlobStart`/`GlobStart` count·`addGlobEnd` undef·`GlobEnd` count, `Insert`/`Delete`/`Replace`/`InsertKeypress`/`EmptyDocument` undef·lowercase `insert` 0·`delete` undef, `redo` `normal`, `Column_Copy_or_Cut` 빈 문자열·`clipboardColumnCut`/`clipboardColumnPaste` undef·`MarkSelectionsSavePositions` 0 반환 계약을 정렬했다. Tk86 `Load`/`IncludeFile` 0/1·`clipboardCut` 선택값·undo/redo 상태 복원 개선은 유지하고 회귀 `t/stage98-compat.t` 103건을 추가했다.

97단계 Text 파생 읽기전용·재인덱스 위젯 ROText·ReindexedText·ReindexedROText 공개 메서드 반환·조회 계약 패리티에서는 ROText·ReindexedText·ReindexedROText `configure` setter가 빈 arrayref/list를 반환하고 ROText·ReindexedText 미지원 `cget`이 undef를 반환하도록 정렬했다. ReindexedText/ReindexedROText의 `-linestart`/`-toindexcmd`/`-fromindexcmd` setter 반환·조회 계약을 정렬하고 ReindexedROText가 ROText의 Copy-only `clipEvents`와 Replace 제거 Search 메뉴를 위임하도록 정리했다. TextList 상속 동작을 검증하고 회귀 `t/stage97-compat.t` 66건을 추가했다.

96단계 TextList 공개 메서드 반환·조회 계약 패리티에서는 `configure` setter 빈 arrayref/list·미지원 `cget` undef, `SetList`/`insert` 0, `get` list 문맥 element 목록·scalar 문맥 element 수, `index` 무인자 undef·음수 clamp, `curselection` scalar count·list indices, `getSelected` scalar empty undef, `selectionClear` range 지원, `selectAll`/`unselectAll`/`deleteSelected`/`Cancel`/`SelectAll`/`Cntrl_backslash` undef/'' 반환, `clipboardCopy`/`clipboardCut` selected value 반환, `see`·문자/태그/mark setter undef, event helper 반환 계약을 정렬하고 기존 `get` 기대값을 list 문맥으로 갱신했다. 회귀 `t/stage96-compat.t` 107건을 추가했다.

95단계 Table 공개 메서드 반환·조회 계약 패리티에서는 `Posn` list 문맥(row/column)·scalar 문맥 arrayref·미존재/undef widget undef, `Layout` undef, `QueueLayout` 누적 pending bits 반환, `_init` 0 및 compatibility 필드 초기화, `SlaveGeometryRequest` undef, `LostSlave` pending bits 반환, `see`의 visible/offscreen/widget/invalid 1/0/undef 반환 계약을 정렬했다. Tk86 `put`/`Create` widget 반환·lazy cell·`visibleCells`·x/yview 확장은 유지하고 회귀 `t/stage95-compat.t` 78건을 추가했다.

94단계 TextEdit 공개 GUI 콜백·화면 좌표·편집 보조 메서드 계약 패리티에서는 기본 GUI 콜백 목록을 undef로 정렬하고 `SetGUICallbacks`가 index 0, `SetGUICallbackIndex`가 설정 index, `CallNextGUICallback`가 증가한 index를 반환하도록 정렬했다. `schedule_next_callback`과 cancel·restart가 `Tk86::After` 객체를 반환·저장하며 콜백 없는 기본 상태의 안전 가드와 `GetScreenWindowCoordinates`의 yview fraction·`WINDOW_PLUS_AND_MINUS_VALUE` 기반 top/bottom line index 계산·bottom index 반환을 구현했다. `IndicesLookGood`·선택 줄 편집 helper 반환 계약을 검증하고 회귀 `t/stage94-compat.t` 92건을 추가했다.

93단계 Animation 공개 메서드 반환·조회·재생 계약 패리티에서는 GIF 자동 프레임을 Tk 8.4처럼 `Tk86::Animation` 객체로 생성하고 `_next_image`의 `>` 경계·delta 0 fallback·`next_image_in_animation` 반환형을 정렬했다. `set_disposal_method` 입력값 보존 반환, `start_animation`/`resume_animation`/`pause_animation`의 `Tk86::After` 객체 반환·`_NextId_` 저장·기존 `_period_` 유지·truthy period 적용, `stop_animation` frame index 반환, `fast_forward` `_playing_` marker/toggle·timer 반환, `fast_reverse` alias를 정렬하고 repeat 타이머 통합과 stage57/animation 기대값을 갱신했다. 회귀 `t/stage93-compat.t` 112건을 추가했다.

92단계 메뉴 버튼 Menubutton·Optionmenu 공개 메서드 반환·조회 계약 패리티에서는 Menubutton `configure` setter 빈 문자열(list 문맥 empty)·`AddItems` 0 반환·`Enter`/`Leave` 빈 문자열 반환·`menu`/`command`/`cascade`/`checkbutton`/`radiobutton`/`separator` Menu wrapper·entry query 계약 정렬, Optionmenu `configure` setter 빈 arrayref·미지원 `cget` undef·`addOptions` 빈 arrayref·`options` getter/setter·`setOption` value 계약 정렬. highlevel86 `inactive` 쿼리 테스트의 ms 경계 타이밍 플레이크를 허용 오차로 안정화했다. 회귀 t/stage92-compat.t 44건 추가

91단계 핵심 버튼·메시지 Button·Checkbutton·Radiobutton·Label·Message 공개 메서드 반환·조회 계약 패리티에서는 공통 `Tk86::CoreWidget`의 `configure` setter가 빈 문자열(list 문맥 empty)을 반환하도록 정렬하고, Button/Checkbutton/Radiobutton `invoke`/`Invoke`가 command callback 반환을 전파하고 무명령 빈 결과를 undef로 정규화하도록 정렬, Button `flash`/`select`/`deselect`/`toggle`과 Checkbutton `select`/`deselect`/`toggle`의 void undef 반환, Label/Message `configure` setter 빈 문자열·cget 계약을 정렬했다. 회귀 t/stage91-compat.t 47건 추가

90단계 이미지·사진 Image·Photo·Bitmap 공개 메서드 반환·조회 계약 패리티에서는 Image/Photo `configure` setter 빈 문자열(list 문맥 empty)·`cget`/diagnostic·`get` 계약 정렬, Photo `put`/`read`/`copy`/`blank`/`redither`/`transparency` set void undef·`transparency get` 값 반환·`write` 빈 문자열 반환을 정렬(PNG/JPEG/GIF/PPM 확장·`Pixmap`/`TixPixmap` 유지), Bitmap `configure` setter 빈 문자열·`-foreground` 계약 정렬. stage77 `inactive` 쿼리 테스트의 ms 경계 타이밍 플레이크를 허용 오차로 안정화했다. 회귀 t/stage90-compat.t 44건 추가

89단계 파일 선택 대화상자 FileSelect·FBox 공개 메서드 반환·조회 계약 패리티에서는 FileSelect `configure` setter 빈 arrayref(list 문맥 empty)·미지원 `cget` undef·`defaultextension` setter filter 패턴 반환·`validateDir` 빈 arrayref·`validateFile` 누락 파일 0/create 경로 Accept 반환·`Cancel` 1·`filter`/`regexp`/`directory`/`reread` 계약 정렬(Tk86 `Selected`/Subwidget 확장 유지), FBox `TclFileJoin`/`TclFileSplit`/`JoinFile`/`ResolveFile`/`GetFileTypes`, FileSelect `translate`/`glob_to_re` static helper 계약을 회귀 고정. 회귀 t/stage89-compat.t 41건 추가

88단계 색상 선택·편집·대화상자 ColorSelect·ColorDialog·ColorEditor 공개 메서드 반환·조회 계약 패리티에서는 ColorSelect `configure` setter 빈 arrayref(list 문맥 empty)·미지원 `cget` undef·`scale_changed` 무인자/유인자 빈 문자열 반환·`Hex`/`rgb`/`set_scales`/`color_space` 계약 정렬(Tk86 단축 hex 표기·잘못된 색 오류·보정 HSV 변환 확장 유지), ColorDialog `configure` setter 빈 arrayref·미지원 `cget` undef·`Accept`/`Cancel` 1 반환·`color`/`color_space` accessor·cget 계약 정렬, ColorEditor `configure` setter 빈 arrayref·미지원 `cget` undef·`set_title` 빈 문자열·`delete_widgets` 빈 arrayref·menu/widget helper·color accessor 계약 정렬. 회귀 t/stage88-compat.t 62건 추가

87단계 복합 스크롤·조정·아이콘 위젯 Scrolled·AddScrollbars·Adjuster·IconList 공개 메서드 반환·조회 계약 패리티에서는 Scrolled `configure` setter 빈 arrayref(list 문맥 empty)·미지원 `cget` undef·scrollbars getter/setter·subwidget query 계약 정렬, AddScrollbars가 스크롤 대상에 `ConfigSpecs` hashref를 반환하고 비스크롤 대상에 0을 반환하도록 정렬, Adjuster `configure` setter 빈 arrayref·미지원 `cget` undef, `packed`/`gridded`/`packAfter`/`packAdjust` Adjuster 반환, `side`/`vert`/`slave` 계약, `SizeChange` 빈 문자열·`Mapped`/`slave_expand_off` 0·`Restore`/`packForget`/`delta_*` undef 정렬, IconList `configure` setter 빈 arrayref·미지원 `cget` undef·`browsecmd` setter/getter, `Add` 빈 문자열, `Get`/`Index`/`Selection`/`Curselection`/`See`/`DeleteAll`, `Invoke` command callback 반환 전파(무콜백 undef)를 정렬했다. 기존 adjuster/stage34 테스트 기대값을 갱신하고 회귀 t/stage87-compat.t 73건 추가

86단계 Tixish LabEntry·LabRadiobutton·Dialog·MsgBox·ErrorDialog 공개 메서드 반환·조회 계약 패리티에서는 LabEntry `configure` setter 빈 arrayref(list 문맥 empty)·미지원 `cget` undef, label/labelPack/Entry 위임·label setter/getter 계약 정렬, LabRadiobutton `configure` setter 빈 arrayref·미지원 `cget` undef·radiobuttons/variable/value/buttons 조회 계약 정렬, Dialog message/icon 전용 `configure` setter 빈 arrayref·list 문맥 empty·미지원 `cget` undef·title/text/bitmap row와 message/bitmap subwidget 계약 정렬, MsgBox `configure` setter 빈 arrayref·미지원 `cget` undef·message/detail/title/type/row 조회 계약 정렬, ErrorDialog `configure` setter 빈 arrayref·미지원 `cget` undef·`cleanupcode` undef 해제·appendtraceback/title 조회 계약 정렬. 회귀 t/stage86-compat.t 76건 추가

85단계 복합 위젯 Pane·Tiler·ProgressBar·Table 공개 메서드 반환·조회 계약 패리티와 Tiler Configure 재진입 행업 수정에서는 Tiler `Configure` 이벤트가 `QueueLayout`→즉시 `Layout`→`grid rowconfigure/columnconfigure` 재구성으로 무한 반복되며 `update`가 멈추던 문제를 idle 예약 기반 `QueueLayout`과 row/column weight 변경 감지로 수정했다. Tiler `configure` setter 빈 arrayref·미지원 `cget` undef, `QueueLayout` pending bit 반환, `Manage`/`moveto`/`scroll`/`LostSlave` pending bit 반환, `FocusIn` 1, `change_size` undef, `Configure` 업데이트 안정화와 기존 rows/columns/yscroll 확장을 검증했다. Pane `configure` setter 빈 arrayref·미지원 `cget` undef, `xview`/`yview` list 문맥 numeric 2값·scalar 마지막 fraction·setter undef, `Layout` undef, `QueueLayout` pending bit 반환·중복 호출 누적, `Manage` 3·`SlaveGeometryRequest` 1·`LostSlave` undef를 정렬했다. ProgressBar `configure` setter 빈 arrayref·미지원 `cget` undef, `ConfigChanged` 빈 문자열, `Destroyed` 빈 arrayref, `variable` Tk 8.4 계약(기존 variable 값 반환·새 variable에 복사, 기존 variable 없을 때 undef)을 정렬했다. Table `configure` setter 빈 arrayref·미지원 `cget` undef·`clear` 1 반환을 정렬하고 lazy 셀·`Create`/`put`/`totalRows` 확장은 유지했다. 기존 pane-autohide/progressbar/tiler/stage28 테스트 기대값을 갱신하고 회귀 t/stage85-compat.t 85건 추가

84단계 Tixish NBFrame·NoteBook·LabFrame·DialogBox 공개 메서드 반환·조회 계약 패리티 보강에서는 NBFrame `configure` setter undef, `pagecget`/`pageconfigure` 8개 탭 옵션 Tk 8.4 row·기본값(anchor `c`/`center`·bitmap undef·image `''`·justify `center`·label `undef`·state `normal`·underline `-1`·wraplength 0)·setter undef·option 오류, `info` `pages`/`active`/`focus`/`focusnext`/`focusprev`, `focus`/`activate`/`move` undef, `geometryinfo` width/height list_result, disabled 탭 `identify` 제외·삭제 active/focus 정리, NoteBook `configure` setter 빈 arrayref·`add` 자동 raise 제거(초기 `raised` undef), `pagecget` 탭 옵션 기본값·`createcmd`/`raisecmd` `Tk86::Callback` 래핑, `pageconfigure` Tk 8.4 noargs 0·single undef·setter undef, `page_widget` setter/삭제/무인자 문맥, `info`/`focus`/`activate`, `raise` callback 반환 전파·disabled 처리, `delete` 반환 `''`·누락 경고 1·active 삭제 시 다음 페이지 raise, LabFrame 기본 label subwidget 생성·`labelside` 직접 setter `pack`/`form` 반환과 configured getter 유지·잘못된 side 오류·`configure` setter 빈 arrayref·미지원 `cget` undef, DialogBox 기본 title/class `DialogBox`·title row default `DialogBox`·background `#d9d9d9`/row default undef·`configure` setter 빈 arrayref·`SelectButton`/`Exit` label 반환·`selected_button`/`default_button`/`cancel_button` 호환 필드·미지원 `cget` undef를 정렬했다. 기존 nbframe/notebook/widgets2/stage12/33 테스트 기대값을 갱신하고 회귀 t/stage84-compat.t 223건 추가

83단계 Tixish ItemStyle·FloatEntry·Balloon·BrowseEntry 공개 메서드 반환·조회 계약 패리티 보강에서는 ItemStyle `configure` setter undef, FloatEntry `value` setter undef·`invoke` callback 반환 전파·`post`/`unpost` undef·`configure` setter 빈 arrayref·unpost 후 manager undef, Balloon `configure` setter 빈 arrayref·`attach` 1·`detach` 제거된 client hashref·`GetOption` 미지원 옵션 undef·`Subclient` setter 값/무인자 getter undef·clear·`SetStatus`/`ClearStatus`·`ButtonDown` 빈 문자열·`ButtonUp` 1·`Deactivate` undef·`Motion` 빈 문자열, BrowseEntry `choices` setter 현재 variable 값·getter list/arrayref 문맥·`insert`/`delete`/`shrinkwrap`/`space` undef·`limitheight`/`updateListWidth(long)`/`configure` setter 빈 arrayref·`updateListWidth(short)`/`state` setter/`ButtonHack` 빈 문자열·`Popdown`/`LbClose`/`LbCopySelection` 0·`BtnDown` 1/0·`LbChoose(x,y)` 좌표 계약과 index 확장 병행·popup `_BE_popped` 호환 필드·미지원 cget undef를 정렬했다. 기존 floatentry/browseentry/balloon-screen/stage9/25/45 테스트 기대값을 갱신하고 회귀 t/stage83-compat.t 164건 추가
82단계 HList·TList·TixGrid Tk 8.4 반환·조회 계약 패리티 보강에서는 HList text DItem 기본 옵션 행(-itemtype/-style/-text/-underline)과 entry/item/header/indicator configure·cget/entrycget 옵션 검증, setter·생성·삭제·anchor·dragsite 반환 undef, itemDelete column 0 오류·header/indicator size list/arrayref·columnWidth setter undef·info size/dragsite 계약과 geometryinfo 4분할 반환을 정렬했다. TList insert option-pair/삽입 index 반환, text DItem entryconfigure 4행·default 빈 필드·setter undef, anchor/clear·dragsite/dropsite set/clear undef 및 info dragsite/dropsite 오류, selection get 제거·nearest(x,y) 시그니처·range delete 사이트 정리, entrycget state/default·unknown option 오류를 정렬했다. TixGrid entrycget/entryconfigure 기본 옵션·누락 셀/옵션 오류·setter undef, size raw setting 문자열/기본 char 값·setter undef·index 필수, nearest/index scalar arrayref, anchor/dragsite/dropsite set/clear undef·clear 후 [-1,-1], selection get 제거·info anchor 제거·format callback 전용·bdtype 좌표 필수·editApply/geometryinfo 계약을 정렬했다. 기존 hlist/tlist/tixgrid/stage11/12/21/72/list-dragdrop/tix-behavior/tixgrid-external 테스트 기대값을 갱신하고 회귀 t/stage82-compat.t 298건 추가
81단계 Tree·DirTree·Dirlist Tk 8.4 모드·인디케이터·정렬·콜백 계약 패리티 보강에서는 Tree의 open/close 모드와 `+`/`-` 인디케이터를 Tk 8.4 의미로 정렬하고 `setmode`/`autosetmode`·직접 `_open`/`_close`·`open`/`close`/`Activate`·custom opencmd/closecmd·`add_pathimage` 반환/이미지 매핑·`LeftRight` 방향을 수정했다. DirTree·Dirlist 기본 이름 정렬을 코드포인트 순서로 맞추고 DirTree `dirnames` scalar count·`set_dir` target close indicator·`OpenCmd`/`CloseCmd` mode 유지와 openwait 지연을 정렬했다. 기존 `tree.t`·`stage9-tix-parity.t`·`stage39-compat.t`·`stage72-compat.t`·`dirtree.t` 기대값을 갱신하고 회귀 `t/stage81-compat.t` 103건을 추가했다.
80단계 Listbox·Entry·Spinbox·Scale·Scrollbar·Canvas·Text 위젯 메서드 반환·조회 계약 패리티 보강에서는 Widget `_dispatch_void` 헬퍼를 추가하고 Listbox·Entry·Spinbox·Scale·Scrollbar·Canvas·Text의 setter·action 반환을 `undef`로 정렬했다. Listbox `itemcget`·Canvas `itemcget`·Text `tagCget`·Spinbox/Scale/Scrollbar `identify`·Text `search`/`mark`의 빈 조회 결과를 `undef`로 정규화하고, Scrollbar `delta`/`fraction`이 Tk 8.4처럼 소수 수치 인자를 정수로 절단하고 `%g` 형식으로 반환하도록 정리했다. 기존 `t/stage68-compat.t` xview/yview setter·`t/stage11-compat.t` identify·`t/hlist.t` xview 기대값을 갱신하고 회귀 `t/stage80-compat.t` 390건을 추가했다.
79단계 Tk 공통 유틸리티·Widget 보조 메서드 계약 패리티 보강에서는 `Tk86::lsearch`를 Tk 8.4처럼 arrayref-first 정확 비교로 수정하고 `getNextFocus`/`getPrevFocus` 내부 호출을 정렬했다. `splitList`/`SplitString`이 Tcl interpreter 초기화 전에도 quotes/braces/backslash를 파싱하는 pure-Perl fallback을 추가하고, `Tk86::interps`는 scalar arrayref·list 이름 목록을, `Time_So_Far`는 high-resolution 경과 시간을 반환하도록 정렬했다. Widget/Tk `send` 래퍼를 추가하고 `SetAmpText`·`AddBindTag`·`SetBindtags`·스크롤 클래스 바인딩 헬퍼·`AltKeyInDialog`·`Wm::SetBindtags` 반환을 `undef`로 정렬했다. 회귀 `t/stage79-compat.t` 51건을 추가했다.
78단계 Widget winfo·갱신·After 객체·Wm 반환 계약 패리티 보강에서는 `Tk86::Widget::winfo`의 `parent`/`toplevel`은 widget 객체를 반환하고 `cells`는 scalar 셀 수로 유지하며, `containing`/`Containing`은 widget 객체를 반환하도록 정렬했다(Panedwindow Cursor 포함). Widget·MainWindow·Toplevel `update`/`updateIdletasks`/`idletasks`는 `undef`를 반환하고 `Tk86::idletasks`도 `undef`, `Tk86::updateWidgets`는 widget 반환을 유지한다. Widget `after`/`afterIdle`은 `Tk86::After` 객체를 반환하고 `afterInfo`는 After 객체의 mode/time/callback과 무인자 목록/scalar 문맥을 Tk 8.4처럼 처리하며 `Receive` 별칭으로 send를 거부한다. `Tk86::Wm::wm`은 빈 Tcl 결과를 `undef`로 정규화하되 title/iconname의 빈 query 문자열은 보존하고, `protocol`/`command` 목록 조회와 `stackorder` arrayref, 미설정·해제 protocol getter `undef`, protocol setter `undef`/명시적 undef clear를 정렬했다. MainWindow·Toplevel의 title/geometry/wmAttributes/wmManage/wmForget/wmStackorder/wmIconphoto와 Toplevel WM `_dispatch`가 공통 wm 계약을 따르며 attributes 단일 옵션 조회는 scalar를 유지한다. 기존 widget/parity86/widget-api/p3 기대값을 Tk 8.4 계약으로 갱신하고 회귀 `t/stage78-compat.t` 137건 추가했다.
77단계 Widget selection·clipboard·busy·bell·scaling/useinputmethods 공통 편의 계약 패리티 보강에서는 `SelectionOwn`/`SelectionClear`/`SelectionHandle`이 Tk 8.4처럼 `-selection`/`-command`/`-type`/`-format` 옵션과 기존 위치 인자를 함께 수용하고 `undef`를 반환하도록 정렬했다. `SelectionOwner`/`SelectionExists`는 소유 위젯 또는 `undef`를 반환하고 X11 `XGetSelectionOwner` XS 브리지로 외부 소유자 XID/없음까지 판정하며 `SelectionOwn -command` lost callback과 핸들러 토큰을 수명 주기에 맞춰 정리한다. `SelectionGet`은 Tk 8.4식 `UTF8_STRING`→`STRING` fallback과 `-selection`/`-type`/target 파싱을 지원하고 Text `ButtonRelease-2` 바인딩에 `break`를 추가해 중복 붙여넣기를 막았다. widget `clipboardClear`/`Append`/`Set`·`bell`·`Busy`/`Unbusy`·`busyHold`/`busyForget`은 `undef`, `scaling` setter는 `undef`, `useinputmethods` setter는 결과 상태, `inactive`는 query/reset 인자를 전달하도록 정렬했다. 회귀 `t/stage77-compat.t` 69건을 추가했다.
76단계 Widget geometry manager subcommand dispatch·반환·조회 계약 패리티 보강에서는 `Tk86::Widget::pack`/`grid`/`place`가 Tk 8.4처럼 `configure`/`forget`/`info`/`propagate`/`slaves` 및 grid의 `bbox`/`location`/`size`/`remove`/`rowconfigure`/`columnconfigure` 하위 명령을 직접 디스패치하도록 정렬했다. 정상 배치 호출은 widget을 반환하고 configure/propagate/forget/remove 및 `packForget`/`gridForget`/`placeForget`/`gridRemove`는 `undef`를 반환한다. `pack`/`grid`/`place`의 info·slaves·bbox·size·location은 list/arrayref 문맥과 widget 객체 변환을 유지하고, `gridColumnconfigure`/`gridRowconfigure`는 옵션 단일 조회는 scalar·전체 조회는 list_result로 반환한다. `placeConfigure` 무인자 조회는 11개 5필드 옵션 행을 반환하고 setter·`packConfigure`/`gridConfigure`는 `undef`를 반환한다. 회귀 `t/stage76-compat.t` 77건을 추가했다.
75단계 Widget bind/event 반환·조회와 Callback Tcl script 계약 패리티 보강에서는 `Tk86::Callback`이 Tcl script를 래핑해 `as_string`과 `Call`로 평가하고 빈 script·저장 인자 오류를 처리하도록 확장했다. `Tk86::Widget::bind` query는 추적 콜백과 외부 Tcl script 모두 `Tk86::Callback` 객체로 반환하고 바인딩이 없으면 `undef`를 반환하며, `bind` setter·clear·`unbind`·`eventAdd`·`eventDelete`·`eventGenerate`·`bindtags` setter가 `undef`를 반환하도록 정렬했다. CanvasBind alias도 같은 계약을 따르고 기존 `callback-lifecycle.t`·`tagbind-lifecycle.t`·`stage68-compat.t` 테스트를 Tk 8.4 반환 계약으로 갱신했으며 회귀 `t/stage75-compat.t` 32건을 추가했다.
74단계 Widget focus traversal·grabCurrent·focus/grab 저장 복원 계약 패리티 보강에서는 `Tk86::Widget::focusNext`/`focusPrev`가 `getNextFocus`/`getPrevFocus` 대상으로 `tabFocus`를 수행해 실제로 focus를 이동하고 `undef`를 반환하도록 정렬했다. `tabFocus`·`focus`·`focusForce`·`grab`·`grabSet`·`grabGlobal`·`grabRelease`·`focusFollowsMouse`는 `undef`를 반환하고, `focusLastfor`·`grabCurrent`는 widget 객체 또는 `undef`를 반환한다. `grabSave`는 객체 기반 local/global 복원 closure를 제공하고 `SaveGrabInfo`는 상태 문자열 또는 빈 문자열을 반환하며 grab 객체/상태를 보관한다. `SetFocusGrab`/`RestoreFocusGrab`·`Busy`·`Balloon` grab 검사와 MainWindow Tab dispatch를 객체 기반 계약에 맞추고, Entry `tabFocus` 반환형을 정렬했다. 기존 focus/grab 테스트를 Tk 8.4 반환·객체 계약으로 갱신하고 headless X용 focus 강제를 보강했으며 회귀 `t/stage74-compat.t` 63건을 추가했다.
73단계 Menu 편의 메서드 반환·Menu::Item·Cascade 옵션 계약 패리티 보강에서는 `Tk86::Menu`의 `command`/`cascade`/`checkbutton`/`radiobutton`/`separator`가 Tk 8.4처럼 `Tk86::Menu::Button`/`Cascade`/`Checkbutton`/`Radiobutton`/`Separator` wrapper를 반환하고 `separator`가 인자를 수용하도록 정렬했다. `add`/`insert`/`entryconfigure` setter·`activate`는 `undef`를 반환하고 비활성 `invoke`의 빈 결과도 `undef`로 정규화했다. `Menu::Item::configure`의 `undef` 반환·separator 인덱스·label 기반 이동 추적을 정리하고, `Cascade`가 `-postcommand`·`Name`·`-menuvar`를 서브메뉴에 전달하며 파괴된 서브메뉴를 Tk 8.4식 경고와 함께 재생성하도록 보강했다. 기존 `menu-clone.t`·`parity86.t`·`menubutton.t`·`stage11-compat.t` 기대값을 갱신하고 회귀 `t/stage73-compat.t` 59건을 추가했다.
72단계 HList 삽입·addchild와 Dirlist·DirTree Tk 8.4 파일 분류·경로 패리티 보강에서는 `Tk86::HList::add`가 `-before`/`-after`/`-at` 삽입 위치와 동일 부모 검증, 누락 부모·중복 항목·비숫자 위치 오류를 처리하고 생성 전용 옵션을 항목에 저장하지 않도록 정렬했다. `addchild`가 옵션을 받아 `parent.0`/최상위 숫자 이름과 빈 기본 텍스트를 생성하며 삭제 후에도 자식 번호를 재사용하지 않는다. 슬래시 separator의 루트 `/` 부모·깊이 해석을 보강했다. `Tk86::Dirlist`는 디렉터리·텍스트·C 소스·일반 파일에 `choose_image`별 아이콘을 적용하고, `Tk86::DirTree`는 `/` 루트와 전체 경로 체인, 대상 디렉터리의 초기 close 모드·indicator, 부모 기준 정렬 삽입, 기존 항목 표시를 Tk 8.4 의미로 정렬했다. 회귀 `t/stage72-compat.t` 91건을 추가했다.
71단계 Xrm 자원 패턴·우선순위·clear와 eventInfo/caret 문맥 계약 패리티 보강에서는 `Tk86::Xrm`이 와일드카드·클래스 패턴을 평가하고 `widgetDefault`/`startupFile`/`userDefault`/`interactive` 숫자·약어 우선순위와 동일 우선순위 최신 항목을 선택하도록 정렬했다. `clear`는 패턴/전체 삭제 후 남은 자원을 Tcl 옵션 DB에 우선순위와 함께 재등록하며, 잘못된 우선순위를 거부하고 raw Tcl 옵션 DB fallback을 유지한다. `Tk86::Tk::caret`과 `Widget::eventInfo`는 list 문맥에서 Tcl 리스트를 분리해 반환하고 scalar 문맥은 raw 값을 유지하며, `Tk`·Widget `optionClear`가 호환 패턴 인자를 수용한다. 회귀 `t/stage71-compat.t` 38건을 추가했다.
70단계 Variable·ListVariable·HashVariable tie 연산·trace·rollback 패리티 보강에서는 `Tk86::ListVariable`의 `SPLICE` 음수 길이를 Perl 의미론에 맞게 수정하고, `ListVariable`·`HashVariable` 변이 연산에 syncing/destroyed 가드를 추가했다. Tcl 쓰기 trace가 리스트 원소 인덱스·해시 키를 전달하고 반환값으로 저장 값을 갱신하도록 `_store_from_tcl`을 정렬했으며, Perl-side sync 실패 시 Perl 값과 Tcl 변수 값을 모두 이전 상태로 복원하도록 scalar·array·hash `STORE`/`FETCH`/`Set`·목록 변이 rollback을 보강했다. 회귀 `t/stage70-compat.t` 115건을 추가했다.
`WidgetOptions` registry와 `configure`/`cget` 병합으로 네이티브·Tk86 전용 옵션을
모두 노출하고 Tcl 별칭 행도 정식 5필드 행으로 정규화했다. 각 위젯의 원본 세부
동작은 `TK86-PARITY.md`의 알려진 격차에 따라 계속 보완한다.

`TixGrid`에는 실제 `dragsite`/`dropsite` 상태와 마우스 드래그 바인딩을 추가했다.
드래그 중 점선 피드백과 `-dragcmd`, 드롭 시 `-dropcmd`, 캔버스 가상 이벤트
`<<TixGridDrag>>`·`<<TixGridDrop>>`을 제공하며 이미지 셀도 동일하게 드래그/드롭된다.
외부 호출용 `dragsiteSet`/`Clear`·`dropsiteSet`/`Clear`와 `-dragcommand`/`-dropcommand`
별칭도 지원한다. 이어서 `TList`와 `HList`에도
드래그/드롭 소스·대상 상태, `-dragcommand`·`-dropcommand` 콜백,
`<<TListDrag>>`·`<<TListDrop>>`·`<<HListDrag>>`·`<<HListDrop>>` 가상 이벤트를
추가했다. 배열·해시 변수의 Tcl 동기화 실패 시 Perl 상태를 되돌리는 롤백과,
Tcl write trace 오류 뒤 값 객체 참조계수를 안전하게 정리하는 경로도 보강했다.
`TextUndo` undo/redo는 태그 범위와 마크 위치를 함께 복원하고, `TextEdit`는
`KeyRelease`·`ButtonRelease-1`에서 커서 주변 쌍을 자동 강조한다. `Derived`는
해시 대상 ConfigSpecs와 파괴 시 ConfigSpecs·값·advertised 정리를 보강했고,
Button 계열 `Invoke` 호환 메서드와 Optionmenu configure 조회·native 옵션 위임,
Menubutton Post/Unpost/PostFirst/Enter/Leave/FindMenu와 menu 편의 API,
Entry wordstart/wordend/deltainsert/Backspace/Transpose/Paste/getSelected/SeeInsert,
Text·Entry·Listbox·Canvas의 실제 CamelCase 메서드와 Text 선택·오버스트라이크·줄 이동·태그 텍스트 API, Entry/Text 표준 Cut/Copy/Paste 가상 이벤트, Menubutton Motion/ButtonDown/ButtonUp, Text·TextUndo EditMenuItems,
TextUndo Push/Pop·OperationMode·FileName·Load/Save·IncludeFile·FileMenuItems·ConfirmDiscard,
Text FindAll/FindNext/FindAndReplaceAll/ReplaceSelectionsWith·FindPopUp/FindAndReplacePopUp,
TextUndo 선택 줄 번호·prefix 삽입/삭제, TixGrid CopyCell/CutCell/PasteCell·SelectionOwnCell
클립보드/PRIMARY 연동과 드래그 시작 PRIMARY export, Listbox/TList/HList/TextList 선택·클립보드 API와
Listbox Cut/Paste/Clear 바인딩, Balloon 화면 경계 보정, TextUndo lowercase insert/delete·InsertKeypress
병합·오버스트라이크·clipboard/column clipboard, TextList 전용 bindtags·방향키·Copy/Cut/Paste/SelectAll/Clear,
TextEdit GUI callback index·schedule/cancel/restart와 Text SetCursor, TixGrid/HList/TList 방향키·Home/End·space/Return
탐색, TixGrid·HList Shift/Ctrl 클릭 선택, TixGrid Shift+방향키 범위 확장, TList native selection anchor 동기화와
TextUndo Column_Copy_or_Cut 직접 호출 undo, GlobCount/addGlobStart/addGlobEnd 그룹 undo,
TextEdit searchForBaseCharacterInPair, Adjuster 드래그 크기 조절·-delay 가이드,
NoteBook 탭 폭 자동 축소·drag 재배치, Table viewport 밖 셀 unmapped·visibleCells,
Table rows/columns 축소·Create·scrollbars/fixedrows/fixedcolumns, Animation GIF 다중 프레임 분해,
Font Pattern·X11 field·Clone, LabFrame acrosstop place 레이아웃·option 매핑,
Scrolled corner 배경 상속, Tiler grid weight·ScrlTiler, NBFrame -dynamiclayout 탭 폭 축소,
IconList drag 범위 선택·자동 스캔, Table -lazycells proxy 셀, FileSelect filetype Optionmenu,
ColorSelect palette Add/Delete, Dirlist slash separator·정렬 옵션, TList image entry mode,
DirTree name/size/date/type 정렬, Canvas autocrollregion, ColorEditor 상태 Toplevel,
Menubutton Enter/Leave 이벤트 바인딩, Animation GIF delay/loop/disposal, TixGrid -editclass,
TList image mode callback 연동, TextList character/tag/mark API, Animation partial-frame GIF,
TixGrid PRIMARY PasteSelection/DropSelection, TextUndo 진행 팝업, Animation frame별 metadata/composition,
Derived 중첩 DESCENDANTS·alias chain, Dirlist/DirTree 심볼릭 링크 marker, ColorEditor palette 위임,
Scrolled `-autohidetime` 지연 숨김, Balloon `-statusbar`·`-balloonposition`, Pane 스크롤바 자동 숨김,
NBFrame `-tabscroll`, TextList 태그·마크·selection 보존 편집, Adjuster `-restore`, NoteBook `-dynamicgeometry`,
Font `Name` 리스트 문맥, LabRadiobutton 기본 variable/option 위임, Dirlist 배치 지연 로딩,
변수 중첩 직접 수정 `Sync`, Tree `-openwait` 비동기 열기, TextUndo glob/가상 이벤트,
HList ItemStyle 적용, ColorSelect `-palette` 편집, Menubutton 파괴 수명, HList/Tree 배치 드로,
실제 X11 XDND drop target/source, TixGrid 외부 export, Tiler geometry 요청 전달, Tk palette 엔진,
클래스/전역 바인딩 수명, 27개 위젯 옵션 왕복, ttk 18개 위젯 옵션·수명, MsgBox 표시 옵션, DialogBox 버튼/콜백, IconList 셀 크기·autocenter·anchor, BrowseEntry label 옵션, FileSelect regexp/다중 선택, Wm 편의 메서드, Dialog 옵션, FBox 디렉터리 선택·공개 UI/콜백 메서드·FDialog 래퍼, Menu::Cascade pack, TixGrid GoState_* 상태 머신·-itemtype/-floatingcols/-floatingrows/-sizecmd, Table/Pane/NoteBook geometry manager/Derived 호환 훅, DialogBox/Dialog/MsgBox focus/grab·색상·버튼 세부, DirTreeDialog 옵션 전달, ErrorDialog append, trace 단위 삭제, Xrm clear, TixGrid selectunit, After repeat,
Animation 제어 API, FloatEntry 바인딩, HList XDND target/export, TList image XDND 전달,
Balloon motion/cancel 명령, TixGrid 조회/이동·가변 크기·formatcmd·고정 마진·정렬,
ttk theme/element/layout 세부 동작, 고정 마진 XDND export/drop,
TextUndo 파일 팝업/SaveAs 폴백, Widget winfo/wm 편의 메서드, Font/Image 유틸리티,
TixGrid geometryinfo 뷰포트, pack/grid/place/event/grab/focus/font 서브메서드,
FontChooser/DialogBox/Dialog/ErrorDialog와 ColorDialog/FileSelect/Scrolled/ColorSelect configure,
NoteBook/NBFrame pageconfigure, TixGrid/HList/TList/Menu entryconfigure 조회,
TixGrid 셀 텍스트/이미지 색상·정렬/패딩·폰트/전경·배경, disabled 상태, selection toggle도 검증했다. 배포판에는
`Tk86`·`Tk86::TixGrid` POD, `demos/` 예제 2개, `images/` 자원 6개와
`Tk86::Resources` 경로 조회를 포함했고, `make install`이 데모·이미지와
man page를 함께 설치한다.

## 24. 다음 단계 및 잔여 과제

> §18~21의 Phase 14~17 테스트 수치는 각 Phase 완료 당시의 기록이다. 현재 전체 검증 기준은 §23·§26과 [`TK86-PARITY.md`](TK86-PARITY.md)의 검증 절을 따른다.

2026-12-18 기준으로 기존 Tk 804.036 각 모듈의 최상위 `sub` 이름을 Tk86 클래스의 `can()`으로 대조해 **51개 모듈·235개 이름**의 기계적 잔여 목록을 재분류했다. 상세 분류와 근거는 [`TK86-PARITY.md`](TK86-PARITY.md)의 “잔여 메서드 격차 분류” 절에 기록했다.

- **(완료) P1 런타임·수명 검증**
  - `Derived` ConfigSpecs·파괴 수명·`ConfigChanged` 계약과 callback array 위젯 우선 인자
  - 외부 Tcl `bind` 교체 감지와 Widget·Canvas·Text stale callback 정리
  - `Tk86::IO` `linecommand` 예외 시 채널·callback·버퍼·자식 프로세스 정리
  - Binary/bytearray·invalid UTF-8·NUL·non-BMP·taint 경계의 callback/bind/variable trace 전파
  - 직접 링크 8.6.0/8.6.17/8.6.18·prefix 이동·런타임 라이브러리 분리·fork/thread 정책
  - 번들 JPEG 6b 폴백 최신 전체 회귀 및 간헐 GUI 플레이크 테스트 안정화
- **P2 공개 호환 보완**
  - (완료) FBox/FDialog 공개 UI·콜백 메서드 29개와 `FileSelect::FDialog`, `Menu::Cascade` `pack`·편의 메서드
  - (완료) TixGrid 레거시 `GoState_*` 상태 머신 핸들러 54개와 `-itemtype`·`-floatingcols`·`-floatingrows`·`-sizecmd`·selection 의미·수명 정리
  - (완료) Table/Pane/NoteBook geometry manager/Derived 호환 훅 28개와 Widget geometry 보조 메서드
  - (완료) DialogBox/Dialog/MsgBox의 옵션·색상 전파·포커스·grab·global grab·버튼/키보드 세부
- **(완료) P3 내부·공개 호환 정리**
  - 7단계: P3 후보 112개 중 84개와 Tk.pm 공개 편의 API 32개 구현
  - 8단계: 남은 28개(`Tk_cmd` 22개 위젯, `form` 2개, `propertyRoot`, `Trace` `destroy`/`fetch`/`store`) 구현
  - Widget 명시 생성자·Scrl* 메서드·Construct/Delegates/DelegateFor, Derived Subconfigure/helper, MainWindow InitBindings/WMSaveYourself/apply_command_line
  - After·Animation·Balloon·Canvas·Clipboard·ColorSelect·DummyEncode·Event::IO·Font·Frame·Image·ItemStyle·MsgBox·ProgressBar·Reindex/ReindexedText·Tree·Wm 호환 helper
  - X11 `property`/`propertyRoot` XS 브리지, `form` geometry manager, `Trace` Tie::Watch 호환 메서드
  - 모듈 감사 및 Tk.pm 공개 API 감사 잔여 0개
- **(완료) Tix 코어·Tixish 패리티 보강**
  - HList 원본 옵션·`info item` indicator/column 판별·indicator 이벤트 상태 머신·`sizecmd`
  - Tree `IndicatorCmd`, TList 원본 옵션·disabled 상태, NBFrame 위젯/탭 옵션과 스타일
  - Balloon arrow 이미지·pointer·postcommand·statusbar textvariable·client 수명, BrowseEntry colorstate/buttontakefocus/choices, DirTree 경로 계층·이미지·`-value`·`dircmd`
  - 회귀 `t/stage9-tix-parity.t` 134건 추가
- **(완료) 업스트림 Tk 동작·반환형 패리티 보강**
  - `Widget::cget`/`configure` font/image 객체 반환, `Image` 문자열화, `pathname` 문자열, `bindDump` 상세 형식
  - `after`/`afterIdle`/`afterCancel` bare delay·추가 인자·배열/객체 콜백, `Trace` 전체 삭제, `ListVariable::EXTEND`
  - `-cursor` 배열 cget, `wmTracing`, `Labelframe::CreateOptions`, `Optionmenu` configure 행, Checkbutton/Radiobutton 기본 변수, 스크립트 기반 `appname`
  - 회귀 `t/stage10-compat.t` 55건 추가
- **(완료) 업스트림 Tk 생성 메서드·옵션·반환형 패리티 보강**
  - `Tk::Methods`/`Tk::Submethods` 공개 alias 보강과 기존 custom 메서드 보호
  - Optionmenu 변수 공유/분리, Menu 문자열화·`-menu` 객체 반환, Photo configure 행·inuse/image/transparency
  - Widget exists/image/fontSubfonts, Scrolled 소문자 Subwidget alias, Wm unprefixed 메서드·protocol 정리, Tk clipboard/option/mwm helper
  - HList/TList select·index·delete variants·selectionClear 범위 보강 및 회귀 `t/stage11-compat.t` 454건 추가
- **(완료) 컨텍스트별 Tcl 리스트·옵션 행 반환 패리티 보강**
  - XS `invoke_list_obj`와 `invoke_list`/`list_result`·`splitList` 확장으로 scalar/list context·빈 목록·중첩 리스트 반환 통일
  - Widget/Entry/Listbox/Text/Canvas/Image/Menu/Panedwindow/Tix 계열의 목록·geometry·winfo·font·wm 조회와 단일 옵션 5필드 행 반환 보강
  - 파생 위젯 `_custom_option_row`의 list/arrayref 반환 통일 및 회귀 `t/stage12-compat.t` 535건 추가
- **(완료) 콜백 인자·Ev·XEvent·bindDump 패리티 보강**
  - 옵션 callback command-name 누출 제거, CODE·ARRAY·객체 메서드·`Tk86::Callback`·`cget` Callback 객체 호환
  - Entry validate/invalidcommand placeholder/type, Spinbox·Text dump·Listbox/Scale/Menu callback 인자 보강
  - `Tk86::Ev` field/format/nested callback, bind script `%` 필드 기반 `Tk86::XEvent`, `bindDump` 상세 출력과 회귀 `t/stage13-compat.t` 73건 추가
- 옵션 별칭 5필드 행·`-vcmd`/`-invcmd` callback/default, Frame/Labelframe/Toplevel/MainWindow/Menu/Canvas·ProgressBar 레거시 옵션, LabEntry/FileSelect `-label*`·FileSelect label/listbox 위임, 파생 foreground/fg와 HList/Dirlist/TList 옵션 보강 및 회귀 `t/stage14-compat.t` 704건 추가
- Derived 자동 background/foreground ConfigSpecs·ConfigAlias 복원, 파생·복합 위젯 생성자/런타임 색상 전파와 `-bg`/`-fg` 별칭, Labelframe 생성자 foreground·Pane/FileSelect/HList 내부 위젯 색상 적용 보강 및 회귀 `t/stage15-compat.t` 177건 추가
- Optionmenu 기본값·`-font` 메뉴 전파, Menu `entrycget`/`entryconfigure` `-menu` 객체 반환, ROText Replace 제거 Search·Copy-only Edit 메뉴·Next/space·Prior/BackSpace 스크롤 재매핑·편집/Paste 차단, Clipboard `clipboardOperations` 호환 보강 및 회귀 `t/stage16-compat.t` 78건 추가
- Text F1/F2/F3 컬럼 클립보드·ButtonRelease-2·Button-3·Destroy·문자열 디스패처와 TextUndo/TextEdit/ReindexedText 적용, ReindexedROText read-only ClassInit·태그 인덱스 변환, Menubutton Return/Motion/PostFirst FirstEntry·Optionmenu Return·XMouseWheelBind 정리 및 회귀 `t/stage17-compat.t` 57건 추가
- Canvas XYscrollBind 키보드/휠 스크롤, Entry Escape selectionClear, Spinbox Entry 바인딩 상속·휠 `<4>`/`<5>` invoke 보강 및 회귀 `t/stage18-compat.t` 48건 추가
- ReindexedText tag/mark/dump/search 인덱스 핸들러 arrayref 역참조 수정, `_install_aliases` 대상 메서드 경유, Text tagNextrange/tagPrevrange/tagNames tag 경유 보강 및 회귀 `t/stage19-compat.t` 28건 추가
- MainWindow 자동 InitBindings·`::tk86MainWindowAction` 문자열 디스패처, Button Return invoke, TextUndo/TextEdit Undo/Redo·F5~F8 클래스 디스패처 바인딩 보강 및 회귀 `t/stage20-compat.t` 59건 추가
- HList/TList 키보드·마우스·휠·AutoScan 바인딩과 `::tk86TListAction` 선행 디스패처, selection/anchor 분리, KeyboardBrowse/KeyboardActivate·disabled·image 모드 보강 및 회귀 `t/stage21-compat.t` 74건 추가
- TixGrid 공개 이벤트 메서드 바인딩·Control-B1-Motion·AutoScan leave/enter·anchor 우선 키보드 활성 셀·disabled 차단 보강 및 회귀 `t/stage22-compat.t` 68건 추가
- NoteBook configure 반환형 수정, NBFrame 옵션 노출·탭/본문 스타일 전파, NoteBook/NBFrame Tk 8.4 기본값 정렬 및 회귀 `t/stage23-compat.t` 119건 추가
- IconList Tk 8.4 기본 옵션, Canvas bindtags 정리, Control/Shift/Double/Leave/Enter/KeyPress/scan/Home/End 바인딩, CancelRepeat 보강 및 회귀 `t/stage24-compat.t` 80건 추가
- Balloon Tk 8.4 기본값·configure 메타데이터·ClassInit all 태그 바인딩·상태 필드/별칭·전역 Motion·Popup 슬라이드 포인터·Deactivate/Subclient/Verify/반복 타이머/파괴 정리 보강 및 회귀 `t/stage25-compat.t` 156건 추가
- ProgressBar Tk 8.4 기본값·configure 메타데이터·ClassInit XYscrollBind/Configure 바인딩·0 크기 자동 기하·미설정 value의 from 추적·색상/전경 별칭 동기화 보강 및 회귀 `t/stage26-compat.t` 149건 추가
- Table Tk 8.4 기본값·configure 메타데이터·ClassInit Configure/FocusIn/XYscrollBind 바인딩·네이티브 Frame 옵션 동기화·scrollbars 방향 재배치 보강 및 회귀 `t/stage27-compat.t` 106건 추가
- Pane·Tiler Tk 8.4 기본값·configure 메타데이터·ClassInit Configure/FocusIn(YscrollBind) 바인딩·네이티브 Frame 옵션 동기화·생성자 옵션 추출 보강 및 회귀 `t/stage28-compat.t` 127건 추가
- Adjuster Tk 8.4 기본값·configure 메타데이터·ClassInit Configure/Unmap/Map 바인딩·widget/side/delay/restore 상태 동기화·background/foreground 전파 보강 및 회귀 `t/stage29-compat.t` 77건 추가
- Dirlist·DirTree Tk 8.4 기본값·configure DB/class/default 행·directory/value/dircmd/image 옵션 동기화·dircmd undef 해제·정렬 경고 정리 보강 및 회귀 `t/stage30-compat.t` 106건 추가
- BrowseEntry Tk 8.4 기본값·configure DB/class/default 행·`-command`/`-options` 별칭 행·`SetBindings` bindtags 보강 및 회귀 `t/stage31-compat.t` 145건 추가
- ColorSelect·ColorEditor Tk 8.4 configure DB/class/default 행·ColorEditor 부모 Descendants 기본 widgets·left_ptr 기본 커서 보강 및 회귀 `t/stage32-compat.t` 147건 추가
- DialogBox·MsgBox·ErrorDialog Tk 8.4 configure DB/class/default 행·MsgBox 기본값·ErrorDialog cleanupcode undef 해제 보강 및 회귀 `t/stage33-compat.t` 194건 추가
- Scrolled·AddScrollbars Tk 8.4 configure DB/class/default 행·대상 위젯 옵션 행 위임·AddScrollbars 초기 배치 default/current 보존 보강 및 회귀 `t/stage34-compat.t` 96건 추가
- FileSelect·FBox Tk 8.4 configure DB/class/default 행·`-width`/`-height` 목록 전달·FBox title/type/force/sortcmd 행·type별 title 보강 및 회귀 `t/stage35-compat.t` 254건 추가
- ColorDialog·FloatEntry·LabEntry·LabFrame·LabRadiobutton Tk 8.4 configure DB/class/default 행·ColorDialog color/space/title·FloatEntry value/command/highlightthickness·LabEntry label METHOD/packInfo·LabFrame labelside/border/relief/background·LabRadiobutton radiobuttons/variable/value 추적 보강 및 회귀 `t/stage36-compat.t` 384건 추가
- NoteBook·NBFrame Tk 8.4 configure DB/class/default 행·NoteBook borderwidth/relief 노출·NBFrame borderwidth 2/relief sunken 기본값과 Tk86 확장 옵션 행 정렬 보강 및 회귀 `t/stage37-compat.t` 608건 추가
- Optionmenu Tk 8.4 configure 5필드 DB/class/default 행·`-bd` canonical 조회·전체 행 5필드/고유성/현재값 갱신 보강 및 회귀 `t/stage38-compat.t` 251건 추가
- Tree Tk 8.4 configure 5필드 DB/class/default 행·기본 문자열 콜백·HList 문자열 메서드 콜백 처리·OpenCmd/CloseCmd 중복 호출 방지·전체 행 5필드/고유성/현재값 갱신 보강 및 회귀 `t/stage39-compat.t` 310건 추가
- TextList·ReindexedText Tk 8.4 단일 configure SUPER 위임·TextList 기본값/configure 5필드 DB/class/default 행·전체 행 5필드/고유성/현재값 갱신 보강 및 회귀 `t/stage40-compat.t` 374건 추가
- HList Tk 8.4 기본값/configure 5필드 DB/class/default 행·ignoreinvoke/opencmd/closecmd 단일 configure 오류 해소·Tree indicator/indent 기본값 유지 보강 및 회귀 `t/stage41-compat.t` 632건 추가
- TList Tk 8.4 기본값/configure 5필드 DB/class/default 행·scrollcommand cget·내부 Listbox/HList 전달·bbox 기반 tlist 좌표 회귀 정리 보강 및 회귀 `t/stage42-compat.t` 540건 추가
- Menu Tk 8.4 기본값/configure 5필드 DB/class/default 행·`-bd` canonical `-borderwidth` 조회·생성자 `-bd` 별칭 보존·전체 행 5필드/고유성/현재값 갱신 보강 및 회귀 `t/stage43-compat.t` 310건 추가
- TixGrid Tk 8.4 기본값/configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-format` canonical 조회·5필드 별칭 행·`-xscrollcommand`/`-yscrollcommand` 콜백·`-font` Font 객체 반환·확장 옵션 메타데이터 보강 및 회귀 `t/stage44-compat.t` 862건 추가
- ItemStyle Tk 8.4 text/image/imagetext/window 타입별 기본값/configure 5필드 DB/class/default 행·`-bg`/`-fg` 5필드 별칭 행·`-refwindow`/`-stylename` 생성자 옵션·Font 객체 반환·HList style 기본값 적용·delete 수명 보강 및 회귀 `t/stage45-compat.t` 886건 추가
- Dialog Tk 8.4 기본값/메시지·아이콘 라벨 위임 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·배경/전경 전파·미지원 옵션 오류 보강 및 회귀 `t/stage46-compat.t` 863건 추가
- Menubutton Tk 8.4 기본값/전체 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·빈 값 undef 반환·Menu 객체 반환 보강 및 회귀 `t/stage47-compat.t` 791건 추가
- Photo·Image Tk 8.4 옵션 메타데이터 5필드 행·빈 값 undef 반환·gamma 정규화·Pixmap/TixPixmap 공유 메타데이터 보강 및 회귀 `t/stage48-compat.t` 266건 추가
- Button·Label·Checkbutton·Radiobutton·Message Tk 8.4 기본값/전체 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·빈 값 undef 반환·기본 variable scalar ref·Tk 8.6 tristate 옵션 노출·LabFrame 기본 foreground 정렬 보강 및 회귀 `t/stage49-compat.t` 3116건 추가
- Entry·Spinbox Tk 8.4 기본값/전체 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg`/`-vcmd`/`-invcmd` 별칭 행·canonical 조회·빈 값 undef 반환·Spinbox Button.* 메타데이터와 -from/-to/-increment 정수 정규화·FloatEntry/LabEntry/BrowseEntry 연동 정리 보강 및 회귀 `t/stage50-compat.t` 1597건 추가
- Scale·Scrollbar·Listbox Tk 8.4 기본값/전체 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·빈 값 undef 반환·Scale 정수 정규화·Tk 8.6 Listbox -justify 노출 보강 및 회귀 `t/stage51-compat.t` 1513건 추가
- Canvas·Text Tk 8.4 기본값/전체 옵션 configure 5필드 DB/class/default 행·별칭 행·canonical 조회·빈 값 undef 반환·Canvas offset 목록화·closeenough 정수 정규화·Tk 8.6 Text 확장 옵션 노출 보강 및 회귀 `t/stage52-compat.t` 1323건 추가
- Frame·Labelframe·Panedwindow·Toplevel Tk 8.4 기본값/전체 옵션 configure 5필드 DB/class/default 행·별칭 행·canonical 조회·빈 값 undef 반환·Tk 8.6 Panedwindow proxy 옵션 노출 보강 및 회귀 `t/stage53-compat.t` 1703건 추가
- MainWindow Tk 8.4 기본값/전체 옵션 configure 5필드 DB/class/default 행·`-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·빈 값 undef 반환·생성자 네이티브/생성 전용 옵션·`-name`·파생 앱 클래스/title·bindtags 보강 및 회귀 `t/stage54-compat.t` 582건 추가
- Text 파생 위젯(ROText·TextUndo·TextEdit·ReindexedText·ReindexedROText·TextList) Tk 8.4 기본값/옵션 메타데이터 상속·별칭·빈 값 정규화·ROText SELF background/foreground 행·TextList 단일/전체 configure 정렬 보강 및 회귀 `t/stage55-compat.t` 4727건 추가
- DirTreeDialog Tk 8.4 class/title/transient·23개 Toplevel 옵션 5필드 행·별칭 행·빈 값 undef 반환·Scrolled DirTree(`-scrollbars osoe`/width 35/height 20/selectmode browse/exportselection 1/browsecmd/command)·Ok/Cancel left 배치·Show focus/grab 복원 후 파괴·OnDestroy cancel 상태·Tk86 `-mustexist`/`-title`/`tree`/`directory` 확장 보강 및 회귀 `t/stage56-compat.t` 385건 추가
- Animation Tk 8.4 GIF 자동 분해·프레임/재생 수명 패리티 보강 및 회귀 `t/stage57-compat.t` 169건 추가
- Menubar Tk 8.4 계약 패리티 보강(MainWindow/Toplevel Menubar Menu 생성·-menu 옵션 연결·Subwidget advertise·재사용/configure·기존 -menu 재사용) 및 회귀 `t/stage58-compat.t` 38건 추가
- Font Tk 8.4 actual `-size` 음수 픽셀 정규화·actual/metrics 스칼라 arrayref/목록 반환·configure 쌍 호출 undef·Clone 실제 pixel size 상속/override 보강 및 회귀 `t/stage59-compat.t` 142건 추가
- FontChooser Tk 8.6 옵션·콜백·수명 패리티 보강 및 회귀 `t/stage60-compat.t` 133건 추가
- DialogWrapper·FDialog Tk 8.4 `$kind` 캐시 재사용·`-parent`→`-popover`·공통 래퍼 경로·created parent/Show 파괴 수명 보강 및 회귀 `t/stage61-compat.t` 90건 추가
- X11Font Tk 8.4 XLFD 파싱·Name XListFonts 스칼라/리스트 해석·elem 이전 값/Name 고정·Clone override 검증·ascent/descent 보강 및 회귀 `t/stage62-compat.t` 109건 추가
- Trace Tk 8.4 다중 callback 원본 값/역순/최종 값·read trace 저장/Tcl 동기화·`traceVinfo` 8키·`traceVariable` 반환 뷰·전체/부분 delete·ProgressBar 내부 trace 값 보존 보강 및 회귀 `t/stage63-compat.t` 65건 추가
- Region Tk 8.4 단일 configure list/scalar·bbox/rootbbox 문맥·문자열/배열/다중 좌표·rootx/rooty/rootxy 설정자·X/Y/Width/Height 별칭 보강 및 회귀 `t/stage64-compat.t` 99건 추가
- Wm Post positionfrom user·정수 좌표·FullScreen origin/size/over 비트·protocol CODE/ARRAY/Callback·raw script·외부 교체 stale 정리·WmDeleteWindow 인자 없는 callback/raw script·Toplevel 위임 보강 및 회귀 `t/stage65-compat.t` 57건 추가
- Pretty Tk 8.4 스칼라 인용·배열/해시/스칼라 참조/blessed 출력·PrintArgs, Stats dt/du/ds/t/u/s CPU 시간 출력·import, Clipboard 빈 클립보드 paste 안전 무시·Set/Copy/Cut 반환형 검증 및 회귀 `t/stage66-compat.t` 51건 추가
- ttk themes 패턴·themeCreate -parent/-settings·Style lookup 기본값/layoutTree 중첩/다중 요소·configure/map 홀수 오류·전역 layout 문맥, Widget state 목록/instate script·CODE callback 정리/identify, Entry/Combobox/Spinbox entry 명령 상속, Scale get 좌표, Treeview children 설정자/set/tag/selection/xview/yview/다중 item, Notebook tab 상태, Panedwindow sashpos, Progressbar value/step 보강 및 회귀 `t/stage67-compat.t` 187건 추가
- Canvas CanvasBind/CanvasFocus alias·CanvasBind callback 수명, Text generic tag/mark/image/window/peer 조회 list/arrayref·빈 결과·xview/yview 설정자 빈 문자열 보강 및 회귀 `t/stage68-compat.t` 71건 추가
- Tk86::Tk appname Tcl 동기화·setter/external 변경/restore, After 위젯 파괴 후 time/submit 재예약 차단·callback form/인자/token 정리, Widget repeat callback 전달 보강 및 회귀 `t/stage69-compat.t` 50건 추가
- Variable·ListVariable·HashVariable tie 연산(SPLICE 음수 길이·비변경/변이 메서드/Set/Get/clear/키 순회), Tcl write trace index/key 전달·결과 저장, syncing/destroyed 가드, Perl/Tcl 동시 rollback 보강 및 회귀 `t/stage70-compat.t` 115건 추가
- Xrm wildcard/class 자원 패턴·숫자/약어 priority·동일 priority 최신·invalid priority 거부·raw Tcl option DB fallback·패턴/전체 clear 후 남은 자원 Tcl 재등록, Tk/Widget optionClear 호환 인자, Tk caret·Widget eventInfo list/scalar 문맥 보강 및 회귀 `t/stage71-compat.t` 38건 추가
- HList `-before`/`-after`/`-at` 삽입·동일 부모/중복/누락 부모/비숫자 검증·`addchild` 옵션/명명/번호 수명·slash separator 루트 부모/깊이, Dirlist `choose_image` 파일별 아이콘·루트 경로 체인, DirTree `/` 루트/경로 체인·초기 close 모드·정렬 `add_to_tree` 보강 및 회귀 `t/stage72-compat.t` 91건 추가
- Menu `command`/`cascade`/`checkbutton`/`radiobutton`/`separator` wrapper 반환·`separator` 인자·add/insert/entryconfigure/activate/비활성 invoke undef·Menu::Item configure undef/separator index/label 추적·Cascade -postcommand/Name/-menuvar/파괴 재생성 보강 및 회귀 `t/stage73-compat.t` 59건 추가
- Widget focusNext/focusPrev 실제 focus 이동·undef 반환, focus/tabFocus/focusForce/grab/grabSet/grabGlobal/grabRelease/focusFollowsMouse undef, focusLastfor/grabCurrent widget 객체/undef, grabSave local/global closure, SaveGrabInfo 상태/객체, SetFocusGrab/RestoreFocusGrab·Busy·Balloon·MainWindow dispatch 정렬 및 회귀 `t/stage74-compat.t` 63건 추가
- Widget bind setter/clear/unbind/eventAdd/eventDelete/eventGenerate/bindtags setter undef·bind query Tk86::Callback 객체/미바인딩 undef·Callback Tcl script as_string/Call/오류·CanvasBind 계약 정렬 및 회귀 `t/stage75-compat.t` 32건 추가
- Widget pack/grid/place 하위 명령 dispatch·configure/propagate/forget/remove undef·info/slaves/bbox/size/location list_result·grid column/rowconfigure 조회·placeConfigure 11개 5필드 행 정렬 및 회귀 `t/stage76-compat.t` 77건 추가
- Widget SelectionOwn/Owner/Clear/Exists/Handle/Get 옵션·위치 인자·lost callback·UTF8_STRING→STRING fallback·X11 owner/undef 계약, clipboard/bell/Busy/Unbusy/busyHold/busyForget undef·scaling setter undef·inactive reset·Text ButtonRelease-2 중복 방지 정렬 및 회귀 `t/stage77-compat.t` 69건 추가
- Widget winfo parent/toplevel/containing widget 객체·cells scalar, update/idletasks/updateIdletasks undef·Tk idletasks undef, After 객체/afterInfo 문맥·Receive 거부, Wm 빈 결과 undef·title/iconname 빈 query 보존·protocol/command 목록·stackorder arrayref·protocol getter undef/clear·MainWindow/Toplevel wm delegate·attributes 단일 옵션 scalar 정렬 및 회귀 `t/stage78-compat.t` 137건 추가
- ItemStyle configure setter undef, FloatEntry value/post/unpost/configure setter·invoke callback 반환·manager undef, Balloon configure setter/attach/detach/GetOption/Subclient/SetStatus/ClearStatus/Button/Motion 반환·BrowseEntry choices/state/configure/insert/delete/limitheight/shrinkwrap/updateListWidth/Popdown/LbClose/LbCopySelection/BtnDown/ButtonHack/space/LbChoose 계약 정렬 및 회귀 `t/stage83-compat.t` 164건 추가
- HList/TList/TixGrid DItem 기본 옵션 행·configure/cget·setter/생성/삭제/anchor/site undef·itemDelete col0 오류·size list/arrayref·TList insert index·nearest(x,y)·range delete·TixGrid raw size·clear [-1,-1]·format callback 전용·bdtype 좌표 필수 정렬 및 회귀 `t/stage82-compat.t` 298건 추가
- Tree Tk 8.4 open/close·+/- 인디케이터·setmode/autosetmode·_open/_close·callback 소유권·add_pathimage 반환/이미지 매핑·LeftRight, DirTree/Dirlist 코드포인트 정렬·dirnames scalar count·DirTree close/open 모드 전환 정렬 및 회귀 `t/stage81-compat.t` 103건 추가
- Listbox/Entry/Spinbox/Scale/Scrollbar/Canvas/Text setter·action undef 반환, itemcget/tagCget/search/mark/identify 빈 조회 undef, Scrollbar delta/fraction 수치 인자 절단·%g 형식 정렬 및 회귀 `t/stage80-compat.t` 390건 추가
- Tk lsearch arrayref-first 정확 비교·focus 내부 호출 정렬, pre-init splitList/SplitString pure-Perl fallback, interps scalar arrayref/list·Time_So_Far high-resolution, send 래퍼·SetAmpText/AddBindTag/SetBindtags/스크롤 바인딩 헬퍼/AltKeyInDialog/Wm::SetBindtags undef 반환 정렬 및 회귀 `t/stage79-compat.t` 51건 추가
- **공통 유지 조건**
  - 기능 변경마다 8.6.18·8.6.17 전체 회귀, ASan/UBSan, `make distcheck`/`disttest`, Tk 8.4 기준선을 순차 확인
  - 신규 Perl 모듈 추가 시 `Tk86/MANIFEST`와 `Makefile` PM 목록 갱신
  - `TK86-PARITY.md`·`TK86-WIDGETS.md`·`README.md`·`Tk/TEST-REPORT.md` 수치와 완료 이력 동기화
  - Tk86 단독 설치·병행 설치 DESTDIR 스모크와 배타성 가드 유지
  - 기존 Tk 8.4 API·자원 보존, Unix/X11·Perl 5.44·C11/GCC 15·`-Wno-*`/`-fcommon` 금지 원칙 유지

## 25. 기여 모델

세션 기록에서 확인된 기여 LLM은 다음과 같다. 모델 ID는 OpenCode 세션 메타데이터를
기준으로 한다.

| LLM | 제공자 / 모델 ID | 역할 |
|---|---|---|
| HungerG Free | `opencode-go` / `hungerg-free` | 코드베이스 분석, C11 포팅, 빌드·테스트 자동화, Tk86 구현·검증, 문서 작성 |
| DeepSeek V4.1 Flash Free | `opencode` / `deepseek-v4.1-flash-free` | Tk86 Phase 5 파일 이벤트·IO 계층 구현, 회귀 테스트·문서 검증 |

LLM은 보조 도구이며, 최종 판단은 GCC 빌드와 Perl/X11 실행 테스트, 원본 Tk와의
비교 결과를 기준으로 한다.

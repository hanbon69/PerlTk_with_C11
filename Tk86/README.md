# Tk86

`Tk86`는 Tcl/Tk 8.6 기반의 독립 Perl GUI 패키지다. 기존 `Tk` 배포판과
별도로 빌드·설치되며, 소스 코드에서는 `Tk` 대신 `Tk86` 네임스페이스를
사용한다.

## 요구 사항

- Perl 5.44 이상
- Tcl/Tk 8.6.x 개발 프리픽스 (`TK86_PREFIX`)
- X11 개발 헤더
- 시스템 libjpeg (없으면 번들 JPEG로 폴백)
- 검증 매트릭스: Tcl/Tk 8.6.18·8.6.17·8.6.0, Unix/X11

## 빌드

```bash
cd Tk86
TK86_PREFIX=/path/to/tcltk-8.6.18 perl Makefile.PL
TK86_PREFIX=/path/to/tcltk-8.6.18 make
DISPLAY=:0 TK86_PREFIX=/path/to/tcltk-8.6.18 make test
```

빌드 결과는 `TK86_PREFIX/lib`를 `DT_RUNPATH`에 기록합니다. Tcl/Tk prefix를
이동한 뒤에는 `LD_LIBRARY_PATH=<new>/lib`, `TCL_LIBRARY=<new>/lib/tcl8.6`,
`TK_LIBRARY=<new>/lib/tk8.6`을 지정하거나 새 prefix로 다시 빌드하세요.
Tk86은 단일 Tcl 인터프리터를 사용하므로 생성 스레드에서만 호출해야 하며,
`fork` 자식은 Tcl/Tk를 건드리지 말고 즉시 `exec` 또는 `POSIX::_exit`로
종료해야 합니다. 자세한 정책은 `../docs/TK86-PORTING.md`를 본다.

## 설치

```bash
TK86_PREFIX=/path/to/tcltk-8.6.18 make install
```

`Tk86` 모듈과 XS 확장, `TkBackendGuard.pm`이 설치된다.

## Tk와의 관계

- `Tk`와 `Tk86`은 서로 다른 배포판이며 같은 Perl 설치본에 공존할 수 있다.
- 두 백엔드는 같은 프로세스에서 함께 사용할 수 없다.
- 기존 `Tk` 코드는 네임스페이스를 `Tk86`으로 바꾸는 방식으로 이식한다.
  - `use Tk;` → `use Tk86;`
  - `Tk::MainWindow` → `Tk86::MainWindow`
  - `MainWindow->new`는 `use Tk86;`에서도 그대로 동작한다.
- `Tk86`은 `Tk86::Button` 같은 실제 클래스와 모듈을 제공한다.
- API 이름과 위젯 옵션은 기존 `Tk`와 최대한 동일하게 유지한다.

## 디렉터리

- `lib/Tk86.pm` — `use Tk86;` 진입점과 백엔드 본체
- `lib/Tk86/` — 실제 `Tk86::*` 위젯·지원 모듈
- `lib/Tk86/Resources.pm` — 설치된 데모·이미지 경로 조회
- `demos/` — 실행 가능한 예제 스크립트
- `images/` — 데모·아이콘용 이미지 자원
- `t/` — 회귀 테스트
- `JPEG/jpeg/` — 시스템 JPEG가 없을 때 사용하는 번들 소스

## 데모와 이미지

소스 트리에서 바로 실행할 수 있다.

```bash
TK86_PREFIX=/path/to/tcltk-8.6.18 \
  perl -Ilib demos/tk86-demo.pl
TK86_PREFIX=/path/to/tcltk-8.6.18 \
  perl -Ilib demos/tixgrid-dragdrop.pl
```

설치 후에는 `Tk86::Resources`로 자원 경로를 구한다.

```perl
use Tk86::Resources ();

my $icon = Tk86::Resources::image_path ('tk86-icon.gif');
my $demo = Tk86::Resources::demo_path  ('tk86-demo.pl');
```

`make install`은 데모와 이미지를 `INSTALLSITELIB/Tk86/demos`,
`INSTALLSITELIB/Tk86/images` 아래에 함께 설치한다.

## POD

`Tk86`과 `Tk86::TixGrid`의 POD는 각 모듈에 포함되어 있으며
`make install` 시 man page로 설치된다. `perldoc Tk86`,
`perldoc Tk86::TixGrid`로 확인할 수 있다.

# Tk86

`Tk86`는 Tcl/Tk 8.6 기반의 독립 Perl GUI 패키지다. 기존 `Tk` 배포판과
별도로 빌드·설치되며, 소스 코드에서는 `Tk` 대신 `Tk::Tk86` 네임스페이스를
사용한다.

## 요구 사항

- Perl 5.44 이상
- Tcl/Tk 8.6.x 개발 프리픽스 (`TK86_PREFIX`)
- X11 개발 헤더
- 시스템 libjpeg (없으면 번들 JPEG로 폴백)

## 빌드

```bash
cd Tk86
TK86_PREFIX=/path/to/tcltk-8.6.18 perl Makefile.PL
TK86_PREFIX=/path/to/tcltk-8.6.18 make
DISPLAY=:0 TK86_PREFIX=/path/to/tcltk-8.6.18 make test
```

## 설치

```bash
TK86_PREFIX=/path/to/tcltk-8.6.18 make install
```

`Tk::Tk86` 모듈과 XS 확장, `TkBackendGuard.pm`이 설치된다.

## Tk와의 관계

- `Tk`와 `Tk86`은 서로 다른 배포판이며 같은 Perl 설치본에 공존할 수 있다.
- 두 백엔드는 같은 프로세스에서 함께 사용할 수 없다.
- 기존 `Tk` 코드는 `Tk`를 `Tk86` 또는 `Tk::Tk86`으로 바꾸는 방식으로 이식한다.
  - `use Tk;` → `use Tk86;`
  - `Tk::MainWindow` → `Tk86::MainWindow` 또는 `Tk::Tk86::MainWindow`
  - `MainWindow->new`는 `use Tk86;`에서도 그대로 동작한다.
- `Tk86`은 `Tk86::Button` 같은 모듈 별칭을 `Tk::Tk86` 구현으로 연결한다.
- API 이름과 위젯 옵션은 기존 `Tk`와 최대한 동일하게 유지한다.

## 디렉터리

- `lib/Tk/Tk86.pm` — 백엔드 본체
- `lib/Tk86.pm` — `use Tk86;` 호환 진입점과 모듈 별칭 로더
- `lib/Tk/Tk86/` — 위젯·지원 모듈
- `t/` — 회귀 테스트
- `JPEG/jpeg/` — 시스템 JPEG가 없을 때 사용하는 번들 소스

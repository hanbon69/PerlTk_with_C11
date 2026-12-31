# Tk86 단독 설치·병행 설치 검증

> 최종 수정: 2026-12-05
> 대상: `tk86-porting` 가지의 `Tk86` (Tcl/Tk 8.6.x)
> 환경: Ubuntu/WSL, GCC 15.2.0, Perl 5.44.0, Unix/X11

이 문서는 `Tk`와 `Tk86`를 같은 Perl 설치본에 함께 설치한 뒤,
두 백엔드를 **서로 다른 프로세스**에서 독립적으로 실행하는 절차를 정리한다.
같은 프로세스에서 두 백엔드를 함께 로드하는 것은 지원하지 않는다.

## 1. 준비물

- Perl 5.44 이상 (`perl -v`)
- Tcl/Tk 8.6.x 개발 프리픽스
  - `include/tcl.h`, `include/tk.h`, `lib/libtcl8.6`, `lib/libtk8.6`
  - 참조 검증은 8.6.18, 최소 목표는 8.6.0
- X11 개발 헤더와 런타임
- 시스템 JPEG/PNG/zlib 개발 패키지(선택, 없으면 번들 JPEG 폴백)

`TK86_PREFIX`는 Tcl/Tk 프리픽스를 가리킨다. `Tk86`은 `Tk`와 분리된
독립 배포판이므로 `Tk86/` 디렉터리에서 별도로 빌드한다. `WITH_TK86`
환경 변수는 더 이상 사용하지 않는다.

## 2. 빌드와 회귀 테스트

```bash
cd Tk86
TK86_PREFIX=/path/to/tcltk-8.6.18 perl Makefile.PL
TK86_PREFIX=/path/to/tcltk-8.6.18 make
DISPLAY=:0 TK86_PREFIX=/path/to/tcltk-8.6.18 make test
```

이 저장소의 기준 검증 결과는 Tcl/Tk 8.6.18과 시스템 8.6.17에서 각각
**195개 프로그램·42123건 통과**, 최소 목표 8.6.0에서 Listbox `-justify` 미지원 3건을 skip한 **195개 프로그램·42120건 통과**이다.
8.6.0은 업스트림 `ttk::label` 조회 기본값을 Tk86이 정규화하며, prefix 이동·런타임
분리·fork/thread 정책은 `TK86-PORTING.md`를 본다. 상세 이력은 `Tk/TEST-REPORT.md`를 본다.

## 3. DESTDIR 스테이징 설치

실제 Perl 설치본을 건드리지 않고 설치 레이아웃을 검증하려면 `DESTDIR`을 쓴다.

```bash
rm -rf /tmp/tk86-install
mkdir -p /tmp/tk86-install
cd Tk86
TK86_PREFIX=/path/to/tcltk-8.6.18 \
  make install DESTDIR=/tmp/tk86-install
```

설치 트리에는 다음이 포함된다.

- `Tk86.pm`과 실제 `Tk86::*` 위젯·지원 모듈 (`Tk86/**/*.pm`)
- `auto/Tk86/Tk86.so`
- `TkBackendGuard.pm`
- `Tk86/demos/` 데모 2개와 `Tk86/images/` 이미지 자원
- `Tk86.3pm`·`Tk86::TixGrid.3pm` man page

설치 경로는 Perl의 `INSTALLSITELIB`·`INSTALLSITEARCH`를 따른다.
아래 예시는 `DESTDIR` 아래의 사이트 경로를 그대로 사용한다.

## 4. 설치본만 사용하는 Tk86 스모크

소스 트리의 `blib`를 `@INC`에서 제거하고 설치된 경로만 사용한다.

```bash
INST=/tmp/tk86-install/home/USER/localperl/lib/site_perl/5.44.0
INSTARCH=/tmp/tk86-install/home/USER/localperl/lib/site_perl/5.44.0/x86_64-linux

cd /tmp
PERL5LIB="$INST:$INSTARCH" \
LD_LIBRARY_PATH=/path/to/tcltk-8.6.18/lib \
DISPLAY=:0 TK86_PREFIX=/path/to/tcltk-8.6.18 \
perl -MTk86::MainWindow -e '
  my $mw = Tk86::MainWindow->new;
  my $c  = $mw->Canvas(-width => 100, -height => 80)->pack;
  my $grid = $c->createGrid(0, 0, 10, 10, -lines => 1);
  die "grid" unless $c->type($grid) eq "grid";
  my $photo = $mw->Photo(-width => 3, -height => 2);
  die "photo" unless $photo->width == 3;
  my $font = $mw->Font(-family => "Fixed", -size => 10);
  die "font" unless defined $font->Name;
  say "installed Tk86 smoke OK";
  $mw->destroy;
'
```

## 5. 기존 Tk와의 병행 설치 검증

같은 설치본에서 기존 `Tk`를 별도 프로세스로 실행한다.

```bash
PERL5LIB="$INST:$INSTARCH" \
LD_LIBRARY_PATH=/path/to/tcltk-8.6.18/lib \
DISPLAY=:0 \
perl -MTk -e '
  my $mw = Tk::MainWindow->new;
  my $b  = $mw->Button(-text => "ok", -command => sub { $mw->destroy })->pack;
  $mw->update;
  $b->invoke;
  say "installed legacy Tk smoke OK";
'
```

두 백엔드를 같은 프로세스에서 로드하면 배타성 가드가 즉시 중단한다.

```bash
PERL5LIB="$INST:$INSTARCH" DISPLAY=:0 \
perl -MTk -MTk86 -e 'say "unexpected"'
# Tk backends are mutually exclusive: Tk is already loaded; cannot load Tk86
```

## 6. 확인된 결과

- Tk86 설치본만으로 MainWindow·Canvas `grid`/`group`·Photo·Font·`Tk86::*` 클래스 생성 성공
- 설치된 `Tk86::Resources`로 데모·이미지 경로 조회 성공
- 같은 설치본에서 기존 Tk와 Tk86을 각각 별도 프로세스로 실행 성공
- 같은 프로세스 혼용은 배타성 가드로 차단
- 8.6.18 참조 프리픽스와 시스템 8.6.17 런타임 모두에서 회귀 통과
- 설치 모듈 누락 없음(`Tk86/**/*.pm`, `Tk86.pm`, `Tk86.so`, `TkBackendGuard.pm`)

## 7. 문제 해결

| 증상 | 확인 |
|---|---|
| `Can't locate Tk86.pm` | `PERL5LIB`에 `INSTALLSITELIB`와 `INSTALLSITEARCH`를 모두 넣는다. |
| `libtk8.6.so` 로드 실패 | `LD_LIBRARY_PATH` 또는 rpath에 Tcl/Tk `lib` 경로가 있는지 확인한다. |
| `unknown or ambiguous item type "grid"` | 오래된 `blib`를 먼저 사용하고 있지 않은지 `@INC` 순서를 확인한다. |
| `Tk backends are mutually exclusive` | 정상 동작이다. 백엔드별로 프로세스를 분리한다. |
| `interpreter is not initialized` | `MainWindow` 생성 전에 Tk86 API를 호출했는지 확인한다. |

## 8. 관련 문서

- [`TK86-PORTING.md`](TK86-PORTING.md)
- [`TK86-PARITY.md`](TK86-PARITY.md)
- [`TK86-WIDGETS.md`](TK86-WIDGETS.md)
- [`../Tk/TEST-REPORT.md`](../Tk/TEST-REPORT.md)

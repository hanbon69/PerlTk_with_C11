# Perl/Tk 804.036 C11 포팅 기록

> 대상: Perl::Tk **804.036(Tk 8.4 계열)**
> 환경: Perl **5.44.0**, GCC **15**, Ubuntu/WSL, Unix/X11
> 최종 빌드 표준: **C11 문법 + `-std=gnu11 -Wall`**

Perl/Tk 804.036은 2013년 이후 업데이트되지 않아 최신 GCC·Perl·X11 헤더에서
그대로 빌드되지 않는다. 이 문서는 Tk 8.4 자원을 보존하면서 C11으로 현대화한
과정과 재현 방법을 정리한다.

---

## 1. 최종 빌드

```bash
cd Tk/src/Tk806

/home/jtkim/localperl/bin/perl Makefile.PL \
  CCFLAGS="-std=gnu11 -Wall"

make
```

- `-Wno-*` 경고 은폐 플래그는 사용하지 않는다.
- `-fcommon`도 제거했다. GCC 15의 `-fno-common` 기본값에서 multiple-definition 오류가 없다.
- 엄격한 `-std=c11`은 `strncasecmp`, `fd_mask` 등 POSIX 선언을 숨기므로,
  C11 문법을 유지하는 실제 대상으로 `-std=gnu11`을 사용한다.

### 필수 패키지

```bash
sudo apt install -y \
  libx11-dev libxext-dev libxft-dev libfontconfig1-dev \
  libjpeg-dev libpng-dev
```

- `libxft-dev`/`libfontconfig1-dev`가 없으면 Tk가 X11 기본 `fixed` 글꼴만 사용해
  한글을 `\ud55c` 같은 문자 코드로 표시한다.
- 시스템 jpeg/png/zlib을 우선 사용하고, 없으면 Tk 내부 번들을 폴백으로 쓴다.

---

## 2. Phase별 변경

### Phase 1 — 빌드 시스템

- `config/pregcomp2.c`: 반환 타입을 `REGEXP*`로 수정
- `config/perlrx.c`, `config/regexp511.c`: `int main(void)` 형태로 정리
- `JPEG/jpeg/configure`: 암시적 `int` 제거
- `myConfig`: Perl 5.30+는 버전 기반으로 API 결정, 구버전은 컴파일 검사 폴백
- `.gitignore`: MakeMaker·configure 생성물 제외

### Phase 2 — C 표준 현대화

- K&R 함수 정의를 C11 프로토타입 형태로 변환
- 암시적 `int` 반환·변수 제거
- `strings.h` 등 누락 헤더 보충
- `pTk/mTk/**` 원본을 수정하고 `pTk/*.c`는 재생성

### Phase 3 — Perl 5.44 API

- `tkGlue.c`를 `pregcomp(SV*, U32)`·`REGEXP*`·`re->offs` 단일 경로로 정리
- `struct pmop`의 제거된 필드 의존 제거
- `RX_MATCH_UTF8_on` 항상 적용
- `cop_warnings`를 `void *`로 보존해 Perl 5.44의 `char *` 타입과 호환
- int↔pointer 캐스트를 `intptr_t` 경유로 수정

### Phase 4 — X11

- `XKeycodeToKeysym`의 키코드 인자를 `KeyCode`로 수정
- deprecated Xlib 호출을 `XkbKeycodeToKeysym` 래퍼로 교체
- `XlibVtab`의 레거시 3인자 ABI는 유지하되 Xkb 래퍼 설치
- `XftListFonts` sentinel을 `NULL`로 명시

### Phase 5 — 클린 빌드

- `Tcl_GetStringFromObj`/`SvPV` 길이 타입을 `int`/`STRLEN`에 맞춤
- Entry/Scale 포맷 버퍼 확대 및 `snprintf` 사용
- `tkConfig` 저장값 복원을 타입 펀닝 대신 `memcpy`로 변경
- JPEG/PNG의 항상 참인 함수 주소 검사 제거
- BMP·Perl/Tcl 포인터 signedness 정리
- Tix Form 범위 초과 인덱스, Grid Selection 버퍼 경고 수정
- Canvas/TkInt 배열 파라미터를 포인터 선언으로 통일
- Event의 `GIMME_V` 및 `cop_warnings` 타입 정리
- `Widget`/`_object` XS 이중 mortal화 제거로 Perl 참조계수 경고 해소
- 미사용 경고 252건 제거: `-Wunused-variable`, `-Wunused-but-set-variable`,
  `-Wunused-function` 모두 0건

### Phase 6 — 검증

- 전체 `make test`: 76개 프로그램·**4370개 테스트 모두 통과**
- `t/unicode.t`: `-when=>'now'`로 synthetic 키 이벤트를 동기 처리하고
  불필요한 `after(100); update`를 제거해 포커스 경합을 해결
- `Tk::Frame`: `__END__`를 파일 끝으로 이동해 `AddScrollbars` 계열 구현을 활성화
- `Tk/AddScrollbars.pm` 호환 모듈 추가로 AUTOLOAD 경로 복구
- `ptksh`, `widget`, `gedi`, `t/JP.t` 모두 통과
- XBM 파서: C 스타일 주석을 건너뛰고 잘못된 데이터의 오류 메시지를 명시
- `TixGrid/tgdemo_edit`: 알 수 없는 format 영역을 무시해 빈 색상·검은색 배경 오류 제거
- GUI·한글·정규식·키보드·Entry·Text·Canvas 스모크 통과
- JPEG/PNG 하위 테스트 52건 통과

### Phase 8 — 메모리 안전

- ASan/UBSan 클린 빌드와 주 테스트 4370건, Event·JPEG·PNG 하위 53건 통과
- 한글·GUI·JPEG/PNG·XBM·TixGrid 스모크 통과
- Clang Analyzer 46개 번역 단위와 GCC `-fanalyzer` 18개 번역 단위 검토
- 버퍼 오버플로, null 역참조, 미초기화 사용, 수명 버그, XS 참조계수 결함 수정
- 상세 결과는 `Tk/TEST-REPORT.md` 참조

### Phase 9 — 코드 스타일

- C/H 483개, Perl 385개, first-party 셸 2개 파일에 스타일 적용
- `.clang-format`, `.perltidyrc`, `.editorconfig`와 `Tk/tools/format-code.py` 추가
- XS·생성물·번들 라이브러리 예외는 `docs/CODE-STYLE.md`에 명시
- 스타일 검사, 클린 C11 빌드, 전체 4370건 통과

### Tk86 Phase 2 — 8.6 위젯·기능

- `Tk::Tk86`에 Perl 위젯·Photo·ttk 18개 위젯과 테마·스타일 API 구현
- Tk 8.6의 PNG, busy, fontchooser, Canvas/Text 신규 API와 Tcl 8.6 언어 기능 검증
- 콜백 중 창 파괴 안전화, 콜백 누수 제거, raw PGM·화면 캡처 검증
- Perl 스칼라·배열·해시 참조와 Tcl 변수의 양방향 동기화·공유·파괴 정리 검증
- `fileevent`·`doOneEvent` 파일 이벤트와 콜백 오류·정리 검증
- 8.6.18 참조 빌드와 시스템 8.6.17 각각에서 14개 프로그램·275건 통과
- 상세 내용은 `docs/TK86-PORTING.md`와 `Tk/TEST-REPORT.md` 참조

---

## 3. 경고 정리와 알려진 제한

### 경고 정리

최종 `-std=gnu11 -Wall` 클린 빌드는 오류·경고 0건이다. 레거시 dead-code와
XSUB 생성물의 미사용 경고 252건도 소스에서 제거했으며, `-Wno-*`로 숨기지 않았다.

ASan/UBSan과 Clang/GCC 정적 분석에서 발견한 실제 결함 경로는 Phase 8에서 수정했다.
자세한 결과는 [`Tk/TEST-REPORT.md`](Tk/TEST-REPORT.md)에 정리한다.

### 알려진 제한

- Windows/MSWin32는 현재 범위에서 제외한다.
- D2Coding 전역 적용은 보류하고 Tcl/Tk 8.6 검토 때 함께 비교한다.
- 다중 Perl 버전 빌드 매트릭스는 Perl 5.44 환경만 확보되어 미수행했다.
- 32비트는 배제하지 않았지만 현재 빌드·런타임 검증은 x86_64에서만 수행했다.

---

## 4. 검증 명령

```bash
cd Tk/src/Tk806

# 모듈 로드
DISPLAY=:0 /home/jtkim/localperl/bin/perl -Iblib/arch -Iblib/lib -MTk \
  -e 'print "Tk $Tk::VERSION\n"'

# GUI 스모크
DISPLAY=:0 /home/jtkim/localperl/bin/perl -Iblib/arch -Iblib/lib -MTk -e \
  'my $mw=MainWindow->new; my $b=$mw->Button(-text=>"ok")->pack; $mw->update; $mw->destroy; print "SMOKE OK\n"'

# 전체 테스트
DISPLAY=:0 make test

# JPEG/PNG 테스트
DISPLAY=:0 make -C JPEG test
DISPLAY=:0 make -C PNG test
```

---

## 5. 호환성 전략

- 기존 Perl/Tk API·위젯·스크립트 자원을 우선 보존한다.
- Perl 5.44 최신 기반을 공식 대상으로 하며, 구버전 호환 경로는 보조적으로만 유지한다.
- 새 Perl 코드는 5.44 문법과 코어 OOP를 사용하고 외부 OOP 프레임워크에 의존하지 않는다.
- Tcl/Tk 8.6.x 전체를 대상으로 하며, 특정 마이너·패치 버전에 고정하지 않는다.
- `pTk/*.c`는 `pTk/mTk/**`에서 생성되므로 가능한 한 mTk 원본만 수정한다.
- `_ANSI_ARGS_`는 `pTk/mkVFunc`가 사용하는 마커이므로 유지한다.
- Tk 8.4 C11 포팅을 완료한 뒤, 독립 저장소와 `tk86-porting` 가지에서 Tcl/Tk 8.6을 적용한다.

# Perl/Tk C11 포팅 계획 (Porting Plan)

> 대상: Perl::Tk **804.036** (CPAN 최종 릴리스, 2013년 이후 미관리)
> 목표: 소스를 **C11 표준(ISO/IEC 9899:2011)**에 맞게 현대화해 `-std=c11`로
> **클린 빌드**되도록 한다. (컴파일 플래그 우회가 아닌 **소스 레벨 이식**)
> — GCC 15는 기준이 아니라, C23 기본값·경고 에러화로 비준수를 **드러낸** 도구일 뿐이다.
>
> 참조 문서: [`perl-tk-porting.md`](../perl-tk-porting.md) — 현재까지의 C11 포팅 빌드 방법 정리

---

## 0. 진행 현황

| Phase | 상태 | 핵심 산출물 |
|---|---|---|
| 0 준비 | ✅ 완료 | 업스트림 소스 + `INVENTORY.md` |
| 1 빌드 시스템 | ✅ 완료 | 검출 정상화 + 번들 폴백 + myConfig 단순화 + .gitignore |
| 2 C 표준 현대화 | ✅ 완료 | K&R→C11 변환 + 암시적 int 제거 |
| 3 Perl API 호환 | ✅ 완료 | tkGlue 현대 API 단일화 + int↔pointer 캐스트 정리 |
| 4 X11 호환 | ✅ 완료 | KeyCode 시그니처 정리 + Xkb 키맵 래퍼 + XlibVtab 타입 정합 |
| 5 클린 빌드 | ✅ 완료 | `-std=gnu11 -Wall`, `-Wno-*`·`-fcommon` 제거, 전체 경고 0 |
| 6 테스트/검증 | ✅ 완료 | 일반·ASan/UBSan 환경에서 4370건 통과 + GUI·이미지 스모크 |
| 7 패키징/릴리스 | ✅ 완료 | Phase별 커밋 + C11 빌드 스크립트 + 최종 이식 문서 |
| 8 메모리 안전 | ✅ 완료 | ASan/UBSan + Clang/GCC 정적 분석, 발견 결함 수정 |
| 9 코드 스타일 | ✅ 완료 | C/H·Perl·셸 통일 + `.clang-format`/`.perltidyrc` + 검사 도구 |

### Phase 1 완료 내역

| 변경 | 파일 | 내용 |
|---|---|---|
| 검출 오작동 수정 | `config/pregcomp2.c` | `regexp*` → `REGEXP*` |
| C11 정리 | `config/perlrx.c`, `config/regexp511.c` | `int main(void)` |
| 번들 폴백 | `JPEG/jpeg/configure` | `main(){return(0);}` → `int main(){return(0);}` |
| 검출 단순화 | `myConfig` | Perl 5.30+ 버전 기반 결정 + 구버전 컴파일 검사 폴백 |
| 산출물 정리 | `.gitignore` | MakeMaker/configure 생성물 제외 |

**검증**: `perl Makefile.PL` 패치 없이 `USE_PREGCOMP_31027`/`USE_REGEXP_511`/
`USE_NEWSTYLE_REGEXP_STRUCT` 올바르게 검출, `HAS_PMOP_EXTRA_FLAGS` 미정의.
번들 jpeg 6b/png 1.2.12/zlib 1.2.3 모두 GCC 15에서 빌드 확인.

### Phase 2 완료 내역

| 변경 | 내용 |
|---|---|
| K&R → C11 프로토타입 | `kr2c11.py`로 mTk 전역 변환 (주석·배열·공백 처리) |
| 암시적 int 제거 | `TkCurrentTime`·`TileImageChanged` 등 파라미터·반환 타입 명시 |
| POSIX 헤더 | `tkUnixPort.h`에 `#include <strings.h>` 추가 |

**검증**: `-std=gnu11`로 A축 우회 플래그(`-Wno-implicit-int`·`-Wno-implicit-function-declaration`)
없이 빌드 성공 + 스모크 테스트 통과.

**잔여(의도적 스킵)**: 가변인자(`va_alist`) 2개, `#ifdef` 조건부 시그니처 소수.
이들은 C11에서 폐기 예정(obsolescent)이지만 여전히 유효하며, 수동 변환이 필요하다(Phase 5).

**결정**: `_ANSI_ARGS_` 매크로는 **유지**. 빌드 시스템(`mkVFunc`)이 이를 마커로 파싱하므로
제거하면 `tk.h` 파싱이 깨진다. C11(`__STDC__`)에서 정상 확장되므로 정확성 문제도 없다.

---

## 1. 목표와 범위

### 1.1 목표 (Goal)

| 항목 | 목표 |
|---|---|
| 기준 표준 | **C11** (ISO/IEC 9899:2011) |
| 빌드 | `-std=c11`(또는 `-std=gnu11`)로 `-Wno-*` **우회 플래그 없이** 경고·오류 없이 빌드 |
| 대상 Perl | 5.44 최신 기반(공식 빌드·검증 기준) |
| Perl 문법/OOP | `use v5.44`·서명·`say`·`builtin`, 코어 `bless` 기반 OOP |
| Tcl/Tk 호환성 | 8.6 제품군 전체(8.6.x), 8.6.18은 참조 빌드 버전 |
| 검증 컴파일러 | GCC 14/15, clang 16+ (C11 준수 확인 수단) |
| 번들 라이브러리 | **시스템 우선 + 내부 폴백**: 시스템 jpeg/png/zlib가 있으면 사용, 없으면 C11로 포팅한 내부 번들로 컴파일 |
| 회귀 | 기존 Tk 테스트 스위트(`make test`) 및 GUI 스모크 테스트 통과 |

### 1.2 비목표 (Non-goals)

- Tk의 동작/기능 변경 (버그 수정은 별도)
- Tcl/Tk 코어(pTk)의 대규모 리팩터링 (최소 변경 원칙)
- Windows/MSWin32 지원 (1차 목표는 Unix/X11)
- CPAN 공식 배포 (필요시 fork 형태로 별도 릴리스)

### 1.3 "C11 기준"의 의미

기존 우회 빌드(`perl-tk-porting.md`)는 `-std=gnu17 -Wno-implicit-int -Wno-incompatible-pointer-types …`
플래그로 **경고를 억제**했다. 포팅의 목표는 이 플래그들을 **제거**하고 소스 자체가
C11 표준에 맞도록 고치는 것이다. 즉:

- K&R 함수 정의 → C11 프로토타입
- 암시적 `int` 반환/인자 → 명시적 타입
- `()` 선언(불특정 인자) → `(void)` 또는 명시적 인자
- Perl 내부 API 변경(`pregcomp`, `regexp`→`REGEXP`, `pmop`) → 버전 조건부 또는 새 API
- X11 API 시그니처 변경 → 올바른 타입 사용
- 구식 번들 라이브러리 → 시스템 우선 사용, 없으면 내부 번들(포팅) 폴백

---

## 2. 문제 인벤토리 (분류)

`perl-tk-porting.md`에서 확인된 문제를 C11 포팅 관점에서 5개 축으로 재분류한다.

| 축 | 문제 | 비고 |
|---|---|---|
| **A. C 표준 문법** | K&R 함수 정의(`TryChildren` 등), 암시적 `int`(`main(){}`), `()` 불특정 인자 | C23에서 제거됨, C11에선 경고/오류 |
| **B. Perl 내부 API** | `pregcomp` 2인자, `regexp`→`REGEXP`, `struct pmop` 필드 제거, `SvANY`, `sv_setref_pv` | Perl 5.11~5.24 사이 변경 |
| **C. X11 API** | `XKeycodeToKeysym(Display*, unsigned int, int)` → `(Display*, KeyCode, int)`, deprecated 함수 | Xlib.h 시그니처 변경 |
| **D. 번들 라이브러리** | jpeg 6b, png 1.2.12, zlib 1.2.3 (고대 C89, K&R·암시적 int 다수) | 시스템 우선, 없으면 내부 번들 C11 포팅으로 폴백 |
| **E. 빌드 시스템** | `Tk/MMtry.pm` 검출이 GCC 14+ `warning-as-error`로 오판 | 검출 로직 현대화 |

---

## 3. 포팅 전략

### 3.1 기본 원칙

1. **최소 변경**: 기능은 그대로, 문법/타입만 C11에 맞춘다.
2. **검증 가능한 단계**: 각 단계는 `make` 성공 + 테스트 통과로 완료를 확인한다.
3. **`#if` 대신 올바른 코드**: Perl 버전 조건부(`#if PERL_VERSION` 등)를 사용하되,
   가능하면 단일 코드 경로로 수렴한다.
4. **시스템 우선 + 내부 폴백**: 이미지 코덱(jpeg/png/zlib)은 일차로 시스템
   라이브러리를 사용하고, 시스템에 없으면 내부 번들을 C11로 포팅해
   어느 환경에서도 컴파일되게 한다.

### 3.2 단계 구분 (Phased approach)

```
Phase 0  준비          : fork/기준 빌드/테스트 하니스
Phase 1  빌드 시스템    : 시스템 우선 + 내부 번들 폴백 + 검출 스크립트 현대화
Phase 2  C 표준 현대화  : K&R → 프로토타입, 암시적 int 제거
Phase 3  Perl API 호환  : pregcomp/regexp/pmop 등
Phase 4  X11 호환      : XKeycodeToKeysym 등
Phase 5  클린 빌드      : -std=c11로 -Wno-* 없이 빌드
Phase 6  테스트/검증    : 테스트 스위트 + GUI 스모크
Phase 7  패키징/릴리스  : 패치셋/포크 정리
```

---

## 4. 단계별 상세 계획

### Phase 0 — 준비

- **목표**: 기준(baseline) 확보와 작업 환경 구성.
- **작업**:
  1. 소스 압축 해제 후 로컬 git 저장소 초기화 (포팅 브랜치).
  2. 현재 우회 빌드(`perl-tk-porting.md` 절차)로 **기준 빌드 성공** 확인.
  3. `make test` 기준 결과 기록 (통과/실패 목록).
  4. 소스 파일 인벤토리 생성: 전체 `.c`/`.h`/`.xs` 목록과 각 파일의
     K&R/암시적-int 사용량 집계 (아래 5절 체크리스트).
- **완료 기준**: 우회 빌드 + 기준 테스트 결과가 문서로 기록됨.

### Phase 1 — 빌드 시스템 정비

- **목표**: 이미지 코덱(jpeg/png/zlib)을 **시스템 우선 + 내부 번들 폴백**으로
  처리하고, 검출 스크립트의 오작동을 제거한다.
- **작업**:
  1. `Makefile.PL`이 시스템 jpeg/png/zlib(헤더+라이브러리)를 감지해 있으면
     `-ljpeg -lpng -lz`로 링크(기존 Tk 동작 유지). **없으면** 내부 번들
     (jpeg 6b/png 1.2.12/zlib 1.2.3)을 C11로 포팅(Phase 1-1)해 정적 빌드·링크.
  2. `Tk/MMtry.pm`의 `try_compile`/`try_run`에 `-std=gnu11` 기본 적용(검출용).
     → **궁극적으로는** 검출 테스트 파일(`config/*.c`) 자체를 C11로 고쳐
     플래그 주입이 불필요하게 만든다.
  3. `config/pregcomp2.c`, `config/regexp511.c`, `config/pmop.c`, `config/perlrx.c`를
     올바른 타입(`REGEXP*`, `struct pmop` 필드 확인 등)으로 재작성.
  4. `myConfig`의 검출 로직을 Perl 버전 기반(`$]` 비교) 우선으로 단순화.
- **완료 기준**: 시스템 jpeg/png/zlib 유무와 무관하게 `make` 성공 + 올바른
  `pTk/tkConfig.h` 생성 (`USE_PREGCOMP_31027=1`, `USE_REGEXP_511=1`,
  `HAS_PMOP_EXTRA_FLAGS` 미정의 확인).

### Phase 1-1 — 내부 번들(jpeg/png/zlib) 폴백용 C11 포팅 상세

시스템에 jpeg/png/zlib가 **없을 때만** 사용되는 폴백 경로다.
각 번들은 고대 C89 코드라 K&R 함수 정의와 암시적 `int`가 다수 존재하므로,
이를 C11로 포팅해 Tk 내부에서 정적으로 빌드·링크한다.

| 번들 | 버전 | 주요 문제 | 포팅 작업 |
|---|---|---|---|
| zlib | 1.2.3 | K&R 정의, 암시적 int | 프로토타입화, `int main(void)` 등 |
| libpng | 1.2.12 | K&R, 구식 autoconf, `u_int` 등 비표준 타입 | C11 문법 정리 + configure 현대화(또는 정적 Makefile 대체) |
| libjpeg | 6b | configure 테스트 `main(){}`(암시적 int), K&R | `int main(void)`, 프로토타입화, `jconfig.h` 현대화 |

**공통 작업**:
1. 각 번들의 자체 `configure`(고대 autoconf)를 제거하거나 최소화하고,
   Tk `Makefile.PL`에서 정적 라이브러리(`libz.a`/`libpng.a`/`libjpeg.a`)를
   직접 빌드·링크하도록 통합.
2. 번들 소스의 K&R → C11 프로토타입, 암시적 `int` → 명시 타입 일괄 변환.
3. 이미지 모듈(`Tk::PNG`, `Tk::JPEG`, `Tk::Photo`)이 내장 정적 라이브러리와
   링크되도록 `MYEXTLIB`/`LIBS` 정리.

**완료 기준**: 시스템 코덱이 없는 환경에서 `-std=c11`으로 번들 포함 전체 빌드
성공 + `ldd Tk.so`에서 `libjpeg/libpng/libz` 동적 의존이 없음을 확인.

> 주의: 구식 코덱을 내장하면 보안(CVE) 리스크가 있다(6절 참고).

### Phase 2 — C 표준 현대화

- **목표**: C11 문법 위반(K&R, 암시적 int)을 모두 제거.
- **작업**:
  1. 전수 조사로 K&R 정의/선언 목록 확보 (아래 5절 체크리스트 기준).
  2. `ClientWin.c`의 `static Window TryChildren();` + K&R 정의 → 프로토타입화.
  3. `_ANSI_ARGS_` 매크로 사용부를 C11 프로토타입으로 치환 (Xlib.xs, Xlib_f.c 등).
  4. `main(){...}` → `int main(void){...}` (번들 제거 후엔 대부분 소멸).
  5. `()` 불특정 인자 선언 → `(void)`/명시 인자.
- **완료 기준**: `-std=c11`으로 **B축(A. C 표준 문법) 오류 0건**.

### Phase 3 — Perl API 호환

- **목표**: Perl 5.44 내부 API 변경 대응.
- **작업**:
  1. `tkGlue.c` `do_comp`: `pregcomp(p->source, p->flags)` 2인자 경로 사용
     (`USE_PREGCOMP_31027=1` 경로를 기본으로, 구식 경로 제거).
  2. `regexp *` → `REGEXP *` (또는 `#ifdef USE_REGEXP_511` 정리).
  3. `struct pmop`의 `op_pmdynflags`/`op_pmpermflags` 의존 제거 → `re->flags` 경로.
  4. `SvANY`, `sv_setref_pv`의 정수→포인터 캐스트 정리 (Wint-to-pointer-cast 제거).
  5. `Tcl_GetStringFromObj` 등 오래된 매크로 확인.
- **완료 기준**: Perl 5.44 헤더로 **경고 0**(`-Wall` 기준 B축).

#### Phase 3 완료 내역

| 변경 | 파일 | 내용 |
|---|---|---|
| 정규식 API 단일화 | `tkGlue.c` | `USE_PREGCOMP_31027`/`USE_REGEXP_511`/`HAS_PMOP_EXTRA_FLAGS` 분기 제거, `pregcomp(SV*, U32)`·`REGEXP*`·`re->offs` 단일 경로 |
| UTF-8 매치 | `tkGlue.c` | 구식 `ROPT_MATCH_UTF8` 가드 제거, `RX_MATCH_UTF8_on` 항상 적용 |
| 경고 상태 타입 | `tkGlue.c` | `COP_WARNINGS_TYPE`(STRLEN*) 대신 `void *` 사용 (5.44 `cop_warnings`는 `char *`) |
| 포인터 저장 | `tkGlue.c` | `sv_setref_pv` 정수→포인터를 `INT2PTR(void *, (IV))`로 |
| int↔pointer | mTk 13개 파일 | `(char *)int` / `(int)ptr` / `(VOID *)int` → `(intptr_t)` 경유 (67건) |
| 공통 헤더 | `mTk/unix/tkUnixPort.h` | `<stdint.h>` 추가 (`intptr_t`) |

**검증**:
- `-std=gnu11`(A축 우회 플래그 없음) 클린 빌드 성공, `int-to-pointer-cast`/`pointer-to-int-cast` **0건**.
- `tkGlue.c`를 `-Wall`로 별도 컴파일: B축(Perl API) 오류·경고 0건. 남은 것은 `unused-variable` 등 Phase 5 대상.
- `t/regexp.t`, `t/magic.t`, `t/sv.t`, `t/objglue.t`, `t/text.t`, `t/text2.t` 모두 통과.
- GUI 스모크 + Text 정규식(대소문자 무시/UTF-8) 수동 검증 통과.

**후속 해결 내역**:
- `-Wformat-overflow`/`-Wstringop-overflow`는 Phase 5에서 모두 제거했다.
- `unicode`·`progbar`·`wm-tcl`의 간헐적 실패는 테스트 동기화와 WM 타이밍 점검 후,
  Phase 6에서 전체 4370건 통과를 확인했다.

**호환성**: `pregcomp` 2인자 경로를 유지하지만 공식 지원·검증 기준은 Perl 5.44 최신 버전이다. 구버전 경로는 보조 호환성으로만 남긴다.

### Phase 4 — X11 호환

- **목표**: 현대 X11(Xlib.h) 시그니처에 맞춤.
- **선행 글꼴 조치**:
  - `libxft-dev`/`libfontconfig1-dev` 설치로 `USE_XFT_FONTS` 활성화.
  - Xft 미활성 시 한글이 `\ud55c` 형태로 표시되던 문제 해결.
  - `XftListFonts` sentinel을 `NULL`로 명시해 GCC 15 `-Wformat=` 경고 제거.
  - `t/font.t`, `t/regexp.t` 및 한글 스모크 통과.
- **작업**:
  1. `XKeycodeToKeysym` 래퍼의 인자 타입을 `KeyCode`로 수정.
  2. deprecated 경고 대상(`XKeycodeToKeysym` 등)은 래퍼로 격리하고,
     대체 API(`XkbKeycodeToKeysym`) 사용 검토.
  3. `Xlib_f.c`의 함수 포인터 테이블 타입 정합성 확보.
- **완료 기준**: X11 관련 경고 0건.

#### Phase 4 완료 내역

| 변경 | 파일 | 내용 |
|---|---|---|
| 키코드 타입 | `pTk/Xlib.h`, `pTk/Xlib.t` | `XKeycodeToKeysym` 두 번째 인자를 `unsigned int` → `KeyCode`로 수정 |
| 키보드 API | `mTk/unix/tkUnixKey.c` | deprecated `XKeycodeToKeysym` 호출을 `XkbKeycodeToKeysym` 래퍼로 교체 |
| vtable 호환 | `pTk/Xlib_f.c` | 3인자 레거시 ABI는 유지하되 필드에 Xkb 래퍼 설치, deprecated 초기화 참조는 국소 격리 |

**검증**:
- Xkb 매핑 `index = group * 2 + level`이 기존 4-slot 동작과 동일함을 keycode 8~255·index 0~3의 992건 비교로 확인.
- `Xlib_f.c`, `tkUnixKey.c`를 `-Wall -Wextra`로 별도 컴파일해 X11 관련 경고 0건 확인.
- `t/eventGenerate.t`, `t/entry.t`, `t/text.t` 통과.
- `eventGenerate(-keysym => "a"/"A")` 바인딩 스모크 통과.

### Phase 5 — 클린 빌드 달성

- **목표**: `-std=c11`(또는 gnu11)로 **`-Wno-*` 없이** 전체 빌드.
- **작업**:
  1. CCFLAGS에서 `-Wno-implicit-int -Wno-incompatible-pointer-types …` 제거.
  2. `-Wall -Wextra`로 남은 경고 정리(단계적으로).
  3. 필요 시 `-fcommon` 제거(전역 변수 중복 정의를 `extern`+단일 정의로 정리).
- **완료 기준**: `CCFLAGS="-std=gnu11 -Wall"` 클린 빌드 성공, `-Wall` 경고 0.

#### Phase 5 완료 내역

- **최종 빌드**: `CCFLAGS="-std=gnu11 -Wall"` 클린 빌드 성공.
  `-Wno-*`와 `-fcommon` 모두 제거했고 multiple-definition 오류는 없었다.
- **전체 경고 0**: format/stringop overflow, array bounds, strict-aliasing,
  pointer-sign, deprecated-declaration, maybe-uninitialized와 더불어
  `-Wunused-variable`, `-Wunused-but-set-variable`, `-Wunused-function`까지 제거.
  레거시 dead-code와 XSUB 생성물도 더 이상 허용 경고로 남기지 않았다.
- **주요 수정**:
  - `Tcl_GetStringFromObj`/`SvPV` 길이 타입을 `int`/`STRLEN`에 맞춤.
  - `tkEntry`/`tkScale` 포맷 버퍼 확대 및 `snprintf` 사용.
  - `tkConfig` 저장값 복원을 타입 펀닝 대신 `memcpy`로 변경.
  - JPEG/PNG의 항상 참인 함수 주소 검사 제거, BMP/Perl/Tcl 포인터 signedness 정리.
  - Tix Form의 범위 초과 인덱스와 Grid Selection 버퍼 경고 수정.
  - Canvas/TkInt 배열 파라미터 선언을 포인터로 통일.
  - Event의 `cop_warnings` 타입과 `GIMME_V` 사용 정리.
  - `Widget`/`_object` XS의 이중 mortal화를 제거해 Perl 참조계수 경고와
    `autoload.t` 실패를 해결.
  - 미사용 경고 252건을 dead-code 제거와 feature macro 정리로 제거.
- **검증**: GUI·한글·정규식 스모크, `t/font.t`, `t/regexp.t`,
  `t/eventGenerate.t`, `t/entry.t`, `t/text.t`, `t/photo.t` 통과.
  JPEG/PNG 하위 테스트 52건 통과.

> 엄격한 `-std=c11`은 `strncasecmp`/`fd_mask` 등 POSIX 선언을 숨기므로,
> C11 문법을 유지하는 실제 대상으로 `-std=gnu11`을 사용한다.

### Phase 6 — 테스트 및 검증

- **목표**: 동작 회귀 없음을 확인.
- **작업**:
  1. `make test` 전체 통과 (기준 결과와 비교).
  2. GUI 스모크 테스트: `MainWindow` 생성, 주요 위젯(Button/Label/Entry/Text/Canvas) 렌더링.
  3. `ptksh`, `widget`, `gedi` 데모 실행.
  4. 추가 Perl 버전 매트릭스는 선택 과제로 두되, 공식 기준은 Perl 5.44 최신 버전이다.
- **완료 기준**: 기준 테스트 전부 통과 + 신규 스모크 통과.

#### Phase 6 완료 내역

- 전체 `make test`: 76개 프로그램·**4370개 테스트 모두 통과**.
- `t/unicode.t` 우측 단어 이동 실패를 해결했다.
  - `event generate`는 기본적으로 동기 처리이므로 `-when=>'now'`를 명시했다.
  - 불필요한 `after(100); update`를 제거해 앞선 FBox 타이머가 포커스를 빼앗는 경합을 없앴다.
- GUI 스모크: `MainWindow`, `Button`, `Entry`, `Text`, `Canvas`, 한글·정규식 통과.
- 개별 테스트: `font`, `regexp`, `eventGenerate`, `entry`, `text`, `photo`, `JP` 통과.
- JPEG/PNG 하위 테스트: 52건 통과.
- `ptksh`, `widget`, `gedi`: 모두 정상 시작·실행 확인(timeout까지 유지).
  - `Tk::Frame`의 `__END__`를 실제 코드 끝으로 이동해 `AddScrollbars` 계열 메서드를 활성화했다.
  - AUTOLOAD 호환을 위해 `Tk/AddScrollbars.pm`을 추가했다.
- XBM 파서가 데이터 영역의 C 스타일 주석(`/* ... */`, `// ...`)을 건너뛰도록 수정하고,
  잘못된 데이터에 대해 빈 메시지 대신 명시적인 오류를 반환한다.
- `TixGrid/tgdemo_edit`의 format 콜백이 정의되지 않은 영역까지 빈 색상으로 처리하지 않도록 수정해
  검은색 배경과 `unknown color name ""` 오류를 제거했다.
- 다중 Perl 매트릭스: 현재 환경에 Perl 5.44만 있어 미수행.

### Phase 7 — 패키징 및 릴리스

- **목표**: 재사용 가능한 산출물 정리.
- **작업**:
  1. 포팅 패치를 `git` 커밋 단위로 정리 (Phase별 커밋).
  2. `perl-tk-porting.md` 갱신: "우회 빌드" → "C11 포팅 빌드"로 재작성.
  3. (선택) 포크 저장소 + CPAN 재배포 검토 (네임스페이스 `Tk::C11` 등).
- **완료 기준**: 패치셋이 재현 가능하게 정리되고 문서가 갱신됨.

#### Phase 7 완료 내역

- Phase 1~6 변경을 Phase별 Git 커밋으로 정리.
- `Tk/tools/build-c11.sh` 추가:
  - `--clean`, `--jobs N` 지원
  - `CCFLAGS="-std=gnu11 -Wall"`로 클린 재현 빌드
  - 스크립트 자체 클린 빌드 검증 완료
- `perl-tk-porting.md`를 우회 플래그 설명에서 **최종 C11 포팅 빌드** 문서로 재작성.
- `README.md`에 목표·상태·빌드·검증·가지 전략·사용 LLM을 정리.
- 기존 개발환경 문서는 `docs/ENVIRONMENT.md`로 보존.
- CPAN 재배포/네임스페이스 변경은 선택 항목으로 남겨두고, 현재는 기존 `Tk` API 보존을 우선한다.

### Phase 8 — 메모리 안전 검증

- **목표**: 버퍼 오버플로·use-after-free·정렬·정수 오버플로를 런타임과 정적 분석으로 점검.
- **ASan/UBSan**:
  - `-fsanitize=address,undefined -fno-omit-frame-pointer`, `-O1 -g`로 클린 빌드.
  - 주 테스트 76개 프로그램·4370건과 Event·JPEG·PNG 하위 53건 통과.
  - 한글, Entry/Text/Canvas, JPEG/PNG, XBM C 주석, TixGrid 선택 스모크 통과.
  - LeakSanitizer는 미계장 Perl 인터프리터의 할당 오탐을 피하기 위해 비활성화했다.
- **정적 분석**:
  - Clang Analyzer 46개 번역 단위, GCC `-fanalyzer` 18개 핵심 번역 단위 검토.
  - dead-store와 API 불변식 기반 경보를 검토한 뒤 조치 가능한 경고 0건으로 정리.
- **발견·수정**:
  - XS 이중 mortal화, BMP 헤더 실패 시 미초기화 사용과 줄 크기 오버플로.
  - TixGrid 잘못된 축 인자, 빈 HList null 접근, Tix 버퍼 수명.
  - Photo 0크기 재할당, Canvas group 디버그 null 접근.
  - Tcl 명령/Photo 형식/wrapper 창 조회의 null 반환 처리.
  - `Tk_FreeSavedOptions`의 `items[-1]`, Frame 길이 타입 혼동.
  - Tcl 할당 실패 처리와 HashStats 버퍼 경계 검사.
- **32비트**: 64비트 전용으로 제한하지는 않았지만, 현재 검증은 x86_64만 수행했다.

### Phase 9 — 코드 스타일 통일

- **결정**: Tcl/Tk 계열의 공백 4칸 C/H 스타일과 Perl/Tk의 공백 4칸 Perl 스타일을 사용.
- **적용**: first-party C/H 483개, Perl 385개, 셸 2개 파일에 포맷/검사 적용.
- **도구**: `.clang-format`, `.perltidyrc`, `.editorconfig`, `Tk/tools/format-code.py`.
- **예외**: 번들 jpeg/png/zlib, mkVFunc/xsubpp 생성물, XS 전용 선언은 자동 포맷 제외.
- **검증**: 스타일 검사 통과, 클린 C11 빌드 오류·경고 0건, 전체 4370건 통과.
- **빌드 도구 호환**: `_ANSI_ARGS_` 닫는 괄호 규칙과 XS 줄바꿈 금지 규칙을 문서화.
  클린 빌드에서 확인된 Perl/Tk용 `Tix_GlobalVarEval` 구현 누락도 함께 보완.

> 아래 Tk86 Phase별 테스트 수치는 각 Phase 완료 당시 기록이다. 현재 전체 회귀 및 잔여 백로그는 [`../docs/TK86-PARITY.md`](../docs/TK86-PARITY.md)를 참조한다.

### Tk86 Phase 2 — Perl 위젯 API와 8.6 기능

- `Tk86`에 MainWindow·Widget·Button·Entry·Text·Canvas·Photo API 구현.
- Ttk 18개 위젯과 테마·스타일 API 추가.
- Tk 8.6의 ttk Spinbox, Treeview 태그, Canvas 이동·각도·문자 교체,
  Text 삽입 모드, PNG, busy, fontchooser 기능 검증.
- Tcl 8.6 언어 기능과 Perl 콜백·타이머·가상 이벤트 연동 검증.
- 콜백 중 창 파괴를 안전하게 지연하고 일회성·교체형 콜백 누수를 제거.
- raw PGM 그라데이션와 화면 캡처로 검정 배경 미표시 문제를 재현·검증.
- 8.6.18과 시스템 8.6.17 각각에서 14개 프로그램·275건 통과.
- 변수·파일 이벤트는 후속 Phase 3·4에서 다룬다.

### Tk86 Phase 3 — Tcl 변수 동기화

- Perl 스칼라·배열·해시 참조를 Tcl 변수에 연결하는 `Tk86::Variable` 구현.
- Tcl 쓰기 추적과 Perl `tie`를 통한 양방향 동기화.
- `-textvariable`, `-variable`, `-listvariable`, `cget` 참조 반환 지원.
- 수동 Tcl `unset` 후 추적 재등록과 재연결 검증.
- 공유 변수 참조계수, 교체 실패 보존, 파괴 시 정리 검증.
- 8.6.18과 시스템 8.6.17 각각에서 14개 프로그램·275건 통과.

### Tk86 Phase 4 — 파일 이벤트

- `fileevent` 읽기·쓰기·예외 콜백과 숫자 fd·파일핸들 API 구현.
- `doOneEvent` 및 Tcl 이벤트 플래그 상수 제공.
- 콜백 오류 시 `bgerror` 전달과 해당 모드 제거.
- 파일핸 닫기 자동 감지는 Phase 5, Tcl 채널 버퍼 IO는 Phase 7에서 완료했다.
- 8.6.18과 시스템 8.6.17 각각에서 14개 프로그램·275건 통과.

### Tk86 Phase 5 — 파일핸들 수명과 IO

- `Tk86::Event::IO`의 tie·fd 복제·close/untie/destroy 수명 관리.
- 파일핸들 close와 백엔드 파괴 시 네이티브 파일 이벤트·콜백·복제 fd 정리.
- `Tk86::IO`의 자식 프로세스·줄 버퍼·종료 상태·반복 `wait` 지원.
- 8.6.18과 시스템 8.6.17 각각에서 15개 프로그램·324건 통과.

### Tk86 Phase 6 — 중첩 구조 변환

- Perl 배열·해시·스칼라 참조와 Tcl 리스트·딕셔너리의 재귀 변환.
- `REF` 스칼라 참조와 중첩 구조를 담은 변수 동기화.
- Tcl 객체 참조계수·키 수명과 중첩 깊이 제한 검증.
- 8.6.18과 시스템 8.6.17 각각에서 15개 프로그램·333건 통과.

### Tk86 Phase 7 — Tcl 채널 IO

- `Tk86::IO`의 자식 출력을 Tcl 파일 채널 기반 비블로킹 버퍼로 전환.
- 원본 Perl 파이프와 복제 fd의 Tcl 채널 소유권 분리.
- 채널 설정·조회 API, 바이너리 줄, 백엔드 파괴 및 새 인터프리터 콜백 보호.
- 8.6.18과 시스템 8.6.17 각각에서 15개 프로그램·348건 통과.

### Tk86 Phase 8 — 기본 API 패리티

- Toplevel·Wm, Menu, 공통 Image 기반과 Bitmap 구현.
- Canvas raise/lower·scan·select 하위 명령 매핑 수정.
- API 패리티 현황과 남은 격차를 `docs/TK86-PARITY.md`로 기록.
- 8.6.18과 시스템 8.6.17 각각에서 16개 프로그램·376건 통과.

### Tk86 Phase 9 — 메뉴 항목과 복합 위젯

- `Menu::Item` 파생 항목과 Cascade 하위 메뉴, 인덱스 이동 추적.
- Menubutton과 Optionmenu의 메뉴·선택 값·콜백·옵션 교체.
- 8.6.18과 시스템 8.6.17 각각에서 16개 프로그램·400건 통과.

### Tk86 Phase 10 — Text 파생 위젯

- ROText 읽기 전용 편집 바인딩과 복사 정책.
- TextUndo 텍스트 스냅샷 기반 삽입·삭제·교체 undo/redo.
- 8.6.18과 시스템 8.6.17 각각에서 16개 프로그램·414건 통과.

### Tk86 Phase 11 — Scrolled 파생 프레임

- `Scrolled`의 내부 위젯·가로·세로 스크롤바·서브위젯 API.
- 스크롤바 배치 변경·숨김과 내부 위젯 메서드·옵션 위임.
- 8.6.18과 시스템 8.6.17 각각에서 16개 프로그램·422건 통과.

### Tk86 Phase 12 — 대화상자와 유틸리티

- DialogBox·Dialog의 버튼·메시지·grab·선택 대기·콜백.
- Font 래퍼와 Widget Clipboard·After API.
- 8.6.18과 시스템 8.6.17 각각에서 16개 프로그램·439건 통과.

### Tk86 Phase 13 — 오류 대화상자

- ErrorDialog의 오류 메시지·스택 추적·싱글톤·정리 콜백.
- `Tk86::Error` 진입점과 모달 이벤트 루프 안정화.
- 8.6.18과 시스템 8.6.17 각각에서 17개 프로그램·446건 통과.

### Tk86 Phase 14 — 색상 선택

- ColorSelect의 named color·RGB/HSB/CMY 스케일·미리보기와 색상 변환 API.
- ColorDialog의 Accept·Cancel 모달 선택.
- 8.6.18과 시스템 8.6.17 각각에서 18개 프로그램·458건 통과.

### Tk86 Phase 15 — 파일 선택

- FileSelect의 디렉터리·파일 목록·필터·생성·검증·콜백.
- Accept·Cancel·Create 모달 선택과 컨텍스트별 결과 반환.
- 8.6.18과 시스템 8.6.17 각각에서 19개 프로그램·469건 통과.

### Tk86 Phase 16 — JPEG 읽기

- 시스템 libjpeg로 JPEG를 RGB PPM으로 디코딩하고 Photo에 공급.
- JPEG 파일·바이너리 데이터·`read` 경로와 그레이스케일·오류 처리.
- 8.6.18과 시스템 8.6.17 각각에서 20개 프로그램·480건 통과.

### Tk86 Phase 17 — JPEG 쓰기와 폴백

- libjpeg 메모리 source/destination manager로 JPEG 읽기·쓰기 구현.
- Photo `data`·`write`·`formats`, quality·smooth·optimize·progressive·grayscale·from·background 지원.
- `read`·`put` 자동 감지, base64 JPEG 출력과 raw JPEG 파일 기록, 투명 배경 병합.
- Tcl 옵션 약어·1~4좌표·중복 `-format` 호환과 임시 PPM 정리.
- Binary raw 바이트 보존과 시스템 libjpeg 우선 검사·번들 JPEG 6b C11/PIC 폴백.
- 8.6.18·시스템 8.6.17·번들 JPEG·ASan/UBSan 각각에서 20개 프로그램·581건 통과.
- 기존 Tk 8.4 기준선은 76개 프로그램·4370건 통과.

### Tk86 전제 변경 — 영구 병렬 백엔드와 전체 패리티

- `Tk`와 `Tk86`을 같은 설치본에 제공하고 서로 다른 프로세스에서 독립적으로 사용한다.
- `Tk86`은 영구 네임스페이스로 유지하며 최종 `Tk` 승격 계획은 폐기한다.
- 같은 프로세스 혼용은 지원하지 않으며, 기존 배타성 가드는 미지원 혼용 방지용으로만 유지한다.
- Tk86의 완성 조건은 기존 Tk의 모든 위젯·API·문서·이미지 자원을 독립적으로 제공하는 것이다.
- 초기 단계에서 `Derived`/`Configure`/`Submethods`/callback 호환 계층과 인벤토리·핵심 회귀·파생/Tix 위젯·독립 설치 검증을 완료했고, 이후 잔여 과제는 [`../docs/TK86-PARITY.md`](../docs/TK86-PARITY.md)의 2026-12-18 P1~P3 백로그를 따른다.
- callback·widget·after·fileevent·IO·변수·이미지 수명과 실패 경로를 필수 회귀 항목으로 포함한다.
- 현재 Tk86은 Tcl/Tk stubs가 아니라 외부 8.6 라이브러리에 직접 링크하므로 8.6.x 재배포·이동 정책을 함께 수립한다.
- 위젯 공통 호환성으로 `Name`, `configure` 조회, `MainWindow`, `bindtags`, geometry manager 조회/해제, `afterIdle`, Scrollbar `get`/`set`/`Needed`를 보강했다.
- `Tk86::invoke`가 Perl 배열을 깊은 Tcl 리스트로 변환하도록 수정하고, callback 배열의 `[method, target]` 순서를 Tcl 명령 순서로 정규화했다.
- `Frame::AddScrollbars`의 기본 가로·세로 부착과 `-scrollbars` 재배치를 구현했다.
- `LabEntry`, `LabFrame`, `LabRadiobutton`을 이식하고 전체 위젯 1:1 인벤토리를 추가했다.
- `Configure`·`Submethods`·`Derived` 기본형과 `winfo*` 서브메서드를 추가했다.
- `Derived`는 `PASSIVE`·`METHOD`·`SETMETHOD`·`SELF`·`CHILDREN`·다중 대상·`ConfigDefault`·`ConfigAlias`·`Configured`까지 검증했다.
- `BrowseEntry`의 choices·목록 선택·listcmd/browsecmd·variable·state 기본 경로를 이식했다.
- `ProgressBar`의 Canvas 렌더링·variable·길이/폭·색상 구간·value API를 이식했다.
- `MsgBox`의 icon/type·message/detail·modal Show·Subwidget 버튼을 이식했다.
- `Table`의 Frame+grid 셀·put/get·Posn/see/clear·지연 스크롤바를 이식했다.
- `NoteBook`의 탭·페이지 Frame·add/pages/raise/delete/FindMenu를 이식했다.
- `TextEdit`의 선택 줄 indent/unindent/comment/uncomment·GUI callback queue를 이식했다.
- `Tiler`의 Frame+grid 배치·Manage/Layout/scroll/moveto/yview를 이식했다.
- `Adjuster`의 separator/button·packAdjust·slave/side/vert 기본을 이식했다.
- `IconList`의 Canvas+스크롤바·목록/선택/삭제 기본 API를 이식했다.
- `ColorEditor`의 Toplevel+ColorSelect·Apply/Close/Show·widgets/command 기본 API를 이식했다.
- `TList`의 Listbox 기반 엔트리·선택·anchor 기본 API를 이식했다.
- `HList`의 Canvas 기반 entry·selection·header·hide/show 기본 API를 이식했다.
- `FloatEntry`의 value·invoke·post/unpost·FocusIn 기본 API를 이식했다.
- `TixGrid`·`ItemStyle`·`Pixmap`·`TixPixmap`·`Tree`·`DirTree`·`Dirlist`·
  `DirTreeDialog`·`Balloon`·`NBFrame`·`Pane`·`TextList`·`Reindex*`·`Animation`·
  `FBox`·`FDialog`의 기본 API를 이식했다.
- `After` 객체·`Wm`·`Trace`·`Region`·`X11Font`·`Xrm`·`AddScrollbars`·`widgets`·
  `Callback`·`Ev`·`Menu::clone` 지원을 추가했다.
- `Tk86::Tk`와 MainWindow/Widget의 `tk`·`event`·`option`·`grab`·focus 순회,
  wm manage/forget/stackorder/iconphoto, tk 대화상자 래퍼를 추가했다.
- ttk theme/style/element/layout와 Combobox·Notebook·Panedwindow·Treeview·
  Progressbar·Spinbox·Scale 고수준 명령을 추가했다.
- Canvas·Text 전체 주요 명령과 Photo get/copy/transparency/blank/redither를 추가했다.
- `WidgetOptions` registry로 모든 위젯의 네이티브·Tk86 전용 옵션을 `configure`/`cget`에 노출하고, `-bg`·`-bd` 같은 Tcl 별칭 행을 5필드 정식 행으로 정규화했다.
- `Scrolled`·`AddScrollbars`에 `o` 자동 숨김과 재표시 동작을 추가했다.
- 모달 대화상자 grab을 `safeGrab`/`safeGrabRelease`로 감싸 미표시 창·환경 지연에서 행업하지 않도록 보완했다.
- `Derived`에 CALLBACK·DESCENDANTS·ADVERTISED 대상, 옵션 목록 노출, ConfigChanged idle 병합·파괴 취소를 추가했다.
- Canvas·Text `tagBind`와 배열 bind의 callback 추적·조회·교체·파괴 정리를 추가했다.
- HList의 separator·indent·indicator·selection 모드·callback·addchild·계층 삭제를 보강했다.
- TList의 entry 옵션·anchor·주요 표시 옵션과 TixGrid의 nearest·grid line·이미지 셀·dragsite/dropsite를 보강했다.
- ttk Treeview exists/index/tag/xview/yview, Notebook tab/hide/show, Panedwindow pane/identify, Combobox popdown을 보강했다.
- FileSelect 다중 선택·filetypes·기본 확장자와 FBox 옵션 전달, MsgBox 키 바인딩을 보강했다.
- ColorSelect palette/hex, ColorDialog color space, ColorEditor ApplyDefault·키 바인딩을 보강했다.
- Pane sticky anchor·내부 레이아웃, NBFrame gap/underline/page state·삭제 복구, DirTreeDialog mustexist·키 바인딩을 보강했다.
- Canvas `group`/`grid` 호환 계층과 항목 조회·이동·크기 조정·삭제 위임을 보강했다.
- callback 명령의 외부 rename/delete를 token 기반으로 정리하고 외부 after 취소 registry prune을 보강했다.
- Image·Font backend generation과 외부 delete 감지·idempotent delete를 보강했다.
- IconList 이미지 셀·다중 선택·마우스/키보드 탐색·prefix 검색·실제 See 스크롤을 보강했다.
- BrowseEntry readonly·arrowimage·autolimit/autowidth·팝업 현재 값 선택·키/클릭 바인딩을 보강했다.
- ProgressBar 블록/gap·variable write trace·resolution·east/south 방향 채움을 보강했다.
- MsgBox builtin bitmap/Image 아이콘·default 검증·underline·표시 후 기본 버튼 focus를 보강했다.
- NoteBook underline/state·createcmd 1회·raisecmd·Next/Prev·FindPage/FindMenu·활성 페이지 삭제 후 자동 선택을 보강했다.
- Tree `add_pathimage` regex·open/close image indicator·text fallback과 HList image indicator를 보강했다.
- Menu clone image/compound/variable/menu/callback 공유, entryconfigure variable 교체, insert index 반환·메타데이터 이동을 보강했다.
- TextEdit 괄호·중괄호·대괄호·따옴표 쌍 highlight tag와 index 순서 검증을 보강했다.
- TList 계층 entry·indicator·open/close·addchild·row/entry index 매핑·command/browsecmd·부모 삭제 시 자식 reparent를 보강했다.
- Table Canvas viewport·scrollregion·see 실제 스크롤·방향별 scrollbar 생성/제거를 보강했다.
- FloatEntry configure value/command·array callback·Escape/Return binding·idempotent unpost를 보강했다.
- ColorEditor 메뉴·attribute 선택·status label·display_status·Set Palette·add/delete menu item을 보강했다.
- Scrolled·AddScrollbars에 두 스크롤바가 동시에 보일 때의 코너 위젯을 보강했다.
- TixGrid selection 시각화·Entry 셀 편집기·editnotify/editstart/editdone·클릭 browse를 보강했다.
- Event::IO read/readline/getc가 PerlIO 버퍼를 공유하도록 보강하고 IO 비채널 읽기 청크를 4096바이트로 확대했다.
- Table을 place 기반 고정 행/열 freeze 레이아웃과 xview/yview로 재구성했다.
- HList multi-column item API·header 렌더링·dragsite/dropsite·header divider drag column resize를 보강했다.
- Tree 키보드 탐색·opencmd 동적 자식·closecmd·ignoreinvoke를 보강했다.
- TixGrid Tab/Shift-Tab 셀 편집 이동과 Menu::Item wrapper API를 보강했다.
- Dirlist Photo 아이콘과 HList image+text 렌더링을 보강했다.
- ColorSelect palette 선택 동기화와 scale 변경 반영을 보강했다.
- `Widget::lift`가 `lift` 대신 Tcl `raise`를 호출하도록 수정했다.
- TixGrid에 `dragsite`/`dropsite` get/set/clear, 마우스 드래그 바인딩, `-dragcmd`/`-dropcmd`, 점선 피드백, `<<TixGridDrag>>`/`<<TixGridDrop>>` 가상 이벤트를 추가했다.
- Tk86·Tk86::TixGrid POD, 데모 2개, 이미지 6개, `Tk86::Resources` 경로 조회와 `make install` 자원 설치를 추가했다.
- TList/HList에 실제 dragsite/dropsite, 마우스 드래그/드롭 콜백, `<<TListDrag>>`·`<<TListDrop>>`·`<<HListDrag>>`·`<<HListDrop>>` 가상 이벤트를 추가했다.
- 배열·해시 변수 연산 실패 롤백과 Tcl write trace 오류 뒤 값 객체 참조계수 정리를 추가했다.
- TextUndo undo/redo에 태그 범위·마크 보존을 추가하고 TextEdit KeyRelease 자동 쌍 강조를 연결했다.
- Derived 해시 대상 ConfigSpecs, 변경 없는 configure의 ConfigChanged 억제, 파괴 시 내부 ConfigSpecs/값/advertised 정리를 보강했다.
- TixGrid 이미지 셀 드래그/드롭과 대상 셀 보존 회귀를 보강했다.
- Button·Checkbutton·Radiobutton `Invoke` 호환 메서드와 Optionmenu configure 조회·native 옵션 위임을 보강했다.
- Menubutton Post/Unpost/PostFirst/Enter/Leave/FindMenu와 menu·entry 편의 API를 보강했다.
- Entry wordstart/wordend/deltainsert/Backspace/Transpose/Paste/getSelected/SeeInsert를 보강했다.
- Text·Entry·Listbox·Canvas의 CamelCase 별칭을 실제 메서드로 설치했다.
- Text 선택·오버스트라이크·줄 이동·태그 텍스트 API와 Entry/Text 표준 Cut/Copy/Paste 가상 이벤트를 보강했다.
- Menubutton Motion/ButtonDown/ButtonUp posting-state를 보강했다.
- TixGrid dragsiteSet/Clear·dropsiteSet/Clear와 -dragcommand/-dropcommand 외부 호출 API를 보강했다.
- Text·TextUndo EditMenuItems를 추가하고 Undo 메뉴 항목 실행을 검증했다.
- TextUndo Push/PopUndo·Redo·OperationMode·FileName·Load/Save·EmptyDocument API를 보강했다.
- TextUndo FileMenuItems·ConfirmDiscard·ConfirmEmptyDocument를 보강했다.
- TextUndo IncludeFile 파일 추가 API를 보강했다.
- Text FindAll/FindNext/FindAndReplaceAll/ReplaceSelectionsWith 검색·치환 API를 보강했다.
- TixGrid CopyCell/CutCell/PasteCell과 canvas 클립보드 가상 이벤트를 보강했다.
- Listbox SetList/selectAll/unselectAll/getSelected/deleteSelected/clipboardPaste를 보강했다.
- TList selectAll/get/deleteSelected/clipboardCopy/Cut/Paste와 Cut·Clear 가상 이벤트를 보강했다.
- HList selectAll/get/deleteSelected/clipboardCopy/Cut/Paste와 Copy·Cut·SelectAll·Clear 가상 이벤트를 보강했다.
- TextUndo MarkSelectionsSavePositions/RestoreSelectionsMarkedSaved를 보강했다.
- Text FindPopUp/FindAndReplacePopUp 검색·치환 팝업을 보강했다.
- TextUndo GetMarkedSelectedLineNumbers와 선택 줄 prefix 삽입·삭제를 보강했다.
- Listbox Cut/Paste/Clear 가상 이벤트를 보강했다.
- TixGrid SelectionOwnCell PRIMARY selection export를 보강했다.
- TixGrid 드래그 시작 시 PRIMARY selection을 자동 export하도록 보강했다.
- TextList selectAll/getSelected/deleteSelected/clipboardCopy/Cut/Paste를 보강했다.
- Balloon이 화면 경계를 넘지 않도록 위치를 보정했다.
- TextUndo lowercase insert/delete, InsertKeypress 병합·오버스트라이크, clipboard 및 column clipboard를 보강했다.
- TextList 전용 bindtags와 Copy/Cut/Paste/SelectAll/Clear·방향키 바인딩을 보강했다.
- TextEdit GUI callback index·schedule/cancel/restart와 Text SetCursor를 보강했다.
- TixGrid 방향키·Control-Home/End·space·Return 키보드 탐색을 보강했다.
- HList·TList 방향키·Control-Home/End·space/Return 키보드 탐색을 보강했다.
- TixGrid Shift-click 범위 선택·Control-click 토글을 보강했다.
- HList Shift-click 범위 선택·Control-click 토글을 보강했다.
- TList native selection anchor와 Shift/Ctrl 클릭 동기화를 보강했다.
- TixGrid Shift+방향키 범위 확장을 보강했다.
- TextUndo Column_Copy_or_Cut 직접 호출의 undo 기록을 보강했다.
- TextUndo GlobCount/addGlobStart/addGlobEnd 그룹 undo를 보강했다.
- TextEdit searchForBaseCharacterInPair 호환 메서드를 보강했다.
- Adjuster 드래그 크기 조절·-delay 가이드·resize cursor를 보강했다.
- NoteBook 탭 폭 자동 축소·drag 재배치·move_page를 보강했다.
- Table viewport 밖 셀 unmapped·visibleCells 최적화를 보강했다.
- Table rows/columns 축소·Create·scrollbars/fixedrows/fixedcolumns를 보강했다.
- Animation GIF add_gif/load_gif·clear_frames를 보강했다.
- Font Pattern·X11 field getter·bare point/pixel·Clone을 보강했다.
- LabFrame acrosstop place 레이아웃·option 매핑·labelside 전환을 보강했다.
- Scrolled corner 배경 상속·raised relief·sync_corner_color를 보강했다.
- Tiler grid weight 동적 확장·rows/columns weight 정리·ScrlTiler를 보강했다.
- NBFrame -dynamiclayout 탭 폭 축소·move·identify를 보강했다.
- IconList drag 범위 선택·자동 스캔을 보강했다.
- Table -lazycells proxy 셀·viewport realize/unrealize를 보강했다.
- FileSelect filetype Optionmenu·typevariable 동기화를 보강했다.
- ColorSelect palette Add/Delete·add_color/delete_color/set_palette를 보강했다.
- Dirlist slash separator·name/size/date/type 정렬·디렉터리 재로드를 보강했다.
- TList HList 기반 image entry mode를 보강했다.
- DirTree name/size/date/type 정렬·sort 옵션을 보강했다.
- Canvas -autoscrollregion·AutoScrollRegion·updateScrollRegion을 보강했다.
- ColorEditor -display_status 상태 Toplevel을 보강했다.
- Menubutton Enter/Leave/Button/B1-Motion 인스턴스 바인딩을 보강했다.
- Animation GIF delay/loop/disposal 해석·disposal blank를 보강했다.
- TixGrid -editclass FloatEntry 편집기 선택을 보강했다.
- TList image mode callback·drag/drop 가상 이벤트 연동을 보강했다.
- TextList SetList·character/tag/mark API·selectionAnchor alias를 보강했다.
- Animation partial-frame GIF background 보존·overlay 회귀를 추가했다.
- TixGrid PRIMARY PasteSelection·DropSelection 외부 drop을 보강했다.
- TextUndo TextUndoFileProgress·CloseFileProgress progress popup을 보강했다.
- Animation frame별 delay/offset metadata·partial frame composition을 보강했다.
- Derived 중첩 DESCENDANTS traversal·chained ConfigAlias·ADVERTISED 회귀를 보강했다.
- Dirlist/DirTree showsymlinks marker·configure toggle을 보강했다.
- ColorEditor palette/add_color/delete_color/set_palette 위임을 보강했다.
- Scrolled `-autohidetime` 지연 숨김과 Tcl scroll callback 인자 처리를 보강했다.
- Balloon `-state`·`-statusbar` 상태바 연동과 `-balloonposition` mouse/cursor 위치를 보강했다.
- Pane `-scrollbars`/`-autohidetime` 스크롤바 자동 숨김을 추가했다.
- NBFrame `-tabscroll` 탭 스크롤과 오버플로 시 `<`/`>` 버튼 자동 표시를 추가했다.
- TextList insert/delete의 태그·마크·selection·active 보존과 SetList 초기화를 보강했다.
- Adjuster `-restore` 더블 클릭 원복을 구현했다.
- NoteBook `-dynamicgeometry` 본문 크기 정책을 구현했다.
- Font/X11Font `Name` 리스트 문맥과 `XListFonts` XSUB를 추가했다.
- LabRadiobutton 기본 variable·-value·전체 option 위임을 보강했다.
- Dirlist `-lazyload`/`-batchsize` 배치 지연 로딩과 대기 배치 취소를 구현했다.
- 변수 중첩 직접 수정 정책과 `Sync` API를 추가했다.
- Tree `-openwait` 비동기 opencmd와 대기 작업 취소를 구현했다.
- TextUndo `GlobStart`/`GlobEnd`·`ClassInit`·`<<Undo>>`/`<<Redo>>` 호환을 추가했다.
- HList ItemStyle anchor/foreground/font/justify 적용과 item override를 보강했다.
- ColorSelect `-palette`와 중복 add_color 선택 동작을 보강했다.
- Menubutton 파괴 시 전역 추적 menubutton을 정리하도록 보강했다.
- HList/Tree/Dirlist 대량 노드 그리기를 배치 처리하도록 보강했다.
- 실제 X11 XDND drop target과 TixGrid `-xdndcommand`를 구현했다.
- XDND source(선택 소유·target 탐색·Enter/Position/Drop/Finished)를 구현했다.
- TixGrid `-xdndexport`로 셀 드래그를 외부 XDND source에 연결했다.
- Tiler ManageGeometry/Forget·-propagate·-yscrollcommand를 보강했다.
- Tk palette setPalette/darken/bisque와 ColorEditor Set Palette 연동을 보강했다.
- bindClass/bindAll/unbind와 태그 바인딩 수명 정리를 추가했다.
- 위젯 옵션 전수 검증을 8개 위젯으로 확장하고 Dirlist/DirTree configure를 수정했다.
- ttk 18개 위젯 전체 옵션 왕복과 파괴·재생성 수명을 검증했다.
- MsgBox separator/justify/wraplength 옵션을 보강했다.
- DialogBox 버튼 메타데이터 cget·Escape·회귀 검증을 보강했다.
- IconList -itemwidth/-itemheight 고정 셀 크기를 추가했다.
- IconList -autocenter 중앙 배치를 추가했다.
- IconList -anchor 셀 정렬을 추가했다.
- BrowseEntry label 전용 옵션을 Label subwidget에 연결했다.
- FileSelect regexp 필터와 다중 선택을 검증했다.
- WmDeleteWindow/MoveResizeWindow/Post/FullScreen을 Widget 메서드로 설치했다.
- Dialog text/bitmap/image/font·선택 회귀를 추가했다.
- FBox getExistingDirectory를 directoryonly 모드로 구현하고 회귀를 추가했다.
- DirTreeDialog가 DirTree 옵션을 전달하도록 보강했다.
- ErrorDialog appendtraceback·cleanup 재설정을 검증했다.
- traceVdelete가 operation/callback 단위로 삭제하도록 보강했다.
- Xrm clear가 패턴 삭제 후 나머지 자원을 재구성하도록 보강했다.
- TixGrid single selectmode 범위 선택과 row/column selectunit을 수정·검증했다.
- After repeat/once/time/cancel·파괴 취소를 검증했다.
- Animation manual frame·prev/next·fast_forward·pause/resume/stop·period를 검증했다.
- FloatEntry FocusIn·문자열 command·Escape/Return 바인딩을 검증했다.
- HList `-xdndcommand` X11 drop target과 대상 entry 전달을 추가했다.
- HList `-xdndexport` 외부 drag export를 추가했다.
- TList image 모드가 XDND 옵션을 HList로 전달하고 index로 매핑하도록 보강했다.
- Balloon motioncommand/cancelcommand를 실제 이벤트에 연결했다.
- TixGrid index/info/bbox/xview/yview/geometryinfo와 범위 move를 원본 시그니처에 맞춰 보강했다.
- TixGrid size(-size/-pad0/-pad1, auto/chars)와 가변 행/열 렌더링을 추가했다.
- TixGrid -formatcmd와 format grid/border 배경·테두리·선택색을 캔버스에 반영했다.
- TixGrid -leftmargin/-topmargin과 마진 영역 formatcmd 호출을 추가했다.
- TixGrid 고정 마진 캔버스와 메인 스크롤 동기화를 추가했다.
- TixGrid sort(-type/-order/-key/-command)와 행/열 크기 동반 이동을 추가했다.
- ttk theme settings script/callback, element options, layoutTree를 보강했다.
- TixGrid 고정 마진 XDND export의 루트 좌표를 수정했다.
- TixGrid left/top 마진을 XDND drop target으로 등록했다.
- TextUndo Save가 파일명이 없을 때 SaveAs 팝업으로 폴백하도록 수정했다.
- Widget 수준 caret 편의 메서드를 추가했다.
- Widget 수준 scaling/appname/windowingsystem/inactive/useinputmethods를 추가했다.
- Widget 수준 winfo 편의 메서드를 추가했다.
- Font configure 전체 조회, metrics 목록, families/names/create를 보강했다.
- wm grid/iconposition/manage/forget Widget 편의 메서드를 추가했다.
- Image configure 전체/단일 옵션 조회를 보강했다.
- TixGrid geometryinfo가 뷰포트 크기를 반영하도록 보강했다.
- pack/grid/place/event/grab/focus Widget 서브메서드를 추가했다.
- fontActual/fontConfigure/fontCreate/fontDelete/fontFamilies/fontMeasure/fontMetrics/fontNames Widget 서브메서드를 추가했다.
- FontChooser configure 전체/단일 옵션 조회를 보강했다.
- DialogBox/Dialog/ErrorDialog configure 전체/단일 옵션 조회를 보강했다.
- ColorDialog/FileSelect/Scrolled/ColorSelect 단일 옵션 configure를 보강했다.
- NoteBook/NBFrame pageconfigure 전체/단일 옵션 조회를 보강했다.
- TixGrid entryconfigure와 HList entryconfigure/itemConfigure 전체/단일 옵션 조회를 보강했다.
- TList 텍스트·이미지 모드 entryconfigure 전체/단일 옵션 조회를 보강했다.
- Menu entryconfigure 전체/단일 옵션 조회와 원본 callback 보존을 보강했다.
- TixGrid 셀 배경·전경·선택 전경 렌더링을 보강했다.
- TixGrid 셀 anchor/justify/underline/pad 렌더링을 보강했다.
- TixGrid 이미지 셀 anchor/pad 렌더링을 보강했다.
- TixGrid 위젯 -font 상속과 셀 -font 오버라이드를 추가했다.
- TixGrid 위젯 -foreground 상속과 셀 foreground 오버라이드를 추가했다.
- TixGrid -state disabled에서 키보드·더블클릭·drop 상호작용을 차단했다.
- TixGrid selectionToggle/selectionAdjust를 추가했다.
- Widget optionReadfile 편의 메서드를 추가했다.
- TixGrid 위젯 -background를 본문·마진 캔버스에 반영했다.
- Widget Busy/Unbusy를 커서·옵션·재귀 bindtag·grab·callback과 함께 추가했다.
- Widget Getimage 리소스 로딩과 이름별 캐시를 추가했다.
- Widget tkwait·waitVariable·waitWindow·focusCurrent·focusSave·grabSave를 추가했다.
- Widget UnderlineAmpersand·SetAmpText·AddBindTag·SetBindtags·Walk·Descendants를 추가했다.
- Widget MouseWheelBind·X/Y/XYscrollBind와 빈 callback 정리를 보강했다.
- Widget ColorOptions·BalloonInfo·FindAltKeyTarget·AltKeyInDialog·Popwidget을 추가했다.
- Widget SaveGrabInfo·SetFocusGrab·RestoreFocusGrab 대화상자 grab 저장/복원을 추가했다.
- Widget AmpWidget·menu·PostPopupMenu·FillMenu와 Menu Post/Unpost를 추가했다.
- Widget rgb·Darken·Palette·setPalette·bisque 색상 헬퍼를 추가했다.
- Widget clipboardKeysyms·pathname·ScrlListbox·EventType을 추가했다.
- BrowseEntry 팝업 global grab과 이전 grab 복원을 추가했다.
- Derived DelegateFor/Delegate 명시적 위임 API를 추가했다.
- Menu xposition/yposition·GenerateMenuSelect·PostOverPoint를 추가했다.
- HList header configure 전체·단일 옵션 조회와 키 입력 포커스 안정화를 보강했다.
- HList indicator 조회·설정·크기 API를 추가했다.
- 고수준 회귀를 highlevel86과 highlevel86-grid로 분리해 X 연결 장기 실행 플레이크를 줄였다.
- DialogBox configure의 커스텀 옵션 행 중복을 방지했다.
- 전체 configure에서 정규화된 별칭 옵션명 중복을 제거하고 위젯별 옵션 고유성 회귀를 추가했다.
- Widget True/False·FindMenu·MasterMenu·XEvent·bindDump 유틸리티를 추가했다.
- Widget Callback·privateData를 추가했다.
- ProgressBar 화면 단위 길이와 0 크기 자동 계산을 보강했다.
- Widget atom/atomname/containing X11 조회를 추가했다.
- Widget RecolorTree 색상 일괄 변경을 추가했다.
- Widget IS·TkHash와 키 기반 privateData를 추가했다.
- Widget PrintConfig를 추가했다.
- IconList browsecmd·ReturnKey·Reset을 추가했다.
- Wm AnchorAdjust와 iconposition 오프셋 해석을 추가했다.
- Toplevel -popover/-popanchor/-overanchor와 Popup 배치를 추가했다.
- Widget ConfigSpecs 옵션 스펙 조회를 추가했다.
- Widget OnDestroy 콜백을 추가했다.
- Widget ImageMethod 확장 등록과 Getimage 연동을 추가했다.
- FullScreen이 화면 크기 전체를 사용하도록 보강했다.
- HList x/y scrollcommand와 ScrlHList/ScrlTree를 추가했다.
- Menu Post/Unpost의 global grab과 focus 복원을 추가했다.
- 게시되지 않은 메뉴 Unpost가 다른 grab을 건드리지 않도록 보강했다.
- ImageMethod 커스텀 확장자의 실제 이미지 로딩을 검증했다.
- BrowseEntry MSWin32 style 팝업 위치를 지원했다.
- ColorEditor set_title이 highlight를 반영하도록 보강했다.
- Adjuster packAfter·packForget·Restore를 추가했다.
- Adjuster slave_expand_off를 추가했다.
- 위젯 트리 파괴 시 자식 OnDestroy 콜백도 실행하도록 보강했다.
- MainWindow 파괴 경로에서도 자식 OnDestroy 콜백을 실행하도록 보강했다.
- Wm iconposition 좌표 형식 회귀를 보강했다.
- Menu PostOverPoint 좌표를 정수화하고 entry 인자를 검증했다.
- Derived 중첩 배열 ConfigSpecs 다중 대상 회귀를 추가했다.
- Derived 다중 키 해시 ConfigSpecs 대상 회귀를 추가했다.
- Region configure 전체/단일 옵션 행 조회를 추가했다.
- X11Font Clone/elem 회귀를 추가했다.
- Popup 화면 중앙·커서 위치 분기를 검증했다.
- Widget ClassInit/Install/CreateOptions/CreateArgs 호환 계층을 추가했다.
- Busy callback 예외·중첩 상태 복원 회귀를 보강했다.
- Widget PrintConfig가 Tk86::Pretty 포매터를 사용하도록 정리했다.
- TixGrid 선택 사각형 -selectbackground 렌더링 회귀를 추가했다.
- Widget gridAdjust를 추가했다.
- IconList Double1·FocusIn/FocusOut을 추가했다.
- IconList AutoScan/Leave1을 추가하고 browsecmd 서명 경고를 정리했다.
- Balloon Popup·SetStatus·ClearStatus·Subclient API를 추가했다.
- Balloon ButtonDown을 추가했다.
- TList KeyboardBrowse/KeyboardActivate를 추가했다.
- TList Next/Prior/GetNearest를 추가했다.
- TList Double1을 추가했다.
- HList info anchor/next/prev/data와 info* 래퍼를 추가했다.
- TList info size/up/down/left/right와 DirKey를 추가했다.
- HList nearest/GetNearest에 헤더 보정과 disabled 필터를 추가했다.
- HList xview/yview와 KeyboardHome/KeyboardEnd를 추가했다.
- HList UpDown/ShiftUpDown/LeftRight 키보드 탐색을 추가했다.
- BrowseEntry 스타일별 팝업 relief와 hover 선택을 추가했다.
- Frame 라벨 옵션과 label 유틸리티를 추가했다.
- Listbox/HList BalloonInfo 항목별 메시지를 추가했다.
- Entry ClosestGap/SetCursor/InsertSelection을 추가했다.
- Text markExists/insertTab/deleteToEndofLine/openLine/NextPara/PrevPara/ScrollPages를 추가했다.
- Text Contents/SelectTo/ResetAnchor를 추가했다.
- Menu FindName/FirstEntry/NextEntry/typeIS를 추가했다.
- Text Transpose와 MenuLabels/SearchMenuItems/GetMenu를 추가했다.
- Widget Containing/Widget 경로 조회·ASkludge와 Frame FindMenu를 추가했다.
- ProgressBar anchor/variable 접근자를 추가했다.
- Scale Increment/Activate/ControlPress/EndDrag를 추가했다.
- TixGrid Select/SelectSingle/SetAnchor/SetEdit/DoneEdit/CheckEdit/SetFocus/mynearest/myanchorGet을 추가했다.
- TixGrid DirKey/Return/Space 공개 래퍼를 추가했다.
- Table sizeN/total/constrain 유틸리티를 추가했다.
- MainWindow/Toplevel FindMenu 재귀 탐색을 추가했다.
- Widget Callback 명령 리스트 호출과 Scrollbar ScrlByUnits/ScrlByPages/ScrlToPos/ScrlTopBottom을 추가했다.
- NoteBook raised와 MainWindow Existing을 추가했다.
- Listbox clipEvents/xyIndex/UpDown/SelectAll을 추가했다.
- Listbox BeginSelect/BeginExtend/BeginToggle/Motion/ExtendUpDown을 추가했다.
- Canvas get_corners와 BalloonInfo 항목 메시지를 추가했다.
- Frame CreateOptions/CreateArgs, Image Tk_image, BusyRecurse, Balloon ButtonUp을 추가했다.
- Menu FindMenu/TraverseWithinMenu를 추가했다.
- TixGrid GetState/SetState/GoState 지연 편집 큐와 split_s2a를 추가했다.
- Entry KeySelect와 Tcl/Tk 겸용 Insert/Delete를 추가했다.
- Text KeySelect와 Tcl/Tk 겸용 Delete를 추가했다.
- Tk86::Text::Tag 프록시와 Text Tag/Tags를 추가했다.
- Text 파일핸들 tie(TIEHANDLE/PRINT/PRINTF/WRITE)를 추가했다.
- TextList -selectmode 옵션과 BeginSelect/BeginExtend/BeginToggle/Motion/ExtendUpDown/DataExtend/AutoScan을 추가했다.
- Text AutoScan/B1_Leave와 TextList ButtonRelease_1을 추가했다.
- Text GotoLineNumberPopUp을 추가했다.
- Text WhatLineNumberPopUp와 Destroy 태그 캐시 정리를 추가했다.
- Toplevel menu를 -menu 옵션과 연동했다.
- Toplevel Icon 아이콘 창 헬퍼를 추가했다.
- Text ViewMenuItems와 Menu cascade -menuitems를 추가했다.
- Text clipboardPaste/clipboardColumnCopy/Column_Copy_or_Cut와 선택 대체 Insert를 추가했다.
- Text UpDownLine과 adjustSelect를 추가했다.
- Entry Button1/MouseSelect/Motion/AutoScan을 추가했다.
- Listbox DataExtend/Cancel/Cntrl_Home/Cntrl_End/Cntrl_backslash를 추가했다.
- Listbox AutoScan과 ButtonRelease_1을 추가했다.
- Listbox 배열·스칼라 tie 인터페이스를 추가했다.
- Toplevel CreateOptions와 Menu BalloonInfo를 추가했다.
- Menu AmpArgs와 MasterMenu를 추가했다.
- Entry Shift_1/Control_1/Button_2/B2_Motion/ButtonRelease_2/Button1Release를 추가했다.
- Text Button1/B1_Motion/Button2/Motion2/ButtonRelease2를 추가했다.
- Spinbox Entry 상속과 Invoke/Button1/Motion/Button1Release를 추가했다.
- Scale Enter/Leave/ButtonDown/Drag/ButtonUp을 추가했다.
- Scrollbar Enter/Leave/Motion/ButtonDown/ButtonUp/Select/StartDrag/Drag/EndDrag를 추가했다.
- HList/TList 공개 이벤트 래퍼와 공통 CancelRepeat/RepeatId를 추가했다.
- TixGrid 공개 마우스·스캔 이벤트 래퍼와 ChgState를 추가했다.
- Button Enter/Leave/butDown/butUp/AutoInvoke/AmpWidgetPostHook과 Panedwindow MarkSash/DragSash/ReleaseSash/Motion/Cursor/Leave를 추가했다.
- BrowseEntry space/Return/LbCopySelection/LbIndex/ButtonHack과 shrinkwrap/updateListWidth/limitheight/_max를 추가했다.
- Menu 방향키·NextMenu·Enter/Leave/Motion/ButtonDown/Invoke/Escape·RestoreOldGrab·tearOffMenu를 추가했다.
- Widget ForwardEvent/PassEvent/tabFocus와 Entry tabFocus를 추가했다.
- Menu tkMenuDup 계층 복제를 추가했다.
- NoteBook identify/MouseDown/MouseUp/FocusNext/SetFocusByKey/BalloonInfo를 추가했다.
- Adjuster SizeChange/Mapped/delta_width/delta_height/bar 래퍼를 추가했다.
- Balloon Motion/SwitchToClient/Verify/grabBad 래퍼를 추가했다.
- Toplevel FG_Create/FG_Destroy/FG_BindIn/FG_BindOut/FG_In/FG_Out를 추가했다.
- Menu CreateArgs/Menubutton과 Frame Menubar를 추가했다.
- BrowseEntry SetBindings와 HList CreateArgs를 추가했다.
- TextEdit insert/delete/OverstrikeMode 콜백 재시작 오버라이드를 추가했다.
- Menu InitObject와 command -button을 추가했다.
- Frame freeze_on_map/queuePack/packscrollbars/sbset을 추가했다.
- Frame Default와 bind/focus/menu/selection 위임을 추가했다.
- TextUndo insert_UNDO/delete_UNDO 호환 메서드를 추가했다.
- TextEdit ClassInit F5-F8 클래스 바인딩을 추가했다.
- Text bindRdOnly/ROText ClassInit과 Tiler ClassInit/FocusIn을 추가했다.
- NoteBook ClassInit 클래스 바인딩과 NoteBookFind를 추가했다.
- Widget InitObject/Populate/_OnDestroy/_Destroyed 호환 메서드를 추가했다.
- TextEdit InitObject와 debug_code_f1/f2 스텁을 추가했다.
- FBox/FDialog 공개 UI·콜백 메서드 29개와 FileSelect::FDialog, Menu::Cascade pack 호환을 추가했다.
- TixGrid GoState_* 상태 머신 핸들러 54개와 Tix 원본 옵션·selection 의미·수명 정리를 추가했다.
- Table·Pane·NoteBook geometry manager/Derived 호환 훅과 Widget geometry 보조 메서드를 추가했다.
- DialogBox/Dialog/MsgBox 옵션·색상·focus/grab·global grab·버튼/키보드 세부 호환을 보강했다.
- Tk86 ASan/UBSan 전체 회귀와 `make disttest`를 통과했다.
- 현재 8.6.18 빌드에서 Tk86 **101개 프로그램·7957건 통과**.
- Text/Canvas scrollcommand hang은 위 invoke/callback 변환 수정으로 해결됐다.
- 전체 위젯 이식은 아직 완료하지 않았으며, 구현은 공통 위젯 기반과 `AddScrollbars`까지 진행했다.

---

## 5. 파일 분류 체크리스트 (인벤토리 기준)

Phase 0에서 확정하되, 현재 알려진 범위를 우선 정리한다.

### 5.1 빌드/검출
| 파일 | 상태 | 조치 |
|---|---|---|
| `Makefile.PL` | 번들 빌드 포함 | 시스템 감지 → 없으면 내부 번들 폴백 |
| `myConfig` | 구식 검출 | 버전 기반 단순화 |
| `Tk/MMtry.pm`, `Tk/MMutil.pm` | warning-as-error 오판 | gnu11 기본 + 테스트 파일 C11화 |
| `config/*.c` (pregcomp2, regexp511, pmop, perlrx 등) | 구식 타입 | 재작성 |

### 5.2 코어 XS (최상위)
| 파일 | 문제 |
|---|---|
| `Tk.xs` | `_ANSI_ARGS_`, 타입 캐스트 |
| `tkGlue.c` | `pregcomp`, `regexp`→`REGEXP`, `pmop` |
| `tkGlue_f.c`, `chnGlue.c`, `encGlue.c`, `evtGlue.c`, `objGlue.c`, `tixGlue.c`, `tkWin32Dll.c` | K&R/타입 점검 |

### 5.3 pTk (Tcl/Tk C 코어)
| 파일 | 문제 |
|---|---|
| `pTk/ClientWin.c` | K&R `TryChildren` |
| `pTk/Lang_f.c` | K&R |
| `pTk/Xlib_f.c` | `XKeycodeToKeysym` 타입, deprecated |

### 5.4 Xlib 바인딩
| 파일 | 문제 |
|---|---|
| `Xlib/Xlib_f.c` | 함수 포인터 테이블 타입 |
| `Xlib/X.xs` | `_ANSI_ARGS_` |

### 5.5 번들 라이브러리 (폴백용 포팅 대상)
시스템에 jpeg/png/zlib가 없을 때만 사용한다.
| 디렉토리 | 버전 | 조치 |
|---|---|---|
| `JPEG/` | 6b | Tk86에서 C11/PIC 폴백 빌드·회귀 검증 완료 |
| `PNG/` | 1.2.12 | C11 포팅 후 폴백 내장 |
| `zlib/` | 1.2.3 | C11 포팅 후 폴백 내장 |

---

## 6. 리스크와 대안

| 리스크 | 영향 | 완화 |
|---|---|---|
| Perl 내부 API가 또 변경될 수 있음 | 매 Perl 마이너 버전마다 재포팅 필요 | 버전 조건부 최소화, 코어 API 대신 공개 API 사용 |
| pTk(Tcl/Tk 코어) 방대함 | C 표준 현대화 작업량 큼 | 기계적 변환 + 단계별 검증 |
| 미관리 모듈이라 업스트림 병합 불가 | 포크 유지보수 부담 | fork로 명시, 문서화 |
| Tcl/Tk 이벤트 루프와 Perl 스레드/최신 API 충돌 | 런타임 불안정 | 스모크 테스트 확대 |
| 폴백 시 구식 코덱 내장(jpeg 6b/png 1.2.12/zlib 1.2.3) | 보안 CVE 노출 | 시스템 라이브러리 우선으로 노출 최소화, 폴백은 최신 버전 교체 검토 |

### 대안 검토

1. **우회 빌드 유지** (현재 상태): 플래그로 빌드만 함. 유지보수 불안정.
2. **C11 소스 포팅** (본 계획): 안정적·재현 가능. 작업량 큼.
3. **대체 모듈 사용**: `Tkx`(Tcl/Tk 바인딩), `Prima`, `GTK` 계열. 기능 마이그레이션 필요.

→ 본 계획은 **2번(C11 소스 포팅)**을 채택하되, Phase 6 검증에서 3번 대안을
병행 평가한다.

---

## 7. 우선순위와 일정(제안)

| 순위 | Phase | 핵심 산출물 |
|---|---|---|
| P0 | Phase 0, 1 | 기준 빌드 + 빌드 시스템 정비 |
| P0 | Phase 2, 3 | C11 문법 + Perl API (빌드 성공의 핵심) |
| P1 | Phase 4, 5 | X11 + 클린 빌드 |
| P1 | Phase 6 | 테스트/검증 |
| P2 | Phase 7 | 패키징/릴리스 |

---

## 8. 산출물

- `Tk/` 디렉토리 내:
  - 포팅된 소스 (패치셋 또는 포크 저장소)
  - 내부 번들(jpeg/png/zlib) C11 포팅본 — 시스템 라이브러리 부재 시 폴백용
  - `PORTING-PLAN.md` (본 문서)
  - `INVENTORY.md` (Phase 0 파일 인벤토리)
  - `BUILD.md` (C11 빌드 방법)
  - `TEST-REPORT.md` (Phase 6/8 결과)
- `perl-tk-porting.md` 갱신 (우회 → C11 포팅, 시스템 우선/폴백 반영)

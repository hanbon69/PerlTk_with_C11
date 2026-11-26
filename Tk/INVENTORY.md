# Tk 804.036 소스 인벤토리 (Phase 0 산출물)

> 대상: Perl::Tk 804.036 (CPAN, 2013)
> 소스 위치: `~/sw/Tk/src/Tk-804.036/`
> 생성일: 2026-11-26

---

## 1. 개요

| 항목 | 수량 |
|---|---|
| C 소스 (`.c`) | **543** |
| 헤더 (`.h`) | **163** |
| XS (`.xs`) | **25** |
| `_ANSI_ARGS_` 사용 파일 | **304** |
| K&R 함수 정의(추정) | 약 **6,300** (휴리스틱) |

> K&R 추정치는 단순 패턴 매칭이라 과대 집계될 수 있다. `_ANSI_ARGS_` 304개 파일이
> 실제 포팅 규모를 더 정확히 나타낸다. (이 매크로는 K&R/ANSI 겸용 함수 선언에 쓰임)

---

## 2. 영역별 분류

### 2.1 Tcl/Tk C 코어 — `pTk/` (371개 .c)
가장 큰 덩어리. Tcl/Tk 코어를 Perl로 이식한 부분으로 K&R 함수가 대부분이다.
- 대표: `ClientWin.c`(K&R `TryChildren`), `Lang_f.c`, `Xlib_f.c`(X11 타입)
- `_ANSI_ARGS_`와 K&R 정의가 가장 집중된 영역.

### 2.2 번들 라이브러리 (폴백용 포팅 대상)
| 번들 | 위치 | .c 수 | 버전 |
|---|---|---|---|
| libjpeg | `JPEG/` | 74 | 6b |
| libpng | `PNG/` | 70 | 1.2.12 |
| zlib | `PNG/zlib/` | 37 | 1.2.3 |

→ libpng가 zlib을 내포(`PNG/zlib`)하고 있다. 시스템 코덱이 없을 때만 이 경로를
빌드하도록 Phase 1에서 정비한다.

### 2.3 빌드/검출 — `config/` (11개 .c)
- `pregcomp2.c`, `regexp511.c`, `pmop.c`, `perlrx.c` 등 Perl 내부 API 검출용.
- GCC 14+에서 오판하는 원인 (구식 타입 `regexp*` 등).

### 2.4 코어 XS (최상위, 8개 .c)
`Tk.xs` + `tkGlue.c`, `tkGlue_f.c`, `chnGlue.c`, `encGlue.c`, `evtGlue.c`,
`objGlue.c`, `tixGlue.c`, `tkWin32Dll.c`
- `tkGlue.c`: `pregcomp`/`regexp`→`REGEXP`/`pmop` 문제의 중심.

### 2.5 위젯/확장 XS (25개 .xs)
`Canvas.xs`, `Text.xs`, `Entry.xs`, `Listbox.xs`, `HList.xs`, `JPEG.xs`,
`PNG.xs`, `Xlib/Xlib.xs`, `Xlib/X/X.xs` 등 위젯·확장 모듈.

### 2.6 Event 루프 — `Event/` (9개 .c)
Tk의 이벤트 루프 관련 C 코드.

---

## 3. 포팅 규모 평가

| 축 | 규모 | 난이도 |
|---|---|---|
| A. C 표준 문법 (K&R/암시적 int) | 304+ 파일, 6천+ 지점 | 낮음~중 (기계적 변환 가능) |
| B. Perl 내부 API | 소수 파일(`tkGlue.c` 등) 집중 | 중 (API 지식 필요) |
| C. X11 API | `Xlib_f.c`, `Xlib/X.xs` 등 소수 | 낮음~중 |
| D. 번들 라이브러리 | 181개 .c (폴백 시에만) | 낮음 (시스템 우선이면 회피) |
| E. 빌드 시스템 | `Makefile.PL`, `myConfig`, `MMtry.pm` | 중 |

**결론**: 대부분의 작업량은 **A축(K&R → C11 프로토타입)**의 기계적 변환에 집중된다.
B/C축은 파일 수는 적지만 Perl/X11 API 지식이 필요하다.

---

## 4. 핵심 파일 체크리스트 (계획 5절 연동)

| 파일 | 축 | 문제 |
|---|---|---|
| `pTk/ClientWin.c` | A | K&R `TryChildren` |
| `pTk/Lang_f.c` | A | K&R |
| `pTk/Xlib_f.c` | A/C | `XKeycodeToKeysym` 타입, deprecated |
| `tkGlue.c` | B | `pregcomp` 2인자, `regexp`→`REGEXP`, `pmop` |
| `Xlib/X.xs`, `Xlib/Xlib_f.c` | A/C | `_ANSI_ARGS_`, 함수 포인터 테이블 |
| `config/*.c` | E | 검출 테스트 구식 타입 |
| `Makefile.PL`, `myConfig`, `Tk/MMtry.pm` | E | 시스템 우선/폴백, 검출 현대화 |
| `JPEG/`, `PNG/`, `PNG/zlib/` | D | 폴백 시 C11 포팅 |

---

## 5. 다음 단계

Phase 1 (빌드 시스템 정비):
1. `Makefile.PL`의 시스템 jpeg/png/zlib 감지 → 없으면 번들 폴백.
2. `config/*.c` 검출 파일 재작성, `Tk/MMtry.pm` 현대화.
3. `myConfig` 버전 기반 단순화.

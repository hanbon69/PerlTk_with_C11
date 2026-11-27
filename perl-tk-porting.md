# Perl/Tk 이식(Porting) 문서

> 대상: Perl::Tk **804.036** (CPAN 마지막 릴리스, 2013년 이후 미관리)
> 환경: Perl **5.44.0** (소스 빌드, `~/localperl`), GCC **15**, Ubuntu/WSL

Perl/Tk 804.036은 2013년 이후로 업데이트되지 않아, 최신 GCC·Perl에서
**소스 그대로는 빌드되지 않는다**. 이 문서는 이식(빌드) 과정에서 만난 문제와
해결 방법을 정리한다.

---

## 1. 사전 준비 (필수 패키지)

```bash
sudo apt install -y libx11-dev libxext-dev   # X11 헤더 (Tk는 X11 위에서 동작)
sudo apt install -y libxft-dev libfontconfig1-dev   # Xft/한글 글꼴 렌더링
sudo apt install -y libjpeg-dev libpng-dev   # 시스템 jpeg/png (번들 회피용)
```

- `libx11-dev`/`libxext-dev`: `X11/Xlib.h` 등 창 시스템 헤더.
- `libxft-dev`/`libfontconfig1-dev`: Xft 글꼴 경로 활성화. 없으면 Tk가 X11 기본
  `fixed` 글꼴만 사용해 한글을 `\ud55c` 같은 문자 코드로 표시한다.
- `libjpeg-dev`/`libpng-dev`: Tk는 자체에 **구식 번들 jpeg/libpng**를 내장하고 있는데,
  시스템 라이브러리가 있으면 그것을 사용해 번들 빌드를 건너뛴다 (아래 3절 참고).

---

## 2. 빌드 방법 요약

```bash
cd /tmp
curl -fsSL https://www.cpan.org/authors/id/S/SR/SREZIC/Tk-804.036.tar.gz -o Tk.tar.gz
tar xzf Tk.tar.gz
cd Tk-804.036

# (1) 검출 스크립트 패치 (아래 4절 참고)
# (2) 빌드
perl Makefile.PL \
  CCFLAGS="-fcommon -std=gnu17 \
           -Wno-implicit-int -Wno-implicit-function-declaration \
           -Wno-int-conversion -Wno-incompatible-pointer-types \
           -Wno-deprecated-declarations -Wno-return-mismatch"
make -j"$(nproc)"
make install
```

---

## 3. 만난 문제와 원인·해결

### 3.1 `Cannot find X include files`

```
Cannot find X include files anywhere.
You probably need to install the X11 development package first.
```

- **원인**: X11 개발 헤더(`/usr/include/X11/Xlib.h`)가 없음.
- **해결**: `sudo apt install -y libx11-dev libxext-dev`

### 3.2 `C compiler cannot create executables` (번들 jpeg)

```
configure: error: installation or configuration problem: C compiler cannot create executables.
```

- **원인**: Tk 번들에 포함된 **libjpeg 6b**의 설정 스크립트가
  `main(){return(0);}` 처럼 `int`를 생략한 구식 C를 쓰는데,
  GCC 15에서 `-Wimplicit-int`가 **에러**로 격상되어 테스트 프로그램이 컴파일되지 않음.
- **해결**: `libjpeg-dev`(그리고 `libpng-dev`)를 설치해 Tk가 시스템 라이브러리를 쓰도록 함.
  Tk의 `JPEG/Makefile.PL`은 시스템에 `jpeglib.h` + `libjpeg`가 있으면 번들 빌드를 건너뛴다.

### 3.3 `macro 'pregcomp' passed 3 arguments, but takes just 2`

```
tkGlue.c:5262: error: macro 'pregcomp' passed 3 arguments, but takes just 2
  p->pat = pregcomp(string,string+len,p->flags);
```

- **원인**: Perl 5.44의 `pregcomp`는 `pregcomp(SV*, U32)` **2인자**인데,
  Tk는 3인자(구식 API) 코드 경로를 탔다.
  Tk는 빌드 전에 `USE_PREGCOMP_31027` 매크로로 이걸 분기하는데,
  **검출이 실패**해서 구식 경로가 선택된 것.
- **검출 실패의 직접 원인**: 검출용 테스트 `config/pregcomp2.c`가
  `regexp* rx = pregcomp(sv, 0);` 처럼 **구식 타입명 `regexp*`**를 쓰는데,
  Perl 5.44에서 `pregcomp`는 `REGEXP*`를 반환하므로
  `-Wincompatible-pointer-types`가 GCC 14+에서 **에러**가 되어 테스트가 실패했다.
  (실제로는 2인자 `pregcomp`가 존재하므로 검출은 `참`이어야 하는데, 타입 불일치 때문에 `거짓`이 됨)
- **해결**: 검출용 컴파일 명령에 완화 플래그를 추가해 테스트가 정상 컴파일되도록 한다 (4절).

### 3.4 그 외 최신 GCC·Perl 호환 문제 (빌드 플래그로 해결)

| 증상 | 원인 | 플래그 |
|---|---|---|
| `too many arguments to function 'TryChildren'` | C23에서 `()`가 `(void)`로 해석되어 K&R 함수 선언과 충돌 | `-std=gnu17` |
| `XKeycodeToKeysym` 포인터 타입 불일치 | X11 헤더의 `KeyCode`(unsigned char)와 Tk의 `unsigned int` 불일치 | `-Wno-incompatible-pointer-types` |
| Perl 헤더의 `for` 선언 오류 | `-std=gnu89`은 C99 문법 미지원 → **gnu17** 사용 | `-std=gnu17` |
| 다중 정의 위험 | GCC 10+ 기본 `-fno-common` | `-fcommon` |

> `-std=gnu17`가 핵심이다. GCC 15의 기본 C 표준은 C23인데, C23에서는
> K&R 함수 정의와 암시적 `int`가 제거되어 오래된 코드가 에러가 된다.
> **gnu17로 낮추면** K&R 문법을 허용하면서 Perl 헤더가 요구하는 C99 문법도 지원한다.
> (`-std=gnu89`는 너무 오래되어 Perl 헤더의 C99 `for` 선언과 충돌하므로 쓰면 안 된다.)

### 3.5 한글이 `\ud55c` 같은 숫자로 보임

- **증상**: 한글 글리프 대신 `\ud55c`, `\uae00` 같은 ASCII escape가 화면에 표시됨.
- **원인**: `libxft-dev`/`libfontconfig1-dev`가 없어 `USE_XFT_FONTS`가 켜지지 않음.
  X11 기본 글꼴은 `iso8859-1`만 제공하고, Tk는 표시 불가능한 유니코드 문자를
  `ControlUtfProc()`로 `\uXXXX` 형태로 확장한다.
- **해결**: `sudo apt install -y libxft-dev libfontconfig1-dev` 후 Tk를 클린 재빌드한다.
- **확인**:
  ```bash
  grep USE_XFT_FONTS pTk/tkConfig.h       # #define USE_XFT_FONTS 1
  ldd blib/arch/auto/Tk/Tk.so | grep Xft  # libXft.so.2 연결
  ```

---

## 4. 검출 스크립트 패치 (`Tk/MMtry.pm`)

Tk는 `Makefile.PL` 실행 시 `Tk/MMtry.pm`의 `try_compile`/`try_run`으로
각종 기능(정규식 API 버전 등)을 **컴파일 테스트**로 감지한다. 이 검출이
GCC 15의 `warning-as-error` 때문에 오판하므로, 검출용 컴파일 명령에
완화 플래그를 주입한다.

`Tk/MMtry.pm`의 두 함수(`try_compile`, `try_run`)에서:

```perl
# 패치 전
my $msgs = `$Config{'cc'} -o $out $Config{'ccflags'} @$inc $file $Config{ldflags} @$lib @$def $stderr_too`;
```

```perl
# 패치 후
my $relax = "-std=gnu17 -Wno-incompatible-pointer-types -Wno-int-conversion \
-Wno-implicit-int -Wno-implicit-function-declaration -Wno-return-mismatch \
-Wno-deprecated-declarations";
my $msgs = `$Config{'cc'} -o $out $Config{'ccflags'} $relax @$inc $file $Config{ldflags} @$lib @$def $stderr_too`;
```

- `try_run`의 `$cmdline`도 동일하게 `$relax`를 삽입한다.
- 완화 플래그는 **경고를 에러로 만들지 않을 뿐**이므로, 실제로 존재하지 않는
  API(예: `op_pmdynflags`)는 여전히 컴파일에 실패해 감지 로직의 정확성은 유지된다.

### 패치 결과 확인

```bash
# 빌드 후 생성되는 pTk/tkConfig.h에 아래 define이 있어야 한다.
grep -E 'USE_PREGCOMP_31027|USE_REGEXP_511|USE_NEWSTYLE_REGEXP_STRUCT' pTk/tkConfig.h
#   #define USE_NEWSTYLE_REGEXP_STRUCT 1
#   #define USE_PREGCOMP_31027 1
#   #define USE_REGEXP_511 1
# HAS_PMOP_EXTRA_FLAGS 는 없어야 한다 (Perl 5.44의 pmop에는 op_pmdynflags 없음)
```

---

## 5. 검증

```bash
# 모듈 로드
DISPLAY=:0 perl -MTk -e 'print "Tk $Tk::VERSION\n"'   # → Tk 804.036

# 실제 GUI 창 생성 (X11 연동 확인)
DISPLAY=:0 perl -MTk -e 'my $mw = MainWindow->new(-title=>"test");
                          print "MainWindow OK\n"; $mw->destroy'

# 한글 글꼴/Xft 경로 확인
DISPLAY=:0 perl -MTk -e 'my $mw=MainWindow->new;
  print join("\n", grep {/Nanum/} $mw->fontFamilies), "\n";
  $mw->destroy'

# 다른 모듈과 함께 로드
DISPLAY=:0 perl -e 'use Moo; use Moose; use DateTime; use Tk;
                    my $mw = MainWindow->new; $mw->destroy; print "OK\n"'
```

> 참고: `DISPLAY`가 없는 헤드리스 환경에서는 Tk 창 생성이 불가능하다.
> WSLg(GUI) 또는 X 서버가 필요하다.

---

## 6. 요약

| 단계 | 내용 |
|---|---|
| 1 | `libx11-dev libxext-dev libxft-dev libfontconfig1-dev libjpeg-dev libpng-dev` 설치 |
| 2 | `Tk/MMtry.pm` 검출 스크립트에 완화 플래그 패치 |
| 3 | `CCFLAGS="-fcommon -std=gnu17 -Wno-…"`로 `Makefile.PL` → `make` → `make install` |

이 절차는 `setup-env.sh`의 Perl/Tk 섹션에 동일하게 반영되어 있다.

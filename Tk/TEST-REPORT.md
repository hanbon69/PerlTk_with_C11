# Perl/Tk 804.036 C11 검증 보고서

> 검증일: 2026-11-30
> 대상: `tk-porting` 가지의 Perl::Tk 804.036(Tk 8.4 계열)
> 환경: Ubuntu/WSL, GCC 15.2.0, Perl 5.44.0, Unix/X11, Weston WM
> 공식 빌드·검증 기준: **Perl 5.44 최신 버전**

## 1. 최종 C11 빌드

```bash
Tk/tools/build-c11.sh --clean --jobs 2
```

- 빌드 표준: `-std=gnu11 -Wall`
- `-Wno-*`: 미사용
- `-fcommon`: 미사용
- 결과: **성공, 오류 0건, 경고 0건**
- `-Wunused-variable`, `-Wunused-but-set-variable`, `-Wunused-function`도 0건

## 2. 일반 런타임 테스트

```bash
DISPLAY=:0 make test
```

- 76개 테스트 프로그램·**4370개 테스트 모두 통과**
- Event·JPEG·PNG 하위 테스트 포함
- GUI·한글·정규식·키보드·Entry/Text/Canvas 스모크 통과
- JPEG/PNG, XBM C 주석, TixGrid 선택·편집 경로 스모크 통과

Weston WM 환경에서는 포커스·스택 순서에 민감한 GUI 테스트가 간헐적으로 재실행을
요구했다. 최종 전체 실행과 실패했던 테스트의 단독 재실행은 모두 통과했다.

## 3. ASan/UBSan

### 빌드

```bash
make realclean
PERL=/home/jtkim/localperl/bin/perl
SAN_LDDLFLAGS="$($PERL -MConfig -e 'print $Config{lddlflags}') -fsanitize=address,undefined"
"$PERL" Makefile.PL \
  CCFLAGS="-std=gnu11 -Wall -fsanitize=address,undefined -fno-omit-frame-pointer" \
  OPTIMIZE="-O1 -g" \
  LDDLFLAGS="$SAN_LDDLFLAGS"
make -j2
```

- 계장 빌드: **성공, 오류·경고 0건**
- `Tk.so`, `JPEG.so`, `PNG.so`에 ASan/UBSan 런타임 링크 확인

### 실행

ASan 런타임은 Perl 프로세스에서만 적용했다. `make` 자체에 전역 `LD_PRELOAD`를
적용하면 미계장 시스템 Make가 오탐을 낼 수 있기 때문이다.

```bash
ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:strict_string_checks=1:symbolize=1
UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1
LD_PRELOAD="$(gcc -print-file-name=libasan.so):$(gcc -print-file-name=libubsan.so)"
export ASAN_OPTIONS UBSAN_OPTIONS LD_PRELOAD

DISPLAY=:0 /home/jtkim/localperl/bin/perl -It -MTkTest \
  -e "checked_test_harness('./xt', 0, 'blib/lib', 'blib/arch')" t/*.t
```

- 주 테스트: **76개 프로그램·4370건 통과**
- Event: 1건 통과
- JPEG: 46건 통과
- PNG: 6건 통과
- GUI·한글·JPEG/PNG·XBM·TixGrid 스모크 통과
- AddressSanitizer/UndefinedBehaviorSanitizer 오류 보고 0건

LeakSanitizer는 Perl 인터프리터가 계장되지 않아 인터프리터 자체 할당을 오탐할 수
있으므로 `detect_leaks=0`로 실행했다. 버퍼 오버플로·use-after-free·정렬·정수
오버플로 검사는 활성화했다.

## 4. 정적 분석

- Clang Analyzer: 핵심/변경 C 번역 단위 **46개** 검토
  - dead-store 67건과 API 불변식 기반 경보 32건을 검토
  - 조치 가능한 메모리 안전 경고 **0건**
- GCC `-fanalyzer`: 핵심 C 번역 단위 **18개** 검토
  - `newSVsv()`가 유효한 Perl stack SV에서 NULL을 반환한다는 가정의 오탐 2건
  - 조치 가능한 경고 **0건**

## 5. 검증 중 발견해 수정한 결함

- `Widget`/`_object` XS의 `sv_mortalcopy()` 이중 mortal화
- BMP 헤더 실패 시 미초기화 값 사용, 비트맵 줄 크기 정수 오버플로
- TixGrid의 잘못된 축 인자에서 미초기화 `which` 사용
- 빈 HList의 null 역참조와 Tix 버퍼의 stack-use-after-scope
- Photo 이미지 0크기 재할당 시 null `memcpy`
- Canvas group 디버그 경로의 null 역참조
- Tcl 명령 조회, Photo 형식 지정, wrapper 창 조회의 null 반환 처리
- `Tk_FreeSavedOptions()`의 `items[-1]` 접근
- Frame 옵션 길이의 `size_t`/`int` 타입 혼동
- Tcl 할당·재할당 실패 처리와 HashStats 버퍼 경계 검사

## 6. 코드 스타일

- C/H 483개, Perl 385개, first-party 셸 2개 파일에 스타일 적용
- `python3 Tk/tools/format-code.py --check` 통과
- 클린 C11 빌드: 오류·경고 0건
- 전체 테스트: 76개 프로그램·4370건 통과
- GUI·한글·JPEG/PNG·XBM·TixGrid 스모크 통과
- XS 자동 포맷 제외, 번들 라이브러리·생성물 제외 규칙은
  `docs/CODE-STYLE.md`에 명시

> 아래 Tk86 Phase별 테스트 수치는 각 Phase 완료 당시 기록이다. 현재 전체 회귀 기준은 §24·§26 및 [`../docs/TK86-PARITY.md`](../docs/TK86-PARITY.md)를 참조한다.

## 7. Tk86 Phase 1

- 선택적 `Tk86` 백엔드: 5개 프로그램·16건 통과
- `Tk` → `Tk86`, `Tk86` → `Tk`, `Tk86` → `Tk::Event` 배타성 검증
- Perl BEGIN + XS BOOT 2단계 가드 적용
- Tcl/Tk 8.6.18 참조 빌드와 시스템 8.6.17 런타임 각각 통과
- UTF-8 한글 인자·결과·콜백 왕복 통과
- 기본 Tk 8.4 클린 빌드: 오류·경고 0건
- 기본 전체 테스트: 76개 프로그램·4370건 통과
- `WITH_TK86` 전환 시 `make realclean` 필요

## 8. Tk86 Phase 2

- Perl 위젯 API와 ttk 18개 위젯·테마·스타일 API 추가
- 8.6의 `ttk::spinbox`, Treeview 태그, Canvas 이동·각도·문자 교체 API 검증
- Photo 기본 PNG 읽기·쓰기, 알파/투명도, 바이너리 왕복 검증
- `tk busy`, `fontchooser`, `wm attributes -type`, 가상 이벤트·타이머 검증
- Tcl 8.6 언어 기능(`dict map`, `lmap`, `try`, `tailcall`, 코루틴, OO, zlib) 검증
- 콜백 예외를 Tcl 오류로 변환하고 손상된 결과 객체를 만들지 않도록 참조계수 수정
- 콜백·이벤트 루프 중 `MainWindow` 파괴를 Tcl 평가 종료 후로 지연
- `call`·일회성 `after`·교체형 위젯 콜백 정리로 누수 경로 제거
- `configure`·`bind` 교체 실패 시 기존 콜백을 보존하고 `<Destroy>` 이벤트 실행 후 정리
- raw PGM 그라데이션·확대 복사와 Tk84/Tk86 화면 캡처 검증
- Tcl/Tk 8.6.18 참조 빌드: **14개 프로그램·275건 통과**
- 시스템 Tcl/Tk 8.6.17: **14개 프로그램·275건 통과**
- Tk86 빌드: 오류·경고 0건
- Tk86 ASan/UBSan: **14개 프로그램·275건 통과**, 오류 보고 0건
- 기본 Tk 8.4 클린 빌드·전체 회귀: **76개 프로그램·4370건 통과**, 오류·경고 0건
- Tcl 변수 추적, 파일 핸들러, 완전한 이벤트 모델과 API 패리티는 후속 과제

## 9. Tk86 Phase 3

- `Tk86::Variable`과 Tcl 쓰기 추적·Perl `tie` 기반 양방향 동기화 구현
- 스칼라·배열·해시 참조와 Tcl 문자열·리스트·딕셔너리 변환 지원
- `-textvariable`, `-variable`, `-listvariable` 스칼라·배열 참조 지원
- `cget`의 원래 Perl 참조 반환, 공유 변수 참조계수, 교체 실패 보존 검증
- 수동 Tcl `unset` 후 undefined 변수 추적 재등록과 재연결 검증
- 위젯·MainWindow·직접 백엔드 파괴 시 Tcl 변수·추적·tie 정리 및 공개 객체 무효화
- 공개 `variable`·`variableGet`·`variableSet` API 검증
- Tcl/Tk 8.6.18 참조 빌드: **14개 프로그램·275건 통과**
- 시스템 Tcl/Tk 8.6.17: **14개 프로그램·275건 통과**
- Tk86 ASan/UBSan: **14개 프로그램·275건 통과**, 오류 보고 0건
- 중첩 참조를 담은 리스트·딕셔너리 구조 변환은 후속 과제

## 10. Tk86 Phase 4

- `fileevent` 읽기·쓰기·예외 콜백과 숫자 fd·파일핸들 API 구현
- 같은 fd의 여러 마스크 통합, CODE·배열 콜백, 조회·교체·취소 검증
- 콜백 오류 시 모드 제거와 Tcl `bgerror` 전달 검증
- `doOneEvent`와 Tcl 이벤트 플래그 상수 제공
- 파일 처리기·콜백의 백엔드 파괴 정리 검증
- Tcl/Tk 8.6.18 참조 빌드: **14개 프로그램·275건 통과**
- 시스템 Tcl/Tk 8.6.17: **14개 프로그램·275건 통과**
- Tk86 ASan/UBSan: **14개 프로그램·275건 통과**, 오류 보고 0건
- 파일핸 닫기 감지·자동 취소와 Tcl 채널 버퍼 IO는 후속 과제

## 11. Tk86 Phase 5

- `Tk86::Event::IO`로 파일핸들 tie·fd 복제·close/untie/destroy 수명 관리
- 파일핸들 close 시 네이티브 `fileevent` 자동 취소와 콜백 명령 해제 검증
- 마지막 처리기 취소 시 자동 untie, 닫힌 핸들의 `fileno`가 `undef` 반환
- 백엔드 파괴 후 tie·복제 fd 정리와 원본 핸들 재사용 검증
- `Event::IO::fileevent`·`FindByFd`·`handler`·`is_readable`·`wait` 호환 API
- `Tk86::IO`의 `exec`·`wait`·`close`·`kill`·`killpg`와 줄·자식 콜백
- IO 반복 `wait`, 종료 상태 보존, 자식 PID 제거, 실행 전 인자 검증
- 콜백 자기 교체 후 예외 시 새 콜백 보존, Perl 스택 `PUSHMARK`·`PUTBACK`·`SPAGAIN` 동기화
- Tcl/Tk 8.6.18 참조 빌드: **15개 프로그램·324건 통과**
- 시스템 Tcl/Tk 8.6.17: **15개 프로그램·324건 통과**
- Tk86 ASan/UBSan: **15개 프로그램·324건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 12. Tk86 Phase 6

- `Tk86::list`·`dict`의 중첩 Perl 배열·해시·스칼라 참조 재귀 변환
- Tcl 리스트·딕셔너리 객체의 Perl 배열·해시 참조 재귀 복원
- `REF` 스칼라 참조를 통한 구조화된 스칼라 변수 동기화
- 해시 키 정렬과 Tcl 객체 참조계수·키 수명 회귀 검증
- Tcl/Tk 8.6.18 참조 빌드: **15개 프로그램·333건 통과**
- 시스템 Tcl/Tk 8.6.17: **15개 프로그램·333건 통과**
- Tk86 ASan/UBSan: **15개 프로그램·333건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 13. Tk86 Phase 7

- `Tk86::IO` 자식 출력을 Tcl 파일 채널 기반 비블로킹 버퍼로 전환
- 원본 Perl 파이프의 PID·종료 상태 관리와 Tcl 채널의 fd 소유권 분리
- `channel`·`channelConfigure`·`channelCget` API와 바이너리 줄 보존
- EOF·오류·수동 close·백엔드 파괴 시 채널·콜백·상태 정리
- 인터프리터 간 단조 콜백 ID와 새 백엔드 콜백 보호 회귀 검증
- Tcl/Tk 8.6.18 참조 빌드: **15개 프로그램·348건 통과**
- 시스템 Tcl/Tk 8.6.17: **15개 프로그램·348건 통과**
- Tk86 ASan/UBSan: **15개 프로그램·348건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 14. Tk86 Phase 8

- `Tk86::Toplevel`과 주요 Wm 하위 명령·프로토콜 콜백 관리
- `Tk86::Menu` 항목 추가·삽입·삭제·콜백 교체·invoke·정리
- `Tk86::Image` 공통 기반과 XBM `Tk86::Bitmap` 구현
- Photo의 Image 기반 통합과 `imageNames`·`imageTypes` 제공
- Canvas `raise`/`lower` 및 scan/select 하위 명령 매핑 수정
- `docs/TK86-PARITY.md`에 구현 범위·알려진 격차·우선순위 기록
- Tcl/Tk 8.6.18 참조 빌드: **16개 프로그램·376건 통과**
- 시스템 Tcl/Tk 8.6.17: **16개 프로그램·376건 통과**
- Tk86 ASan/UBSan: **16개 프로그램·376건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 15. Tk86 Phase 9

- `Menu::Item`와 버튼·명령·구분선·캐스케이드·체크·라디오 항목 클래스
- 삽입·삭제 후 라벨 기반 인덱스 추적과 Cascade 하위 메뉴
- Menubutton 메뉴 생성·`-menuitems`·invoke
- Optionmenu 선택 라벨·값·명령·옵션 교체
- 메뉴·항목·하위 메뉴 콜백 수명 정리
- Tcl/Tk 8.6.18 참조 빌드: **16개 프로그램·400건 통과**
- 시스템 Tcl/Tk 8.6.17: **16개 프로그램·400건 통과**
- Tk86 ASan/UBSan: **16개 프로그램·400건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 16. Tk86 Phase 10

- `Tk86::ROText` 읽기 전용 편집 바인딩과 복사 정책
- `Tk86::TextUndo` 삽입·삭제·교체 기록과 기본 undo/redo
- Undo/redo 스택 크기·초기화와 가상 이벤트 바인딩
- Tcl/Tk 8.6.18 참조 빌드: **16개 프로그램·414건 통과**
- 시스템 Tcl/Tk 8.6.17: **16개 프로그램·414건 통과**
- Tk86 ASan/UBSan: **16개 프로그램·414건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 17. Tk86 Phase 11

- `Tk86::Scrolled` 파생 프레임과 내부 위젯 생성
- 가로·세로 스크롤바, `Subwidget`·`Advertise`·배치 변경·숨김
- 내부 위젯 메서드·옵션 위임과 Tcl 스크롤 명령 연결
- Tcl/Tk 8.6.18 참조 빌드: **16개 프로그램·422건 통과**
- 시스템 Tcl/Tk 8.6.17: **16개 프로그램·422건 통과**
- Tk86 ASan/UBSan: **16개 프로그램·422건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 18. Tk86 Phase 12

- `DialogBox`·`Dialog` 버튼·메시지·grab·선택 대기·명령 콜백
- `Font` 생성·설정·actual·metrics·measure와 위젯 글꼴 옵션
- Widget Clipboard·SelectionGet·After 래퍼
- Tcl/Tk 8.6.18 참조 빌드: **16개 프로그램·439건 통과**
- 시스템 Tcl/Tk 8.6.17: **16개 프로그램·439건 통과**
- Tk86 ASan/UBSan: **16개 프로그램·439건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 19. Tk86 Phase 13

- `ErrorDialog` 오류 메시지·스택 추적·닫기 버튼
- `Tk86::Error` 진입점과 MainWindow별 싱글톤
- 정리 콜백·추적 추가 옵션·서브위젯 API
- 모달 Dialog의 `DONT_WAIT` 이벤트 루프 안정화
- Tcl/Tk 8.6.18 참조 빌드: **17개 프로그램·446건 통과**
- 시스템 Tcl/Tk 8.6.17: **17개 프로그램·446건 통과**
- Tk86 ASan/UBSan: **17개 프로그램·446건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 20. Tk86 Phase 14

- `ColorSelect` named color·RGB/HSB/CMY 스케일·미리보기
- 색상 변환·16비트 RGB hex·색상 공간 전환 API
- `ColorDialog` Accept·Cancel·grab·선택 대기
- Tcl/Tk 8.6.18 참조 빌드: **18개 프로그램·458건 통과**
- 시스템 Tcl/Tk 8.6.17: **18개 프로그램·458건 통과**
- Tk86 ASan/UBSan: **18개 프로그램·458건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 21. Tk86 Phase 15

- `FileSelect` 디렉터리·파일 목록과 홈·리셋·탐색
- 글로브·정규식 필터, 생성·검증·accept·command 콜백
- Accept·Cancel·Create 모달 선택과 컨텍스트별 결과 반환
- Tcl/Tk 8.6.18 참조 빌드: **19개 프로그램·469건 통과**
- 시스템 Tcl/Tk 8.6.17: **19개 프로그램·469건 통과**
- Tk86 ASan/UBSan: **19개 프로그램·469건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 22. Tk86 Phase 16

- 시스템 libjpeg 기반 JPEG→RGB PPM 디코더
- Photo `-file`·`-data`·`read` JPEG 경로와 그레이스케일 확장
- JPEG 크기·오버플로·오류 처리와 PNG·PGM 회귀
- Tcl/Tk 8.6.18 참조 빌드: **20개 프로그램·480건 통과**
- 시스템 Tcl/Tk 8.6.17: **20개 프로그램·480건 통과**
- Tk86 ASan/UBSan: **20개 프로그램·480건 통과**, 오류 보고 0건
- Tk86 빌드: 오류·경고 0건

## 23. Tk86 Phase 17

- libjpeg 메모리 source/destination manager 기반 JPEG 읽기·쓰기
- `Photo::data`·`write`·`formats`와 JPEG 압축·크롭·배경 옵션
- `read`·`put` 자동 감지, base64 JPEG 출력, raw JPEG 파일 기록
- Tcl 옵션 약어·1~4좌표·중복 `-format` 호환과 임시 PPM 정리
- raw/base64 입력, 그레이스케일 확장, 투명 픽셀 배경 병합
- 시스템 libjpeg 우선 검사와 번들 JPEG 6b C11/PIC 폴백
- Tcl/Tk 8.6.18 참조 빌드: **20개 프로그램·581건 통과**
- 시스템 Tcl/Tk 8.6.17: **20개 프로그램·581건 통과**
- 번들 JPEG 6b: **20개 프로그램·581건 통과**, 동적 libjpeg 의존성 없음
- Tk86 ASan/UBSan: **20개 프로그램·581건 통과**, 오류 보고 0건
- Tk86 GCC `-fanalyzer`: 진단 0건
- 기존 Tk 8.4 기준선: **76개 프로그램·4370건 통과**
- `Require.t`의 Tk86 배타성 예상 오류 처리 검증
- Tk86 빌드: 오류·경고 0건

## 24. Tk86 전제 변경

- `Tk`와 `Tk86`은 서로 다른 배포판으로 분리한다.
- 두 배포판은 같은 설치본에 공존할 수 있지만 서로 다른 프로세스에서 독립적으로 사용한다.
- 실제 `Tk86::*` 네임스페이스와 `use Tk86;` 진입점을 제공한다.
- Tk86에는 기존 Tk의 모든 위젯·API·자원이 포함되어야 한다.
- 동일 프로세스 혼용은 미지원이며, 기존 배타성 가드는 안전장치로 유지한다.
- callback·widget·after·fileevent·IO·변수·이미지 수명과 실패 경로를 추가 회귀 대상으로 기록한다.
- 위젯 공통 호환성으로 `Name`, `configure` 조회, `MainWindow`, `bindtags`, geometry manager 조회/해제, `afterIdle`, Scrollbar `get`/`set`/`Needed`를 보강했다.
- `Tk86::invoke`의 Perl 배열 → Tcl 리스트 변환과 callback 배열 순서를 수정해 scrollcommand 오류와 `update` 정지를 해결했다.
- `Frame::AddScrollbars`의 기본 부착과 `-scrollbars` 재배치를 구현했다.
- `LabEntry`, `LabFrame`, `LabRadiobutton`을 추가하고 전체 위젯 인벤토리를 문서화했다.
- `Configure`·`Submethods`·`Derived` 기본형과 `winfo*` 서브메서드를 추가했다.
- `Derived`의 `PASSIVE`·`METHOD`·`SETMETHOD`·`SELF`·`CHILDREN`·다중 대상·`ConfigDefault`·`ConfigAlias`·`Configured`를 검증했다.
- `BrowseEntry`의 choices·목록 선택·listcmd/browsecmd·variable·state 기본 경로와 `Widget::lift` 수정 회귀를 추가했다.
- `ProgressBar`의 variable·길이 변경·색상 구간·value API 회귀를 추가했다.
- `MsgBox`의 icon/type·modal Show·Subwidget 버튼 회귀를 추가했다.
- `Table`의 셀 배치·put/get·Posn/see/clear·지연 스크롤바 회귀를 추가했다.
- `NoteBook`의 탭·페이지 전환·메타데이터·삭제 회귀를 추가했다.
- `TextEdit`의 선택 줄 편집·주석·GUI callback queue 회귀를 추가했다.
- `Tiler`의 행/열 배치·moveto·yview 회귀를 추가했다.
- `Adjuster`의 생성·pack·packAdjust 회귀를 추가했다.
- `IconList`의 목록·선택·삭제·크기 회귀를 추가했다.
- `ColorEditor`의 color/highlight·Apply/Close 회귀를 추가했다.
- `TList`의 엔트리·선택·anchor 기본 회귀를 추가했다.
- `HList`의 entry·selection·header·hide/show 기본 회귀를 추가했다.
- `FloatEntry`의 value·invoke·post/unpost 회귀를 추가했다.
- `TixGrid`·`Pixmap`·`Tree`·`DirTree`·`Dirlist`·`ItemStyle` 회귀를 추가했다.
- `Balloon`·`NBFrame`·`Pane`·`TextList`·`Animation`·`FBox` 회귀를 추가했다.
- `After`·`Trace`·`Wm`·`Region`·`X11Font`·`Xrm`·`Callback`·`Ev` 회귀를 추가했다.
- Tcl/Tk 8.6 고수준 `tk`·`event`·`option`·`grab`, wm manage/stackorder/iconphoto 회귀를 추가했다.
- ttk theme/style/element/layout와 위젯별 고수준 명령 회귀를 추가했다.
- Canvas·Text 전체 명령과 Photo 고수준 API 회귀를 추가했다.
- 위젯 옵션 registry·별칭 정규화·20종 위젯의 `configure`/`cget` 노출 회귀를 추가했다.
- `Scrolled`·`AddScrollbars`의 `o` 자동 숨김·재표시·배치 변경 회귀를 추가했다.
- 모달 대화상자의 안전한 grab·release와 미표시 창 grab 실패 회귀를 추가했다.
- `Derived`의 CALLBACK·DESCENDANTS·ADVERTISED·ConfigChanged 병합·파괴 취소 회귀를 추가했다.
- Canvas·Text `tagBind`와 배열 bind의 원본 callback 보존·파괴 정리 회귀를 추가했다.
- HList separator/indent/selection/callback, TList entry 옵션·anchor, TixGrid nearest·grid·dragsite 회귀를 추가했다.
- ttk Treeview exists/index/tag, Notebook tab/hide/show, Panedwindow pane/identify, Combobox popdown 회귀를 추가했다.
- FileSelect 다중 선택·filetypes·기본 확장자, FBox 옵션 전달, MsgBox 키 바인딩 회귀를 추가했다.
- ColorSelect palette/hex, ColorDialog color space, ColorEditor ApplyDefault·키 바인딩 회귀를 추가했다.
- Pane sticky anchor, NBFrame gap/underline/page state/삭제 복구, DirTreeDialog mustexist·키 바인딩 회귀를 추가했다.
- Canvas `group`/`grid` 호환 계층과 `find`/`bbox`/`move`/`scale`/`delete` 위임 회귀를 추가했다.
- callback 명령 외부 rename/delete의 token 기반 정리와 외부 Tcl after 취소 registry prune 회귀를 추가했다.
- Image·Font backend generation, 외부 delete 감지, idempotent delete 회귀를 추가했다.
- IconList 이미지 셀·다중 선택·anchor/range clear·마우스/키보드 탐색·prefix 검색·See·callback 회귀를 추가했다.
- BrowseEntry readonly·arrowimage·autolimit/autowidth·팝업 현재 값 선택·Return/Escape 바인딩·-command/-options 별칭 회귀를 추가했다.
- ProgressBar 블록/gap·variable trace 재도색·east anchor 역방향·resolution 반올림 회귀를 추가했다.
- MsgBox builtin bitmap/Image 아이콘·default 검증·underline·재구성 회귀를 추가했다.
- NoteBook underline/state·createcmd 1회·raisecmd·Next/Prev·FindPage/FindMenu·활성 페이지 삭제 회귀를 추가했다.
- Tree `add_pathimage` regex·open/close Photo indicator·text fallback·HList image indicator 회귀를 추가했다.
- Menu clone image/compound/variable/menu/callback 공유, entryconfigure variable 교체, insert index·메타데이터 이동 회귀를 추가했다.
- TextEdit 괄호·중괄호·대괄호·따옴표 쌍 highlight와 index 순서 검증 회귀를 추가했다.
- TList 계층 entry·indicator·open/close·addchild·row/entry index 매핑·command/browsecmd·orpha reparent 회귀를 추가했다.
- Table Canvas viewport·scrollregion·see 실제 스크롤·방향별 scrollbar 생성/제거·fixed 옵션 조회 회귀를 추가했다.
- FloatEntry configure value/command·array callback·Escape/Return binding·idempotent unpost 회귀를 추가했다.
- ColorEditor 메뉴·attribute 선택·status label·display_status·Set Palette·add/delete menu item 회귀를 추가했다.
- Scrolled·AddScrollbars 코너 위젯 표시/숨김·크기 회귀를 추가했다.
- TixGrid selection 시각화·Entry 셀 편집·editnotify/editdone·cancel·클릭 browse 회귀를 추가했다.
- Event::IO readline→read, read→readline, getc 연속 읽기의 PerlIO 버퍼 보존 회귀를 추가했다.
- Table 고정 행/열 corner/top/left 좌표 유지·mask·xview/yview 이동 회귀를 추가했다.
- HList multi-column item API·header 렌더링·header offset 좌표·dragsite/dropsite 회귀를 추가했다.
- HList header divider drag column resize·최소 폭 clamp 회귀를 추가했다.
- Tree 키보드 탐색·opencmd 동적 자식·closecmd·ignoreinvoke 회귀를 추가했다.
- TixGrid Tab/Shift-Tab 셀 편집 이동과 Menu::Item wrapper invoke/configure/cget/delete/type 회귀를 추가했다.
- Dirlist Photo 아이콘·choose_image·HList image+text 렌더링 회귀를 추가했다.
- ColorSelect palette 선택 동기화·scale 변경·swatch 갱신·invalid color 회귀를 추가했다.
- TixGrid dragsite/dropsite get/set/clear·실제 ButtonPress/B1-Motion/ButtonRelease·dragcmd/dropcmd·가상 이벤트·드래그 피드백 제거 회귀를 추가했다.
- Tk86·Tk86::TixGrid POD, demos/images 자원과 `Tk86::Resources` 경로 조회 회귀를 추가했다.
- TList/HList dragsite·dropsite, 실제 ButtonPress/B1-Motion/ButtonRelease, dragcommand/dropcommand, 가상 이벤트 회귀를 추가했다.
- 배열·해시 변수 PUSH·Set·STORE의 Tcl trace 실패 롤백과 trace 제거 후 재사용 회귀를 추가했다.
- Tcl write trace 오류 뒤 값 객체 참조계수를 정리해 후속 variableSet 세그멘테이션을 수정했다.
- TextUndo undo/redo의 태그 범위·마크 보존과 TextEdit KeyRelease 자동 쌍 강조 회귀를 추가했다.
- Derived 해시 대상 ConfigSpecs·변경 없는 configure의 ConfigChanged 억제·파괴 시 ConfigSpecs/값/advertised 정리 회귀를 추가했다.
- TixGrid 이미지 셀 드래그/드롭과 대상 셀 보존 회귀를 추가했다.
- Button·Checkbutton·Radiobutton `Invoke` 호환 메서드와 Optionmenu 단일 옵션·전체 configure 조회·native 위임 회귀를 추가했다.
- Menubutton Post/Unpost/PostFirst/Enter/Leave/FindMenu와 menu·entry 편의 API 회귀를 추가했다.
- Entry wordstart/wordend/deltainsert/Backspace/Transpose/Paste/getSelected/SeeInsert 회귀를 추가했다.
- Text·Entry·Listbox·Canvas의 CamelCase 별칭을 실제 메서드로 설치하고 `can`·호출 회귀를 추가했다.
- Text selectAll/selectLine/selectWord/deleteBefore/Backspace/OverstrikeMode/GotoLineNumber/태그 텍스트 API와 Entry/Text Cut·Copy·Paste 가상 이벤트 회귀를 추가했다.
- Menubutton Motion/ButtonDown/ButtonUp posting-state 회귀를 추가했다.
- TixGrid 외부 호출용 dragsiteSet/Clear·dropsiteSet/Clear와 -dragcommand/-dropcommand 별칭 회귀를 추가했다.
- Text·TextUndo EditMenuItems와 Undo 메뉴 항목 실행 회귀를 추가했다.
- TextUndo Push/PopUndo·Redo·OperationMode·FileName·Load/Save·EmptyDocument 회귀를 추가했다.
- TextUndo FileMenuItems·ConfirmDiscard·ConfirmEmptyDocument 회귀를 추가했다.
- TextUndo IncludeFile의 파일 추가와 누락 파일 거부 회귀를 추가했다.
- Text FindAll/FindNext/FindAndReplaceAll/ReplaceSelectionsWith와 TextUndo 단일 undo 단계 회귀를 추가했다.
- TixGrid CopyCell/CutCell/PasteCell과 canvas 클립보드 가상 이벤트 회귀를 추가했다.
- Listbox SetList/selectAll/unselectAll/getSelected/deleteSelected/clipboardPaste 회귀를 추가했다.
- TList selectAll/get/deleteSelected/clipboardCopy/Cut/Paste와 Cut·Clear 가상 이벤트 회귀를 추가했다.
- HList selectAll/get/deleteSelected/clipboardCopy/Cut/Paste와 Copy·Cut·SelectAll·Clear 가상 이벤트 회귀를 추가했다.
- TextUndo MarkSelectionsSavePositions/RestoreSelectionsMarkedSaved 회귀를 추가했다.
- Text FindPopUp/FindAndReplacePopUp 생성과 제목 회귀를 추가했다.
- TextUndo GetMarkedSelectedLineNumbers와 선택 줄 prefix 삽입·삭제 회귀를 추가했다.
- Listbox Cut/Paste/Clear 가상 이벤트 회귀를 추가했다.
- TixGrid SelectionOwnCell PRIMARY export/clear 회귀를 추가했다.
- TixGrid 드래그 시작 시 PRIMARY selection 소유·셀 텍스트 export 회귀를 추가했다.
- TextList selectAll/getSelected/deleteSelected/clipboardCopy/Cut/Paste 회귀를 추가했다.
- Balloon 화면 경계 위치 보정 회귀를 추가했다.
- TextUndo lowercase insert/delete, InsertKeypress 병합·오버스트라이크, clipboard 및 column clipboard 회귀를 추가했다.
- TextList 전용 bindtags와 Copy/Cut/Paste/SelectAll/Clear·방향키 회귀를 추가했다.
- TextEdit GUI callback index·schedule/cancel/restart와 Text SetCursor 회귀를 추가했다.
- TixGrid 방향키·Control-Home/End·space·Return 키보드 탐색 회귀를 추가했다.
- HList·TList 방향키·Control-Home/End·space/Return 키보드 탐색 회귀를 추가했다.
- TixGrid Shift-click 범위 선택·Control-click 토글 회귀를 추가했다.
- HList Shift-click 범위 선택·Control-click 토글 회귀를 추가했다.
- TList native selection anchor와 Shift/Ctrl 클릭 동기화 회귀를 추가했다.
- TixGrid Shift+방향키 범위 확장 회귀를 추가했다.
- TextUndo Column_Copy_or_Cut 직접 호출의 단일 undo 기록 회귀를 추가했다.
- TextUndo GlobCount/addGlobStart/addGlobEnd 그룹 undo 회귀를 추가했다.
- TextEdit searchForBaseCharacterInPair 전·후방 탐색 회귀를 추가했다.
- Adjuster 드래그 크기 조절·-delay 가이드·resize cursor 회귀를 추가했다.
- NoteBook 탭 폭 자동 축소·drag 재배치·move_page 회귀를 추가했다.
- Table viewport 밖 셀 unmapped·visibleCells 회귀를 추가했다.
- Table rows/columns 축소·Create·scrollbars/fixedrows/fixedcolumns 회귀를 추가했다.
- Animation GIF add_gif/load_gif·clear_frames·프레임 데이터 회귀를 추가했다.
- Font Pattern·X11 field·bare point/pixel·Clone 회귀를 추가했다.
- LabFrame acrosstop place 레이아웃·option 매핑·labelside 전환 회귀를 추가했다.
- Scrolled corner 배경 상속·raised relief·sync_corner_color 회귀를 추가했다.
- Tiler grid weight 동적 확장·rows/columns weight 정리·ScrlTiler 회귀를 추가했다.
- NBFrame -dynamiclayout 탭 폭 축소·move·identify 회귀를 추가했다.
- IconList drag 범위 선택·자동 스캔·release 취소 회귀를 추가했다.
- Table -lazycells proxy 셀·viewport realize/unrealize·clear 회귀를 추가했다.
- FileSelect filetype Optionmenu·typevariable 동기화·재필터 회귀를 추가했다.
- ColorSelect palette Add/Delete·add_color/delete_color/set_palette 회귀를 추가했다.
- Dirlist slash separator·name/size/type 정렬·configure sort 회귀를 추가했다.
- TList image mode HList backend·image entry·selection·itemconfigure 회귀를 추가했다.
- DirTree name/size/date/type 정렬·sort 옵션 회귀를 추가했다.
- Canvas -autoscrollregion·AutoScrollRegion·updateScrollRegion 회귀를 추가했다.
- ColorEditor -display_status 상태 Toplevel·attribute/widget 표시 회귀를 추가했다.
- Menubutton Enter/Leave 이벤트·B1-Motion 바인딩 회귀를 추가했다.
- Animation GIF delay/loop/disposal 해석·disposal blank 회귀를 추가했다.
- TixGrid -editclass FloatEntry 편집기 선택 회귀를 추가했다.
- TList image mode browsecmd/command/dragcommand/dropcommand 연동 회귀를 추가했다.
- TextList SetList·character/tag/mark API·selectionAnchor alias 회귀를 추가했다.
- Animation partial-frame GIF background 보존·overlay 회귀를 추가했다.
- TixGrid PRIMARY PasteSelection·DropSelection 외부 drop 회귀를 추가했다.
- TextUndo TextUndoFileProgress·CloseFileProgress progress popup 회귀를 추가했다.
- Animation frame별 delay/offset metadata·partial frame composition 회귀를 추가했다.
- Derived chained ConfigAlias·ADVERTISED·중첩 DESCENDANTS 회귀를 추가했다.
- Dirlist/DirTree showsymlinks marker·configure toggle 회귀를 추가했다.
- ColorEditor palette/add_color/delete_color/set_palette 위임 회귀를 추가했다.
- Scrolled `-autohidetime` 지연 숨김·취소·Tcl scroll callback 회귀를 추가했다.
- Balloon `-state`·`-statusbar` 상태바 연동·`-balloonposition` 회귀를 추가했다.
- Pane `-scrollbars`/`-autohidetime` 스크롤바 자동 숨김 회귀를 추가했다.
- NBFrame `-tabscroll` 탭 스크롤·스크롤 버튼 자동 숨김 회귀를 추가했다.
- TextList insert/delete 태그·마크·selection·active 보존 회귀를 추가했다.
- Adjuster `-restore` 더블 클릭 원복·비활성 회귀를 추가했다.
- NoteBook `-dynamicgeometry` 고정/동적 본문 크기 회귀를 추가했다.
- Font/X11Font `Name` 리스트 문맥과 `XListFonts` XSUB 회귀를 추가했다.
- LabRadiobutton 기본 variable·-value·전체 option 위임 회귀를 추가했다.
- Dirlist `-lazyload`/`-batchsize` 배치 로딩·취소 회귀를 추가했다.
- 변수 중첩 직접 수정과 `Sync` 정책 회귀를 추가했다.
- Tree `-openwait` 비동기 opencmd·중복 방지·파괴 취소 회귀를 추가했다.
- TextUndo `GlobStart`/`GlobEnd`·`<<Undo>>`/`<<Redo>>` 회귀를 추가했다.
- HList ItemStyle anchor/foreground/font/justify·item override 회귀를 추가했다.
- ColorSelect `-palette`·중복 add_color·palette 검증 회귀를 추가했다.
- Menubutton 파괴 시 전역 추적 정리·Motion 안전성 회귀를 추가했다.
- HList suspendDraw/AddMany·Tree OpenCmd 배치 드로 회귀를 추가했다.
- 실제 X11 XDND drop target·TixGrid `-xdndcommand` 회귀를 추가했다.
- XDND source 시작·motion·drop·finished 회귀를 추가했다.
- TixGrid `-xdndexport` 포인터 grab·외부 drop 회귀를 추가했다.
- Tiler ManageGeometry/Forget·-propagate·-yscrollcommand 회귀를 추가했다.
- Tk palette setPalette/darken/bisque·ColorEditor 연동 회귀를 추가했다.
- bindClass/bindAll/unbind·파괴 시 태그 콜백 정리 회귀를 추가했다.
- Dirlist/DirTree/TextList/Animation/Adjuster/ColorSelect/FBox/FileSelect 옵션 왕복을 추가하고 1-인자 configure 버그를 수정했다.
- ttk 18개 위젯 전체 옵션 왕복과 파괴·재생성 수명 회귀를 추가했다.
- MsgBox separator/justify/wraplength 옵션 회귀를 추가했다.
- DialogBox 버튼/콜백/Escape/Exit 회귀를 추가했다.
- IconList -itemwidth/-itemheight 셀 크기 회귀를 추가했다.
- IconList -autocenter 중앙 배치 회귀를 추가했다.
- IconList -anchor 셀 정렬 회귀를 추가했다.
- BrowseEntry labelFont/labelForeground/labelBackground 회귀를 추가했다.
- FileSelect regexp 필터·다중 선택 회귀를 추가했다.
- WmDeleteWindow/MoveResizeWindow/Post/FullScreen Widget 메서드 회귀를 추가했다.
- Dialog text/bitmap/image/font·선택 회귀를 추가했다.
- FBox getOpenFile/getSaveFile/getExistingDirectory·directoryonly 회귀를 추가했다.
- DirTreeDialog DirTree 옵션 전달 회귀를 추가했다.
- ErrorDialog appendtraceback/singleton/cleanup 재설정 회귀를 추가했다.
- traceVdelete operation/callback 단위 삭제 회귀를 추가했다.
- Xrm clear 패턴·전체 삭제 재구성 회귀를 추가했다.
- Tk86::Xrm 패턴·우선순위·동일 우선순위 최신·잘못된 우선순위·패턴/전체 clear 재구성과 Tk/Widget optionClear 인자, eventInfo/caret list/scalar 문맥 회귀를 stage71에 추가했다.
- HList `-before`/`-after`/`-at` 삽입·중복/부모 오류·addchild 옵션/명명/카운터·slash 루트 경로, Dirlist 파일별 아이콘·루트 경로 체인, DirTree `/` 루트·경로 체인·초기 close 모드·정렬 add_to_tree 회귀를 stage72에 추가했다.
- Menu `command`/`cascade`/`checkbutton`/`radiobutton`/`separator` wrapper 반환·add/insert/entryconfigure/activate/invoke 반환·Menu::Item configure/추적·Cascade -postcommand/Name/-menuvar/재생성 회귀를 stage73에 추가하고 Menu 관련 기존 테스트를 Tk 8.4 반환 계약으로 정렬했다.
- Widget focusNext/focusPrev 실제 focus 이동·return undef, focus/focusForce/tabFocus/grab/grabSet/grabGlobal/grabRelease/focusFollowsMouse undef 반환, focusLastfor/grabCurrent widget 객체/undef, grabSave local/global closure, SaveGrabInfo 상태 반환·객체 저장, SetFocusGrab/RestoreFocusGrab·Busy·Balloon 객체 grab, MainWindow Tab dispatch 회귀를 stage74에 추가하고 기존 focus/grab 테스트 및 headless X focus 테스트를 정렬했다.
- Widget bind setter/clear/unbind/eventAdd/eventDelete/eventGenerate/bindtags setter undef, bind query Tk86::Callback 객체(코드/배열/외부 Tcl script)와 미바인딩 undef, Callback Tcl script as_string/Call/오류 회귀를 stage75에 추가하고 CanvasBind 등 기존 bind 테스트를 정렬했다.
- Widget pack/grid/place 하위 명령 dispatch(configure/forget/info/propagate/slaves/grid bbox·location·size·remove·rowconfigure·columnconfigure), configure/propagate/forget/remove undef 반환, info/slaves/bbox/size/location list_result·widget 변환, grid column/rowconfigure 전체/옵션 조회, placeConfigure 5필드 행 회귀를 stage76에 추가했다.
- ItemStyle/FloatEntry/Balloon/BrowseEntry configure setter·value/post/unpost·invoke callback 반환·attach/detach·GetOption/Subclient/SetStatus/ClearStatus/Button/Motion·choices/state/insert/delete/limitheight/updateListWidth/Popdown/LbClose/LbCopySelection/LbChoose 계약 정렬과 회귀를 stage83에 추가했다.
- HList/TList/TixGrid DItem 기본 옵션 행·configure/cget·setter/생성/삭제/anchor/dragsite 반환 undef·itemDelete column 0 오류·header/indicator size list/arrayref·columnWidth setter undef·info 계약·geometryinfo, TList insert 반환·nearest(x,y)·range delete·selection get 제거·info dragsite/dropsite 오류, TixGrid entrycget/entryconfigure 오류·size raw string·anchor/site clear [-1,-1]·selection/info anchor 제거·format callback 전용·bdtype 좌표 필수 정렬과 회귀를 stage82에 추가했다.
- Tree Tk 8.4 open/close 모드·+/- 인디케이터·setmode/autosetmode·직접 _open/_close·custom opencmd/closecmd·add_pathimage 반환/이미지 매핑·LeftRight 방향, DirTree/Dirlist 코드포인트 정렬·dirnames scalar count·DirTree close/open 모드 전환, 기존 tree/stage9/stage39/stage72/dirtree 기대값 정렬과 회귀를 stage81에 추가했다.
- Listbox/Entry/Spinbox/Scale/Scrollbar/Canvas/Text setter·action undef 반환, itemcget·tagCget·search·mark·identify 빈 조회 undef 정규화, Scrollbar delta/fraction 수치 인자 절단·%g 형식, 4개 기존 테스트 기대값 정렬과 회귀를 stage80에 추가했다.
- Tk lsearch arrayref-first 정확 비교와 focus 내부 호출 정렬, interpreter 초기화 전 pure-Perl splitList/SplitString quotes·braces·backslash fallback, interps scalar arrayref/list 이름·Time_So_Far high-resolution monotonic 시간, Widget/Tk send 래퍼·SetAmpText/AddBindTag/SetBindtags/스크롤 바인딩 헬퍼/AltKeyInDialog/Wm::SetBindtags undef 반환 회귀를 stage79에 추가했다.
- Widget winfo parent/toplevel/containing widget 객체·cells scalar, update/idletasks/updateIdletasks undef와 Tk idletasks undef/updateWidgets widget 반환, After 객체/afterInfo mode·time·Callback·무인자 문맥, Receive 거부, Wm 빈 결과 undef·title/iconname 빈 query 보존·protocol/command 목록·stackorder arrayref·protocol getter undef/clear·MainWindow/Toplevel wm delegate·attributes 단일 옵션 scalar 회귀를 stage78에 추가하고 기존 widget/parity86/widget-api/p3 기대값을 Tk 8.4 계약으로 정렬했다.
- Widget SelectionOwn/Clear/Handle 옵션·위치 인자·undef 반환, SelectionOwn -command lost callback 수명, SelectionOwner/SelectionExists 위젯/외부 XID/undef, SelectionGet UTF8_STRING→STRING fallback, SelectionHandle -format/빈 callback 제거, clipboard 옵션/반환, bell/Busy/Unbusy/busyHold/busyForget undef, scaling setter undef, useinputmethods 결과 상태, inactive query/reset, Text ButtonRelease-2 break 회귀를 stage77에 추가했다.
- TixGrid row/column selectunit 범위 선택 버그를 수정하고 회귀를 추가했다.
- After repeat/once/time/cancel·파괴 취소 회귀를 추가했다.
- Animation manual frame·prev/next·fast_forward·pause/resume/stop·period 회귀를 추가했다.
- FloatEntry FocusIn·문자열 command·Escape/Return 바인딩 회귀를 추가했다.
- HList `-xdndcommand` X11 drop target·대상 entry 회귀를 추가했다.
- HList `-xdndexport` 외부 drag export 회귀를 추가했다.
- TList image 모드 XDND 옵션 전달·entry index 매핑 회귀를 추가했다.
- Balloon motioncommand/cancelcommand 회귀를 추가했다.
- TixGrid index/info/bbox/xview/yview/geometryinfo와 범위 move 회귀를 추가했다.
- TixGrid size(-size/-pad0/-pad1, auto/chars)와 가변 행/열 렌더링 회귀를 추가했다.
- TixGrid -formatcmd와 format grid/border 배경·테두리·선택색 회귀를 추가했다.
- TixGrid -leftmargin/-topmargin과 x_margin/y_margin/s_margin 회귀를 추가했다.
- TixGrid 고정 마진 캔버스·스크롤 동기화·마진 클릭/편집 회귀를 추가했다.
- TixGrid sort의 ascii/integer/real, order, key, command, 크기 이동 회귀를 추가했다.
- ttk theme settings script/callback, element options, layoutTree, array state lookup 회귀를 추가했다.
- TixGrid 고정 마진에서 XDND export 루트 좌표 회귀를 추가했다.
- TixGrid left/top 마진의 XDND drop target과 좌표 매핑 회귀를 추가했다.
- TextUndo Save의 SaveAs 폴백과 파일 팝업·확인 대화상자 회귀를 추가했다.
- Widget 수준 caret 설정·조회 회귀를 추가했다.
- Widget 수준 scaling/appname/windowingsystem/inactive/useinputmethods 회귀를 추가했다.
- Widget 수준 winfo 편의 메서드(class/depth/geometry/id/ismapped/req*/screen*/pointer*/pixels/rgb/visual/vroot* 등) 회귀를 추가했다.
- Font configure 전체 조회, metrics 목록, families/names/create 회귀를 추가했다.
- wm grid/iconposition/manage/forget 편의 메서드 회귀를 추가했다.
- Image configure 전체/단일 옵션 spec 조회와 Image types 회귀를 추가했다.
- TixGrid geometryinfo 뷰포트 크기 인자 회귀를 추가했다.
- pack/grid/place/event/grab/focus Widget 서브메서드 회귀를 추가했다.
- fontActual/fontConfigure/fontCreate/fontDelete/fontFamilies/fontMeasure/fontMetrics/fontNames Widget 서브메서드 회귀를 추가했다.
- FontChooser configure 전체/단일 옵션 조회 회귀를 추가했다.
- DialogBox/Dialog/ErrorDialog configure 전체/단일 옵션 조회 회귀를 추가했다.
- ColorDialog/FileSelect/Scrolled/ColorSelect configure 단일 옵션 조회 회귀를 추가했다.
- NoteBook/NBFrame pageconfigure 전체/단일 옵션 조회 회귀를 추가했다.
- TixGrid entryconfigure와 HList entryconfigure/itemConfigure 전체/단일 옵션 조회 회귀를 추가했다.
- TList 텍스트·이미지 모드 entryconfigure 전체/단일 옵션 조회 회귀를 추가했다.
- Menu entryconfigure 전체/단일 옵션과 원본 callback 보존 회귀를 추가했다.
- TixGrid 셀 -background/-foreground/-selectforeground 렌더링 회귀를 추가했다.
- TixGrid 셀 -anchor/-justify/-underline/-padx/-pady 렌더링 회귀를 추가했다.
- TixGrid 이미지 셀 -anchor/-padx/-pady 렌더링 회귀를 추가했다.
- TixGrid 위젯 -font 상속과 셀 -font 오버라이드 회귀를 추가했다.
- TixGrid 위젯 -foreground 상속과 셀 foreground 오버라이드 회귀를 추가했다.
- TixGrid -state disabled의 키보드·더블클릭·drop 차단 회귀를 추가했다.
- TixGrid selectionToggle/selectionAdjust 회귀를 추가했다.
- Widget optionReadfile 리소스 파일 반영 회귀를 추가했다.
- TixGrid 위젯 -background가 본문·마진 캔버스에 반영되는 회귀를 추가했다.
- Widget Busy/Unbusy 커서·옵션·재귀 bindtag·grab·callback 회귀를 추가했다.
- Widget Getimage의 xpm/gif 로딩·캐시·오류 회귀를 추가했다.
- Widget tkwait/waitVariable/waitWindow와 grabSave 회귀를 추가했다.
- Widget 앰퍼샌드 처리·bindtag·계층 순회 편의 API 회귀를 추가했다.
- Widget 마우스휠·X/Y 스크롤 클래스 바인딩과 빈 callback 정리 회귀를 추가했다.
- Widget ColorOptions·BalloonInfo·Alt 키 탐색·Popwidget 회귀를 추가했다.
- Widget SaveGrabInfo·SetFocusGrab·RestoreFocusGrab 회귀를 추가했다.
- Widget AmpWidget·MenuLabels·FileMenuItems·menu/PostPopupMenu 회귀를 추가했다.
- Widget rgb·Darken·Palette 캐시 회귀를 추가했다.
- Widget clipboardKeysyms·pathname·ScrlListbox·EventType 회귀를 추가했다.
- BrowseEntry 팝업 global grab·복원 회귀를 추가했다.
- Derived DelegateFor/Delegate 명시적 위임 회귀를 추가했다.
- Menu xposition/yposition·GenerateMenuSelect·PostOverPoint 회귀를 추가했다.
- HList header configure 전체·단일 옵션 조회 회귀를 추가하고 키 입력 포커스 갱신을 보강했다.
- HList indicator create/configure/cget/delete/exists/size 회귀를 추가했다.
- X 연결 장기 실행 플레이크를 줄이도록 highlevel86의 grid/wm 후반부를 별도 프로그램으로 분리했다.
- DialogBox configure 커스텀 옵션 행 중복 방지 회귀를 추가했다.
- 전체 configure의 정규화 별칭 중복을 제거하고 위젯별 옵션명 고유성 회귀를 추가했다.
- Widget True/False·FindMenu·MasterMenu·XEvent·bindDump 유틸리티 회귀를 추가했다.
- Widget Callback·privateData 회귀를 추가했다.
- ProgressBar 화면 단위 길이·0 크기 자동 계산 회귀를 추가했다.
- Widget atom/atomname/containing X11 조회 회귀를 추가했다.
- Widget RecolorTree 색상 일괄 변경 회귀를 추가했다.
- Widget IS·TkHash·privateData 키 기반 저장 회귀를 추가했다.
- Widget PrintConfig 옵션 출력 회귀를 추가했다.
- IconList browsecmd·ReturnKey·Reset 회귀를 추가했다.
- Wm AnchorAdjust와 iconposition 오프셋 해석 회귀를 추가했다.
- Toplevel popup 옵션과 Popup 배치 회귀를 추가했다.
- Widget ConfigSpecs 옵션 스펙 조회 회귀를 추가했다.
- Widget OnDestroy 콜백과 1회 실행 회귀를 추가했다.
- Widget ImageMethod 확장 등록과 캐시 유지 회귀를 추가했다.
- FullScreen이 화면 전체 크기를 사용하는 회귀를 추가했다.
- HList x/y scrollcommand와 ScrlHList/ScrlTree 회귀를 추가했다.
- Menu Post/Unpost의 global grab·해제 회귀를 추가했다.
- 게시되지 않은 메뉴의 Unpost가 다른 grab을 해제하지 않는 회귀를 추가했다.
- ImageMethod 커스텀 확장자의 실제 이미지 로딩 회귀를 추가했다.
- BrowseEntry MSWin32 style 팝업 위치 회귀를 추가했다.
- ColorEditor set_title의 highlight 반영 회귀를 추가했다.
- Adjuster packAfter·packForget·Restore 회귀를 추가했다.
- Adjuster slave_expand_off 회귀를 추가했다.
- 부모 파괴 시 자식 OnDestroy 콜백이 함께 실행되는 회귀를 추가했다.
- MainWindow 파괴 시 자식 OnDestroy 콜백 실행 회귀를 추가했다.
- Wm iconposition의 x,y·+x+y 형식 회귀를 추가했다.
- Menu PostOverPoint 정수 좌표·entry 인자 회귀를 추가했다.
- Derived 중첩 배열 ConfigSpecs 다중 대상 회귀를 추가했다.
- Derived 다중 키 해시 ConfigSpecs 대상 회귀를 추가했다.
- Region configure 전체/단일 옵션 행 회귀를 추가했다.
- X11Font Clone/elem 회귀를 추가했다.
- Popup 화면 중앙·커서 위치 분기 회귀를 추가했다.
- Widget ClassInit/Install/CreateOptions/CreateArgs 호환 회귀를 추가했다.
- Busy callback 예외·중첩 상태 복원 회귀를 추가했다.
- Widget PrintConfig가 Tk86::Pretty 포매터를 사용하도록 정리했다.
- TixGrid 선택 사각형 -selectbackground 렌더링 회귀를 추가했다.
- Widget gridAdjust가 slave 아래/옆에 Adjuster를 grid 배치하는 회귀를 추가했다.
- IconList Double1·FocusIn/FocusOut 회귀를 추가했다.
- IconList AutoScan/Leave1과 browsecmd 경고 정리 회귀를 추가했다.
- Balloon Popup/SetStatus/ClearStatus/Subclient 회귀를 추가했다.
- Balloon ButtonDown 활성 풍선 숨김 회귀를 추가했다.
- TList KeyboardBrowse/KeyboardActivate 회귀를 추가했다.
- TList Next/Prior/GetNearest 회귀를 추가했다.
- TList Double1 회귀를 추가했다.
- HList info anchor/next/prev/data 회귀를 추가했다.
- TList info size/up/down/left/right와 DirKey 회귀를 추가했다.
- HList nearest/GetNearest의 헤더·경계·disabled 회귀를 추가했다.
- HList xview/yview와 KeyboardHome/KeyboardEnd 회귀를 추가했다.
- HList UpDown/ShiftUpDown/LeftRight 회귀를 추가했다.
- BrowseEntry MSWin32 팝업 relief·hover 선택 회귀를 추가했다.
- Frame -label/-labelVariable/-labelPack 및 label/labelVariable/labelPack 회귀를 추가했다.
- Listbox/HList BalloonInfo 항목별 메시지 회귀를 추가했다.
- Entry ClosestGap/SetCursor/InsertSelection 회귀를 추가했다.
- Text 문단/줄 편집과 ScrollPages 회귀를 추가했다.
- Text Contents/SelectTo/ResetAnchor 회귀를 추가했다.
- Menu FindName/FirstEntry/NextEntry/typeIS 회귀를 추가했다.
- Text Transpose와 메뉴 정의 헬퍼 회귀를 추가했다.
- Widget Containing/Widget 경로 조회·ASkludge와 Frame FindMenu 회귀를 추가했다.
- ProgressBar anchor/variable 접근자 회귀를 추가했다.
- Scale Increment/Activate/ControlPress/EndDrag 회귀를 추가했다.
- TixGrid 공개 선택·편집 래퍼 회귀를 추가했다.
- TixGrid DirKey/Return/Space 공개 래퍼 회귀를 추가했다.
- Table sizeN/total/constrain 유틸리티 회귀를 추가했다.
- MainWindow FindMenu 중첩 탐색 회귀를 추가했다.
- Widget Callback Tcl 명령 리스트 처리와 Scrollbar 스크롤 헬퍼 회귀를 추가했다.
- NoteBook raised와 MainWindow Existing 회귀를 추가했다.
- Listbox clipEvents/xyIndex/UpDown/SelectAll 회귀를 추가했다.
- Listbox BeginSelect/BeginExtend/BeginToggle/Motion/ExtendUpDown 회귀를 추가했다.
- Canvas get_corners와 BalloonInfo 항목 메시지 회귀를 추가했다.
- Frame CreateOptions/CreateArgs, Image Tk_image, BusyRecurse, Balloon ButtonUp 회귀를 추가했다.
- Menu FindMenu/TraverseWithinMenu 회귀를 추가했다.
- TixGrid 상태·지연 편집 큐 회귀를 추가했다.
- Entry KeySelect와 이중 Insert/Delete 회귀를 추가했다.
- Text KeySelect와 이중 Delete 회귀를 추가했다.
- Tk86::Text::Tag와 Text Tag/Tags 회귀를 추가했다.
- Text 파일핸들 tie PRINT/PRINTF/WRITE 회귀를 추가했다.
- TextList -selectmode와 선택 gesture/AutoScan 회귀를 추가했다.
- Text AutoScan/B1_Leave와 TextList ButtonRelease_1 회귀를 추가했다.
- Text GotoLineNumberPopUp 회귀를 추가했다.
- Toplevel menu -menu 연동 회귀를 추가했다.
- Text WhatLineNumberPopUp와 Destroy 태그 캐시 정리 회귀를 추가했다.
- Toplevel Icon 아이콘 창 회귀를 추가했다.
- Text ViewMenuItems와 Menu cascade -menuitems 회귀를 추가했다.
- Text 클립보드·컬럼 복사·선택 대체 Insert 회귀를 추가했다.
- Text UpDownLine과 adjustSelect 회귀를 추가했다.
- Entry Button1/MouseSelect/Motion/AutoScan 회귀를 추가했다.
- Listbox DataExtend/Cancel/Cntrl_Home/End/backslash 회귀를 추가했다.
- Listbox AutoScan/ButtonRelease_1 회귀를 추가했다.
- Listbox 배열·스칼라 tie 인터페이스 회귀를 추가했다.
- Toplevel CreateOptions와 Menu BalloonInfo 회귀를 추가했다.
- Menu AmpArgs/MasterMenu 회귀를 추가했다.
- Entry Shift_1/Control_1/Button_2/B2_Motion/ButtonRelease_2/Button1Release 회귀를 추가했다.
- Text Button1/B1_Motion/Button2/Motion2/ButtonRelease2 회귀를 추가했다.
- Spinbox Entry 상속·Invoke·마우스 핸들러 회귀를 추가했다.
- Scale Enter/Leave/ButtonDown/Drag/ButtonUp 회귀를 추가했다.
- Scrollbar Enter/Leave/Motion/ButtonDown/ButtonUp/Select/StartDrag/Drag/EndDrag 회귀를 추가했다.
- HList/TList 공개 이벤트 래퍼와 CancelRepeat/RepeatId 회귀를 추가했다.
- TixGrid 공개 마우스·스캔 이벤트 래퍼와 ChgState 회귀를 추가했다.
- Button Enter/Leave/butDown/butUp/AutoInvoke와 Panedwindow sash·커서 핸들러 회귀를 추가했다.
- BrowseEntry 공개 헬퍼와 자동 폭·높이 보정 회귀를 추가했다.
- Menu 방향키·NextMenu·마우스/Invoke/Escape 이벤트 래퍼 회귀를 추가했다.
- Widget ForwardEvent/PassEvent/tabFocus와 Entry tabFocus 회귀를 추가했다.
- Menu tkMenuDup 계층 복제 회귀를 추가했다.
- NoteBook identify·MouseDown/MouseUp·FocusNext·SetFocusByKey·BalloonInfo 회귀를 추가했다.
- Adjuster SizeChange/Mapped/delta_width/delta_height/bar 래퍼 회귀를 추가했다.
- Balloon Motion/SwitchToClient/Verify/grabBad 회귀를 추가했다.
- Toplevel FG_Create/FG_Destroy/FG_BindIn/FG_BindOut/FG_In/FG_Out 회귀를 추가했다.
- Menu CreateArgs/Menubutton과 Frame Menubar 회귀를 추가했다.
- BrowseEntry SetBindings와 HList CreateArgs 회귀를 추가했다.
- TextEdit insert/delete/OverstrikeMode 콜백 재시작 회귀를 추가했다.
- Menu InitObject와 command -button 회귀를 추가했다.
- Frame freeze_on_map/queuePack/packscrollbars/sbset 회귀를 추가했다.
- Frame Default와 bind/focus/menu 위임 회귀를 추가했다.
- TextUndo insert_UNDO/delete_UNDO 호환 메서드 회귀를 추가했다.
- TextEdit ClassInit F5-F8 클래스 바인딩 회귀를 추가했다.
- Text bindRdOnly/ROText ClassInit과 Tiler ClassInit/FocusIn 회귀를 추가했다.
- NoteBook ClassInit 클래스 바인딩과 NoteBookFind 회귀를 추가했다.
- Widget InitObject/Populate/_OnDestroy/_Destroyed 회귀를 추가했다.
- TextEdit InitObject와 debug_code_f1/f2 스텁 회귀를 추가했다.
- FBox/FDialog 공개 UI·콜백 메서드 29개, FileSelect::FDialog, Menu::Cascade pack/편의 메서드 회귀를 추가했다.
- TixGrid GoState_* 상태 머신 핸들러 54개와 -itemtype/-floatingcols/-floatingrows/-sizecmd 옵션, selection adjust/clear 의미, 수명 정리 회귀를 추가했다.
- Table·Pane·NoteBook의 geometry manager/Derived 호환 훅 28개와 Widget geometry 보조 메서드 회귀를 추가했다.
- DialogBox/Dialog/MsgBox의 옵션·색상 전파·focus/grab 복원·global grab·버튼 세부·type 정규화·Alt-Key·파괴 중 Show 회귀를 추가했다.
- P1 런타임 수명: Derived OnDestroy cleanup·pending ConfigChanged 취소·부모 파괴 정리·callback array 위젯 우선 인자, 외부 Tcl bind 교체·해제 시 Widget/Canvas/Text stale callback 정리, IO linecommand 예외 cleanup과 child wait 상태 회귀를 추가했다.
- P1 경계 변환: callback/bind/variable trace의 NUL·non-BMP·invalid UTF-8·bytearray 왕복과 `perl -T` taint 자식 프로세스 회귀를 추가했다.
- P1 런타임 정책: `basic.t`에서 fork 자식 `_exit` 후 부모 Tcl/callback 정상 동작을 검증했고, 8.6.0 `ttk::label` -anchor/-justify 기본값 정규화로 최소 버전 옵션 왕복을 보장했다. prefix 이동·런타임 분리·8.6.0/8.6.17/8.6.18 매트릭스와 번들 JPEG 전체 회귀는 `TK86-PORTING.md`·`TK86-PARITY.md`에 기록했다.
- Balloon screen motion/cancel 테스트가 매핑·표시 상태를 기다린 뒤 이벤트를 보내도록 안정화했다.
- P3 공개 호환: Widget 명시 생성자·Scrl*·Construct/Delegates, Derived Subconfigure/helper, MainWindow InitBindings/WMSaveYourself, Tk.pm 공개 편의 API 32개, Clipboard/ProgressBar/ReindexedText/Animation/Balloon/Canvas/Image/ItemStyle/MsgBox/Wm 호환 helper 회귀 `t/p3-compat.t` 149건을 추가했다.
- P3 잔여 구현: 22개 위젯 `Tk_cmd`, `form` geometry manager(attachment·formInfo/Forget/Slaves/Grid/Check·LabFrame 위임), X11 `property`/`propertyRoot` XS 브리지(format 8/16/32·ATOM·STRING·root·명시 window id), `Trace` fetch/store/destroy 호환 메서드와 회귀 `t/stage8-compat.t` 77건을 추가했다. 모듈·Tk.pm 공개 API 기계적 잔여 0개.
- Tix 코어·Tixish 패리티: HList 원본 옵션·indicator 이벤트 상태 머신·`info item` 판별·`sizecmd`, Tree `IndicatorCmd`, TList 옵션·disabled 상태, NBFrame 위젯/탭 옵션·스타일, Balloon arrow 이미지·pointer·postcommand·statusbar textvariable·client 수명, BrowseEntry colorstate/buttontakefocus/choices, DirTree 경로 계층·이미지·`-value`·`dircmd` 보강과 회귀 `t/stage9-tix-parity.t` 134건을 추가했다.
- 업스트림 Tk 동작·반환형 패리티: font/image 객체 반환, `Image` 문자열화, `pathname` 문자열, `bindDump` 상세 형식, `after`/`afterIdle`/`afterCancel` overload, `ListVariable::EXTEND`, `Trace` 전체 삭제, `-cursor` 배열 cget, `wmTracing`, `Labelframe::CreateOptions`, `Optionmenu` configure 행, Checkbutton/Radiobutton 기본 변수·`{Value}`, 스크립트 기반 `appname` 보강과 회귀 `t/stage10-compat.t` 55건을 추가했다.
- 업스트림 Tk 생성 메서드·옵션·반환형 패리티: `Tk::Methods`/`Tk::Submethods` 공개 alias를 위젯·Wm·Tk 클래스에 보강하고 기존 custom 메서드를 보호했으며, Optionmenu 변수 공유/분리, Menu 문자열화·`-menu` 객체 반환, Photo configure 5필드 행·inuse/image/transparency, Widget exists/image/fontSubfonts, Scrolled 소문자 Subwidget alias, Wm unprefixed 메서드·protocol 정리, HList/TList 선택·삭제 범위 보강과 회귀 `t/stage11-compat.t` 454건을 추가했다.
- 컨텍스트별 Tcl 리스트·옵션 행 반환 패리티: XS `invoke_list_obj`와 `invoke_list`/`list_result`로 Tcl list를 scalar context arrayref·list context 목록·빈 목록 undef/empty semantics로 변환하고 `splitList`를 문자열·arrayref·다중 인자·undef 수용으로 확장했다. Widget/Entry/Listbox/Text/Canvas/Image/Menu/Panedwindow/Tix 계열의 목록·geometry·winfo·font·wm 조회와 단일 옵션 configure/entryconfigure/pageconfigure/itemconfigure/tagConfigure 5필드 행 반환을 list/arrayref 양쪽에서 통일하고 파생 위젯 `_custom_option_row`를 `list_result`로 정리했으며 회귀 `t/stage12-compat.t` 535건을 추가했다.
- 콜백 인자·Ev·XEvent·bindDump 패리티: 위젯 옵션 callback의 command-name 누출을 제거하고 CODE·ARRAY·객체 메서드·`Tk86::Callback` 호출 규약, Entry validate/invalidcommand 5인자·Tk 8.4 type enum, Spinbox/Text dump/Listbox/Scale/Menu callback 인자를 보강했다. `Tk86::Ev` field·format·arrayref/nested callback, bind script `%` 필드로 구성하는 `Tk86::XEvent` 이벤트 객체, `cget`/configure callback 행의 `Tk86::Callback` 객체, `bindDump` 상세 callback/Ev 출력을 구현하고 회귀 `t/stage13-compat.t` 73건을 추가했다.
- 옵션 별칭·Tk 8.4 레거시/파생 옵션 노출 패리티: Widget 전체 configure의 synonym 별칭 행 5필드 보존, `-bd`/`-bg`/`-fg`/`-vcmd`/`-invcmd` configure/cget 정규화, Entry/Spinbox validate/invalidcommand callback·기본값, Frame/Labelframe/LabEntry/FileSelect `-label*` 위임, Labelframe 레거시 label, Toplevel/MainWindow/Menu/Canvas/ProgressBar 레거시·popup 옵션, ColorSelect/ColorEditor/Pane/Table/Tiler/IconList/Adjuster/ErrorDialog/MsgBox/FileSelect 파생 옵션, HList/Dirlist/TList 옵션을 보강하고 회귀 `t/stage14-compat.t` 704건을 추가했다.
- 파생·복합 위젯 색상 옵션 전파·생성자 적용 패리티: `Tk86::Derived::ConfigDefault` 자동 background/foreground ConfigSpecs·`-bg`/`-fg` ConfigAlias를 복원하고 LabEntry·Pane·ColorSelect·FileSelect·BrowseEntry·IconList·ErrorDialog·ColorEditor·ColorDialog·Optionmenu·HList·TList·Dirlist의 생성자/런타임 색상 전파, Labelframe 생성자 foreground/fg, Pane/FileSelect/HList 내부 위젯 색상 적용을 보강하고 회귀 `t/stage15-compat.t` 177건을 추가했다.
- Optionmenu·Menu·ROText 옵션·메뉴·바인딩 패리티: Optionmenu Tk 8.4 기본값·생성자/런타임 `-font` 메뉴 전파, Menu `entrycget`/`entryconfigure` `-menu` `Tk86::Menu` 객체 반환, ROText Search Replace 제거·Copy-only Edit 메뉴·Next/space·Prior/BackSpace 스크롤 재매핑·`<<Copy>>`·KeyPress/Cut/Paste/Clear 차단, Clipboard `clipboardOperations` 위젯/클래스 형식 호환을 보강하고 회귀 `t/stage16-compat.t` 78건을 추가했다.
- Text·Menubutton 클래스 바인딩·클립보드·메뉴 입력 패리티: Text F1/F2/F3 컬럼 클립보드·ButtonRelease-2 PRIMARY·Button-3 컨텍스트 메뉴·Destroy 태그 캐시 정리와 `::tk86TextAction` 문자열 디스패처를 TextUndo/TextEdit/ReindexedText에 적용하고 read-only 계열은 편집 바인딩을 제외했다. ReindexedROText ROText ClassInit 상속, Text 태그 편의 메서드 `tag` 경유 인덱스 변환, Menubutton Return/Motion/ButtonPress 좌표·PostFirst FirstEntry, Optionmenu Return, XMouseWheelBind Tk 8.6 호환을 보강하고 회귀 `t/stage17-compat.t` 57건을 추가했다.
- Canvas·Entry·Spinbox 클래스 바인딩 패리티: Canvas ClassInit XYscrollBind 키보드/휠 스크롤, Entry ClassInit Escape selectionClear·PRIMARY Insert, Spinbox ClassInit Entry 바인딩 상속·`<4>` buttonup/`<5>` buttondown wheel invoke를 보강하고 회귀 `t/stage18-compat.t` 48건을 추가했다.
- ReindexedText 인덱스 변환·별칭 위임 패리티: ReindexedText tag/mark/dump/search CODE 인자 핸들러의 arrayref 역참조 누락 수정, `Widget::_install_aliases` 대상 메서드 경유, Text tagNextrange/tagPrevrange/tagNames tag 경유를 보강하고 회귀 `t/stage19-compat.t` 28건을 추가했다.
- MainWindow 초기 바인딩·Button/TextUndo/TextEdit 클래스 바인딩 패리티: MainWindow 자동 InitBindings와 `::tk86MainWindowAction` 문자열 디스패처, Button Return invoke, TextUndo/TextEdit Undo/Redo·F5~F8 클래스 디스패처 바인딩을 보강하고 회귀 `t/stage20-compat.t` 59건을 추가했다.
- HList·TList 키보드/마우스/휠·선택/앵커 패리티: HList/TList 클래스·이벤트 바인딩, `::tk86TListAction` 선행 디스패처, selection/anchor 분리, KeyboardBrowse/KeyboardActivate·disabled·image 모드 동작을 보강하고 회귀 `t/stage21-compat.t` 74건을 추가했다.
- TixGrid 공개 이벤트 바인딩·상태 전이 패리티: TixGrid 공개 이벤트 메서드 바인딩, Control-B1-Motion·AutoScan leave/enter, anchor 우선 키보드 활성 셀, disabled 차단을 보강하고 회귀 `t/stage22-compat.t` 68건을 추가했다.
- NoteBook configure 반환형·NBFrame 옵션 위임·기본값 패리티: NoteBook list/scalar configure 반환형 수정, NBFrame 옵션 노출·탭/본문 스타일 전파, NoteBook/NBFrame Tk 8.4 기본값 정렬을 보강하고 회귀 `t/stage23-compat.t` 119건을 추가했다.
- IconList 기본 옵션·캔버스 bindtags·이벤트 바인딩 패리티: IconList Tk 8.4 기본 옵션, Canvas bindtags 정리, Control/Shift/Double/Leave/Enter/KeyPress/scan/Home/End 바인딩과 CancelRepeat를 보강하고 회귀 `t/stage24-compat.t` 80건을 추가했다.
- Balloon 옵션 메타데이터·전역 바인딩·상태/수명 패리티: Balloon Tk 8.4 기본값 15개·configure 5필드 행, `ClassInit` all 태그 `<Motion>`/`<Leave>`/`<Button>`/`<ButtonRelease>` 바인딩, 상태 필드/호환 별칭, 전역 Motion·ButtonRelease 억제, Popup 스칼라 ref/빈 메시지/위치 오류/슬라이드 `img_no`/`numscreens` 보정, Deactivate cancelcommand 반환값·Subclient·Verify·반복 타이머·파괴 이미지 정리를 보강하고 회귀 `t/stage25-compat.t` 156건을 추가했다.
- ProgressBar Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티: ProgressBar Tk 8.4 기본값(`-width/-length 0`·`-relief sunken`·`-highlightthickness 0`·`-troughcolor grey55`·`-foreground Black` 등), configure 5필드 DB/class/default 행, `ClassInit` Canvas `XYscrollBind`·`<Configure>` `_layoutRequest` 바인딩, 0 크기 자동 기하·미설정 value의 from 추적, `-fg`/`-foreground` 별칭과 기본/색상 구간 채움을 보강하고 회귀 `t/stage26-compat.t` 149건을 추가했다.
- Table Tk 8.4 기본값·ClassInit·스크롤바 배치 패리티: Table Tk 8.4 기본값(`-rows 10`·`-columns 10`·`-scrollbars nw`·`-takefocus 1`·`-highlightthickness 2` 등), configure 5필드 DB/class/default 행, `ClassInit` `<Configure>`/`<FocusIn>`/`XYscrollBind` 바인딩, 네이티브 Frame 옵션 동기화, scrollbars n/s·e/w 방향 재배치를 보강하고 회귀 `t/stage27-compat.t` 106건을 추가했다.
- Pane·Tiler Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티: Pane Tk 8.4 기본값(`-sticky/-gridded undef` 등)·configure DB/class/default 행·`ClassInit` `<Configure>`/`<FocusIn>`·sticky undef 중앙 정렬, Tiler Tk 8.4 기본값(`-rows 10`·`-columns 5`·`-takefocus 1`·`-highlightthickness 2` 등)·configure DB/class/default 행·네이티브 Frame 옵션·`YscrollBind` 휠/키 바인딩을 보강하고 회귀 `t/stage28-compat.t` 127건을 추가했다.
- Adjuster Tk 8.4 기본값·ClassInit·옵션 메타데이터 패리티: Adjuster Tk 8.4 기본값(`-widget` 부모·`-side top`·`-delay 1`·`-restore 1`·`-foreground black` 등)·configure DB/class/default 행·`ClassInit` `<Configure>`/`<Unmap>`/`<Map>` 바인딩·widget/side/delay/restore 상태 동기화·background/foreground 전파와 드래그 가이드 색상을 보강하고 회귀 `t/stage29-compat.t` 77건을 추가했다.
- Dirlist·DirTree Tk 8.4 기본값·옵션 메타데이터 패리티: Dirlist Tk 8.4 `-directory` 기본값 `.`·configure DB/class/default 행·directory 옵션 동기화, DirTree Tk 8.4 directory/value/showhidden/dircmd/image 기본값·configure 행·`configure -dircmd undef` 해제·size/date 정렬 undef 경고 정리를 보강하고 회귀 `t/stage30-compat.t` 106건을 추가했다.
- BrowseEntry Tk 8.4 기본값·옵션 메타데이터·bindtags 패리티: BrowseEntry Tk 8.4 기본값·configure DB/class/default 행·`-command`/`-options` 별칭 행·`SetBindings` bindtags(`widget path`, `Tk86::BrowseEntry`, toplevel, `all`)를 보강하고 회귀 `t/stage31-compat.t` 145건을 추가했다.
- ColorSelect·ColorEditor Tk 8.4 기본값·옵션 메타데이터·기본 위젯 대상 패리티: ColorSelect color/initialcolor/color_space/palette/selectmode configure 행, ColorEditor color/highlight/widgets/command/title/displayStatus/cursor 행·부모 Descendants 기본 widgets·left_ptr 기본 커서를 보강하고 회귀 `t/stage32-compat.t` 147건을 추가했다.
- DialogBox·MsgBox·ErrorDialog Tk 8.4 기본값·옵션 메타데이터 패리티: DialogBox 9개 옵션 configure 행, MsgBox message/detail/title/default/icon/type/separator/justify/wraplength 행·기본값, ErrorDialog cleanupcode/appendtraceback/title 행·cleanupcode undef 해제를 보강하고 회귀 `t/stage33-compat.t` 194건을 추가했다.
- Scrolled·AddScrollbars Tk 8.4 기본값·옵션 메타데이터·대상 위젯 위임 패리티: Scrolled scrollbars/autohidetime/background/foreground configure 행·대상 위젯 옵션 행 위임, AddScrollbars 초기 배치 default/current 보존을 보강하고 회귀 `t/stage34-compat.t` 96건을 추가했다.
- FileSelect·FBox Tk 8.4 기본값·옵션 메타데이터 패리티: FileSelect width/height/directory/initialdir/filelabel/initialfile/filelistlabel/filter/defaultextension/regexp/dirlistlabel/dirlabel/accept/command/transient/verify/create/acceptlabel/cancellabel/resetlabel/homelabel/scrollbars/filetypes/selectmode/multiple/confirmoverwrite/directoryonly/typevariable/title configure DB/class/default 행과 `-width`/`-height` 목록 전달, FBox title/type/force/sortcmd 행·type별 title을 보강하고 회귀 `t/stage35-compat.t` 254건을 추가했다.
- ColorDialog·FloatEntry·LabEntry·LabFrame·LabRadiobutton Tk 8.4 기본값·옵션 메타데이터 패리티: ColorDialog color/initialcolor/color_space/title 행·기본 title, FloatEntry value/command/highlightthickness 행, LabEntry label/labelPack/labelVariable METHOD 행·labelPack 조회·Frame 메타데이터 위임, LabFrame labelside/borderwidth/relief/background/labelVariable 행, LabRadiobutton radiobuttons/variable/value 행·기본 scalar ref/마지막 라벨 default·value 추적을 보강하고 회귀 `t/stage36-compat.t` 384건을 추가했다.
- NoteBook·NBFrame Tk 8.4 기본값·옵션 메타데이터 패리티: NoteBook ipadX/Pad·dynamicGeometry/BackPageColor/DisabledForeground/FocusColor/inactiveBackground(Background)/tabPadX/tabPadY/borderWidth(BorderWidth)/relief/foreground 행과 `-borderwidth`/`-relief` 노출, NBFrame `-borderwidth 2`·`-relief sunken` 기본값과 Tk 8.4/확장 옵션 17개 configure DB/class/default 행을 보강하고 회귀 `t/stage37-compat.t` 608건을 추가했다. 기존 NBFrame 탭 오버플로 기하 회귀는 명시적 `-borderwidth 0 -relief flat` 케이스로 유지했다.
- Optionmenu Tk 8.4 기본값·옵션 메타데이터 패리티: Optionmenu command/options/variable/textvariable/font/foreground/takefocus/highlightthickness/relief/borderwidth configure 5필드 DB/class/default 행, `-bd` canonical `-borderwidth` 조회(기본 2/현재값), 전체 행 5필드·고유성·현재값 갱신을 보강하고 회귀 `t/stage38-compat.t` 251건을 추가했다.
- Tree Tk 8.4 기본값·옵션 메타데이터 패리티: Tree ignoreInvoke/openCmd/indicatorCmd/closeCmd/indicator/indent/width(20)/height(10)/itemtype(imagetext)/foreground/separator/browseCmd/command/openwait configure 5필드 DB/class/default 행, 기본 문자열 콜백과 HList 문자열 메서드 콜백 처리, OpenCmd/CloseCmd 중복 호출 방지, 전체 행 5필드·고유성·현재값 갱신을 보강하고 회귀 `t/stage39-compat.t` 310건을 추가했다.
- TextList·ReindexedText Tk 8.4 기본값·옵션 메타데이터·configure 위임 패리티: ReindexedText 단일 네이티브 옵션 configure를 SUPER로 위임해 ReindexedText/ReindexedROText/TextList 오류를 해소하고, TextList selectmode/takefocus/spacing3/insertwidth/borderwidth/background/foreground/selectbackground/selectforeground/highlightthickness/exportselection/state/width/height 기본값과 configure 5필드 DB/class/default 행·전체 행 5필드·고유성·현재값 갱신을 보강하고 회귀 `t/stage40-compat.t` 374건을 추가했다.
- HList Tk 8.4 기본값·옵션 메타데이터 패리티: HList indent 10/indicator 0/selectbackground #ececec/selectforeground Black/width 20/height 10/gap 5/padx·pady 2/selectborderwidth 1/wideselection 1/foreground Black 기본값과 separator/selectMode/selectBackground/selectForeground/itemType/columns/browseCmd/command/dragCmd/dropCmd/drawBranch/gap/padX/padY/selectBorderWidth/sizeCmd/wideSelection/indicatorCmd/exportSelection/foreground/xScrollCommand/yScrollCommand/ignoreInvoke/openCmd/closeCmd configure 5필드 DB/class/default 행을 보강하고 `-ignoreinvoke`/`-opencmd`/`-closecmd` 단일 configure 오류를 해소했다. Tree가 Tk 8.4 Tree 기본값 indicator 1/indent 20을 유지하도록 보강하고 회귀 `t/stage41-compat.t` 632건을 추가했다. 기존 HList indicator 기능 회귀는 명시적 `-indicator 1`로 유지했다.
- TList Tk 8.4 기본값·옵션 메타데이터 패리티: TList selectbackground #ececec/selectforeground Black/foreground Black/height 10/width 20/selectborderwidth 1/padx·pady 2 기본값과 selectMode/selectBackground/selectForeground/foreground/height/width/itemType/separator/indent/indicator/browseCmd/command/orient/state/selectBorderWidth/padX/padY/sizeCmd/data/xScrollCommand/yScrollCommand configure 5필드 DB/class/default 행을 보강하고 x/y scrollcommand 기본 cget·내부 Listbox/HList 전달을 정리했다. 텍스트/이미지 모드 전체 행 5필드·고유성·현재값 갱신을 검증하고, Tk 버전별 Listbox 행 높이 차이에 맞춰 tlist.t 좌표 계산을 실제 bbox 기반으로 정리하며 회귀 `t/stage42-compat.t` 540건을 추가했다.
- Menu Tk 8.4 기본값·옵션 메타데이터 패리티: Menu borderwidth 2/selectcolor #b03060 기본값과 borderwidth(borderWidth/BorderWidth/2)·selectcolor(selectColor/Background/#b03060)·foreground(foreground/undef/undef, 현재 #000000) configure 5필드 DB/class/default 행, `-bd` canonical `-borderwidth` 조회, activebackground #ececec·activeforeground #000000·background #d9d9d9·disabledforeground #a3a3a3·relief raised·takefocus 0·tearoff 1·type normal·cursor arrow·font TkMenuFont 기본값, 전체 configure 행 5필드·고유성·현재값 갱신을 검증하고 회귀 `t/stage43-compat.t` 310건을 추가했다.
- TixGrid Tk 8.4 기본값·옵션 메타데이터 패리티: TixGrid selectunit row/selectmode single/selectbackground #ececec/selectforeground Black/selectborderwidth 1/font Helvetica -12 bold/foreground Black/background #d9d9d9/height 10/width 4/leftmargin·topmargin 1/borderwidth 2/relief sunken/padx·pady 2/highlightthickness 2/highlightcolor Black/takefocus 1 기본값과 selectUnit/selectMode/selectBackground/selectForeground/selectBorderWidth/font/foreground/background/height/width/leftMargin/topMargin/browseCmd/command/itemType/floatingCols/floatingRows/sizeCmd/editNotifyCmd/editDoneCmd/formatCmd/state/padX/padY/relief/highlight*/takeFocus/cursor/xScrollCommand/yScrollCommand configure 5필드 DB/class/default 행을 정렬하고 `-bd`/`-bg`/`-format` canonical 조회·5필드 별칭 행·`-xscrollcommand`/`-yscrollcommand` 콜백·`-font` Tk86::Font 반환·`-width`/`-height` canvas 반영을 검증했다. 기존 `t/tixgrid.t`의 셀 선택·포맷 회귀는 명시적 `-selectunit cell`·`-leftmargin 0 -topmargin 0`로 유지하고 `t/stage12-compat.t` TixGrid 픽스처도 명시적 cell 단위를 사용하도록 정리하며 회귀 `t/stage44-compat.t` 862건을 추가했다.
- ItemStyle Tk 8.4 타입별 기본값·옵션 메타데이터 패리티: ItemStyle text/image/imagetext/window 타입별 anchor/font/justify/padx·pady/wraplength/background/foreground/active*/select*/disabled*/gap/textanchor 기본값과 configure 5필드 DB/class/default 행을 정리하고 `-bg`/`-fg` 5필드 별칭 행·canonical 조회·`-refwindow`/`-stylename` 생성자 옵션·미지원 타입/옵션 오류·Font 객체 반환·HList style 기본값 적용·delete 수명을 검증하며 회귀 `t/stage45-compat.t` 886건을 추가했다.
- Dialog Tk 8.4 기본값·옵션 메타데이터·라벨 위임 패리티: Dialog borderwidth 2/background #d9d9d9/foreground black/font 기본 패턴/justify center·left/wraplength 0·3i/anchor center/padx·pady 1/highlightcolor Black 기본값과 메시지·아이콘 라벨 위임 옵션 configure 5필드 DB/class/default 행, `-bd`/`-bg`/`-fg` 별칭 행·canonical 조회, 배경/전경 전파, 미지원 옵션 오류를 검증하고 회귀 `t/stage46-compat.t` 863건을 추가했다.
- Menubutton Tk 8.4 기본값·옵션 메타데이터 패리티: Menubutton borderwidth 2/activeforeground Black/foreground Black/highlightcolor Black/font Helvetica -12 bold 기본값과 activebackground/activeforeground/anchor/background/bitmap/borderwidth/compound/cursor/direction/disabledforeground/font/foreground/height/highlight*/image/indicatoron/justify/menu/padx·pady/relief/state/takefocus/text/textvariable/underline/width/wraplength configure 5필드 DB/class/default 행, `-bd`/`-bg`/`-fg` 5필드 별칭 행·canonical 조회, 빈 bitmap·cursor·image·menu·textvariable undef 반환, Menu 객체 `-menu` 반환을 검증하고 회귀 `t/stage47-compat.t` 791건을 추가했다.
- Photo·Image Tk 8.4 옵션 메타데이터 패리티: Image configure/cget에서 Photo/Pixmap/TixPixmap 공유 옵션(`-data`/`-format`/`-file` undef, `-gamma` gamma/Gamma/1, `-height`/`-width` undef/undef/0, `-palette` palette/Palette/'') 5필드 행을 정리하고 빈 data·format·file undef 반환과 gamma 정수 정규화, 생성자·configure width/height/gamma/palette 갱신, 데이터 로드 메타데이터, Pixmap/TixPixmap 공유 메타데이터를 검증하며 회귀 `t/stage48-compat.t` 266건을 추가했다.
- Button·Label·Checkbutton·Radiobutton·Message Tk 8.4 기본값·옵션 메타데이터 패리티 보강: 공통 `Tk86::CoreWidget`을 추가해 다섯 위젯의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg` 5필드 별칭 행·canonical 조회를 제공했다. 기본값은 `borderwidth 2`·`activeforeground`/`foreground`/`highlightcolor Black`·`font 'Helvetica -12 bold'`이며 Checkbutton·Radiobutton은 `selectcolor '#b03060'`과 기본 variable scalar ref(`''`/`selectedButton` default)를 유지한다. 빈 bitmap·command·cursor·image·selectimage·takefocus·textvariable의 undef 반환, 생성자·configure 옵션 갱신, Tk 8.6 tristate 옵션 노출을 검증하고 LabFrame 기본 foreground를 Tk 8.4 literal `black`으로 정렬했다. 회귀 `t/stage49-compat.t` 3116건을 추가했다.
- Entry·Spinbox Tk 8.4 기본값·옵션 메타데이터 패리티 보강: 공통 `Tk86::CoreWidget`의 별칭·값 정규화 훅을 확장해 Entry 31개·Spinbox 44개 옵션의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg`/`-vcmd`/`-invcmd` 5필드 별칭 행·canonical 조회를 제공했다. 기본값은 `background #d9d9d9`·`borderwidth 2`·`foreground Black`·`font 'Helvetica -12'`·`highlightcolor`/`insertbackground Black`·`selectborderwidth 1`·`selectforeground Black`이며 Spinbox는 `Button.background`/`Button.cursor`/`Button.relief` 메타데이터와 `-from`/`-to`/`-increment` 정수 정규화를 유지한다. Entry/Spinbox의 빈 show·takefocus·textvariable·validatecommand·invalidcommand·xscrollcommand와 Spinbox buttoncursor·command·format·values의 undef 반환, 생성자·configure 갱신, validation callback alias를 검증했다. 회귀 `t/stage50-compat.t` 1597건 추가.
- Scale·Scrollbar·Listbox Tk 8.4 기본값·옵션 메타데이터 패리티 보강: Scale 30개·Scrollbar 18개·Listbox 24개 옵션의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg`(Scrollbar는 `-bd`/`-bg`) 별칭 행·canonical 조회를 제공했다. 기본값은 Scale `borderwidth 2`·`font 'Helvetica -12 bold'`·`foreground`/`highlightcolor Black`·`sliderlength 10m`·`troughcolor #c3c3c3`·`width 5m`, Scrollbar `borderwidth 2`·`highlightcolor Black`·`highlightthickness 1`·`troughcolor #c3c3c3`·`width 4m`, Listbox `activestyle underline`·`background #d9d9d9`·`borderwidth 2`·`font 'Helvetica -12 bold'`·`foreground`/`highlightcolor`/`selectforeground Black`·`selectborderwidth 1`이다. 빈 command·cursor·label·takefocus·variable·xscrollcommand·yscrollcommand·listvariable의 undef 반환, Scale `-bigincrement`/`-from`/`-resolution`/`-tickinterval`/`-to` 정수 정규화, callback 메타데이터, Tk 8.6 Listbox `-justify` 노출을 검증했다. 회귀 `t/stage51-compat.t` 1513건 추가.
- Canvas·Text Tk 8.4 기본값·옵션 메타데이터 패리티 보강: Canvas 30개·Text 34개 옵션의 `configure`/`cget`을 Tk 8.4 5필드 DB/class/default 행으로 정렬하고 Canvas `-bd`/`-bg`(=`-fg` 제외)·Text `-bd`/`-bg`/`-fg` 별칭 행·canonical 조회를 제공했다. Canvas 기본값은 `highlightcolor`/`insertbackground`/`selectforeground Black`, Text는 `background #d9d9d9`·`borderwidth 2`·`font 'Courier -12'`·`foreground Black`·`highlightcolor`/`insertbackground`/`selectforeground Black`·`selectborderwidth 1`이다. Canvas 빈 cursor·scrollregion·xscrollcommand·yscrollcommand와 Text 빈 tabs·xscrollcommand·yscrollcommand의 undef 반환, Canvas `-offset` 2요소 목록화·`-closeenough` 정수 정규화, Tk 8.6 Text 확장 옵션 6개 노출을 검증했다. 회귀 `t/stage52-compat.t` 1323건 추가.
- Frame·Labelframe·Panedwindow·Toplevel Tk 8.4 기본값·옵션 메타데이터 패리티 보강: Frame 20개·Labelframe 24개·Panedwindow 15개·Toplevel 24개 Tk 8.4 옵션의 `configure`/`cget`을 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg` 별칭 행·canonical 조회와 Frame/Labelframe/Toplevel의 `-fg` 별칭 행을 제공했다. 기본값은 Frame `foreground`/`highlightcolor Black`, Labelframe `borderwidth 2`·`font 'Helvetica -12 bold'`·`foreground`/`highlightcolor Black`·`relief groove`, Panedwindow `borderwidth 2`·`opaqueresize 0`·`sashpad 2`·`sashrelief raised`·`sashwidth 2`·`showhandle 1`, Toplevel `foreground`/`highlightcolor Black`이다. Frame/Labelframe의 빈 cursor·colormap·visual·text·labelwidget, Panedwindow의 빈 cursor·height·sashcursor·width, Toplevel의 빈 colormap·cursor·menu·screen·use·visual undef 반환과 Tk 8.6 Panedwindow proxy 옵션 노출을 검증했다. 회귀 `t/stage53-compat.t` 1703건 추가.
- MainWindow Tk 8.4 기본값·옵션 메타데이터·생성자 옵션 패리티 보강: MainWindow 27개 옵션의 `configure`/`cget`을 Tk 8.4 행 순서와 5필드 DB/class/default 행으로 정렬하고 `-bd`/`-bg`/`-fg` 5필드 별칭 행·canonical 조회를 제공했다. 기본값은 background `#d9d9d9`, borderwidth 0, foreground/highlightcolor `Black`, relief `flat`, container 0, screen `$DISPLAY`, title은 스크립트 파생 앱 클래스(첫 글자 대문자)이며 빈 colormap·cursor·menu·use·visual은 undef로 반환한다. 생성자에서 background·borderwidth·cursor·foreground·height·highlight*·menu·overanchor·pad*·popanchor·popover·relief·takefocus·title·width 등 네이티브 옵션을 적용하고 `-class`·`-colormap`·`-container`·`-screen`·`-use`·`-visual` 생성 전용 옵션과 `-name` 앱 이름 변경을 지원하며 생성 후 변경은 Tk 8.4처럼 거부한다. `class`/`winfo class`·기본 title·appname 변경 후 클래스 유지·`Tk86::MainWindow,.,all` bindtags를 검증하고 회귀 `t/stage54-compat.t` 582건 추가. Menubutton Tk 8.4 `4p`/`3p` 기본 padx·pady 회귀 기대값을 Tk scaling 기반으로 정리해 96/100 DPI 모두 통과하도록 보강.
- Text 파생 위젯 Tk 8.4 기본값·옵션 메타데이터 패리티 보강: 공통 `_normalize_text_args`로 Text 생성자 별칭(`-bd`/`-bg`/`-fg`)·기본값(`background #d9d9d9`, `foreground Black`, `borderwidth 2`, `font Courier -12`, `highlightcolor`/`insertbackground`/`selectforeground Black`, `selectborderwidth 1`)·빈 tabs/xscrollcommand/yscrollcommand undef 정규화를 ROText·TextUndo·TextEdit·ReindexedText·ReindexedROText·TextList 생성자에 적용했다. ROText·ReindexedROText·TextList의 `-background`/`-foreground` configure DB/class/default 행을 Tk 8.4 ConfigSpecs SELF처럼 undef로 정렬하고 ReindexedROText state disabled, TextList selectmode/takefocus/spacing3/insertwidth 행과 selectforeground Black·font Courier -12 기본값을 정렬했다. TextList `_custom_option_row` fallback과 전체 configure 병합을 CoreWidget Text 메타데이터 경유로 통일해 단일·전체 configure 행을 일치시켰다. 회귀 `t/stage55-compat.t` 4727건 추가 및 기존 `t/stage40-compat.t` TextList 기대값을 Tk 8.4 값(Black/Courier -12)으로 갱신.
- DirTreeDialog Tk 8.4 옵션·트리/버튼·Show 수명 패리티 보강: `-class DirTreeDialog`, title 기본 `Choose directory:`, transient parent toplevel, 23개 Tk 8.4 Toplevel 옵션 5필드 DB/class/default 행과 `-bd`/`-bg`/`-fg` 별칭 행·canonical 조회·빈 colormap/cursor/menu/screen/use/visual undef 반환을 정렬했다. `Scrolled DirTree`(`-scrollbars osoe`, `-width 35`, `-height 20`, `-selectmode browse`, `-exportselection 1`, `-browsecmd`/`-command`)와 하단 `Ok`/`Cancel` 버튼(left pack)을 Tk 8.4 구성에 맞추고 showhidden/sort/showsymlinks/dircmd 전달을 유지했다. `Show`는 focus/grab 저장·복원 후 현재 디렉터리 또는 undef를 반환하고 대화상자를 파괴하며 OnDestroy cancel 상태를 반영한다. Tk86 확장 `-mustexist`·`-title`·`tree`/`directory` 접근자·Return/Escape 바인딩을 유지하고 회귀 `t/stage56-compat.t` 385건 추가.
- Animation Tk 8.4 GIF 자동 분해·프레임/재생 수명 패리티 보강: `-format gif` 생성자에서 `-file`/`-data`(raw/base64) GIF를 자동 분해해 프레임을 적재하도록 `load_gif`·`load_gif_data`와 `_gif_photo_frames`를 정리하고 `_get_gif_info`·`_apply_gif_bytes`가 `_frames_`·`_frame_index_`·`_period_`·`_loop_`·`_blank_`·`_delta_`·`_playing_`·`_NextId_` Tk 8.4 호환 상태를 유지하도록 했다. 빈 Animation `frame_count -1`·list context frame 목록 반환·`set_image` 범위 초과 시 첫 프레임·`next_image`/`prev_image` boolean 1 반환·`next_image_in_animation` 반환형·`set_disposal_method` blank 동기화·재생/일시정지/재개/정지/`fast_forward`/`set_period` 상태 동기화를 Tk 8.4에 맞췄다. 회귀 `t/stage57-compat.t` 169건 추가 및 기존 `t/animation.t`·`t/widgets2.t`·`t/p3-compat.t` 기대값을 Tk 8.4 반환형으로 갱신.
- Menubar Tk 8.4 계약 패리티 보강: `MainWindow`·`Toplevel`에 `Menubar`를 추가하고 Tk 8.4처럼 `-type menubar` Menu(`.menu`/`<top>.menu`)를 생성해 `-menu` 옵션에 연결·`Subwidget('menubar')`로 advertise하며 재호출 시 기존 menu를 재사용하고 인자 configure를 적용하도록 했다. 기존 `-menu`가 미리 설정된 Toplevel에서도 해당 menu를 재사용하며 `Frame::Menubar` 확장과 `Tk86::Menubar` 호환 클래스를 유지했다. `t/widgets2.t` MainWindow Menubar 기대값을 Tk 8.4 `Tk86::Menu`/`-type menubar`로 갱신하고 회귀 `t/stage58-compat.t` 38건 추가.
- Font Tk 8.4 actual/metrics/configure 패리티 보강: `Font::actual`의 `-size`를 Tk 8.4처럼 실제 픽셀 크기(음수)로 정규화하고 전체 actual 결과·단일 `-size` 조회·스칼라 문맥 arrayref 반환을 정렬했다. 설정된 음수 pixel size는 그대로, 양수 point size는 `tk scaling` 기반 `-int(size*scaling+0.5)`로 변환하며 기본/픽셀/포인트/패밀리 전용 폰트를 검증했다. `metrics` 스칼라 문맥 arrayref 반환, `configure` 옵션 쌍 호출 undef 반환, `Clone`의 실제 pixel size 상속·override를 Tk 8.4에 맞췄다. 회귀 `t/stage59-compat.t` 142건 추가.
- FontChooser Tk 8.6 옵션·콜백·수명 패리티 보강: `Tk86::FontChooser`가 `-parent`·`-title`·`-font`·`-command`·`-visible` 옵션과 목록/스칼라 configure 반환을 유지하고, CODE·ARRAY·객체·`Tk86::Callback` 콜백을 Tcl 명령명 없이 선택 글꼴 스펙과 추가 인자로 호출하도록 정렬했다. 콜백 교체·실패·외부 교체·파괴 시 Perl 콜백 토큰을 정리하고, 비루트 부모 경로의 `show`/`hide`·부모 파괴 후 hide·reparent 후 hide·destroy 후 메서드 차단을 검증했다. Tk 8.6.0의 `tclParseConfigSpec` 기본값 초기화 문제를 옵션 스냅샷·복원과 병합으로 보완해 8.6.18과 동일한 옵션 보존·롤백을 제공한다. 회귀 `t/stage60-compat.t` 133건 추가.
- DialogWrapper·FDialog Tk 8.4 재사용·popover 계약 패리티 보강: `Tk86::DialogWrapper`가 `-parent`를 `-popover`로 변환하고 부모 toplevel의 `$kind` 슬롯에 대화상자를 캐시해 같은 kind 호출 시 기존 객체를 `configure`한 뒤 `Show`하도록 정렬했다. `FDialog`·`FBox::FDialog`·`FileSelect::FDialog`·`ColorDialog`·`DirDialog`가 공통 경로를 사용하고, `FileSelect::FDialog`의 Save `-create`/`-verify` 조정과 목록 컨텍스트 반환을 유지한다. `DirTreeDialog`처럼 Show가 객체를 파괴하는 경우 캐시를 제거하고 다음 호출에서 재생성하며, created parent는 Show 후 정리한다. 회귀 `t/stage61-compat.t` 90건 추가 및 `t/fileselect.t` 캐시 키 기반 콜백/정리로 갱신.
- X11Font Tk 8.4 계약 패리티 보강: `Tk86::X11Font` 생성자에서 14필드 XLFD 파싱과 `0`/빈 필드의 `*` 정규화, 부분 XLFD 패턴의 XListFonts 필드 해석을 구현하고 `Name`을 스칼라 1건·리스트 최대 개수(XListFonts) 문맥으로 정렬했다. `elem`과 필드 accessor가 이전 값을 반환하고 `Name` 슬롯 존재 시 필드 조회·변경을 차단하도록 했으며, `Clone`은 `Name` 슬롯을 보존·무시하고 필드 객체의 override 누락 값·홀수 인자를 오류 처리한다. `ascent`/`descent`는 해석된 스칼라 `Name` 기반 font metrics를 사용한다. 회귀 `t/stage62-compat.t` 109건 추가.
- Trace Tk 8.4 콜백·`traceVinfo`·반환 계약 패리티 보강: `traceVariable`이 CODE/ARRAY 콜백을 정규화하고 Tk 8.4식 `[ $variable, { -fetch, -store, -destroy } ]` 반환 뷰를 유지하도록 했으며, 다중 trace callback이 이전 결과가 아닌 원본 값을 역순으로 받고 가장 오래된 콜백의 반환 값이 최종 값이 되도록 `Variable::_run_trace`를 정렬했다. read trace 반환 값은 스칼라·배열·해시 저장 값에 반영하고 Tcl 변수로 동기화하며, `traceVinfo`는 `-variable`·`-debug`·`-shadow`·`-value`/`-ptr`·`-fetch`·`-store`·`-destroy`·`-legible` 8키 구조를 제공한다. 전체 `traceVdelete`는 최종 write callback 결과를 undo callback에 전달하면서 원래 저장 값을 보존하고, 부분 삭제 확장과 반환 뷰 갱신을 유지한다. ProgressBar 내부 write trace가 값을 보존하도록 반환 값을 보강했다. 회귀 `t/stage63-compat.t` 65건 추가.
- Region Tk 8.4 접근자·configure·bbox·root 좌표 패리티 보강: `Tk86::Region`에서 단일 옵션 `configure`를 list 문맥 5필드 행·scalar arrayref로 반환하고, `bbox`는 list/scalar 반환을 문맥화하고 배열·다중 인자·공백 문자열(선행/후행 공백 포함) 좌표를 수용하도록 정렬했다. `rootbbox`도 scalar arrayref를 반환하며, `rootx`/`rooty`/`rootxy` 설정자를 추가하고 `X`/`Y`/`Width`/`Height` 별칭이 rootx/rooty·width/height에 연동되도록 했다. 회귀 `t/stage64-compat.t` 99건 추가.
- Wm Post·protocol·FullScreen·WmDeleteWindow Tk 8.4 계약 패리티 보강: `Wm::Post`가 Tk 8.4처럼 `positionfrom user`를 설정하고 좌표를 정수화하며, `FullScreen`은 화면 크기 설정 후 `Post(0,0)`·update·over 비트 2 보정으로 origin/size/override를 정렬했다. `protocol`은 CODE·ARRAY·`Tk86::Callback`을 Tcl callback으로 변환하고 getter에서 외부 Tcl protocol 교체를 감지해 stale 토큰을 정리하며 raw Tcl script를 반환한다. `WmDeleteWindow`는 protocol callback을 인자 없이 호출하고 raw Tcl script를 실행하며 protocol이 없을 때만 창을 파괴하도록 정렬했다. Toplevel protocol을 Wm 공통 구현에 위임했다. 회귀 `t/stage65-compat.t` 57건 추가.
- Clipboard·Pretty·Stats Tk 8.4 지원 계층 패리티 보강: `Tk86::Pretty`가 Tk 8.4처럼 스칼라 숫자·식별자 판별과 작은따옴표 인용, 다중 인자 `pretty_list`, 배열·해시·스칼라 참조·blessed 배열/해시 컨테이너 `bless(...)` 출력, `PrintArgs` 호출자 이름·인자 포맷을 정렬했다. `Tk86::Stats`는 `dt/du/ds/t/u/s` CPU 시간 통계 행과 레이블·`import` 출력을 Tk 8.4 형식으로 맞췄다. Widget `clipboardPaste`는 빈 CLIPBOARD처럼 조회·삽입이 실패하는 경우 예외 없이 무시해 기존 내용을 보존하고, Clipboard `clipboardSet`·`clipboardCopy`·`clipboardCut`의 반환형과 선택 없음 동작을 검증했다. 회귀 `t/stage66-compat.t` 51건 추가.
- ttk theme/style/layout·widget state·Entry/Combobox/Spinbox·Treeview/Notebook/Panedwindow/Scale 계약 패리티 보강: `Tk86::Ttk`의 `themes` 패턴 조회와 `themeCreate` `-parent`/`-settings` 옵션, `Style::lookup` 기본값·상태 처리, `Style::layoutTree`의 중첩 `-children` 및 다중 요소 트리 파싱, style `configure`/`map` 홀수 인자 오류, 직접 `Style` 생성 시 ttk 로드, 전역 `layout` 문맥 반환을 정렬했다. `Ttk::Widget` `state` 목록 문맥 반환과 `instate` script 결과·CODE callback 토큰 정리, `identify`를 보강했다. `Ttk::Entry`에 `get`·`insert`·`delete`·`index`·`icursor`·`bbox`·`selection`·`validate`·`xview`를 추가해 `Combobox`·`Spinbox`가 상속하도록 하고, `Scale::get` 좌표 인자, `Treeview` `children` 설정자·`set`/`tag`/`selection`/`xview`/`yview` 반환과 다중 항목 처리, `Panedwindow::sashpos`를 정렬했다. 회귀 `t/stage67-compat.t` 187건 추가.
- Canvas·Text Tk 8.4 alias·조회 반환·스크롤 설정자 패리티 보강: `Tk86::Text`의 일반 `tag`/`mark`/`image`/`window`/`peer` 조회에서 `names`/`ranges`/`nextrange`/`prevrange`/`configure`/`bind` 목록 결과를 list/arrayref 문맥과 빈 결과 undef/empty로 정규화하고 `xview`/`yview` 설정자 호출이 빈 문자열을 반환하도록 정렬했다. `Tk86::Canvas`에 Tk 8.4 alias `CanvasBind`(Widget bind 위임)·`CanvasFocus`를 추가하고 CanvasBind callback 등록·조회·해제 토큰 정리를 검증했다. 회귀 `t/stage68-compat.t` 71건 추가.
- Tk86::Tk appname 동기화·Tk86::After 수명·콜백 계약 패리티 보강: `Tk86::Tk::appname` setter가 Tcl `tk appname`을 갱신하고 getter가 현재 Tcl application name을 읽어 외부 변경까지 동기화하도록 정렬했다. `Tk86::After`는 위젯 `_destroyed`/`Exists` 확인으로 파괴 후 `time`/`submit` 재예약을 차단하고, 배열 콜백의 object-method·method-object·위젯 method와 `Tk86::Callback` 객체를 `Tk86::_after_callback` 규약으로 처리하며, `Tk86::Widget::repeat`가 배열·`Callback` form을 그대로 After에 전달하도록 정리했다. 회귀 `t/stage69-compat.t` 50건 추가.
- 123단계 Tk86::Compound 복합 이미지 호환 계층 추가: `Tk86::Compound`($VERSION 4.004)를 Tk86::Image 파생 photo 기반 복합 이미지로 구현해 Widget `Compound` 팩토리와 Image types/imageTypes `Compound` 노출을 추가하고, configure 12개 5필드 row(background/bd/bg/borderwidth/fg/font/foreground/padx/pady/relief/showbackground/window)와 색상·픽셀·relief·불리언·font·window 검증·`-window` 변경 오류를 정렬, Line/Text/Space/Bitmap/Image/add·자동 line·Tk 8.4 font/pixel/bitmap/image 기반 geometry·XBM builtin/file bitmap 차원·background/image/bitmap 렌더링·위젯 `-image` 연동·삭제 수명을 구현하고, 회귀 t/stage123-compat.t 118건 추가
- 122단계 JPEG·PNG 로더 호환 모듈 추가: `Tk86::JPEG`($VERSION 4.003·$XS_VERSION=Tk86 버전)와 `Tk86::PNG`($VERSION 4.004)를 DynaLoader ISA·Tk86::Image/Photo 로드 계약으로 추가해 기존 `use Tk::JPEG`/`use Tk::PNG` 코드를 수용하고, `Tk86::Photo`의 JPEG/PNG 파일·raw/base64 data·write/read·alpha/format 목록과 GIF/PPM 동작이 유지됨을 검증, 회귀 t/stage122-compat.t 47건 추가
- 121단계 Text 검색 순환·치환 상태 계약 패리티: `Text::FindNext`가 Tk 8.4처럼 forward/backward 검색에서 문서 끝/처음에 도달하면 자동 순환하고 `current` mark를 갱신하며 insert 위치가 이전과 같으면 0을 반환하도록 정렬, `FindAndReplaceAll`은 비순환 내부 검색으로 치환 결과에 검색어가 포함되어도 무한 반복하지 않도록 보강, `ReplaceSelectionsWith`는 임시 `mark_sel_*` 기반 다중 선택 치환과 마지막 치환 끝으로 insert 이동·임시 mark 정리를 수행, 회귀 t/stage121-compat.t 74건 추가
- 120단계 누락 Tk 코어 호환 모듈 Event·InputO 추가: `Tk86::Event`가 Tk 8.4 Event 모듈처럼 DONT_WAIT/WINDOW_EVENTS/FILE_EVENTS/TIMER_EVENTS/IDLE_EVENTS/ALL_EVENTS 상수와 $XS_VERSION을 export하고 `Tk86::Event::IO`를 로드하며, `Tk86::InputO`가 Tix InputOnly 위젯 호환 계층으로 `-cursor`/`-height`/`-width` 전용 configure 5필드 row(DB/class/default)와 접두어 옵션·픽셀 변환·GeometryRequest·생성자/옵션 오류를 제공하고 Widget `InputO` 팩토리를 추가, 회귀 t/stage120-compat.t 77건 추가
- 119단계 Tix Mwm 확장 호환 계층 추가: `Tk86::Mwm`에 Tk 8.4 Motif 창관리자 확장 계약(mwm/mwmDecorations `_MOTIF_WM_HINTS` 32비트 decoration 플래그·`-all`/옵션 접두어·함수/입력모드 필드 보존, mwmIsmwmrunning 루트 `_MOTIF_WM_INFO`, mwmProtocol add/activate/deactivate/delete·`_MOTIF_WM_MESSAGES` ATOM 목록·`_MOTIF_WM_MENU` 메뉴 property, mwmTransientfor `WM_TRANSIENT_FOR` XA_WINDOW, 비-toplevel 오류)을 구현하고 Widget/Toplevel 공개 메서드와 Tk86::Tk 위임을 연결, 회귀 t/stage119-compat.t 101건 추가
- 118단계 ErrorDialog 오류 대화상자 공개 계약 패리티: `ErrorDialog` import 옵션(-buttons/-bitmap)으로 이후 생성되는 오류 대화상자 버튼·비트맵을 사용자화하고 기본값 복원을 지원, 스택 추적 `text` subwidget을 Scrolled 래퍼가 아닌 직접 `ROText`로 광고하고 전용 vertical `Scrollbar`를 구성, 내부 Dialog 제목을 Tk 8.4식 `Error in <appname>`으로 맞추고 ShowError가 grabCurrent 위젯 Unbusy·MainWindow deiconify를 Show 전에 수행하며 `ltb` mark 설정·`yview('ltb')`·traceback 초기 개행을 정렬, 회귀 t/stage118-compat.t 39건 추가
- 117단계 나머지 Tk 빌드 모듈 MakeDepend·MMutil 호환 추가: `Tk86::MakeDepend`에 C include/전처리 조건 의존성 스캔(scan_file/command_line/do_if/expression/parse_gcc_inc_search_list)과 `Tk86::MMutil`에 ExtUtils::MakeMaker 확장 helper(arch_prune/mTk_postamble/mTk_CHO/relpath/abspath/findINC/const_config/constants/cflags/c_o/xs_o/manifypods/TkExtMakefile/import)를 Tk86 이름공간으로 이식하고 기존 Tk 배포판 모듈 목록을 완성, 회귀 t/stage117-compat.t 24건 추가
- 116단계 Canvas PostScript 인코딩 glyph 테이블 계약 패리티: Tk 8.4 Canvas의 1051개 `%psglyphs` Unicode→PostScript glyph 이름 테이블을 `Tk86::Canvas::Postscript`로 이식하고 `glyph` 조회 helper 추가, `Canvas::CreatePostscriptEncoding`이 encoding decode 결과를 glyph 테이블로 매핑해 ASCII·Latin-1·Greek·Euro·FB4B 및 decode undef/빈 문자열/예외 fallback을 처리하도록 정렬, 클래스/캔버스 인스턴스 인자 형태·DummyEncode·custom encoding 계약 검증, 회귀 t/stage116-compat.t 53건 추가
- 115단계 Tk 빌드 호환 모듈 Config·MMtry·install 및 MainWindow CmdLine CreateArgs 통합: `Tk86::Config`가 Tk 8.4 빌드 config 변수($VERSION/$inc/$define/$xlib/$xinc/$gccopt/$win_arch='x')를 export, `Tk86::MMtry`가 `try_compile`/`try_run` C 컴파일·실행 검사 제공, `Tk86::install`이 `installbin` shebang 재작성·0555 실행 권한 설정, `Tk86::MainWindow::new`가 CmdLine 로드 시 `CmdLine->CreateArgs` 기본값(-name/-class/-title)을 생성자 인자에 병합하되 명시 인자가 우선하도록 정렬하고 격리 자식 프로세스 통합 검증, 회귀 t/stage115-compat.t 30건 추가
- 114단계 누락 Tk 호환 모듈 English·CmdLine·LabRadio 추가: `Tk86::English`에 Tk 8.4 261개 상수 export와 모든 상수 lowercase 반환을 이식, `Tk86::LabRadio`가 `LabRadiobutton`을 로드하는 호환 shim 제공, `Tk86::CmdLine`에 standard X11 옵션 파싱(-name/-title/-geometry/-bg/-fg/-font/-iconposition/-xrm/-iconic/-motif/-synchronous 및 aliases), GetArguments/cget/CreateArgs/process/SetResources/LoadResources/apply_to를 구현하고 MainWindow apply_command_line이 CmdLine 로드 시 `Tk86::CmdLine::apply_current`로 위임하도록 정렬, 회귀 t/stage114-compat.t 60건 추가
- 113단계 Frame Default·ConfigDelegate 공개 계약 패리티: `Default`가 `Delegates(DEFAULT=>$widget)`를 등록해 임의 위젯 메서드(insert/get/delete/icursor/index 등)를 기본 위젯으로 위임하고, `-width`/`-state`/`-xscrollcommand` 등 기본 위젯 옵션의 cget·configure·configure row/all row를 위임하면서 Frame 로컬 background/foreground/label/scrollbars 옵션을 유지, `selection`은 기본 위젯의 selection 메서드로 위임해 void 반환 정렬, `ConfigDelegate`는 Tk86::Configure를 로드하고 undef를 반환하며 비-Derived Frame에서도 직접 위임 옵션 조회·설정·row·all row·skip 옵션을 지원하도록 정렬하고 회귀 t/stage113-compat.t 79건 추가
- 112단계 Panedwindow 공개 mouse binding·sash/proxy 메서드 계약 패리티: Tk 8.4 `ClassInit`의 `<Button-1>/<Button-2>` MarkSash, `<B1-Motion>/<B2-Motion>` DragSash, `<ButtonRelease-1>/<ButtonRelease-2>` ReleaseSash, `<Motion>` Motion, `<Leave>` Leave 클래스 바인딩을 설치하고 생성자에서 ClassInit 호출, MarkSash/DragSash/ReleaseSash/Motion/Cursor/Leave void 반환, add/forget/proxy/sash void setter 반환과 panes/proxy/sash coord/identify list/scalar arrayref·빈 panes undef/empty 계약을 정렬하고 회귀 t/stage112-compat.t 79건 추가
- 111단계 Image·Photo·Bitmap·Pixmap 공개 메서드·XPM 파싱 계약 패리티: `Image->types` list/scalar arrayref와 `Photo::formats` list/scalar arrayref, `Image->new_existing` live wrapper 캐시 재사용·파괴 후 교체, Pixmap `type` 'pixmap' 반환, XPM 고정폭 key(공백·다중 문자 key 포함) 파싱·`None` 투명 픽셀 mask 적용·`#RGB`/`#RRGGBB`/`rgb:` 색상 파싱과 오류 검증을 정렬하고 회귀 t/stage111-compat.t 121건 추가
- 110단계 Canvas 공개 메서드·아이템 옵션 계약 패리티: Canvas `focus`를 아이템 focus 조회·설정자로 정렬하고 HList·TixGrid 내부 키보드 focus는 `CanvasFocus`로 분리, `type` 빈 결과 undef/empty 목록, `get_corners` 빈 scrollregion 0 반환, 표준·grid·group `itemcget`의 `-tags`/`-dash`/`-offset`/`-outlineoffset`/`-members`/`-state` list/scalar 문맥·빈 값 계약, `itemconfigure` row DB/class/default undef와 목록 옵션 current arrayref 정렬을 검증하고 회귀 t/stage110-compat.t 115건 추가
- 109단계 Reindex·ReindexedText·ReindexedROText 공개 콜백·인덱스 계약 패리티: `Reindex` import/_reindexbase·_tk86_reindexbase/_callbase 기반 클래스 위임과 `--` 옵션 종결·to_index/from_index 변환, ReindexedText/ReindexedROText CODE·배열·객체 메서드·Callback·위젯 메서드 문자열 콜백의 widget 미주입 인자 전달, 명시적 undef 콜백 비활성화·재설정, 기본 인덱스 변환과 Tk 8.4 native search/tagNextrange 결과 유지, RO Copy-only clipEvents를 검증하고 회귀 t/stage109-compat.t 86건 추가
- 108단계 Ttk 위젯·Style 공개 메서드 반환·조회 계약 패리티: `Ttk` theme/themeNames/setTheme, Button/Checkbutton/Radiobutton invoke·identify·state, Label 옵션 정규화·configure row, Entry/Combobox/Spinbox/Scale/Progressbar get/set/insert/delete/current/values/coords/value/step/start/stop 반환, Notebook add/insert/select/tab/index/enable/disable/hide/show/forget, Panedwindow add/insert/pane/panes/sashpos/forget, Treeview children/item/column/heading/set/get/bbox/move/parent/next/prev/focus/see/exists/index/selection/tag/xview/yview, Ttk::Style configure/map/lookup/layout/layoutTree 계약을 검증하고 Tcl 8.6.0 Progressbar start 반환 차이를 수용했다. 회귀 t/stage108-compat.t 144건 추가
- 107단계 Tk86::Text::Tag·XEvent·Ev 보조 객체 공개 계약 패리티: `Tk86::XEvent::as_string`이 해석된 W 위젯을 `PathName` 문자열로 반환하도록 수정하고, `Tk86::Text::Tag::bind`가 `Text::tagBind`에 위임해 원래 callback 반환·callback 수명 추적을 유지하도록 정렬했다. Ev format/callback kind·name/format/parts/as_string·생성 오류, XEvent fields/Info/xy/@/%x/W 위젯·미존재 field undef·AUTOLOAD/DESTROY·생성 오류, Text::Tag name/widget/overload/cget/configure/add/_apply/bind/clear/생성자/Tag 캐시/Tags/Tag 이름 오류 계약을 검증하고 회귀 t/stage107-compat.t 92건 추가
- 106단계 Tk86::Derived 공개 위젯 계층 계약 패리티: `Component`가 `-Name` 미지정 시 이름 첫 글자를 소문자로 만들고 name undef를 허용하며 `Subwidget`이 여러 이름 조회·무인자 scalar 첫 advertised 위젯·list 전체 목록을 반환하도록 정렬했다. `ConfigSpecs` setter가 spec hashref를 반환하고 `ConfigAlias`가 unknown/홀수 인자를 오류 처리하며 성공 시 undef를 반환하도록 정렬했다. `ConfigDefault` alias 사전 처리를 실제 args 키 기준으로 수정해 scalar alias 기본값 undef가 빈 foreground 색상으로 전파되던 Tcl 8.6.0 문제를 해결했다. Advertise/Delegate/DelegateFor/Subconfigure/Configured/ConfigChanged/Callback/destroy 정리 계약을 검증하고 회귀 t/stage106-compat.t 56건 추가
- 105단계 Tk86::Variable 공개 생명주기·조회·trace 계약 패리티: `Tk86::Variable`의 new/`Lookup`/`Name`/`Ref`/`Get`/`Set`/`Sync`/`Acquire`/`Release`/`Detach`/`ResetAll` 계약을 검증하고 scalar `Set`이 write trace 적용 후 실제 저장값을 반환하도록 수정했다. `AddTrace`/`RemoveTrace` self 반환·invalid operation 오류·`TraceInfo` list/scalar 조회·read/write/unset trace와 Detach/Release 수명, `ListVariable`·`HashVariable` Get/Set copy·Detach·Sync·odd key/value 오류·`ResetAll` 다중 변수 정리를 검증하고 회귀 t/stage105-compat.t 89건 추가
- 104단계 Tk86::Configure·Submethods·WidgetOptions 보조 계층 공개 계약 패리티: `Tk86::Configure`의 기본/fixed option alias에서 `new`·`cget`·`configure` option key 처리·scalar/list 조회 반환·대상 오류 전파·scalar/hash tie FETCH/STORE 계약을 검증했다. `Tk86::Submethods` import/Direct가 접미사 기반 메서드와 지정 메서드명을 생성하고 기존 custom 메서드를 보존하도록 검증했다. `Tk86::WidgetOptions`는 register 반환·옵션명 dash 검증·상속 순회·중복 제거·`registered` 조회를 검증하고 다중 상속 공통 base 재방문을 막는 visited-class 가드를 추가했다. 회귀 t/stage104-compat.t 57건 추가
- 103단계 Tk86::Event::IO 공개 메서드 반환·수명 계약 패리티: `Tk86::Event::IO`에 Tk 8.4 호환 `handle`·`unwatch`를 추가하고 `PrintArgs`가 print 성공값을 반환하도록 정렬했다. `CLOSE` 후 `FILENO` -1·`EOF` true, `FindByFd(undef)`·`_forget`의 undef 키 안전 처리를 보강했다. TIEHANDLE/`handle`/`unwatch`/`FILENO`/`EOF`/`CLOSE` 수명, READ/READLINE/GETC/BINMODE/SEEK/TELL/STAT, PRINT/PRINTF/WRITE 반환, handler/fileevent query·set·clear·Callback dispatch, `wait`/`is_readable`/`is_writable`/`has_exception`/`FindByFd`/`ResetAll` 계약을 검증하고 회귀 t/stage103-compat.t 87건 추가
- 102단계 Tk86::MainWindow·Toplevel 공개 편의 API 반환·조회 계약 패리티: MainWindow `command` setter는 undef·getter는 arrayref를 반환하고 `CmdLine`이 같은 command 배열을 공유하며 `apply_command_line`은 undef를 반환하면서 초기 command를 `$0,@ARGV`로 채운다. `InitBindings`·`WMSaveYourself`는 undef를 반환하고 WMSaveYourself가 기존 geometry/iconposition/iconic 값을 정리해 현재 geometry를 기록하도록 검증했으며, `Existing`은 scalar 문맥 live count·list 문맥 live MainWindow 목록을 반환한다. Toplevel `menu`/`Menubar`가 Menu를 반환·재사용하고 configure 인자를 전달하며, `Icon`은 icon Toplevel을 반환·재사용하고 label을 갱신하며 `safeGrab`/`safeGrabRelease`는 toplevel을 반환한다. `FG_Create`/`FG_BindIn`/`FG_BindOut`/`FG_In`/`FG_Out`/`FG_Destroy`가 toplevel을 반환하고 FocusIn/Out callback·중복/무시 detail·focus group 누락 오류를 검증하며 회귀 t/stage102-compat.t 68건 추가
- 101단계 Tk86::Wm 공개 조회·반환과 protocol·command 계약 패리티: `wm protocol` 무인자 조회가 등록 protocol이 없을 때 undef/빈 목록을, 있을 때 arrayref/목록을 반환하고 raw Tcl script getter는 `Tk86::Callback`으로 감싸 문자열화 시 script를 반환하도록 정렬했다. `wm command` 조회는 arrayref 대신 raw script 문자열 또는 undef를 반환하고, `wm stackorder`는 withdrawn/빈 결과에 undef/빈 목록을 반환하며 `wm transient` 조회는 master 위젯 객체를 반환한다. geometry/aspect/wmGrid/resizable/minsize/maxsize/positionfrom/sizefrom/focusmodel/title/iconname/iconposition/overrideredirect/client/colormapwindows/attributes/icon*/group과 MainWindow·Toplevel wm delegate·wmManage/wmForget/wmIconphoto 반환 계약을 검증하고 회귀 t/stage101-compat.t 150건 추가
- 100단계 Tk86::Tk·Tk86 공개 유틸리티 반환·조회 계약 패리티: `Tk86::Tk`와 Widget의 `optionAdd`/`optionClear`/`optionReadfile`이 undef를 반환하고, `optionGet`·Widget `option('get', ...)`이 없는 자원에 undef를 반환하며 Widget `option get`은 창 경로를 자동 삽입하고 비-get `option` 호출도 undef를 반환하도록 정렬했다. `Tk86::getEncoding`에 Tk 8.4 `%font_encoding` 매핑(jis0208/jis0212/ksc5601/gb2312/unicode)을 적용하고 접미사 fallback·X11ControlChars DummyEncode를 유지했다. `Tk86::catch`는 사용자 `SIG{__DIE__}`를 억제하고 `Exists`는 시그니처 오류 없이 함수/클래스 호출을 안전 처리하며 `Tk86::Tk::darken`은 Widget `Darken` 계산식과 일치한다. SplitString·TranslateFileName·findINC·NoOp·break·backtrace·die_with_trace·Selection·Receive·idletasks·updateWidgets·interps·ImageNames/ImageTypes와 Tk 클래스 scaling/appname/inactive/useinputmethods/caret/fontchooser/clipboard 계약을 검증하고 회귀 t/stage100-compat.t 102건 추가
- 99단계 Tk86::IO 공개 수명·파이프·시그널 메서드 반환·조회 계약 패리티: `configure`가 빈 문자열을 반환하고 `command` scalar 미실행 시 undef·list 빈 목록·실행 후 argv/scalar arrayref를 반환하며 `kill`/`killpg`가 signal count를 반환하도록 정렬했다. `pending`·미지원 `cget` undef·`pid`·`close`, `exec` pid·`channel`/`channelCget`/`channelConfigure`, `wait` status·repeat wait·childcommand 1회·pid/channel/descriptor 정리, 줄 버퍼링·nonzero status·missing child 오류·no-linecommand exec 사전 거부 등 Tk86 안전 개선을 검증하고 회귀 t/stage99-compat.t 56건 추가
- 98단계 TextUndo 공개 스택·편집·파일 보조 메서드 반환·조회 계약 패리티: `PushUndo`/`PushRedo`/`AddOperation`이 stack size를 반환하고 `OperationMode(undef)` undef, `CheckForRedoShuffle`/`dump_array` undef를 반환하도록 정렬했다. `addGlobStart`/`GlobStart` count·`addGlobEnd` undef·`GlobEnd` count, `Insert`/`Delete`/`Replace`/`InsertKeypress`/`EmptyDocument` undef·lowercase `insert` 0·`delete` undef, `redo` `normal`, `Column_Copy_or_Cut` 빈 문자열·`clipboardColumnCut`/`clipboardColumnPaste` undef·`MarkSelectionsSavePositions` 0 반환 계약을 정렬했다. Tk86 `Load`/`IncludeFile` 0/1·`clipboardCut` 선택값·undo/redo 상태 복원 개선은 유지하고 회귀 t/stage98-compat.t 103건 추가
- 97단계 Text 파생 읽기전용·재인덱스 위젯 ROText·ReindexedText·ReindexedROText 공개 메서드 반환·조회 계약 패리티: ROText·ReindexedText·ReindexedROText `configure` setter가 빈 arrayref/list를 반환하고 ROText·ReindexedText 미지원 `cget`이 undef를 반환하도록 정렬했다. ReindexedText/ReindexedROText의 `-linestart`/`-toindexcmd`/`-fromindexcmd` setter 반환·조회 계약을 정렬하고 ReindexedROText가 ROText의 Copy-only `clipEvents`와 Replace 제거 Search 메뉴를 위임하도록 정리했다. TextList 상속 동작을 검증하고 회귀 t/stage97-compat.t 66건 추가
- 96단계 TextList 공개 메서드 반환·조회 계약 패리티: `configure` setter 빈 arrayref/list·미지원 `cget` undef, `SetList`/`insert` 0, `get` list 문맥 element 목록·scalar 문맥 element 수, `index` 무인자 undef·음수 clamp, `curselection` scalar count·list indices, `getSelected` scalar empty undef, `selectionClear` range 지원, `selectAll`/`unselectAll`/`deleteSelected`/`Cancel`/`SelectAll`/`Cntrl_backslash` undef/'' 반환, `clipboardCopy`/`clipboardCut` selected value 반환, `see`·문자/태그/mark setter undef, event helper 반환 계약을 정렬하고 기존 `get` 기대값을 list 문맥으로 갱신했다. 회귀 t/stage96-compat.t 107건 추가
- 95단계 Table 공개 메서드 반환·조회 계약 패리티: `Posn` list 문맥(row/column)·scalar 문맥 arrayref·미존재/undef widget undef, `Layout` undef, `QueueLayout` 누적 pending bits 반환, `_init` 0 및 compatibility 필드 초기화, `SlaveGeometryRequest` undef, `LostSlave` pending bits 반환, `see`의 visible/offscreen/widget/invalid 1/0/undef 반환 계약을 정렬했다. Tk86 `put`/`Create` widget 반환·lazy cell·`visibleCells`·x/yview 확장은 유지하고 회귀 t/stage95-compat.t 78건 추가
- 94단계 TextEdit 공개 GUI 콜백·화면 좌표·편집 보조 메서드 계약 패리티: 기본 GUI 콜백 목록을 undef로 정렬하고 `SetGUICallbacks`가 index 0, `SetGUICallbackIndex`가 설정 index, `CallNextGUICallback`이 증가한 index를 반환하도록 정렬했다. `schedule_next_callback`과 cancel·restart가 `Tk86::After` 객체를 반환·저장하며 콜백 없는 기본 상태의 안전 가드와 `GetScreenWindowCoordinates`의 yview fraction·`WINDOW_PLUS_AND_MINUS_VALUE` 기반 top/bottom line index 계산·bottom index 반환을 구현했다. `IndicesLookGood`·선택 줄 편집 helper 반환 계약을 검증하고 회귀 t/stage94-compat.t 92건 추가
- 93단계 Animation 공개 메서드 반환·조회·재생 계약 패리티: GIF 자동 프레임을 Tk 8.4처럼 `Tk86::Animation` 객체로 생성하고 `_next_image`의 `>` 경계·delta 0 fallback·`next_image_in_animation` 반환형을 정렬했다. `set_disposal_method` 입력값 보존 반환, `start_animation`/`resume_animation`/`pause_animation`의 `Tk86::After` 객체 반환·`_NextId_` 저장·기존 `_period_` 유지·truthy period 적용, `stop_animation` frame index 반환, `fast_forward` `_playing_` marker/toggle·timer 반환, `fast_reverse` alias를 정렬하고 repeat 타이머 통합과 stage57/animation 기대값을 갱신했다. 회귀 t/stage93-compat.t 112건 추가
- 92단계 메뉴 버튼 Menubutton·Optionmenu 공개 메서드 반환·조회 계약 패리티: Menubutton `configure` setter 빈 문자열(list 문맥 empty)·`AddItems` 0 반환·`Enter`/`Leave` 빈 문자열 반환·`menu`/`command`/`cascade`/`checkbutton`/`radiobutton`/`separator` Menu wrapper·entry query 계약 정렬, Optionmenu `configure` setter 빈 arrayref·미지원 `cget` undef·`addOptions` 빈 arrayref·`options` getter/setter·`setOption` value 계약 정렬. highlevel86 `inactive` 쿼리 테스트의 ms 경계 타이밍 플레이크를 허용 오차로 안정화했다. 회귀 t/stage92-compat.t 44건 추가
- 91단계 핵심 버튼·메시지 Button·Checkbutton·Radiobutton·Label·Message 공개 메서드 반환·조회 계약 패리티: 공통 `Tk86::CoreWidget`의 `configure` setter가 빈 문자열(list 문맥 empty)을 반환하도록 정렬하고, Button/Checkbutton/Radiobutton `invoke`/`Invoke`가 command callback 반환을 전파하고 무명령 빈 결과를 undef로 정규화하도록 정렬, Button `flash`/`select`/`deselect`/`toggle`과 Checkbutton `select`/`deselect`/`toggle`의 void undef 반환, Label/Message `configure` setter 빈 문자열·cget 계약을 정렬했다. 회귀 t/stage91-compat.t 47건 추가
- 90단계 이미지·사진 Image·Photo·Bitmap 공개 메서드 반환·조회 계약 패리티: Image/Photo `configure` setter 빈 문자열(list 문맥 empty)·`cget`/diagnostic·`get` 계약 정렬, Photo `put`/`read`/`copy`/`blank`/`redither`/`transparency` set void undef·`transparency get` 값 반환·`write` 빈 문자열 반환을 정렬(PNG/JPEG/GIF/PPM 확장·`Pixmap`/`TixPixmap` 유지), Bitmap `configure` setter 빈 문자열·`-foreground` 계약 정렬. stage77 `inactive` 쿼리 테스트의 ms 경계 타이밍 플레이크를 허용 오차로 안정화했다. 회귀 t/stage90-compat.t 44건 추가
- 89단계 파일 선택 대화상자 FileSelect·FBox 공개 메서드 반환·조회 계약 패리티: FileSelect `configure` setter 빈 arrayref(list 문맥 empty)·미지원 `cget` undef·`defaultextension` setter filter 패턴 반환·`validateDir` 빈 arrayref·`validateFile` 누락 파일 0/create 경로 Accept 반환·`Cancel` 1·`filter`/`regexp`/`directory`/`reread` 계약 정렬(Tk86 `Selected`/Subwidget 확장 유지), FBox `TclFileJoin`/`TclFileSplit`/`JoinFile`/`ResolveFile`/`GetFileTypes`, FileSelect `translate`/`glob_to_re` static helper 계약을 회귀 고정. 회귀 t/stage89-compat.t 41건 추가
- 88단계 색상 선택·편집·대화상자 ColorSelect·ColorDialog·ColorEditor 공개 메서드 반환·조회 계약 패리티: ColorSelect `configure` setter 빈 arrayref(list 문맥 empty)·미지원 `cget` undef·`scale_changed` 무인자/유인자 빈 문자열 반환·`Hex`/`rgb`/`set_scales`/`color_space` 계약 정렬(Tk86 단축 hex 표기·잘못된 색 오류·보정 HSV 변환 확장 유지), ColorDialog `configure` setter 빈 arrayref·미지원 `cget` undef·`Accept`/`Cancel` 1 반환·`color`/`color_space` accessor·cget 계약 정렬, ColorEditor `configure` setter 빈 arrayref·미지원 `cget` undef·`set_title` 빈 문자열·`delete_widgets` 빈 arrayref·menu/widget helper·color accessor 계약 정렬. 회귀 t/stage88-compat.t 62건 추가
- 87단계 복합 스크롤·조정·아이콘 위젯 Scrolled·AddScrollbars·Adjuster·IconList 공개 메서드 반환·조회 계약 패리티: Scrolled `configure` setter 빈 arrayref(list 문맥 empty)·미지원 `cget` undef·scrollbars getter/setter·subwidget query 계약 정렬, AddScrollbars가 스크롤 대상에 `ConfigSpecs` hashref를 반환하고 비스크롤 대상에 0을 반환하도록 정렬, Adjuster `configure` setter 빈 arrayref·미지원 `cget` undef, `packed`/`gridded`/`packAfter`/`packAdjust` Adjuster 반환, `side`/`vert`/`slave` 계약, `SizeChange` 빈 문자열·`Mapped`/`slave_expand_off` 0·`Restore`/`packForget`/`delta_*` undef 정렬, IconList `configure` setter 빈 arrayref·미지원 `cget` undef·`browsecmd` setter/getter, `Add` 빈 문자열, `Get`/`Index`/`Selection`/`Curselection`/`See`/`DeleteAll`, `Invoke` command callback 반환 전파(무콜백 undef)를 정렬했다. 기존 adjuster/stage34 테스트 기대값을 갱신하고 회귀 t/stage87-compat.t 73건 추가
- 86단계 Tixish LabEntry·LabRadiobutton·Dialog·MsgBox·ErrorDialog 공개 메서드 반환·조회 계약 패리티: LabEntry `configure` setter 빈 arrayref(list 문맥 empty)·미지원 `cget` undef, label/labelPack/Entry 위임·label setter/getter 계약 정렬, LabRadiobutton `configure` setter 빈 arrayref·미지원 `cget` undef·radiobuttons/variable/value/buttons 조회 계약 정렬, Dialog message/icon 전용 `configure` setter 빈 arrayref·list 문맥 empty·미지원 `cget` undef·title/text/bitmap row와 message/bitmap subwidget 계약 정렬, MsgBox `configure` setter 빈 arrayref·미지원 `cget` undef·message/detail/title/type/row 조회 계약 정렬, ErrorDialog `configure` setter 빈 arrayref·미지원 `cget` undef·`cleanupcode` undef 해제·appendtraceback/title 조회 계약 정렬. 회귀 t/stage86-compat.t 76건 추가
- 85단계 복합 위젯 Pane·Tiler·ProgressBar·Table 공개 메서드 반환·조회 계약 패리티와 Tiler Configure 재진입 행업 수정: Tiler `Configure` 이벤트가 `QueueLayout`→즉시 `Layout`→`grid rowconfigure/columnconfigure` 재구성으로 무한 반복되며 `update`가 멈추던 문제를 idle 예약 기반 `QueueLayout`과 row/column weight 변경 감지로 수정했다. Tiler `configure` setter 빈 arrayref·미지원 `cget` undef, `QueueLayout` pending bit 반환, `Manage`/`moveto`/`scroll`/`LostSlave` pending bit 반환, `FocusIn` 1, `change_size` undef, `Configure` 업데이트 안정화와 기존 rows/columns/yscroll 확장을 검증했다. Pane `configure` setter 빈 arrayref·미지원 `cget` undef, `xview`/`yview` list 문맥 numeric 2값·scalar 마지막 fraction·setter undef, `Layout` undef, `QueueLayout` pending bit 반환·중복 호출 누적, `Manage` 3·`SlaveGeometryRequest` 1·`LostSlave` undef를 정렬했다. ProgressBar `configure` setter 빈 arrayref·미지원 `cget` undef, `ConfigChanged` 빈 문자열, `Destroyed` 빈 arrayref, `variable` Tk 8.4 계약(기존 variable 값 반환·새 variable에 복사, 기존 variable 없을 때 undef)을 정렬했다. Table `configure` setter 빈 arrayref·미지원 `cget` undef·`clear` 1 반환을 정렬하고 lazy 셀·`Create`/`put`/`totalRows` 확장은 유지했다. 기존 pane-autohide/progressbar/tiler/stage28 테스트 기대값을 갱신하고 회귀 t/stage85-compat.t 85건 추가
- 84단계 Tixish NBFrame·NoteBook·LabFrame·DialogBox 공개 메서드 반환·조회 계약 패리티 보강: NBFrame `configure` setter undef, `pagecget`/`pageconfigure` 8개 탭 옵션 Tk 8.4 row·기본값(anchor `c`/`center`·bitmap undef·image `''`·justify `center`·label `undef`·state `normal`·underline `-1`·wraplength 0)·setter undef·option 오류, `info` `pages`/`active`/`focus`/`focusnext`/`focusprev`, `focus`/`activate`/`move` undef, `geometryinfo` width/height list_result, disabled 탭 `identify` 제외·삭제 active/focus 정리, NoteBook `configure` setter 빈 arrayref·`add` 자동 raise 제거(초기 `raised` undef), `pagecget` 탭 옵션 기본값·`createcmd`/`raisecmd` `Tk86::Callback` 래핑, `pageconfigure` Tk 8.4 noargs 0·single undef·setter undef, `page_widget` setter/삭제/무인자 문맥, `info`/`focus`/`activate`, `raise` callback 반환 전파·disabled 처리, `delete` 반환 `''`·누락 경고 1·active 삭제 시 다음 페이지 raise, LabFrame 기본 label subwidget 생성·`labelside` 직접 setter `pack`/`form` 반환과 configured getter 유지·잘못된 side 오류·`configure` setter 빈 arrayref·미지원 `cget` undef, DialogBox 기본 title/class `DialogBox`·title row default `DialogBox`·background `#d9d9d9`/row default undef·`configure` setter 빈 arrayref·`SelectButton`/`Exit` label 반환·`selected_button`/`default_button`/`cancel_button` 호환 필드·미지원 `cget` undef를 정렬했다. 기존 nbframe/notebook/widgets2/stage12/33 테스트 기대값을 갱신하고 회귀 t/stage84-compat.t 223건 추가
- 83단계 Tixish ItemStyle·FloatEntry·Balloon·BrowseEntry 공개 메서드 반환·조회 계약 패리티 보강: ItemStyle `configure` setter undef, FloatEntry `value` setter undef·`invoke` callback 반환 전파·`post`/`unpost` undef·`configure` setter 빈 arrayref·unpost 후 manager undef, Balloon `configure` setter 빈 arrayref·`attach` 1·`detach` 제거된 client hashref·`GetOption` 미지원 옵션 undef·`Subclient` setter 값/무인자 getter undef·clear·`SetStatus`/`ClearStatus`·`ButtonDown` 빈 문자열·`ButtonUp` 1·`Deactivate` undef·`Motion` 빈 문자열, BrowseEntry `choices` setter 현재 variable 값·getter list/arrayref 문맥·`insert`/`delete`/`shrinkwrap`/`space` undef·`limitheight`/`updateListWidth(long)`/`configure` setter 빈 arrayref·`updateListWidth(short)`/`state` setter/`ButtonHack` 빈 문자열·`Popdown`/`LbClose`/`LbCopySelection` 0·`BtnDown` 1/0·`LbChoose(x,y)` 좌표 계약과 index 확장 병행·popup `_BE_popped` 호환 필드·미지원 cget undef를 정렬했다. 기존 floatentry/browseentry/balloon-screen/stage9/25/45 테스트 기대값을 갱신하고 회귀 t/stage83-compat.t 164건 추가
- 82단계 HList·TList·TixGrid Tk 8.4 반환·조회 계약 패리티 보강: HList text DItem 기본 옵션 행(-itemtype/-style/-text/-underline)과 entry/item/header/indicator configure·cget/entrycget 옵션 검증, setter·생성·삭제·anchor·dragsite 반환 undef, itemDelete column 0 오류·header/indicator size list/arrayref·columnWidth setter undef·info size/dragsite 계약과 geometryinfo 4분할 반환을 정렬했다. TList insert option-pair/삽입 index 반환, text DItem entryconfigure 4행·default 빈 필드·setter undef, anchor/clear·dragsite/dropsite set/clear undef 및 info dragsite/dropsite 오류, selection get 제거·nearest(x,y) 시그니처·range delete 사이트 정리, entrycget state/default·unknown option 오류를 정렬했다. TixGrid entrycget/entryconfigure 기본 옵션·누락 셀/옵션 오류·setter undef, size raw setting 문자열/기본 char 값·setter undef·index 필수, nearest/index scalar arrayref, anchor/dragsite/dropsite set/clear undef·clear 후 [-1,-1], selection get 제거·info anchor 제거·format callback 전용·bdtype 좌표 필수·editApply/geometryinfo 계약을 정렬했다. 기존 hlist/tlist/tixgrid/stage11/12/21/72/list-dragdrop/tix-behavior/tixgrid-external 테스트 기대값을 갱신하고 회귀 t/stage82-compat.t 298건 추가
- 81단계 Tree·DirTree·Dirlist Tk 8.4 모드·인디케이터·정렬·콜백 계약 패리티 보강: Tree `setmode`/`autosetmode`를 Tk 8.4 의미(open=접힘·`+`, close=펼침·`-`, `setmode`는 indicator만 갱신)로 정렬하고 `getmode`를 indicator 상태에서 판정해 `_open`/`_close` 직접 호출과 동기화했다. `open`/`close`/`Activate`가 각각 opencmd/closecmd 후 반대 모드로 전환하며 사용자 callback의 show/hide 소유권을 보장하도록 수정하고, `add_pathimage` 반환값·경로 이미지 매핑(first=펼침, second=접힘)과 `LeftRight` 방향을 Tk 8.4에 맞췄다. DirTree·Dirlist 기본 이름 정렬을 코드포인트 `cmp` 순서로 맞추고 DirTree `dirnames` scalar count·`set_dir` target close indicator·`OpenCmd`/`CloseCmd` mode 유지와 openwait 지연을 정렬했다. 기존 tree.t·stage9·stage39·stage72·dirtree 기대값을 갱신하고 회귀 `t/stage81-compat.t` 103건 추가.
- 80단계 Listbox·Entry·Spinbox·Scale·Scrollbar·Canvas·Text 위젯 메서드 반환·조회 계약 패리티 보강: Widget `_dispatch_void` 헬퍼를 추가하고 Listbox `insert`/`delete`/`activate`/`see`/`scan`/`selection`·`itemconfigure` setter, Entry `insert`/`delete`/`icursor`/`scan`/`selection`·`xview` setter, Spinbox `identify`/`invoke`·`selectionElement`, Scale `set`·`identify`·동작 메서드, Scrollbar `set`/`activate`·`identify`·수치 인자 절단과 `delta`/`fraction` `%g` 형식, Canvas `coords` setter·`itemcget`/`itemconfigure` setter·`move`/`scale`/`addtag`/`dtag`/`dchars`/`insert`/`icursor`/`lower`/`raise`/`select`/`scan`/`xview`/`yview`/`delete`/`focusItem`, Text `insert`/`delete`/`see`/`scan`/`replace`/`mark`/`tag`/`edit`/`image`/`window`/`xview`/`yview` setter·action과 `itemcget`/`tagCget`/`search`/`mark` 빈 조회 undef 정규화를 Tk 8.4 계약에 맞췄다. 기존 stage68 xview/yview setter·stage11 identify·hlist xview 기대값을 갱신하고 회귀 `t/stage80-compat.t` 390건 추가.
- 79단계 Tk 공통 유틸리티·Widget 보조 메서드 계약 패리티 보강: `Tk86::lsearch`를 Tk 8.4처럼 arrayref-first 정확 비교로 수정하고 `getNextFocus`/`getPrevFocus` 내부 호출을 정렬했다. `splitList`/`SplitString`이 Tcl interpreter 초기화 전에도 quotes/braces/backslash를 파싱하는 pure-Perl fallback을 추가하고, `Tk86::interps`는 scalar arrayref·list 이름 목록을, `Time_So_Far`는 high-resolution 경과 시간을 반환하도록 정렬했다. Widget/Tk `send` 래퍼를 추가하고 `SetAmpText`·`AddBindTag`·`SetBindtags`·스크롤 클래스 바인딩 헬퍼·`AltKeyInDialog`·`Wm::SetBindtags` 반환을 `undef`로 정렬했다. 회귀 `t/stage79-compat.t` 51건 추가.
- 78단계 Widget winfo·갱신·After 객체·Wm 반환 계약 패리티 보강: `Tk86::Widget::winfo`의 `parent`/`toplevel`은 widget 객체를 반환하고 `cells`는 scalar 셀 수로 유지하며, `containing`/`Containing`은 widget 객체를 반환하도록 정렬했다(Panedwindow Cursor 포함). Widget·MainWindow·Toplevel `update`/`updateIdletasks`/`idletasks`는 `undef`를 반환하고 `Tk86::idletasks`도 `undef`, `Tk86::updateWidgets`는 widget 반환을 유지한다. Widget `after`/`afterIdle`은 `Tk86::After` 객체를 반환하고 `afterInfo`는 After 객체의 mode/time/callback과 무인자 목록/scalar 문맥을 Tk 8.4처럼 처리하며 `Receive` 별칭으로 send를 거부한다. `Tk86::Wm::wm`은 빈 Tcl 결과를 `undef`로 정규화하되 title/iconname의 빈 query 문자열은 보존하고, `protocol`/`command` 목록 조회와 `stackorder` arrayref, 미설정·해제 protocol getter `undef`, protocol setter `undef`/명시적 undef clear를 정렬했다. MainWindow·Toplevel의 title/geometry/wmAttributes/wmManage/wmForget/wmStackorder/wmIconphoto와 Toplevel WM `_dispatch`가 공통 wm 계약을 따르며 attributes 단일 옵션 조회는 scalar를 유지한다. 기존 widget/parity86/widget-api/p3 기대값을 Tk 8.4 계약으로 갱신하고 회귀 `t/stage78-compat.t` 137건 추가.
- Widget selection·clipboard·busy·bell·scaling/useinputmethods 공통 편의 계약 패리티 보강: `SelectionOwn`/`SelectionClear`/`SelectionHandle`이 Tk 8.4처럼 `-selection`/`-command`/`-type`/`-format` 옵션과 기존 위치 인자를 함께 수용하고 `undef`를 반환하도록 정렬했다. `SelectionOwner`/`SelectionExists`는 소유 위젯 또는 `undef`를 반환하고 X11 `XGetSelectionOwner` XS 브리지로 외부 소유자 XID/없음까지 판정하며 `SelectionOwn -command` lost callback과 핸들러 토큰을 수명 주기에 맞춰 정리한다. `SelectionGet`은 Tk 8.4식 `UTF8_STRING`→`STRING` fallback과 `-selection`/`-type`/target 파싱을 지원하고 Text `ButtonRelease-2` 바인딩에 `break`를 추가해 중복 붙여넣기를 막았다. widget `clipboardClear`/`Append`/`Set`·`bell`·`Busy`/`Unbusy`·`busyHold`/`busyForget`은 `undef`, `scaling` setter는 `undef`, `useinputmethods` setter는 결과 상태, `inactive`는 query/reset 인자를 전달하도록 정렬했다. 회귀 `t/stage77-compat.t` 69건 추가.
- Widget geometry manager subcommand dispatch·반환·조회 계약 패리티 보강: `Tk86::Widget::pack`/`grid`/`place`가 Tk 8.4처럼 `configure`/`forget`/`info`/`propagate`/`slaves` 및 grid의 `bbox`/`location`/`size`/`remove`/`rowconfigure`/`columnconfigure` 하위 명령을 직접 디스패치하도록 정렬했다. 정상 배치 호출은 widget을 반환하고 configure/propagate/forget/remove 및 `packForget`/`gridForget`/`placeForget`/`gridRemove`는 `undef`를 반환한다. `pack`/`grid`/`place`의 info·slaves·bbox·size·location은 list/arrayref 문맥과 widget 객체 변환을 유지하고, `gridColumnconfigure`/`gridRowconfigure`는 옵션 단일 조회는 scalar·전체 조회는 list_result로 반환한다. `placeConfigure` 무인자 조회는 11개 5필드 옵션 행을 반환하고 setter·`packConfigure`/`gridConfigure`는 `undef`를 반환한다. 회귀 `t/stage76-compat.t` 77건 추가.
- Widget bind/event 반환·조회와 Callback Tcl script 계약 패리티 보강: `Tk86::Callback`이 Tcl script를 래핑해 `as_string`과 `Call`로 평가하고 빈 script·저장 인자 오류를 처리하도록 확장했다. `Tk86::Widget::bind` query는 추적 콜백과 외부 Tcl script 모두 `Tk86::Callback` 객체로 반환하고 바인딩이 없으면 `undef`를 반환하며, `bind` setter·clear·`unbind`·`eventAdd`·`eventDelete`·`eventGenerate`·`bindtags` setter가 `undef`를 반환하도록 정렬했다. CanvasBind alias도 같은 계약을 따르고 기존 callback-lifecycle·tagbind-lifecycle·stage68 테스트를 Tk 8.4 반환 계약으로 갱신했으며 회귀 `t/stage75-compat.t` 32건 추가.
- Widget focus traversal·grabCurrent·focus/grab 저장 복원 계약 패리티 보강: `Tk86::Widget::focusNext`/`focusPrev`가 `getNextFocus`/`getPrevFocus` 대상으로 `tabFocus`를 수행해 실제로 focus를 이동하고 `undef`를 반환하도록 Tk 8.4 계약으로 정렬했다. `tabFocus`·`focus`·`focusForce`·`grab`·`grabSet`·`grabGlobal`·`grabRelease`·`focusFollowsMouse`는 `undef`를 반환하고, `focusLastfor`·`grabCurrent`는 widget 객체 또는 `undef`를 반환한다. `grabSave`는 객체 기반 local/global 복원 closure를 제공하고 `SaveGrabInfo`는 상태 문자열 또는 빈 문자열을 반환하며 grab 객체/상태를 보관한다. `SetFocusGrab`/`RestoreFocusGrab`·`Busy`·`Balloon` grab 검사와 MainWindow Tab dispatch를 객체 기반 계약에 맞추고, Entry `tabFocus` 반환형을 정렬했다. 기존 focus/grab 테스트를 Tk 8.4 반환·객체 계약으로 갱신하고 headless X용 focus 강제를 보강했으며 회귀 `t/stage74-compat.t` 63건 추가.
- Menu 편의 메서드 반환·Menu::Item·Cascade 옵션 계약 패리티 보강: `Tk86::Menu`의 하위 호환 편의 메서드 `command`/`cascade`/`checkbutton`/`radiobutton`/`separator`가 Tk 8.4처럼 `Tk86::Menu::Button`/`Cascade`/`Checkbutton`/`Radiobutton`/`Separator` wrapper를 반환하고 `separator`가 인자를 수용하도록 정렬했다. `add`/`insert`/`entryconfigure` setter·`activate`는 `undef`를 반환하고 비활성 `invoke`의 빈 결과도 `undef`로 정규화했다. `Menu::Item::configure`의 `undef` 반환·separator 인덱스·label 기반 이동 추적을 정리하고, `Cascade`가 `-postcommand`·`Name`·`-menuvar`를 서브메뉴에 전달하며 파괴된 서브메뉴를 Tk 8.4식 경고와 함께 재생성하도록 보강했다. 기존 `menu-clone.t`·`parity86.t`·`menubutton.t`·`stage11-compat.t` 기대값을 Tk 8.4 계약으로 갱신하고 회귀 `t/stage73-compat.t` 59건 추가.
- HList 삽입 순서·addchild 계약과 Dirlist·DirTree Tk 8.4 파일 분류·경로 패리티 보강: `Tk86::HList::add`가 `-before`/`-after`/`-at` 삽입 위치와 동일 부모 검증, 누락 부모·중복 항목·비숫자 위치 오류를 처리하고 생성 전용 옵션을 항목에 저장하지 않도록 정렬했다. `addchild`가 옵션을 받아 `parent.0`/최상위 숫자 이름과 빈 기본 텍스트를 생성하며 삭제 후에도 자식 번호를 재사용하지 않는다. 슬래시 separator의 루트 `/` 부모·깊이 해석을 보강했다. `Tk86::Dirlist`는 디렉터리·텍스트·C 소스·일반 파일에 `choose_image`별 아이콘을 적용하고, `Tk86::DirTree`는 `/` 루트와 전체 경로 체인, 대상 디렉터리의 초기 close 모드·indicator, 부모 기준 정렬 삽입, 기존 항목 표시를 Tk 8.4 의미로 정렬했다. 회귀 `t/stage72-compat.t` 91건 추가.
- Xrm 자원 패턴·우선순위·clear 및 eventInfo/caret 문맥 계약 패리티 보강: `Tk86::Xrm`이 와일드카드·클래스 패턴을 평가하고 `widgetDefault`/`startupFile`/`userDefault`/`interactive` 숫자·약어 우선순위와 동일 우선순위 최신 항목을 선택하도록 정렬했다. `clear`는 패턴/전체 삭제 후 남은 자원을 Tcl 옵션 DB에 우선순위와 함께 재등록하며, 잘못된 우선순위를 거부하고 raw Tcl 옵션 DB fallback을 유지한다. `Tk86::Tk::caret`과 `Widget::eventInfo`는 list 문맥에서 Tcl 리스트를 분리해 반환하고 scalar 문맥은 raw 값을 유지하며, `Tk`·Widget `optionClear`가 호환 패턴 인자를 수용한다. 회귀 `t/stage71-compat.t` 38건 추가
- Variable·ListVariable·HashVariable tie 연산·trace·rollback 패리티 보강: `Tk86::ListVariable`의 `SPLICE` 음수 길이를 Perl 의미론에 맞게 수정하고, `ListVariable`·`HashVariable` 변이 연산에 syncing/destroyed 가드를 추가했다. Tcl 쓰기 trace가 리스트 원소 인덱스·해시 키를 전달하고 반환값으로 저장 값을 갱신하도록 `_store_from_tcl`을 정렬했으며, Perl-side sync 실패 시 Perl 값과 Tcl 변수 값을 모두 이전 상태로 복원하도록 scalar·array·hash `STORE`/`FETCH`/`Set`·목록 변이 rollback을 보강했다. 회귀 `t/stage70-compat.t` 115건 추가.
- 현재 8.6.18 빌드에서 Tk86 **215개 프로그램·43664건 통과**. 8.6.17에서도 215개 프로그램·43664건, 8.6.0에서는 Listbox -justify 미지원 3건을 skip한 215개 프로그램·43661건으로 전체 통과.
- 코드·테스트 구현은 위 호환성 보강 범위까지만 진행했으며, 전체 위젯 이식은 아직 완료하지 않았다.

## 25. Tk86 설치 검증

`make install DESTDIR=...`로 스테이징 설치한 뒤 소스 `blib`를 제외한 설치 경로만으로 검증했다.

- 설치된 `Tk86/**/*.pm`, `Tk86.pm`, `Tk86.so`, `TkBackendGuard.pm` 누락 없음
- `Tk86/demos/` 2개, `Tk86/images/` 6개, `Tk86.3pm`·`Tk86::TixGrid.3pm` man page 설치 확인
- 설치본만으로 MainWindow·Canvas `grid`/`group`·Photo·Font·`Tk86::*` 클래스 스모크 통과
- 설치된 `Tk86::Resources`로 데모·이미지 경로를 찾고 TixGrid 드래그/드롭 이벤트까지 스모크 통과
- 같은 설치본에서 기존 Tk와 Tk86을 각각 별도 프로세스로 실행 성공
- 같은 프로세스의 `Tk`/`Tk86` 혼용은 배타성 가드로 차단
- 절차와 명령은 `docs/TK86-INSTALL.md`에 기록

## 26. C11 경고·정적 분석

- GCC 15.2.0에서 `-std=gnu11 -Wall -Wextra -Werror -O2` 빌드 통과
- GCC `-fanalyzer`에서 경고 0건
- `CancelAllFileHandlers`가 미등록 file handler 때문에 진행하지 못할 수 있던 경로를
  목록 스냅샷 기반 정리로 바꿔 analyzer의 무한 루프·NULL 역참조 경고를 제거했다.
- `TK86_CFLAGS`에 `-Wno-*`나 `-fcommon`을 사용하지 않는다.
- Tk86 ASan/UBSan: **215개 프로그램·43664건 통과**, 오류 보고 0건
- Tk86 `make disttest`: **215개 프로그램·43664건 통과**
- 번들 JPEG 6b: **215개 프로그램·43664건 통과**, 동적 `libjpeg` 의존성 없음
- 8.6.0 prefix 이동(명시적 런타임 환경): `basic.t`·`ttk-options.t` 746건 통과, 환경 미지정 시 시스템 8.6.17 폴백 기동 확인

## 27. 남은 제한

- Windows/MSWin32는 현재 범위에서 제외한다.
- 32비트는 배제하지 않았지만 현재 빌드·런타임 검증은 **x86_64에서만** 수행했다.
- 다중 Perl 버전 매트릭스는 Perl 5.44 환경만 확보되어 미수행했다.
- LeakSanitizer 전수 누수 검사는 미계장 Perl 런타임의 제약으로 별도 과제로 남긴다.

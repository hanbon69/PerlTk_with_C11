# Tk86 API 패리티 현황

> 기준: `tk86-porting` Phase 17
> 공개 네임스페이스: `Tk::Tk86`
> 최종 `Tk` 승격 전까지 아래 표는 진행 상황이며 완전 호환을 의미하지 않는다.

## 구현 범위

| 영역 | 상태 | 비고 |
|---|---|---|
| MainWindow·Widget | 구현 | 창 생성·파괴, pack/grid/place, bind, 변수·콜백, winfo 일부 |
| 핵심 위젯 | 구현 | Button, Canvas, Checkbutton, Entry, Frame, Label, Labelframe, Listbox, Message, Panedwindow, Radiobutton, Scale, Scrollbar, Spinbox, Text |
| Toplevel·Wm | 부분 구현 | title/geometry/attributes, protocol, 주요 wm 하위 명령 |
| Menu | 부분 구현 | `Menu::Item`, 항목 추가·삽입·삭제·콜백·invoke, Tcl 기본 키보드 동작 유지 |
| Menubutton·Optionmenu | 구현 | 메뉴 생성·항목 추가, 선택 값·라벨·콜백·옵션 교체 |
| Scrolled | 부분 구현 | 파생 프레임, 가로·세로 스크롤바, 배치 변경, 내부 위젯 메서드 위임 |
| DialogBox·Dialog | 부분 구현 | 버튼·메시지·grab·선택 대기·명령 콜백 |
| ErrorDialog | 부분 구현 | 오류 대화상자·스택 추적·싱글톤·정리 콜백 |
| ColorSelect·ColorDialog | 부분 구현 | named color, RGB/HSB/CMY 스케일, 미리보기, Accept/Cancel |
| FileSelect | 부분 구현 | 디렉터리·파일 목록, 글로브/정규식 필터, 생성·검증·모달 선택 |
| Font | 구현 | 생성·설정·실제 속성·metrics·measure·위젯 옵션 |
| Clipboard·After | 구현 | Widget 메서드 래퍼와 타이머 등록·취소·조회 |
| ttk | 구현 | 18개 위젯, Style·Treeview 태그·Notebook 등 |
| Photo·Bitmap | 부분 구현 | 공통 Image 기반, PNG/GIF/PPM, libjpeg JPEG 읽기·쓰기, XBM Bitmap |
| Canvas | 부분 구현 | 표준 아이템·태그·8.6 `imove`/`moveto`/`rChars`, scan/select/raise/lower |
| Text·Entry | 부분 구현 | Tcl 8.6 명령, ROText 읽기 전용 바인딩, TextUndo 기본 undo/redo |
| 이벤트·타이머 | 구현 | `fileevent`, `doOneEvent`, `after`, 가상 이벤트 |
| 변수 | 구현 | 스칼라·배열·해시, 중첩 리스트·딕셔너리, `REF` 스칼라 |
| IO | 구현 | Tcl 채널 기반 자식 출력, 줄 버퍼, 종료 상태, 반복 wait |

JPEG는 시스템 libjpeg을 우선 사용하고, 없으면 C11/PIC로 빌드한 번들 JPEG 6b로
폴백한다. `Photo::data`는 기존 Tk와 같은 base64 JPEG을 반환하고 `write`는 raw
JPEG 파일을 기록한다. `read`·`put`은 raw·base64·`Tk::Tk86::Binary` 입력을 내용으로
자동 감지하며, `-fast` 읽기 옵션과 `-quality`·`-smooth`·`-optimize`·`-progressive`·
`-grayscale`·`-from`·`-background` 쓰기 옵션을 지원한다. Tcl 옵션 약어, 1~4개 좌표,
Tcl 정수 표기, 중복 `-format`의 마지막 값 선택도 따른다.

## 알려진 격차

- `Menu::add`·`insert`의 저수준 API는 Tcl 숫자 인덱스를 반환하며, Perl 스타일 항목은 `Command`·`Cascade` 등이 `Menu::Item` 객체로 반환한다.
- `Menu::clone`은 Tcl 경로 문자열을 반환하며 Perl 메뉴 항목 래퍼가 없다.
- `DialogBox`·`Dialog`는 기본 버튼·메시지·grab 흐름만 제공하며 원본의 모든 팝업·포커스 저장 옵션은 후속 과제다.
- `ColorSelect`는 named color·RGB/HSB/CMY·미리보기 하위 집합을 제공하며 원본의 모든 색상 변환·팔레트 기능은 아니다.
- `FileSelect`는 엔트리 기반 선택과 기본 필터·검증을 제공하며 목록 선택 동기화·`FDialog` 래퍼는 후속 과제다.
- `Tk::After` 객체 스타일 API는 제공하지 않고 Widget·전역 함수 스타일만 지원한다.
- `ROText`는 읽기 전용 키·붙여넣기 바인딩과 복사만 제공하며 기존 Perl 메뉴 통합은 없다.
- `TextUndo`는 텍스트 스냅샷 기반 기본 undo/redo이며 태그·마크 보존과 원본의 모든 편집 메서드는 후속 과제다.
- `Scrolled`는 기본 스크롤바 배치와 내부 위젯 위임만 제공하며 `o` 자동 숨김·기존 위젯에 붙는 `AddScrollbars`는 후속 과제다.
- Canvas `group`/`grid`는 기존 Tk 8.4 포크의 사용자 정의 아이템이며 업스트림 Tcl/Tk 8.6에는 없다. 별도 이식이나 호환 에뮬레이션이 필요하다.
- Tix 위젯·TixPixmap은 아직 `Tk::Tk86`에 이식하지 않았다.
- 기존 `Tk.xs`와 글루 함수를 새 백엔드로 교체하는 작업은 진행 중이다.
- Perl/Tk의 컨텍스트별 리스트·배열 참조 반환과 모든 `Tk::Submethods` 이름을 완전히 재현하지는 못한다.

## 다음 우선순위

1. Canvas group/grid 호환 계층
2. TixPixmap 이미지 회귀
3. Tix 및 TixPixmap
4. 기존 Tk 테스트를 네임스페이스만 바꿔 실행하는 패리티 매트릭스

## 검증

- Tcl/Tk 8.6.18: **20개 프로그램·581건 통과**
- 시스템 Tcl/Tk 8.6.17: **20개 프로그램·581건 통과**
- 번들 JPEG 6b: **20개 프로그램·581건 통과**, 동적 libjpeg 의존성 없음
- Tk86 ASan/UBSan: **20개 프로그램·581건 통과**
- Tk86 GCC `-fanalyzer`: 진단 0건
- 기존 Tk 8.4 기준선: **76개 프로그램·4309건 통과**

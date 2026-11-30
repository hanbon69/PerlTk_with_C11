# Tk86 전체 위젯 인벤토리

> 기준: 기존 `Tk` 804.036 패키지와 `Tk::Tk86` 구현
> 완료 조건: 기존 Tk의 모든 위젯·복합 위젯·관련 지원 모듈을 `Tk::Tk86`에서 독립 제공

## 1. 구현 완료

### 핵심 위젯

- Button
- Canvas
- Checkbutton
- Entry
- Frame
- Label
- Labelframe
- Listbox
- Menu
- Menubutton
- Message
- Panedwindow
- Radiobutton
- Scale
- Scrollbar
- Spinbox
- Text
- Toplevel

### 복합·파생 위젯

- ColorDialog
- ColorSelect
- Dialog
- DialogBox
- ErrorDialog
- FileSelect
- LabEntry
- LabFrame
- LabRadiobutton
- Optionmenu
- ROText
- Scrolled
- TextUndo

### ttk

- Button, Checkbutton, Combobox, Entry, Frame, Label, Labelframe
- Menubutton, Notebook, Panedwindow, Progressbar, Radiobutton
- Scale, Scrollbar, Separator, Sizegrip, Spinbox, Treeview
- Style, Widget

### 이미지·기반 클래스

- Image
- Photo
- Bitmap
- Font
- FontChooser
- Binary, Variable, Event::IO, IO

## 2. 남은 위젯 — 우선순위 1

기존 Tk 테스트와 사용 빈도가 높은 복합 위젯이다.

| 패키지 | 기준 파일 | 필요한 작업 |
|---|---|---|
| `Tk::BrowseEntry` | `Tixish/BrowseEntry.pm` | Entry·Button·popup 목록, `-listcmd`/`-browsecmd`, Subwidget |
| `Tk::ProgressBar` | `Tk/ProgressBar.pm` | Canvas 기반 블록·색상 구간·variable 연동 |
| `Tk::MsgBox` | `Tk/MsgBox.pm` | 4개 icon·7개 type·modal 버튼 선택 |
| `Tk::Adjuster` | `Tk/Adjuster.pm` | pane 크기 조절, pack/grid 연동, 지연 drag |
| `Tk::NoteBook` | `Tixish/NoteBook.pm` | page 관리·탭·page widget |
| `Tk::Table` | `Tk/Table.pm` | 셀 배치·스크롤·Posn/see |
| `Tk::TextEdit` | `Tk/TextEdit.pm` | 편집 메뉴·검색·바인딩 |
| `Tk::IconList` | `Tk/IconList.pm` | Canvas 아이콘·스크롤·선택 |
| `Tk::ColorEditor` | `Tk/ColorEditor.pm` | 팔레트·RGB 편집 |
| `Tk::Tiler` | `Tk/Tiler.pm` | 타일 배치 |

## 3. 남은 위젯 — 우선순위 2

Tix·파생 트리·파일 UI·특수 위젯이다.

| 영역 | 패키지 |
|---|---|
| Tix | `Tk::HList`, `Tk::TList`, `Tk::TixGrid`, `Tk::TixGrid::FloatEntry`, `Tk::ItemStyle`, `Tk::Pixmap` |
| Tree/Dir | `Tk::Tree`, `Tk::DirTree`, `Tk::Dirlist` |
| File UI | `Tk::FBox`, `Tk::FDialog`, `Tk::FileSelect`의 레거시 래퍼 |
| Legacy composite | `Tk::Balloon`, `Tk::NBFrame`, `Tk::Pane`, `Tk::TextList`, `Tk::Reindex*` |
| Animation | `Tk::Animation` |
| 기타 | `Tk::LabEntry` 계열의 나머지 옵션, `Tk::Menu::clone`의 Perl 래퍼 |

## 4. 공통 지원 모듈

위젯 이식과 독립 사용을 위해 다음 모듈도 필요하다.

- `Tk::Tk86::Derived`, `Component`, `ConfigSpecs`, `Delegates`에 대응하는 파생 위젯 기반
- `Tk::Tk86::Submethods`에 해당하는 메서드 생성·위임
- `Tk::Tk86::Configure`, `Tk::Tk86::Wm`, `Tk::Tk86::Trace`
- `Tk::Tk86::AddScrollbars` 패키지 별칭
- `Tk::Tk86::widgets` 로더
- `Tk::Tk86::X11Font`, `Xrm`, `Region` 등 X11 보조 API
- `Tk::Tk86` 전용 POD·데모·이미지 자원

## 5. 완료 판정

- 기존 `Tk` 패키지 목록과 1:1 대응표가 모두 `구현` 상태
- 각 위젯의 생성·옵션·오류·파괴 회귀 테스트 존재
- Tk86 단독 설치와 두 백엔드 병행 설치에서 별도 프로세스 실행 통과
- 기존 Tk 테스트에서 재사용 가능한 시나리오를 호환 계층으로 통과

## 6. 현재 검증

- Tcl/Tk 8.6.18: **23개 프로그램·642건 통과**
- 시스템 Tcl/Tk 8.6.17: **23개 프로그램·642건 통과**
- 기존 Tk 8.4 기준선: **76개 프로그램·4309건 통과**

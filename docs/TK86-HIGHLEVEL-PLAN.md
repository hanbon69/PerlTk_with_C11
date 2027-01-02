# Tcl/Tk 8.6 고수준 기능 이전 계획

> 대상: `Tk86` 영구 병렬 백엔드
> 기준 런타임: Tcl/Tk 8.6.x, 참조 8.6.18, 시스템 8.6.17
> Perl 기준: 5.44
> 원칙: 기존 `Tk`와 같은 프로세스에서 혼용하지 않고, `Tk86`은 기존 Tk 구현을
> 런타임에 호출하지 않는다.

## 1. 목표

Tcl/Tk 8.6의 **고수준 명령 표면**을 Tk86에서 직접 사용할 수 있게 만든다.
저수준 위젯 생성만이 아니라 다음 계층을 이식 대상으로 삼는다.

1. `tk`·`wm`·`font`·`image`·`event`·`selection`·`grab`·`tk::*` 대화상자
2. ttk의 theme/style/element/layout와 위젯별 상태·조회 명령
3. Canvas·Text의 전체 Tcl 하위 명령과 Perl/Tk식 별칭
4. Photo/Image의 읽기·쓰기·복사·투명도·데이터 고수준 API
5. MainWindow/Widget 수준의 편의 메서드와 컨텍스트별 반환
6. 문서·회귀 테스트·빌드 매니페스트 갱신

## 2. 비목표

- Tcl/Tk 8.7/9.x 전용 API
- 같은 프로세스에서 `Tk`와 `Tk86` 동시 사용
- Windows 전용 고수준 기능
- Tcl C API 전체를 Perl API로 1:1 노출하는 것

## 3. 단계

### Phase H1 — Tcl/Tk 8.6 명령 표면

- `Tk86::Tk` 유틸리티 모듈
  - `scaling`, `appname`, `windowingsystem`, `inactive`
  - `useinputmethods`, `caret`, `busy`, `fontchooser`
  - `setPalette`
- Widget/MainWindow 편의 메서드
  - `tk`, `event`, `grab`, `selection`, `focusNext`, `focusPrev`
  - `option add/get/clear/readfile`
- `wm` 고수준 메서드 보강
  - `wmManage`, `wmForget`, `wmStackorder`, `wmIconphoto`
  - `wm` 인자 순서와 반환값 정리

### Phase H2 — ttk 고수준 API

- theme/style/element/layout 생성·조회
- `ttk::style theme names`, `element names/create/configure`
- Ttk Widget 공통 `state`, `instate`, `identify`
- Combobox·Notebook·Panedwindow·Treeview·Progressbar·Spinbox·Scale의 주요 하위 명령

### Phase H3 — Canvas·Text 전체 명령 표면

- Canvas: postscript, coords, dchars, dcoords, focus, icursor, insert,
  itemconfigure, move, scale, select, type, addtag, dtag, find, bbox, bind
- Text: bbox, compare, count, debug, delete, dlineinfo, dump, edit,
  image, index, insert, mark, peer, replace, scan, search, see, tag, window,
  xview, yview
- Perl/Tk식 CamelCase 별칭과 리스트 반환 문맥 정리

### Phase H4 — Image·Photo 고수준 API

- Photo: get, put, copy, transparency, blank, redither, data, read, write
- Image: names/types, image create/delete, format·option 전달
- 리스트·좌표·바이너리 반환 문맥 정리

### Phase H5 — 대화상자·파일·색상 편의 계층

- `tk_messageBox`, `tk_getOpenFile`, `tk_getSaveFile`,
  `tk_chooseDirectory`, `tk_chooseColor`, `tk_dialog`
- `Tk86::Tk`와 MainWindow/Widget에서 호출 가능한 래퍼
- 기존 `MsgBox`·`FBox`·`ColorDialog`와의 역할 분리

### Phase H6 — 검증·문서

- 고수준 회귀 테스트 추가
- 8.6.18·8.6.17·기존 Tk 8.4 기준선 실행
- `TK86-PARITY.md`·`TK86-WIDGETS.md`·`TEST-REPORT.md` 수치 갱신

## 4. 완료 기준

- 각 Phase의 공개 메서드가 Tcl/Tk 8.6.18과 8.6.17에서 동작한다.
- 메서드 부재로 인한 `unknown option`·`invalid command name` 오류가 없다.
- 리스트·배열·위젯 객체 반환이 문맥에 맞는다.
- 기존 Tk 8.4 기준선 테스트가 계속 통과한다.
- 새 테스트가 Tk86 전체 회귀에 포함된다.
- 변경 단위마다 커밋·푸시한다.

## 5. 진행 상태

- [x] Phase H1 — Tcl/Tk 8.6 명령 표면
- [x] Phase H2 — ttk 고수준 API
- [x] Phase H3 — Canvas·Text 전체 명령 표면
- [x] Phase H4 — Image·Photo 고수준 API
- [x] Phase H5 — 대화상자·파일·색상 편의 계층
- [x] Phase H6 — 검증·문서

### 완료 내용

- `Tk86::Tk`, MainWindow/Widget `tk`·`event`·`grab`·`option`·`focusNext/Prev`,
  wm manage/forget/stackorder/iconphoto
- ttk theme/style/element/layout와 Combobox·Notebook·Panedwindow·Treeview·
  Progressbar·Spinbox·Scale 고수준 명령
- Canvas·Text 전체 주요 명령과 Photo get/copy/transparency/blank/redither
- `tk_messageBox`·`tk_getOpenFile`·`tk_getSaveFile`·`tk_chooseDirectory`·
  `tk_chooseColor`·`tk_dialog` 래퍼
- FontChooser Tk 8.6 `tk fontchooser` 옵션·콜백·수명 래퍼
- DialogWrapper·FDialog Tk 8.4 캐시 재사용·popover 래퍼
- X11Font Tk 8.4 XLFD·Name·elem·Clone 래퍼
- Trace Tk 8.4 callback·`traceVinfo`·반환 뷰 래퍼
- Region Tk 8.4 접근자·configure·bbox·root 좌표 래퍼
- Wm Post·protocol·FullScreen·WmDeleteWindow Tk 8.4 계약 래퍼
- Clipboard·Pretty·Stats Tk 8.4 지원 계층 래퍼
- ttk theme/style/layout·widget state·Entry/Combobox/Spinbox·Treeview/Notebook/Panedwindow/Scale 계약 래퍼
- Canvas·Text alias·조회 반환·스크롤 설정자 계약 래퍼
- Tk appname Tcl 동기화·After 수명·콜백 계약 래퍼
- Variable·ListVariable·HashVariable tie 연산·trace·rollback 계약 래퍼
- Xrm 자원 패턴·우선순위·clear와 eventInfo/caret 문맥 계약 래퍼
- HList 삽입 순서·addchild와 Dirlist·DirTree 파일 분류·경로 계약 래퍼
- Menu 편의 메서드 반환·Menu::Item·Cascade 옵션 계약 래퍼
- Widget focus traversal·grabCurrent·focus/grab 저장 복원 계약 래퍼
- Widget bind/event 반환·조회와 Callback Tcl script 계약 래퍼
- Widget geometry manager subcommand dispatch·반환·조회 계약 래퍼
- Widget selection·clipboard·busy·bell·scaling/useinputmethods 공통 편의 옵션·반환·조회 계약 래퍼
- Widget winfo·갱신·After 객체·Wm 반환 계약 래퍼
- Tk 공통 유틸리티·Widget 보조 메서드 계약 래퍼
- Listbox·Entry·Spinbox·Scale·Scrollbar·Canvas·Text 위젯 메서드 반환·조회 계약 래퍼
- Tree·DirTree·Dirlist Tk 8.4 모드·인디케이터·정렬·콜백 계약 래퍼
- HList·TList·TixGrid Tk 8.4 반환·조회·DItem 옵션·selection/site·format 계약 래퍼
- Tixish ItemStyle·FloatEntry·Balloon·BrowseEntry 공개 메서드 반환·조회 계약 래퍼
- Tixish NBFrame·NoteBook·LabFrame·DialogBox 공개 메서드 반환·조회 계약 래퍼
- 복합 위젯 Pane·Tiler·ProgressBar·Table 공개 메서드 반환·조회 계약 래퍼 및 Tiler Configure 행업 수정
- Tixish LabEntry·LabRadiobutton·Dialog·MsgBox·ErrorDialog 공개 메서드 반환·조회 계약 래퍼
- 복합 스크롤·조정·아이콘 위젯 Scrolled·AddScrollbars·Adjuster·IconList 공개 메서드 반환·조회 계약 래퍼
- 색상 선택·편집·대화상자 ColorSelect·ColorDialog·ColorEditor 공개 메서드 반환·조회 계약 래퍼
- 파일 선택 대화상자 FileSelect·FBox 공개 메서드 반환·조회 계약 래퍼
- 이미지·사진 Image·Photo·Bitmap 공개 메서드 반환·조회 계약 래퍼
- 핵심 버튼·메시지 Button·Checkbutton·Radiobutton·Label·Message 공개 메서드 반환·조회 계약 래퍼
- 메뉴 버튼 Menubutton·Optionmenu 공개 메서드 반환·조회 계약 래퍼
- Animation 공개 메서드 반환·조회·재생 계약 래퍼
- TextEdit 공개 GUI 콜백·화면 좌표·편집 보조 메서드 계약 래퍼
- Ttk 위젯·Style 공개 메서드 반환·조회 계약 래퍼
- Reindex·ReindexedText·ReindexedROText 공개 콜백·인덱스 계약 래퍼
- Canvas 아이템 focus·type·get_corners·itemcget 목록 옵션·itemconfigure 행 계약 래퍼
- Image names/types·Photo formats·new_existing 캐시·Pixmap XPM 고정폭 key·None 투명 마스크 계약 래퍼
- Panedwindow ClassInit mouse binding·sash/proxy void/list 계약 래퍼
- Frame Default Delegates DEFAULT·기본 위젯 옵션/메서드 위임·ConfigDelegate 직접 위임 계약 래퍼
- 누락 Tk 호환 모듈 English·CmdLine·LabRadio 계약 래퍼
- 빌드 호환 모듈 Config·MMtry·install 및 MainWindow CmdLine CreateArgs 통합 래퍼
- Canvas PostScript glyph 테이블·CreatePostscriptEncoding Unicode/DummyEncode/custom decode 계약 래퍼
- 나머지 Tk 빌드 모듈 MakeDepend·MMutil 호환 래퍼
- ErrorDialog import 옵션·직접 ROText/Scrollbar·deiconify 공개 계약 래퍼
- Tix Mwm decorations·ismwmrunning·protocol·transientfor 확장 호환 래퍼
- 누락 Tk 코어 호환 모듈 Event·InputO 계약 래퍼
- Text 검색 순환·current mark·치환 임시 mark/insert 커서 계약 래퍼
- JPEG·PNG 로더 호환 모듈 래퍼
- Tk86::Compound 복합 이미지 호환 래퍼
- 검증: Tcl/Tk 8.6.18과 시스템 8.6.17에서 **215개 프로그램·43664건 통과**

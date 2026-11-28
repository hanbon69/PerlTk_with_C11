# 코드 스타일 가이드

이 저장소는 기존 Tcl/Tk와 Perl/Tk의 문법을 유지하면서 들여쓰기와 공백 규칙을
통일한다. 스타일 변경은 동작 변경과 분리해서 검토한다.

## 적용 범위

자동 포맷 대상:

- 추적된 first-party C/H 헤더와 소스
- XS 원본(`*.xs`)은 xsubpp 전용 문법 보존을 위해 수동 스타일 규칙을 적용
- 추적된 Perl 라이브러리·테스트·데모(`*.pm`, `*.pl`, `*.t`)
- first-party 셸 스크립트의 문법 검사

자동 포맷 제외:

- `Tk/src/Tk-804.036/JPEG/jpeg/`
- `Tk/src/Tk-804.036/PNG/libpng/`
- `Tk/src/Tk-804.036/PNG/zlib/`
- `pTk/*_f.c`, `pTk/*_f.h`, `tkGlue_f.c`, `tkGlue_f.h`처럼 mkVFunc/vtab이 생성하는 파일
- `pTk/*.t` mkVFunc 템플릿과 `*.m`/`*.t` 생성 출력
- `*.xs`의 `MODULE`, `PACKAGE`, `PREFIX`, alias/typemap 선언은 clang-format 비대상
- `make`/xsubpp/Tcl-pTk가 생성하는 미추적 `pTk/*.c`, `pTk/*.h`, XS 생성 C 파일

번들 라이브러리는 업스트림 원형을 보존하고, 생성물은 원본을 수정한 뒤 재생성한다.
`_ANSI_ARGS_`는 `pTk/mkVFunc`가 사용하는 마커이므로 제거하지 않는다.

## C/H

- clang-format 21.1.8과 루트 `.clang-format`을 사용한다.
- 들여쓰기는 공백 4칸, 탭은 사용하지 않는다.
- 함수의 여는 중괄호는 다음 줄에 둔다.
- `if`, `for`, `while`, `switch`의 여는 중괄호는 같은 줄에 둔다.
- 포인터 별표는 변수 쪽에 붙인다: `char *name`.
- C 스타일 캐스트 뒤에는 공백을 두지 않는다: `(Tk_Window)NULL`.
- include 정렬은 하지 않는다. 기존 순서와 feature macro 분기를 보존한다.
- 주석 재흐름과 문자열 리터럴 분할은 하지 않는다.
- XS는 자동 포맷하지 않는다. `CODE` 블록 안의 C 코드는 위 C/H 규칙을 따르되,
  `MODULE`, `PACKAGE`, `PREFIX`, `CODE`, `OUTPUT` 선언과 xsubpp 문맥은 임의로
  재배치하거나 줄바꿈하지 않는다.

## Perl

- Perl::Tidy 20260826과 루트 `.perltidyrc`를 사용한다.
- 들여쓰기는 공백 4칸, continuation 들여쓰기는 4칸이다.
- 권장 최대 행 길이는 100칸이다.
- 함수 호출 괄호 앞에는 공백을 둔다.
- 긴 문자열과 주석의 outdent는 비활성화해 기존 문단을 보존한다.
- POD와 `__END__`/`__DATA__` 이후 내용은 포맷 대상에서 제외한다.
- 새 코드는 `use v5.44`를 사용하고 서명, `say`, `builtin::true/false` 등을 우선한다.
- OOP는 Moose/Moo 없이 Perl 코어 `bless`·메서드·역할 기반으로 구현한다.
- Perl 5.44의 `class`/`method` 문법은 실험적이므로 기본 코드에는 사용하지 않는다.

## 셸/파이썬/Markdown

- 셸과 파이썬은 공백 4칸을 사용한다.
- 셸 스크립트는 `bash -n`로 검사한다.
- Markdown은 UTF-8/LF, 최종 개행, 코드 펜스 사용을 지킨다.
- Markdown의 줄 끝 공백은 diff 검사에서 제거한다.

## 적용 및 검증

```bash
# first-party 소스 전체 적용
python3 Tk/tools/format-code.py --apply

# 포맷 위반 여부만 검사
python3 Tk/tools/format-code.py --check

# 도구 경로를 명시하는 경우
python3 Tk/tools/format-code.py --check \
  --clang-format /path/to/clang-format \
  --perltidy /path/to/perltidy
```

포맷 적용 후에는 최소한 다음을 실행한다.

```bash
Tk/tools/build-c11.sh --clean --jobs 2
DISPLAY=:0 make test
git diff --check
```

스타일 적용은 한 번에 대규모 diff를 만들 수 있으므로 기능 수정과 분리된 커밋으로
관리한다. 추적된 생성물은 입력 변경 후 재생성 결과를 함께 커밋하고, 미추적 생성물은
커밋하지 않는다. 빌드 후 추적 파일이 예상치 않게 바뀌면 `docs/CODE-STYLE.md`의
제외 규칙을 갱신한다.

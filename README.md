# Linux · Emacs 개발환경 문서

> 최종 수정: 2026-11-26

Ubuntu(WSL) 환경에서 작업한 개발환경(Emacs · C/C++ · Python · Perl · OpenCode) 설정을
정리한 저장소입니다. 문서는 아래 **2개**로 나뉩니다.

---

## 문서 목록

### 1. [setup-env.sh](setup-env.sh) — 재사용 부트스트랩 스크립트

Linux 설치 후 현재까지 작업한 내용을 **새 환경에서 그대로 재현**하기 위한 스크립트.

- 한글 폰트 (D2Coding, 나눔고딕)
- C/C++ 툴체인 (gcc/g++/clang/clangd/gdb/cmake/ninja 등)
- Python + 언어 서버 (python3, ipython3, pylsp + mypy/black/isort/rope)
- **Perl 5.44.0 소스 빌드 → `~/localperl`** (perlbrew 미사용)
- 주요 CPAN 모듈 (Moose, Moo, DBI, Perl::LanguageServer, Perl::Tidy, Perl::Critic, Tk 등)
- Perl/Tk 804.036 (GCC 15/Perl 5.44 호환 패치 포함)
- CLI 유틸리티 (htop, tmux, ripgrep, fd, jq, bat, fzf 등)

```bash
bash setup-env.sh
```

### 2. [perl-tk-porting.md](perl-tk-porting.md) — Perl/Tk 이식 문서

미관리 모듈인 **Perl::Tk 804.036**을 최신 GCC 15/Perl 5.44에서 빌드하기 위한
이식 과정을 정리한 문서. (X11 헤더, 번들 jpeg 문제, `pregcomp` 검출 오판,
K&R/C23 호환 플래그 등)

---

## 주요 설정 파일 위치

| 파일 | 용도 |
|---|---|
| `~/.emacs.d/init.el` | Emacs 전체 설정 |
| `~/.config/opencode/cli.json` | OpenCode TUI 설정 |
| `~/localperl/` | Perl 5.44.0 설치 위치 (소스 빌드) |

---

## Emacs 키 바인딩 (요약)

| 키 | 기능 |
|---|---|
| `C-\` / `<Hangul>` | 한/영 입력기 전환 (두벌식) |
| `F5` | 컴파일 (`make -j`) |
| `F6` | perltidy (Perl 정렬) |
| `F7` | OpenCode TUI 실행 (eat) |
| `F8` | gdb 디버거 |
| `F9` | Python REPL (`run-python`) |
| `C-c f` | LSP 포맷 정렬 |
| `C-x g` | magit-status |

---

## 환경 요약

| 항목 | 값 |
|---|---|
| OS | Ubuntu (WSL) |
| Emacs | GNU Emacs 30.2 |
| OpenCode | v2.4.1 |
| C/C++ | gcc/g++ 15.2.0, clangd 21.1.8, gdb 17.1 |
| Python | 3.14.4 (pylsp v1.14.0) |
| Perl | 5.44.0 (`~/localperl`) |
| 한글 폰트 | D2Coding (기본), 나눔고딕 |

## 주요 문제 해결 이력

| 증상 | 해결 |
|---|---|
| Emacs `void-variable eglot-server-programs` | `(require 'eglot)` 추가 |
| Emacs `Cannot load modus-themes` | `(load-theme 'modus-vivendi t)`로 직접 로드 |
| OpenCode 모델 리전 오류 | 콘솔에서 Regions → Global |
| Windows Terminal 복사 안 됨 | `copyOnSelect` 켬 |
| Perl/Tk 빌드 실패 | [perl-tk-porting.md](perl-tk-porting.md) 참고 |

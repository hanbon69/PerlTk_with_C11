#!/usr/bin/env bash
# =============================================================================
# Linux 개발환경 부트스트랩 스크립트 (Ubuntu / WSL)
#
# Linux 설치 후 현재까지 작업한 환경(한글 폰트, C/C++, Python, Perl)을
# 새 환경에서 그대로 재현하기 위한 스크립트.
#
# [포함 내용]
#   1. apt 패키지 (폰트 / C/C++ / Python / Perl 의존성 / CLI 유틸 / 기타)
#   2. Perl 5.44.0 소스 빌드 → ~/localperl
#   3. cpanm(App::cpanminus) + 주요 CPAN 모듈
#   4. Perl/Tk 804.036 (GCC 15/Perl 5.44 호환 패치 포함)
#   5. 폰트 캐시 갱신
#   6. 설치 결과 검증
#
# [사용법]
#   bash setup-env.sh
#
# [옵션 환경변수]
#   PERL_VERSION : 빌드할 Perl 버전 (기본 5.44.0)
#   PERL_PREFIX  : Perl 설치 위치 (기본 ~/localperl)
#
# 참고: Emacs 설정(~/.emacs.d/init.el)과 OpenCode 설정(~/.config/opencode/cli.json)
#       은 별도 설정 파일이며, 이 스크립트에서는 다루지 않는다.
# =============================================================================
set -euo pipefail

PERL_VERSION="${PERL_VERSION:-5.44.0}"
PERL_PREFIX="${PERL_PREFIX:-$HOME/localperl}"
PERL_BIN="$PERL_PREFIX/bin/perl"
CPANM_BIN="$PERL_PREFIX/bin/cpanm"

log() { printf '\033[1;32m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }
err() { printf '\033[1;31m[오류]\033[0m %s\n' "$*" >&2; }

# -----------------------------------------------------------------------------
# 0. 사전 확인
# -----------------------------------------------------------------------------
if ! sudo -v; then
  err "sudo 권한이 필요합니다."
  exit 1
fi

# -----------------------------------------------------------------------------
# 1. apt 패키지 설치
# -----------------------------------------------------------------------------
log "apt 패키지 목록 갱신"
sudo apt update

log "한글 폰트 설치 (D2Coding, 나눔고딕)"
sudo apt install -y fonts-naver-d2coding fonts-nanum

log "C/C++ 툴체인 설치"
sudo apt install -y \
  build-essential cmake gdb git curl wget zip unzip tar pkg-config \
  software-properties-common clang clangd lldb ninja-build

log "Python 및 언어 서버 설치"
sudo apt install -y python3 python3-pip python3-venv ipython3
sudo apt install -y python3-pylsp
sudo apt install -y python3-pylsp-mypy python3-pylsp-black python3-pylsp-isort python3-pylsp-rope

log "Perl 소스 빌드 의존성 설치"
sudo apt install -y \
  build-essential libgdbm-dev libdb-dev libbz2-dev liblzma-dev libffi-dev libzstd-dev \
  cpanminus libperl-dev libaio-dev libev-dev

log "Perl/Tk(GUI) 빌드 의존성 설치"
sudo apt install -y libx11-dev libxext-dev libxft-dev libfontconfig1-dev libjpeg-dev libpng-dev

log "CLI 유틸리티 설치"
sudo apt install -y htop tree tmux ripgrep fd-find jq bat fzf

log "기타 도구 설치"
sudo apt install -y sqlite3 xclip

# -----------------------------------------------------------------------------
# 2. Perl 소스 빌드 → ~/localperl (perlbrew 미사용)
# -----------------------------------------------------------------------------
if [ -x "$PERL_BIN" ]; then
  log "Perl이 이미 설치되어 있습니다: $("$PERL_BIN" -e 'print $]') ($PERL_BIN)"
else
  log "Perl $PERL_VERSION 소스 빌드 → $PERL_PREFIX"
  TMP=$(mktemp -d)
  cd "$TMP"
  curl -fsSL "https://www.cpan.org/src/5.0/perl-${PERL_VERSION}.tar.gz" -o perl.tar.gz
  tar xzf perl.tar.gz
  cd "perl-${PERL_VERSION}"
  ./Configure -des -Dprefix="$PERL_PREFIX"
  make -j"$(nproc)"
  make install
  cd /
  rm -rf "$TMP"
fi

# -----------------------------------------------------------------------------
# 3. cpanm 부트스트랩 + 주요 CPAN 모듈 설치
# -----------------------------------------------------------------------------
if [ ! -x "$CPANM_BIN" ]; then
  log "cpanm(App::cpanminus) 부트스트랩"
  TMP=$(mktemp)
  curl -fsSL https://cpanmin.us -o "$TMP"
  "$PERL_BIN" "$TMP" App::cpanminus
  rm -f "$TMP"
else
  log "cpanm 설치됨: $("$CPANM_BIN" --version 2>/dev/null | head -1)"
fi

log "주요 CPAN 모듈 설치"
"$CPANM_BIN" --notest \
  Moose Moo DBI \
  Perl::LanguageServer Perl::Tidy Perl::Critic \
  Specio DateTime AnyEvent JSON YAML PPI \
  Path::Tiny List::MoreUtils Try::Tiny Readonly

# -----------------------------------------------------------------------------
# 4. Perl/Tk 804.036 빌드 (GCC 15 / Perl 5.44 호환 패치)
# -----------------------------------------------------------------------------
if "$PERL_BIN" -MTk -e 'exit 0' 2>/dev/null; then
  log "Perl/Tk가 이미 설치되어 있습니다."
else
  log "Perl/Tk 804.036 빌드 (호환 패치 포함)"
  TKDIR=$(mktemp -d)
  cd "$TKDIR"
  curl -fsSL https://www.cpan.org/authors/id/S/SR/SREZIC/Tk-804.036.tar.gz -o Tk.tar.gz
  tar xzf Tk.tar.gz
  cd Tk-804.036

  # GCC 15/Perl 5.44에서는 빌드 전 검출 스크립트(Tk/MMtry.pm)가
  # 구식 C 코드(warning-as-error) 때문에 오판한다.
  # 검출용 컴파일에 완화 플래그를 주입해 올바르게 감지하도록 패치한다.
  python3 - <<'PYEOF'
import io
p = 'Tk/MMtry.pm'
s = io.open(p, encoding='utf-8').read()
relax = ('my $relax = "-std=gnu17 -Wno-incompatible-pointer-types '
         '-Wno-int-conversion -Wno-implicit-int '
         '-Wno-implicit-function-declaration -Wno-return-mismatch '
         '-Wno-deprecated-declarations";\n')
s = s.replace(' warn "Test Compiling $file\\n";\n',
              ' warn "Test Compiling $file\\n";\n' + relax)
s = s.replace(' warn "Test Compile/Run $file\\n";\n',
              ' warn "Test Compile/Run $file\\n";\n' + relax)
s = s.replace("$Config{'ccflags'} @$inc $file",
              "$Config{'ccflags'} $relax @$inc $file")
io.open(p, 'w', encoding='utf-8').write(s)
PYEOF

  CCFLAGS="-fcommon -std=gnu17 -Wno-implicit-int -Wno-implicit-function-declaration \
-Wno-int-conversion -Wno-incompatible-pointer-types -Wno-deprecated-declarations \
-Wno-return-mismatch"

  "$PERL_BIN" Makefile.PL CCFLAGS="$CCFLAGS"
  make -j"$(nproc)"
  make install

  cd /
  rm -rf "$TKDIR"
fi

# -----------------------------------------------------------------------------
# 5. 폰트 캐시 갱신
# -----------------------------------------------------------------------------
log "폰트 캐시 갱신"
fc-cache -f

# -----------------------------------------------------------------------------
# 6. 검증
# -----------------------------------------------------------------------------
log "설치 결과 확인"
echo "--- 도구 버전 ---"
for t in gcc g++ clang clangd clang-format gdb cmake make python3 pylsp; do
  if command -v "$t" >/dev/null 2>&1; then
    printf "  %-14s %s\n" "$t" "$("$t" --version 2>&1 | head -1)"
  else
    printf "  %-14s (없음)\n" "$t"
  fi
done

echo "--- Perl / CPAN 모듈 ---"
"$PERL_BIN" -e '
  printf "  %-22s %s\n", "perl", $];
  for my $m (qw(App::cpanminus Moose Moo DBI Perl::LanguageServer Perl::Tidy
                Perl::Critic Tk Specio DateTime AnyEvent JSON YAML PPI
                Path::Tiny List::MoreUtils Try::Tiny Readonly)) {
    (my $f = $m) =~ s{::}{/}g; $f .= ".pm";
    my $v = eval "require $m; defined \$${m}::VERSION ? \$${m}::VERSION : 1";
    printf "  %-22s %s\n", $m, $@ ? "ERROR" : ($v // "ok");
  }'

echo "--- 한글 폰트 ---"
fc-list :lang=ko family 2>/dev/null | sort -u | head

log "완료"

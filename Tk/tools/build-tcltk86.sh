#!/usr/bin/env bash
# Build an upstream Tcl/Tk 8.6.x development baseline for tk86-porting.
set -euo pipefail

VERSION=${TCLTK_VERSION:-8.6.18}
PREFIX=${PREFIX:-$HOME/.local/tcltk-$VERSION}
WORK=${WORK:-/tmp/opencode/tcltk-$VERSION}
JOBS=${JOBS:-$(nproc)}
CLEAN=0

usage() {
    cat <<'EOF'
Usage: build-tcltk86.sh [--clean] [--jobs N] [--prefix DIR] [--version 8.6.X]

  --clean      Reconfigure and rebuild in the existing source directories.
  --jobs N     Parallel make jobs (default: nproc).
  --prefix DIR Install prefix (default: ~/.local/tcltk-8.6.18).
  --version V  Tcl/Tk 8.6.x version (default: 8.6.18).
  --help       Show this help.

Environment:
  TCLTK_VERSION  Tcl/Tk 8.6.x version.
  PREFIX         Install prefix.
  WORK           Source/download directory.
  TCL_SHA256     Required checksum for a non-reference Tcl source archive.
  TK_SHA256      Required checksum for a non-reference Tk source archive.
  JOBS           Default parallel job count.
EOF
}

while (($#)); do
    case "$1" in
        --clean) CLEAN=1; shift ;;
        --jobs)
            (($# >= 2)) || { echo "error: --jobs requires N" >&2; exit 2; }
            JOBS=$2; shift 2 ;;
        --prefix)
            (($# >= 2)) || { echo "error: --prefix requires DIR" >&2; exit 2; }
            PREFIX=$2; shift 2 ;;
        --version)
            (($# >= 2)) || { echo "error: --version requires 8.6.X" >&2; exit 2; }
            VERSION=$2; shift 2 ;;
        --help|-h) usage; exit 0 ;;
        *) echo "error: unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
done

[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || { echo "error: invalid job count: $JOBS" >&2; exit 2; }
[[ "$VERSION" =~ ^8\.6\.[0-9]+$ ]] || {
    echo "error: only Tcl/Tk 8.6.x versions are supported: $VERSION" >&2
    exit 2
}

if [[ "$VERSION" == 8.6.18 ]]; then
    TCL_SHA256=${TCL_SHA256:-14f9af32b1767ff718477a8f974ad03c34341097e6b43f4ce54644ee974e268e}
    TK_SHA256=${TK_SHA256:-95cd528a80f5e4bdb557af9b14a7197d6860793a3894e25e7c9fad2ed05d4c3c}
else
    : "${TCL_SHA256:?set TCL_SHA256 for Tcl $VERSION}"
    : "${TK_SHA256:?set TK_SHA256 for Tk $VERSION}"
fi

mkdir -p "$WORK"
cd "$WORK"

fetch() {
    local url=$1 file=$2 sha=$3
    if [[ ! -f "$file" ]]; then
        curl -fL --retry 3 -o "$file" "$url"
    fi
    printf '%s  %s\n' "$sha" "$file" | sha256sum -c -
}

TCL_ARCHIVE=tcl$VERSION-src.tar.gz
TK_ARCHIVE=tk$VERSION-src.tar.gz
fetch "https://downloads.sourceforge.net/project/tcl/Tcl/$VERSION/$TCL_ARCHIVE" \
    "$TCL_ARCHIVE" "$TCL_SHA256"
fetch "https://downloads.sourceforge.net/project/tcl/Tcl/$VERSION/$TK_ARCHIVE" \
    "$TK_ARCHIVE" "$TK_SHA256"

[[ -d tcl$VERSION ]] || tar -xzf "$TCL_ARCHIVE"
[[ -d tk$VERSION ]] || tar -xzf "$TK_ARCHIVE"

if ((CLEAN)); then
    make -C "tcl$VERSION/unix" distclean >/dev/null 2>&1 || true
    make -C "tk$VERSION/unix" distclean >/dev/null 2>&1 || true
fi

cd "tcl$VERSION/unix"
./configure --prefix="$PREFIX" CFLAGS="${CFLAGS:--O2 -g -std=gnu11}"
make -j"$JOBS"
make install

cd "../../tk$VERSION/unix"
./configure --prefix="$PREFIX" --with-tcl="$PREFIX/lib" CFLAGS="${CFLAGS:--O2 -g -std=gnu11}"
make -j"$JOBS"
make install

"$PREFIX/bin/tclsh8.6" <<'TCL'
puts "Tcl [info patchlevel]"
TCL
printf 'Tk/Tcl %s installed under %s\n' "$VERSION" "$PREFIX"

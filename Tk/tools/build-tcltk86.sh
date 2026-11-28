#!/usr/bin/env bash
# Build the upstream Tcl/Tk 8.6.18 development baseline for tk86-porting.
set -euo pipefail

VERSION=8.6.18
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
PREFIX=${PREFIX:-$HOME/.local/tcltk-$VERSION}
WORK=${WORK:-/tmp/opencode/tcltk-$VERSION}
JOBS=${JOBS:-$(nproc)}
CLEAN=0

usage() {
    cat <<'EOF'
Usage: build-tcltk86.sh [--clean] [--jobs N] [--prefix DIR]

  --clean      Reconfigure and rebuild in the existing source directories.
  --jobs N     Parallel make jobs (default: nproc).
  --prefix DIR Install prefix (default: ~/.local/tcltk-8.6.18).
  --help       Show this help.

Environment:
  PREFIX       Install prefix.
  WORK         Source/download directory (default: /tmp/opencode/tcltk-8.6.18).
  JOBS         Default parallel job count.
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
        --help|-h) usage; exit 0 ;;
        *) echo "error: unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
done

[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || { echo "error: invalid job count: $JOBS" >&2; exit 2; }

mkdir -p "$WORK"
cd "$WORK"

fetch() {
    local url=$1 file=$2 sha=$3
    if [[ ! -f "$file" ]]; then
        curl -fL --retry 3 -o "$file" "$url"
    fi
    printf '%s  %s\n' "$sha" "$file" | sha256sum -c -
}

fetch https://downloads.sourceforge.net/project/tcl/Tcl/8.6.18/tcl8.6.18-src.tar.gz \
    tcl8.6.18-src.tar.gz 14f9af32b1767ff718477a8f974ad03c34341097e6b43f4ce54644ee974e268e
fetch https://downloads.sourceforge.net/project/tcl/Tcl/8.6.18/tk8.6.18-src.tar.gz \
    tk8.6.18-src.tar.gz 95cd528a80f5e4bdb557af9b14a7197d6860793a3894e25e7c9fad2ed05d4c3c

[[ -d tcl8.6.18 ]] || tar -xzf tcl8.6.18-src.tar.gz
[[ -d tk8.6.18 ]] || tar -xzf tk8.6.18-src.tar.gz

if ((CLEAN)); then
    make -C tcl8.6.18/unix distclean >/dev/null 2>&1 || true
    make -C tk8.6.18/unix distclean >/dev/null 2>&1 || true
fi

cd tcl8.6.18/unix
./configure --prefix="$PREFIX" CFLAGS="${CFLAGS:--O2 -g -std=gnu11}"
make -j"$JOBS"
make install

cd ../../tk8.6.18/unix
./configure --prefix="$PREFIX" --with-tcl="$PREFIX/lib" CFLAGS="${CFLAGS:--O2 -g -std=gnu11}"
make -j"$JOBS"
make install

"$PREFIX/bin/tclsh8.6" <<'TCL'
puts "Tcl [info patchlevel]"
TCL
printf 'Tk/Tcl 8.6.18 installed under %s\n' "$PREFIX"

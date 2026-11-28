#!/usr/bin/env bash
# Reproduce the final Perl/Tk 804.036 C11 build.
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
SRC="$ROOT/src/Tk-804.036"
PERL=${PERL:-/home/jtkim/localperl/bin/perl}
JOBS=${JOBS:-$(nproc)}
CLEAN=0

usage() {
    cat <<'EOF'
Usage: build-c11.sh [--clean] [--jobs N]

  --clean     Run make realclean before configuring when a Makefile exists.
  --jobs N    Use N parallel make jobs (default: nproc).
  --help      Show this help.

Environment:
  PERL        Perl interpreter (default: ~/localperl/bin/perl)
  JOBS        Default parallel job count
EOF
}

while (($#)); do
    case "$1" in
        --clean)
            CLEAN=1
            shift
            ;;
        --jobs)
            if (($# < 2)); then
                echo "error: --jobs requires a value" >&2
                exit 2
            fi
            JOBS=$2
            shift 2
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        *)
            echo "error: unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [[ ! "$JOBS" =~ ^[1-9][0-9]*$ ]]; then
    echo "error: invalid job count: $JOBS" >&2
    exit 2
fi

if [[ ! -x "$PERL" ]]; then
    echo "error: Perl interpreter not executable: $PERL" >&2
    exit 2
fi

cd "$SRC"

if ((CLEAN)) && [[ -f Makefile ]]; then
    make realclean
fi

"$PERL" Makefile.PL CCFLAGS="-std=gnu11 -Wall"
if ! make -j"$JOBS"; then
    # MakeMaker may request one rerun after regenerating its Makefile.
    make -j"$JOBS"
fi

printf '\nC11 build completed: %s\n' "$SRC"

#!/usr/bin/env python3
"""Apply or check the maintained Perl::Tk source style."""

from __future__ import annotations

import argparse
import concurrent.futures
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
SOURCE_ROOT = "Tk/src/Tk-804.036/"
VENDOR_PREFIXES = (
    SOURCE_ROOT + "JPEG/jpeg/",
    SOURCE_ROOT + "PNG/libpng/",
    SOURCE_ROOT + "PNG/zlib/",
)
C_EXTENSIONS = {".c", ".h"}
PERL_EXTENSIONS = {".pm", ".pl", ".t"}
FIRST_PARTY_SHELLS = {"setup-env.sh", "Tk/tools/build-c11.sh"}
TOP_LEVEL_GENERATED = {
    SOURCE_ROOT + "tkGlue_f.c",
    SOURCE_ROOT + "tkGlue_f.h",
}


def tracked_files() -> list[str]:
    output = subprocess.check_output(["git", "ls-files", "-z"], cwd=ROOT)
    return [name.decode("utf-8", "surrogateescape") for name in output.split(b"\0") if name]


def is_vendor(path: str) -> bool:
    return path.startswith(VENDOR_PREFIXES)


def is_generated_pTk(path: str) -> bool:
    if path in TOP_LEVEL_GENERATED:
        return True
    if not path.startswith(SOURCE_ROOT + "pTk/"):
        return False
    relative = path[len(SOURCE_ROOT + "pTk/") :]
    if "/" not in relative:
        return bool(re.search(r"_f\.(?:c|h)$", relative))
    return False


def style_files(paths: list[str]) -> tuple[list[str], list[str], list[str]]:
    c_files: list[str] = []
    perl_files: list[str] = []
    shell_files: list[str] = []
    for path in paths:
        suffix = Path(path).suffix.lower()
        if is_vendor(path) or is_generated_pTk(path):
            continue
        if suffix in C_EXTENSIONS:
            c_files.append(path)
        elif suffix in PERL_EXTENSIONS:
            # pTk/*.t and the top-level tkGlue.t are mkVFunc templates.
            if suffix == ".t" and ("/t/" not in path) and ("/xt/" not in path):
                continue
            perl_files.append(path)
        elif path in FIRST_PARTY_SHELLS:
            shell_files.append(path)
    return c_files, perl_files, shell_files


def run(command: list[str], *, cwd: Path = ROOT) -> subprocess.CompletedProcess[bytes]:
    return subprocess.run(command, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)


def check_c(path: str, clang_format: str) -> tuple[str, bool, str]:
    proc = run([clang_format, "--dry-run", "--Werror", path])
    return path, proc.returncode == 0, proc.stderr.decode("utf-8", "replace")


def format_c(path: str, clang_format: str) -> tuple[str, bool, str]:
    proc = run([clang_format, "-i", path])
    return path, proc.returncode == 0, proc.stderr.decode("utf-8", "replace")


def perltidy_command(path: str, perltidy: str, profile: str) -> list[str]:
    lines = (ROOT / path).read_bytes().splitlines()
    needs_x = any(line.startswith(b"#!") for line in lines[:20]) and (
        not lines or not lines[0].startswith(b"#!")
    )
    command = [perltidy, f"-pro={profile}"]
    if needs_x:
        command.append("-x")
    command.extend(["-st", path])
    return command


def check_perl(path: str, perltidy: str, profile: str) -> tuple[str, bool, str]:
    proc = run(perltidy_command(path, perltidy, profile))
    if proc.returncode != 0:
        return path, False, proc.stderr.decode("utf-8", "replace")
    original = (ROOT / path).read_bytes()
    return path, original == proc.stdout, "perltidy output differs"


def format_perl(path: str, perltidy: str, profile: str) -> tuple[str, bool, str]:
    current = (ROOT / path).read_bytes()
    for _ in range(4):
        proc = run(perltidy_command(path, perltidy, profile))
        if proc.returncode != 0:
            return path, False, proc.stderr.decode("utf-8", "replace")
        if proc.stdout == current:
            return path, True, ""
        (ROOT / path).write_bytes(proc.stdout)
        current = proc.stdout
    return path, False, "perltidy did not converge to stable output"


def check_shell(path: str) -> tuple[str, bool, str]:
    proc = run(["bash", "-n", path])
    return path, proc.returncode == 0, proc.stderr.decode("utf-8", "replace")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--apply", action="store_true", help="format maintained sources in place")
    mode.add_argument("--check", action="store_true", help="fail if a maintained source is not formatted")
    parser.add_argument("--jobs", type=int, default=min(8, os.cpu_count() or 1))
    parser.add_argument("--clang-format", default=shutil.which("clang-format"))
    parser.add_argument("--perltidy", default=shutil.which("perltidy"))
    args = parser.parse_args()

    if args.jobs < 1:
        parser.error("--jobs must be at least 1")
    if not args.clang_format:
        parser.error("clang-format not found; use --clang-format PATH")
    if not args.perltidy:
        parser.error("perltidy not found; use --perltidy PATH")

    c_files, perl_files, shell_files = style_files(tracked_files())
    profile = str(ROOT / ".perltidyrc")
    tasks: list[tuple[str, object]] = []
    for path in c_files:
        action = format_c if args.apply else check_c
        tasks.append(("C", (action, path, args.clang_format)))
    for path in perl_files:
        action = format_perl if args.apply else check_perl
        tasks.append(("Perl", (action, path, args.perltidy, profile)))
    for path in shell_files:
        tasks.append(("shell", (check_shell, path)))

    failures: list[tuple[str, str, str]] = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        futures = [(kind, pool.submit(function, *params)) for kind, (function, *params) in tasks]
        for kind, future in futures:
            path, ok, detail = future.result()
            if not ok:
                failures.append((kind, path, detail.strip()))

    action = "Formatted" if args.apply else "Checked"
    print(f"{action} {len(c_files)} C/H, {len(perl_files)} Perl, {len(shell_files)} shell files")
    if failures:
        for kind, path, detail in failures:
            print(f"{kind}: {path}")
            if detail:
                print(detail)
        return 1
    print("Style check passed" if args.check else "Style applied")
    return 0


if __name__ == "__main__":
    sys.exit(main())

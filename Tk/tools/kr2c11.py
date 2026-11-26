#!/usr/bin/env python3
"""
K&R → C11 함수 프로토타입 변환기 (Perl/Tk 포팅 도구)

Perl::Tk 804.036의 mTk/*.c 소스에 있는 K&R 함수 정의를 C11 프로토타입으로 변환한다.

    K&R:
        static int
        TkcCreateBitmap(interp, canvas)
            Tcl_Interp *interp;   /* comment */
            Tk_Canvas canvas;
        {

    C11:
        static int
        TkcCreateBitmap(Tcl_Interp *interp, Tk_Canvas canvas)
        {

파라미터 선언 뒤의 주석(단일/다중 행)을 처리한다.

사용법:
    python3 kr2c11.py FILE.c ...      # 파일(들)을 제자리 변환
    python3 kr2c11.py --check DIR     # 변환 대상 검출만 (변경 없음)
"""
import re
import sys
import os

# K&R 헤더: NAME(param1, param2, ...) — 괄호 안에 타입(별표/키워드)이 없음
# 괄호 내부 공백(예: "( stack, elem )")도 허용
HEADER = re.compile(
    r'^(\s*[A-Za-z_]\w*(?:[ *]+[A-Za-z_]\w*)*\s*\()'   # (1) 이름 부분: "Window TryChildren ("
    r'\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*'     # (2) 매개변수 이름 목록
    r'(\))\s*$'                                          # (3) 닫는 괄호
)


def strip_comments(text):
    """/* ... */ (다중 행 포함)과 // 주석 제거."""
    text = re.sub(r'/\*.*?\*/', ' ', text, flags=re.DOTALL)
    text = re.sub(r'//[^\n]*', ' ', text)
    return text


def build_prototype(params, decls):
    """매개변수 이름 목록과 (주석 제거·';' 분해된) 타입 선언들로 프로토타입을 만든다.

    각 선언은 "TYPE NAME[, NAME...]" 형태. 처리 못 하면 None.
    """
    items = []  # (type, name, array_suffix)
    for dl in decls:
        segs = [s.strip() for s in dl.split(',') if s.strip()]
        base_type = None
        for idx, seg in enumerate(segs):
            toks = seg.split()
            if not toks:
                return None
            name_tok = toks[-1]
            stars = ''
            while name_tok.startswith('*'):
                stars += '*'
                name_tok = name_tok[1:]
            array = ''
            while name_tok.endswith(']'):
                lb = name_tok.rfind('[')
                if lb < 0:
                    return None
                array = name_tok[lb:] + array
                name_tok = name_tok[:lb]
            if not name_tok or '(' in name_tok:
                return None  # 함수 포인터는 건너뛴다
            type_prefix = ' '.join(toks[:-1])
            if idx == 0:
                base_type = type_prefix
                t = (type_prefix + ' ' + stars).strip() if type_prefix else stars
            else:
                t = ((base_type or '') + ' ' + stars).strip()
            items.append((t, name_tok, array))

    name_to = {}
    for t, name, array in items:
        name_to[name] = (t, array)

    result = []
    for p in params:
        if p not in name_to:
            return None
        t, array = name_to[p]
        s = (f"{t} {p}".strip() if t else p) + array
        result.append(s)
    return ', '.join(result)


def convert_text(text):
    lines = text.splitlines(keepends=True)
    out = []
    i = 0
    n = len(lines)
    count = 0
    while i < n:
        line = lines[i]
        stripped = line.rstrip('\r\n')
        m = HEADER.match(stripped)
        if m and m.group(2):
            params = [x.strip() for x in m.group(2).split(',')]
            # 헤더 다음부터 '{'까지를 선언 블록으로 수집
            j = i + 1
            block_lines = []
            has_directive = False
            while j < n:
                dl = lines[j].rstrip('\r\n').strip()
                if dl == '' or dl == '{':
                    break
                if dl.startswith('#'):
                    # 전처리기 지시문(#ifdef 등)이 있는 함수는 건너뛴다 (조건부 시그니처)
                    has_directive = True
                    break
                block_lines.append(lines[j])
                j += 1
            if (not has_directive) and j < n and lines[j].strip() == '{' and block_lines:
                block = strip_comments(''.join(block_lines))
                decls = [d.strip() for d in block.split(';') if d.strip()]
                proto = build_prototype(params, decls)
                if proto is not None:
                    indent = ' ' * (len(stripped) - len(stripped.lstrip()))
                    out.append(f"{indent}{m.group(1)}{proto}{m.group(3)}\n")
                    count += 1
                    i = j  # '{' 줄로 이동
                    continue
        out.append(line)
        i += 1
    return ''.join(out), count


def main():
    args = sys.argv[1:]
    check_only = '--check' in args
    args = [a for a in args if a != '--check']

    total = 0
    for path in args:
        if os.path.isdir(path):
            files = []
            for dp, _, fn in os.walk(path):
                for f in fn:
                    if f.endswith('.c'):
                        files.append(os.path.join(dp, f))
        else:
            files = [path]

        for f in sorted(files):
            with open(f, encoding='utf-8', errors='replace') as fh:
                text = fh.read()
            new, cnt = convert_text(text)
            if cnt:
                total += cnt
                if check_only:
                    print(f"{cnt:4d}  {f}")
                else:
                    with open(f, 'w', encoding='utf-8') as fh:
                        fh.write(new)
                    print(f"변환 {cnt:4d}  {f}")
    print(f"합계: {total}개 K&R 함수")


if __name__ == '__main__':
    main()

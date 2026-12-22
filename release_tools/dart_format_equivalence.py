#!/usr/bin/env python3
"""Proves that a formatting pass changed layout only.

Usage: python3 -I release_tools/dart_format_equivalence.py BEFORE_DIR AFTER_DIR

Compares every .dart file under BEFORE_DIR with the same path under AFTER_DIR
as token streams:
  * string literals must be byte-identical, except for whitespace inside
    ${...} interpolations (that part is code);
  * comments are compared with whitespace collapsed;
  * code is compared token by token, ignoring whitespace and trailing commas
    (the tall formatter adds and removes those);
  * the only other change allowed is wrapping ONE statement that directly
    follows if/for/while/else/do in `{ }`, which is what
    `dart fix --code=curly_braces_in_flow_control_structures` does. Braces
    around several statements, or around a nested `if`, are reported.
Exit 0 when every file passes, 1 otherwise.
"""
import os
import re
import sys

CODE_TOKEN = re.compile(r'[A-Za-z_$][\w$]*|\d[\w.]*|\S')
CLOSERS = {')', ']', '}'}


def _interp_normalise(lit):
    out, k = [], 0
    while k < len(lit):
        if lit[k] == '\\':
            out.append(lit[k:k + 2]); k += 2; continue
        if lit.startswith('${', k):
            d, m = 1, k + 2
            while m < len(lit) and d:
                d += {'{': 1, '}': -1}.get(lit[m], 0); m += 1
            inner = re.sub(r'\s+', '', lit[k:m])
            out.append(re.sub(r',(?=[)\]}])', '', inner)); k = m; continue
        out.append(lit[k]); k += 1
    return ''.join(out)


def tokens(src):
    toks, i, n, code = [], 0, len(src), []

    def flush():
        if code:
            toks.extend(('c', t) for t in CODE_TOKEN.findall(''.join(code)))
            code.clear()

    while i < n:
        if src.startswith('//', i):
            j = src.find('\n', i); j = n if j < 0 else j
            flush(); toks.append(('m', src[i:j].rstrip())); i = j; continue
        if src.startswith('/*', i):
            j = src.find('*/', i); j = n if j < 0 else j + 2
            flush(); toks.append(('m', re.sub(r'\s+', ' ', src[i:j]))); i = j; continue
        ch = src[i]
        if ch in '\'"':
            raw = i > 0 and src[i - 1] == 'r' and not (i > 1 and (src[i - 2].isalnum() or src[i - 2] == '_'))
            q = src[i:i + 3] if src[i:i + 3] in ("'''", '"""') else ch
            j = i + len(q)
            while j < n:
                if not raw and src[j] == '\\':
                    j += 2; continue
                if src.startswith(q, j):
                    j += len(q); break
                if not raw and src.startswith('${', j):
                    d = 1; j += 2
                    while j < n and d:
                        d += {'{': 1, '}': -1}.get(src[j], 0); j += 1
                    continue
                j += 1
            lit = src[i:j]
            flush(); toks.append(('s', lit if raw else _interp_normalise(lit))); i = j; continue
        code.append(ch); i += 1
    flush()
    # Drop trailing commas: a ',' whose next code token is a closer.
    out = []
    for idx, t in enumerate(toks):
        if t == ('c', ','):
            nxt = next((u for u in toks[idx + 1:] if u[0] != 'm'), None)
            if nxt and nxt[0] == 'c' and nxt[1] in CLOSERS:
                continue
        out.append(t)
    return out


OPEN = {'(': ')', '[': ']', '{': '}'}


def strip_single_statement_braces(toks):
    """Removes `{` `}` around exactly one statement that directly follows an
    if/for/while header, `else` or `do`. Such a block means the same as the
    bare statement. A block whose statement is itself an `if` is kept (the
    dangling-else case), as is any block with more than one statement."""
    match, stack = {}, []
    for i, (kind, t) in enumerate(toks):
        if kind != 'c':
            continue
        if t in OPEN:
            stack.append(i)
        elif t in CLOSERS and stack:
            match[stack.pop()] = i
    drop = set()
    for i, (kind, t) in enumerate(toks):
        if (kind, t) != ('c', '{') or i not in match or i == 0:
            continue
        prev = toks[i - 1]
        header = prev in (('c', 'else'), ('c', 'do'))
        if prev == ('c', ')'):
            opener = next((o for o, c in match.items() if c == i - 1 and toks[o][1] == '('), None)
            header = opener is not None and opener > 0 and toks[opener - 1] in (('c', 'if'), ('c', 'for'), ('c', 'while'))
        if not header:
            continue
        j = match[i]
        body = toks[i + 1:j]
        if not body or body[0] == ('c', 'if'):
            continue
        depth, ends = 0, []
        for k, (bk, bt) in enumerate(body):
            if bk != 'c':
                continue
            if bt in OPEN:
                depth += 1
            elif bt in CLOSERS:
                depth -= 1
            elif bt == ';' and depth == 0:
                ends.append(k)
        if ends == [len(body) - 1]:
            drop.update((i, j))
    return [t for k, t in enumerate(toks) if k not in drop], len(drop) // 2


def compare(before_root, after_root):
    files = failures = braces = 0
    for root, _, names in os.walk(before_root):
        for name in sorted(names):
            if not name.endswith('.dart'):
                continue
            before = os.path.join(root, name)
            after = os.path.join(after_root, os.path.relpath(before, before_root))
            rel = os.path.relpath(before, before_root)
            files += 1
            if not os.path.exists(after):
                print(f'MISSING {after}'); failures += 1; continue
            a, na = strip_single_statement_braces(tokens(open(before, encoding='utf8').read()))
            b, nb = strip_single_statement_braces(tokens(open(after, encoding='utf8').read()))
            braces += nb - na
            if a != b:
                failures += 1
                k = next((x for x in range(min(len(a), len(b))) if a[x] != b[x]), min(len(a), len(b)))
                print(f'CHANGED {rel}: {a[max(0, k - 3):k + 3]} -> {b[max(0, k - 3):k + 3]}')
    print(f'files={files} braces_added_around_single_statements={braces} changed_files={failures}')
    return failures == 0


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    sys.exit(0 if compare(sys.argv[1], sys.argv[2]) else 1)

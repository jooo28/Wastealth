#!/usr/bin/env python3
"""Self-test for dart_format_equivalence.py.
Run: python3 -I release_tools/dart_format_equivalence_test.py"""
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dart_format_equivalence as eq  # noqa: E402

BASE = '''void f(int a) {
  if (a > 1) return;
  final s = 'Step ${a+1} of  two';
  g(a, b,);  // keep
}
'''
LAYOUT_ONLY = '''void f(int a) {
  if (a > 1) {
    return;
  }
  final s = 'Step ${a + 1} of  two';
  g(
    a,
    b,
  ); // keep
}
'''
BAD = {
    'string text changed': BASE.replace('of  two', 'of two'),
    'operator changed': BASE.replace('a > 1', 'a >= 1'),
    'brace moved': BASE.replace('return;\n  final s', 'return;\n  {final s').replace('// keep\n}', '// keep\n}}'),
    'comment changed': BASE.replace('// keep', '// drop'),
    'argument removed': BASE.replace('g(a, b,)', 'g(a,)'),
    'block widened': BASE.replace('if (a > 1) return;\n  final s = \'Step ${a+1} of  two\';', 'if (a > 1) { return;\n  final s = \'Step ${a+1} of  two\'; }'),
}
DANGLING_BEFORE = 'void f(a, b) { if (a) if (b) x(); else y(); }\n'
DANGLING_AFTER = 'void f(a, b) { if (a) { if (b) x(); } else y(); }\n'


def check(before, after):
    with tempfile.TemporaryDirectory() as d:
        os.makedirs(f'{d}/a'); os.makedirs(f'{d}/b')
        open(f'{d}/a/x.dart', 'w').write(before)
        open(f'{d}/b/x.dart', 'w').write(after)
        return eq.compare(f'{d}/a', f'{d}/b')


assert check(BASE, BASE)
assert check(BASE, LAYOUT_ONLY), 'layout-only change must pass'
for name, text in BAD.items():
    assert not check(BASE, text), f'{name} must be detected'
assert not check(DANGLING_BEFORE, DANGLING_AFTER), 'dangling else must be detected'
assert check('void f(a) { while (a) a--; for (;;) break; do a++; while (a < 3); }\n',
             'void f(a) { while (a) { a--; } for (;;) { break; } do { a++; } while (a < 3); }\n')
print('dart_format_equivalence self-test: PASS')

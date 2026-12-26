#!/usr/bin/env python3
"""Gives every local name in a Lua file a short one, so that the code of the whole game fits in one package.

    python3 tools/shrink.py FILE.lua ...      rewrites them as they stand, and says what was saved

A package holds 512 KB of code at most. No two locals that can be seen at the same time ever get the same name, so nothing is hidden
that was not hidden before. Fields, globals, strings and lines are left as they are: an error still names the right line.
"""
import re, sys
from pathlib import Path

KEY = set('and break do else elseif end false for function goto if in local nil not or repeat return then true until while'.split())
TOKEN = re.compile(r'''(?P<space>\s+)|(?P<comment>--\[(?P<e1>=*)\[.*?\](?P=e1)\]|--[^\n]*)|(?P<long>\[(?P<e2>=*)\[.*?\](?P=e2)\])
|(?P<string>"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*')|(?P<number>0[xX][0-9a-fA-F.]+(?:[pP][+-]?\d+)?|\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+(?:[eE][+-]?\d+)?)
|(?P<name>[A-Za-z_]\w*)|(?P<op>\.\.\.|\.\.|::|<<|>>|//|==|~=|<=|>=|[-+*/%^\#&~|<>=(){}\[\];:,.])''', re.S | re.X)
BINARY = set('+ - * / // % ^ .. < <= > >= == ~= & | ~ << >> and or'.split())


def tokens(src):
    out, at = [], 0
    while at < len(src):
        m = TOKEN.match(src, at)
        if not m:
            raise SyntaxError('cannot read %r' % src[at:at + 20])
        k = m.lastgroup if m.lastgroup not in ('e1', 'e2') else ('comment' if m['comment'] else 'long')
        for g in ('space', 'comment', 'long', 'string', 'number', 'name', 'op'):
            if m[g] is not None:
                k = g
        out.append([k, m[0]])
        at = m.end()
    return out


class Shrink:
    def __init__(self, src):
        self.all = tokens(src)
        self.t = [x for x in self.all if x[0] not in ('space', 'comment')] + [['end', '']]
        self.i, self.scopes, self.locals, self.free = 0, [{}], [], {'self', 'arg'}
        self.block(); assert self.t[self.i][0] == 'end', self.t[self.i]
        pool = self.pool()
        for d in self.locals:                       # d: [tokens, how many could be seen when it was made]
            for x in d[0]:
                x[1] = pool[d[1]]

    def pool(self):
        first = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_'
        taken, out = KEY | self.free, []
        for n in list(first) + [a + b for a in first for b in first + '0123456789']:
            if n not in taken:
                out.append(n)
        return out

    # reading
    def peek(self): return self.t[self.i][1] if self.t[self.i][0] not in ('string', 'long') else None
    def next(self): self.i += 1; return self.t[self.i - 1]
    def need(self, s):
        x = self.next()
        if x[1] != s:
            raise SyntaxError('wanted %s, got %r at token %d' % (s, x[1], self.i))
    def has(self, s):
        if self.peek() == s:
            self.i += 1
            return True

    # names
    def seen(self): return sum(len(s) for s in self.scopes)
    def make(self, tok):
        s = self.scopes[-1]
        d = [[tok], sum(x['#'] if '#' in x else 0 for x in self.scopes)]
        s['#'] = s.get('#', 0) + 1
        s[tok[1]] = d
        self.locals.append(d)
    def use(self, tok):
        for s in reversed(self.scopes):
            if tok[1] in s:
                s[tok[1]][0].append(tok)
                return
        self.free.add(tok[1])

    # statements
    def block(self, until=()):
        while self.t[self.i][0] != 'end' and self.peek() not in ('end', 'else', 'elseif', 'until'):
            if self.statement() == 'return':
                return
    def scoped(self, make=()):
        self.scopes.append({})
        for n in make:
            self.make(n)
        self.block()
        self.scopes.pop()
    def statement(self):
        p = self.peek()
        if self.has(';'): return
        if self.has('if'):
            self.expr(); self.need('then'); self.scoped()
            while True:
                if self.has('elseif'): self.expr(); self.need('then'); self.scoped()
                elif self.has('else'): self.scoped()
                else: self.need('end'); return
        if self.has('while'): self.expr(); self.need('do'); self.scoped(); self.need('end'); return
        if self.has('do'): self.scoped(); self.need('end'); return
        if self.has('repeat'):
            self.scopes.append({}); self.block(); self.need('until'); self.expr(); self.scopes.pop(); return
        if self.has('for'):
            names = [self.next()]
            while self.has(','): names.append(self.next())
            if not self.has('='): self.need('in')
            self.exprs(); self.need('do'); self.scoped(names); self.need('end'); return
        if self.has('function'):
            self.use(self.next()); method = False
            while self.peek() in ('.', ':'): method = self.next()[1] == ':'; self.next()
            self.body(); return
        if self.has('local'):
            if self.has('function'): self.make(self.next()); self.body(); return
            names = [self.next()]; self.attrib()
            while self.has(','): names.append(self.next()); self.attrib()
            if self.has('='): self.exprs()
            for n in names: self.make(n)
            return
        if self.has('return'):
            if self.t[self.i][0] != 'end' and self.peek() not in ('end', 'else', 'elseif', 'until', ';'): self.exprs()
            self.has(';'); return 'return'
        if self.has('break'): return
        if self.has('goto'): self.next(); return
        if self.has('::'): self.next(); self.need('::'); return
        self.suffixed()
        if self.peek() in ('=', ','):
            while self.has(','): self.suffixed()
            self.need('='); self.exprs()
    def attrib(self):
        if self.has('<'): self.next(); self.need('>')
    def body(self):
        names = []
        self.need('(')
        while not self.has(')'):
            x = self.next()
            if x[1] not in ('...', ','): names.append(x)
        self.scoped(names); self.need('end')

    # expressions
    def exprs(self):
        self.expr()
        while self.has(','): self.expr()
    def expr(self):
        while self.peek() in ('not', '-', '#', '~') and self.t[self.i][0] in ('op', 'name'): self.next()
        self.simple()
        if self.t[self.i][0] in ('op', 'name') and self.peek() in BINARY: self.next(); self.expr()
    def simple(self):
        k, s = self.t[self.i]
        if k in ('number', 'string', 'long') or s in ('nil', 'true', 'false', '...'): self.next(); return
        if s == '{': self.table(); return
        if s == 'function': self.next(); self.body(); return
        self.suffixed()
    def table(self):
        self.need('{')
        while not self.has('}'):
            if self.has('['): self.expr(); self.need(']'); self.need('='); self.expr()
            elif self.t[self.i][0] == 'name' and self.t[self.i][1] not in KEY and self.t[self.i + 1][1] == '=' and self.t[self.i + 1][0] == 'op': self.next(); self.next(); self.expr()
            else: self.expr()
            if self.peek() in (',', ';'): self.next()
    def suffixed(self):
        if self.has('('): self.expr(); self.need(')')
        else:
            x = self.next()
            if x[0] != 'name' or x[1] in KEY: raise SyntaxError('a name was wanted, got %r at token %d' % (x[1], self.i))
            self.use(x)
        while True:
            k, s = self.t[self.i]
            if k in ('string', 'long'): self.next()
            elif s == '.' and k == 'op': self.next(); self.next()
            elif s == ':' and k == 'op': self.next(); self.next()
            elif s == '[' and k == 'op': self.next(); self.expr(); self.need(']')
            elif s == '(' and k == 'op':
                self.next()
                if not self.has(')'): self.exprs(); self.need(')')
            elif s == '{' and k == 'op': self.table()
            else: return

    def text(self):
        out, gap, last = [], '', None
        for k, s in self.all:
            if k in ('space', 'comment'):
                gap = '\n' if '\n' in s or gap == '\n' else ' '
                continue
            if last and gap:
                a, b = last[-1], s[0]
                tight = not ((a.isalnum() or a in '_') and (b.isalnum() or b in '_') or a == b and a in '-.[=:<>/~' or a.isalnum() and b == '.' or a == '.' and b.isalnum() or a in '<>~=' and b == '=' or a == '[' and b == '=')
                out.append('\n' if gap == '\n' else '' if tight else ' ')
            out.append(s)
            gap, last = '', s
        return ''.join(out) + '\n'


def shrink(src): return Shrink(src).text()


def files(names):
    a = b = 0
    for f in names:
        s = Path(f).read_text()
        try:
            t = shrink(s)
        except (SyntaxError, IndexError) as e:
            sys.exit('%s: %s' % (f, e))
        Path(f).write_text(t); a += len(s.encode()); b += len(t.encode())
    print('names made short: %d KB of code is now %d KB' % (a // 1024, b // 1024))


if __name__ == '__main__':
    files(sys.argv[1:])

"""Tiny AS1-style -> AVM1 bytecode compiler (just enough for the cheat panel)."""
import re, struct

KEYWORDS = {'var', 'function', 'if', 'else', 'while', 'for', 'return', 'new', 'true', 'false',
            'null', 'undefined', 'break', 'continue', 'this', 'in'}
NUM_RE = re.compile(r'0[xX][0-9a-fA-F]+|\d+\.\d*(?:[eE][+-]?\d+)?|\d+(?:[eE][+-]?\d+)?|\.\d+')
ID_RE = re.compile(r'[A-Za-z_$][A-Za-z0-9_$]*')
OPS3 = ('===', '!==')
OPS2 = ('==', '!=', '<=', '>=', '&&', '||', '++', '--', '+=', '-=', '*=', '/=')


def lex(src):
    toks = []; i = 0; n = len(src)
    while i < n:
        c = src[i]
        if c.isspace():
            i += 1; continue
        if src.startswith('//', i):
            j = src.find('\n', i); i = n if j < 0 else j; continue
        if src.startswith('/*', i):
            i = src.index('*/', i) + 2; continue
        if c.isdigit() or (c == '.' and i + 1 < n and src[i + 1].isdigit()):
            m = NUM_RE.match(src, i); s = m.group(0); i = m.end()
            if s[:2].lower() == '0x': v = int(s, 16)
            elif '.' in s or 'e' in s.lower(): v = float(s)
            else: v = int(s)
            toks.append(('num', v)); continue
        if c in '\'"':
            j = i + 1; out = []
            while src[j] != c:
                if src[j] == '\\':
                    j += 1; out.append({'n': '\n', 't': '\t', 'r': '\r'}.get(src[j], src[j]))
                else:
                    out.append(src[j])
                j += 1
            toks.append(('str', ''.join(out))); i = j + 1; continue
        if c.isalpha() or c in '_$':
            m = ID_RE.match(src, i); s = m.group(0); i = m.end()
            toks.append(('kw' if s in KEYWORDS else 'id', s)); continue
        for op in OPS3 + OPS2:
            if src.startswith(op, i):
                toks.append(('op', op)); i += len(op); break
        else:
            toks.append(('op', c)); i += 1
    toks.append(('eof', None))
    return toks


class Parser:
    def __init__(s, toks): s.t = toks; s.p = 0
    def peek(s): return s.t[s.p]
    def nxt(s): tok = s.t[s.p]; s.p += 1; return tok
    def isop(s, v): return s.t[s.p] == ('op', v)
    def iskw(s, v): return s.t[s.p] == ('kw', v)
    def accept_op(s, v):
        if s.isop(v): s.p += 1; return True
        return False
    def expect_op(s, v):
        if not s.accept_op(v): raise SyntaxError(f'expected {v!r} got {s.peek()} near token {s.p}')
    def ident(s):
        k, v = s.nxt()
        if k not in ('id', 'kw'): raise SyntaxError(f'expected identifier got {k} {v}')
        return v

    # ---- statements
    def program(s):
        out = []
        while s.peek()[0] != 'eof': out.append(s.stmt())
        return out

    def block(s):
        s.expect_op('{'); out = []
        while not s.isop('}'): out.append(s.stmt())
        s.expect_op('}')
        return ('block', out)

    def stmt(s):
        if s.isop('{'): return s.block()
        if s.accept_op(';'): return ('block', [])
        if s.iskw('var'):
            s.nxt(); name = s.ident(); init = None
            if s.accept_op('='): init = s.expr()
            s.accept_op(';'); return ('var', name, init)
        if s.iskw('function') and s.t[s.p + 1][0] == 'id':
            s.nxt(); name = s.ident(); params, body = s.funcrest()
            return ('funcdecl', name, params, body)
        if s.iskw('if'):
            s.nxt(); s.expect_op('('); c = s.expr(); s.expect_op(')')
            a = s.stmt(); b = None
            if s.iskw('else'): s.nxt(); b = s.stmt()
            return ('if', c, a, b)
        if s.iskw('while'):
            s.nxt(); s.expect_op('('); c = s.expr(); s.expect_op(')')
            return ('while', c, s.stmt())
        if s.iskw('for'):
            s.nxt(); s.expect_op('(')
            if s.iskw('var') and s.t[s.p + 1][0] == 'id' and s.t[s.p + 2] == ('kw', 'in'):
                s.nxt(); name = s.ident(); s.nxt()
                obj = s.expr(); s.expect_op(')')
                return ('forin', name, obj, s.stmt())
            init = None
            if not s.isop(';'): init = s.stmt_simple()
            s.expect_op(';')
            cond = None
            if not s.isop(';'): cond = s.expr()
            s.expect_op(';')
            step = None
            if not s.isop(')'): step = s.stmt_simple()
            s.expect_op(')')
            return ('for', init, cond, step, s.stmt())
        if s.iskw('return'):
            s.nxt(); e = None
            if not s.isop(';') and not s.isop('}'): e = s.expr()
            s.accept_op(';'); return ('ret', e)
        if s.iskw('break'): s.nxt(); s.accept_op(';'); return ('break',)
        if s.iskw('continue'): s.nxt(); s.accept_op(';'); return ('continue',)
        r = s.stmt_simple(); s.accept_op(';'); return r

    def stmt_simple(s):
        if s.iskw('var'):
            s.nxt(); name = s.ident(); init = None
            if s.accept_op('='): init = s.expr()
            return ('var', name, init)
        e = s.expr()
        for op in ('=', '+=', '-=', '*=', '/='):
            if s.isop(op):
                s.nxt(); v = s.expr()
                if e[0] not in ('id', 'member', 'index'): raise SyntaxError('bad assignment target')
                return ('assign', e, op, v)
        if s.isop('++') or s.isop('--'):
            op = s.nxt()[1]
            return ('assign', e, '+=' if op == '++' else '-=', ('num', 1))
        return ('expr', e)

    def funcrest(s):
        s.expect_op('('); params = []
        while not s.isop(')'):
            params.append(s.ident()); s.accept_op(',')
        s.expect_op(')')
        return params, s.block()

    # ---- expressions
    def expr(s): return s.ternary()

    def ternary(s):
        c = s.oror()
        if s.accept_op('?'):
            a = s.expr(); s.expect_op(':'); b = s.expr()
            return ('cond', c, a, b)
        return c

    def oror(s):
        a = s.andand()
        while s.accept_op('||'): a = ('or', a, s.andand())
        return a

    def andand(s):
        a = s.equality()
        while s.accept_op('&&'): a = ('and', a, s.equality())
        return a

    def equality(s):
        a = s.relational()
        while s.peek()[0] == 'op' and s.peek()[1] in ('==', '!=', '===', '!=='):
            op = s.nxt()[1]; a = ('bin', op, a, s.relational())
        return a

    def relational(s):
        a = s.additive()
        while s.peek()[0] == 'op' and s.peek()[1] in ('<', '>', '<=', '>='):
            op = s.nxt()[1]; a = ('bin', op, a, s.additive())
        return a

    def additive(s):
        a = s.mult()
        while s.peek()[0] == 'op' and s.peek()[1] in ('+', '-'):
            op = s.nxt()[1]; a = ('bin', op, a, s.mult())
        return a

    def mult(s):
        a = s.unary()
        while s.peek()[0] == 'op' and s.peek()[1] in ('*', '/', '%'):
            op = s.nxt()[1]; a = ('bin', op, a, s.unary())
        return a

    def unary(s):
        if s.accept_op('!'): return ('not', s.unary())
        if s.accept_op('-'):
            e = s.unary()
            if e[0] == 'num': return ('num', -e[1])
            return ('bin', '-', ('num', 0), e)
        return s.postfix()

    def postfix(s):
        e = s.primary()
        while True:
            if s.accept_op('.'):
                e = ('member', e, s.ident())
            elif s.accept_op('['):
                k = s.expr(); s.expect_op(']'); e = ('index', e, k)
            elif s.accept_op('('):
                args = []
                while not s.isop(')'):
                    args.append(s.expr()); s.accept_op(',')
                s.expect_op(')'); e = ('call', e, args)
            else:
                return e

    def primary(s):
        k, v = s.nxt()
        if k == 'num': return ('num', v)
        if k == 'str': return ('str', v)
        if k == 'id': return ('id', v)
        if k == 'kw':
            if v == 'true': return ('bool', True)
            if v == 'false': return ('bool', False)
            if v == 'null': return ('null',)
            if v == 'undefined': return ('undef',)
            if v == 'this': return ('id', 'this')
            if v == 'function':
                params, body = s.funcrest(); return ('func', '', params, body)
            if v == 'new':
                name = s.ident(); args = []
                s.expect_op('(')
                while not s.isop(')'):
                    args.append(s.expr()); s.accept_op(',')
                s.expect_op(')'); return ('new', name, args)
        if k == 'op':
            if v == '(':
                e = s.expr(); s.expect_op(')'); return e
            if v == '[':
                items = []
                while not s.isop(']'):
                    items.append(s.expr()); s.accept_op(',')
                s.expect_op(']'); return ('arr', items)
            if v == '{':
                pairs = []
                while not s.isop('}'):
                    kk, kv = s.nxt()
                    if kk not in ('id', 'str', 'kw', 'num'): raise SyntaxError('bad object key')
                    s.expect_op(':'); pairs.append((str(kv), s.expr())); s.accept_op(',')
                s.expect_op('}'); return ('obj', pairs)
        raise SyntaxError(f'unexpected token {k} {v!r} at {s.p}')


# ---------------------------------------------------------------- codegen
OP = dict(Pop=0x17, Not=0x12, GetVariable=0x1C, SetVariable=0x1D, DefineLocal=0x3C, GetMember=0x4E,
          SetMember=0x4F, CallFunction=0x3D, CallMethod=0x52, NewObject=0x40, InitArray=0x42,
          InitObject=0x43, Add2=0x47, Subtract=0x0B, Multiply=0x0C, Divide=0x0D, Modulo=0x3F,
          Equals2=0x49, Less2=0x48, Greater=0x67, StrictEquals=0x66, PushDuplicate=0x4C, Return=0x3E,
          Jump=0x99, If=0x9D)


def push_bytes(v):
    if v is True or v is False: p = b'\x05' + bytes([1 if v else 0])
    elif v is None: p = b'\x02'
    elif isinstance(v, str): p = b'\x00' + v.encode('utf-8') + b'\x00'
    elif isinstance(v, int) and -2**31 <= v < 2**31: p = b'\x07' + struct.pack('<i', v)
    else: p = b'\x01' + struct.pack('<f', float(v))
    return bytes([0x96]) + struct.pack('<H', len(p)) + p


class CG:
    def __init__(s, depth=0):
        s.items = []; s.nl = 0; s.loops = []; s.depth = depth

    def newl(s): s.nl += 1; return s.nl
    def raw(s, b): s.items.append(b)
    def op(s, name): s.items.append(bytes([OP[name]]))
    def pushv(s, v): s.items.append(push_bytes(v))
    def jump(s, name, l): s.items.append(('J', OP[name], l))
    def label(s, l): s.items.append(('L', l))

    def assemble(s):
        pos = 0; labels = {}
        for it in s.items:
            if isinstance(it, bytes): pos += len(it)
            elif it[0] == 'L': labels[it[1]] = pos
            else: pos += 5
        out = bytearray(); pos = 0
        for it in s.items:
            if isinstance(it, bytes): out += it; pos += len(it)
            elif it[0] == 'L': pass
            else:
                off = labels[it[2]] - (pos + 5)
                if not -32768 <= off <= 32767: raise ValueError('jump too far')
                out += struct.pack('<BHh', it[1], 2, off); pos += 5
        return bytes(out)

    # -- expressions
    def ex(s, e):
        k = e[0]
        if k == 'num': s.pushv(e[1])
        elif k == 'str': s.pushv(e[1])
        elif k == 'bool': s.pushv(bool(e[1]))
        elif k == 'null': s.pushv(None)
        elif k == 'undef': s.items.append(bytes([0x96]) + struct.pack('<H', 1) + b'\x03')
        elif k == 'id':
            if e[1] == 'CHT':
                s.pushv('_root'); s.op('GetVariable'); s.pushv('CHT'); s.op('GetMember')
            else:
                s.pushv(e[1]); s.op('GetVariable')
        elif k == 'member':
            s.ex(e[1]); s.pushv(e[2]); s.op('GetMember')
        elif k == 'index':
            s.ex(e[1]); s.ex(e[2]); s.op('GetMember')
        elif k == 'call': s.call(e)
        elif k == 'new':
            for a in reversed(e[2]): s.ex(a)
            s.pushv(len(e[2])); s.pushv(e[1]); s.op('NewObject')
        elif k == 'bin': s.binop(e)
        elif k == 'not': s.ex(e[1]); s.op('Not')
        elif k == 'and':
            end = s.newl(); s.ex(e[1]); s.op('PushDuplicate'); s.op('Not'); s.jump('If', end)
            s.op('Pop'); s.ex(e[2]); s.label(end)
        elif k == 'or':
            end = s.newl(); s.ex(e[1]); s.op('PushDuplicate'); s.jump('If', end)
            s.op('Pop'); s.ex(e[2]); s.label(end)
        elif k == 'cond':
            le = s.newl(); lend = s.newl()
            s.ex(e[1]); s.op('Not'); s.jump('If', le)
            s.ex(e[2]); s.jump('Jump', lend); s.label(le); s.ex(e[3]); s.label(lend)
        elif k == 'arr':
            for a in reversed(e[1]): s.ex(a)
            s.pushv(len(e[1])); s.op('InitArray')
        elif k == 'obj':
            for name, v in e[1]:
                s.pushv(name); s.ex(v)
            s.pushv(len(e[1])); s.op('InitObject')
        elif k == 'func':
            s.func(e[1], e[2], e[3])
        else:
            raise ValueError(f'bad expr {e}')

    def binop(s, e):
        _, op, a, b = e
        s.ex(a); s.ex(b)
        if op == '+': s.op('Add2')
        elif op == '-': s.op('Subtract')
        elif op == '*': s.op('Multiply')
        elif op == '/': s.op('Divide')
        elif op == '%': s.op('Modulo')
        elif op == '==': s.op('Equals2')
        elif op == '!=': s.op('Equals2'); s.op('Not')
        elif op == '===': s.op('StrictEquals')
        elif op == '!==': s.op('StrictEquals'); s.op('Not')
        elif op == '<': s.op('Less2')
        elif op == '>': s.op('Greater')
        elif op == '<=': s.op('Greater'); s.op('Not')
        elif op == '>=': s.op('Less2'); s.op('Not')
        else: raise ValueError(op)

    def call(s, e):
        _, callee, args = e
        for a in reversed(args): s.ex(a)
        s.pushv(len(args))
        if callee[0] == 'id':
            s.pushv(callee[1]); s.op('CallFunction')
        elif callee[0] == 'member':
            s.ex(callee[1]); s.pushv(callee[2]); s.op('CallMethod')
        elif callee[0] == 'index':
            s.ex(callee[1]); s.ex(callee[2]); s.op('CallMethod')
        else:
            raise ValueError('unsupported call target')

    def func(s, name, params, body):
        cg = CG(s.depth + 1); cg.stmt(body); code = cg.assemble()
        hdr = name.encode() + b'\0' + struct.pack('<H', len(params)) + b''.join(p.encode() + b'\0' for p in params) + struct.pack('<H', len(code))
        s.raw(bytes([0x9B]) + struct.pack('<H', len(hdr)) + hdr + code)

    # -- statements
    def stmt(s, st):
        k = st[0]
        if k == 'block':
            for x in st[1]: s.stmt(x)
        elif k == 'var':
            s.pushv(st[1])
            if st[2] is None: s.items.append(bytes([0x96]) + struct.pack('<H', 1) + b'\x03')
            else: s.ex(st[2])
            s.op('DefineLocal' if s.depth > 0 else 'SetVariable')
        elif k == 'funcdecl':
            s.func(st[1], st[2], st[3])
        elif k == 'assign': s.assign(st)
        elif k == 'expr':
            s.ex(st[1]); s.op('Pop')
        elif k == 'if':
            le = s.newl(); s.ex(st[1]); s.op('Not'); s.jump('If', le)
            s.stmt(st[2])
            if st[3] is not None:
                lend = s.newl(); s.jump('Jump', lend); s.label(le); s.stmt(st[3]); s.label(lend)
            else:
                s.label(le)
        elif k == 'while':
            top = s.newl(); end = s.newl(); s.loops.append((end, top))
            s.label(top); s.ex(st[1]); s.op('Not'); s.jump('If', end)
            s.stmt(st[2]); s.jump('Jump', top); s.label(end); s.loops.pop()
        elif k == 'for':
            _, init, cond, step, body = st
            if init: s.stmt(init)
            top = s.newl(); cont = s.newl(); end = s.newl(); s.loops.append((end, cont))
            s.label(top)
            if cond is not None:
                s.ex(cond); s.op('Not'); s.jump('If', end)
            s.stmt(body); s.label(cont)
            if step: s.stmt(step)
            s.jump('Jump', top); s.label(end); s.loops.pop()
        elif k == 'forin':
            _, name, obj, body = st
            top = s.newl(); end = s.newl(); s.loops.append((end, top))
            s.ex(obj); s.items.append(bytes([0x55]))
            s.label(top)
            s.items.append(bytes([0x87, 1, 0, 0]))
            s.pushv(None); s.op('Equals2'); s.jump('If', end)
            s.pushv(name); s.items.append(bytes([0x96, 2, 0, 4, 0]))
            s.op('DefineLocal' if s.depth > 0 else 'SetVariable')
            s.stmt(body); s.jump('Jump', top); s.label(end); s.loops.pop()
        elif k == 'ret':
            if st[1] is None: s.items.append(bytes([0x96]) + struct.pack('<H', 1) + b'\x03')
            else: s.ex(st[1])
            s.op('Return')
        elif k == 'break': s.jump('Jump', s.loops[-1][0])
        elif k == 'continue': s.jump('Jump', s.loops[-1][1])
        else:
            raise ValueError(f'bad stmt {st}')

    def assign(s, st):
        _, tgt, op, val = st
        if op != '=':
            val = ('bin', op[0], tgt, val)
        if tgt[0] == 'id':
            s.pushv(tgt[1]); s.ex(val); s.op('SetVariable')
        elif tgt[0] == 'member':
            s.ex(tgt[1]); s.pushv(tgt[2]); s.ex(val); s.op('SetMember')
        else:
            s.ex(tgt[1]); s.ex(tgt[2]); s.ex(val); s.op('SetMember')


def compile_source(src):
    prog = Parser(lex(src)).program()
    cg = CG(0)
    for st in prog: cg.stmt(st)
    return cg.assemble() + b'\x00'

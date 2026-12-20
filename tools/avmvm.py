import struct, math
UNDEF=object()
class Obj:
    def __init__(s): s.p={}
class Arr(Obj):
    def __init__(s,a=None): super().__init__(); s.a=a or []
class Func:
    def __init__(s,params,acts,scope): s.params=params; s.acts=acts; s.scope=scope
class Scope:
    def __init__(s,vars,parent=None): s.v=vars; s.parent=parent
class MC(Obj):
    def __init__(s,name=''): super().__init__(); s.p['_name']=name; s.kids={}; s.ops=[]
def tostr(v):
    if v is True: return 'true'
    if v is False: return 'false'
    if v is None: return 'null'
    if v is UNDEF: return 'undefined'
    if isinstance(v,float) and v==int(v) and abs(v)<1e15: return str(int(v))
    if isinstance(v,Arr): return ','.join(tostr(x) for x in v.a)
    return str(v)
def tonum(v):
    if isinstance(v,bool): return 1 if v else 0
    if isinstance(v,(int,float)): return v
    if v is None: return 0
    if isinstance(v,str):
        try: return float(v) if v.strip() else 0
        except: return float('nan')
    return float('nan')
def loose_eq(a,b):
    if (a is None or a is UNDEF) and (b is None or b is UNDEF): return True
    if a is None or a is UNDEF or b is None or b is UNDEF: return False
    if isinstance(a,(Obj,Func)) or isinstance(b,(Obj,Func)) or callable(a) or callable(b): return a is b
    if isinstance(a,str) and isinstance(b,str): return a==b
    return tonum(a)==tonum(b)
def parse(b,start,end):
    p=start; res=[]
    while p<end:
        op=b[p]; off=p; p+=1
        if op==0: break
        if op<0x80: res.append([off,op,None,p]); continue
        ln=struct.unpack('<H',b[p:p+2])[0]; p+=2; a=b[p:p+ln]; p+=ln
        arg=None
        if op==0x96:
            q=0; vals=[]
            while q<len(a):
                t=a[q]; q+=1
                if t==0: e=a.index(b'\0',q); vals.append(a[q:e].decode()); q=e+1
                elif t==1: vals.append(struct.unpack('<f',a[q:q+4])[0]); q+=4
                elif t==2: vals.append(None)
                elif t==3: vals.append(UNDEF)
                elif t==4: vals.append(('reg',a[q])); q+=1
                elif t==5: vals.append(bool(a[q])); q+=1
                elif t==7: vals.append(struct.unpack('<i',a[q:q+4])[0]); q+=4
                else: raise Exception('push type %d'%t)
            arg=vals
        elif op==0x9B:
            e=a.index(b'\0'); name=a[:e].decode(); q=e+1; n=struct.unpack('<H',a[q:q+2])[0]; q+=2; ps=[]
            for _ in range(n): e=a.index(b'\0',q); ps.append(a[q:e].decode()); q=e+1
            cs=struct.unpack('<H',a[q:q+2])[0]
            arg=(name,ps,parse(b,p,p+cs)); p+=cs
        elif op in (0x99,0x9D): arg=struct.unpack('<h',a[:2])[0]
        elif op==0x87: arg=a[0]
        res.append([off,op,arg,p])
    return res
class VM:
    def __init__(s,root,globs): s.root=root; s.g=globs; s.steps=0; s.regs=[None]*4
    def lookup(s,name,sc,this):
        if name=='this': return this
        x=sc
        while x:
            if name in x.v: return x.v[name]
            x=x.parent
        if name in s.root.p: return s.root.p[name]
        if name in s.g: return s.g[name]
        return UNDEF
    def setvar(s,name,val,sc):
        x=sc
        while x:
            if name in x.v: x.v[name]=val; return
            x=x.parent
        s.root.p[name]=val
    def getm(s,o,k):
        if isinstance(o,Arr):
            if k=='length': return len(o.a)
            if isinstance(k,(int,float)) : 
                i=int(k); return o.a[i] if 0<=i<len(o.a) else UNDEF
            if k=='push': return lambda t,args:(o.a.extend(args),len(o.a))[1]
            if k=='pop': return lambda t,args:(o.a.pop() if o.a else UNDEF)
            if k=='join': return lambda t,args:(tostr(args[0]) if args else ',').join(tostr(x) for x in o.a)
        if isinstance(o,str):
            if k=='length': return len(o)
            if k=='charAt': return lambda t,args:o[int(args[0])] if 0<=int(args[0])<len(o) else ''
            if k=='substr': return lambda t,args:o[int(args[0]):int(args[0])+int(args[1])] if len(args)>1 else o[int(args[0]):]
        if isinstance(o,Func) or callable(o):
            if k=='call': return lambda t,args: s.callf(o,args[0],args[1:])
        if isinstance(o,MC):
            if k in o.kids: return o.kids[k]
            for nm,fn in MCMETHODS.items():
                if k==nm: return lambda t,args,fn=fn:fn(s,o,args)
        if isinstance(o,Obj):
            if isinstance(k,(int,float)): k=tostr(k)
            return o.p.get(k,UNDEF)
        return UNDEF
    def setm(s,o,k,v):
        if isinstance(o,Arr) and isinstance(k,(int,float)):
            i=int(k)
            while len(o.a)<=i: o.a.append(UNDEF)
            o.a[i]=v; return
        if isinstance(o,Obj):
            if isinstance(k,(int,float)): k=tostr(k)
            o.p[k]=v
    def callf(s,f,this,args):
        if isinstance(f,Func):
            sc=Scope({},f.scope)
            for i,pn in enumerate(f.params): sc.v[pn]=args[i] if i<len(args) else UNDEF
            return s.run(f.acts,sc,this)
        if callable(f): return f(this,args)
        raise Exception('not callable: %r'%(f,))
    def run(s,acts,sc,this):
        idx={a[0]:i for i,a in enumerate(acts)}; st=[]; i=0
        def pop(): return st.pop()
        while i<len(acts):
            s.steps+=1
            if s.steps>5_000_000: raise Exception('step limit')
            off,op,arg,end=acts[i]; i+=1
            if op==0x96: st.extend([s.regs[x[1]] if isinstance(x,tuple) else x for x in arg])
            elif op==0x17: pop()
            elif op==0x87: s.regs[arg]=st[-1]
            elif op==0x55:
                o=pop(); st.append(None)
                keys=[k for k in (o.p.keys() if isinstance(o,Obj) else [])]
                for k in reversed(keys): st.append(k)
            elif op==0x4C: v=st[-1]; st.append(v)
            elif op==0x1C: st.append(s.lookup(pop(),sc,this))
            elif op==0x1D: v=pop(); n=pop(); s.setvar(n,v,sc)
            elif op==0x3C: v=pop(); n=pop(); sc.v[n]=v
            elif op==0x4E: k=pop(); o=pop(); st.append(s.getm(o,k))
            elif op==0x4F: v=pop(); k=pop(); o=pop(); s.setm(o,k,v)
            elif op==0x3D:
                n=pop(); c=int(pop()); args=[pop() for _ in range(c)]
                f=s.lookup(n,sc,this)
                if f is UNDEF: raise Exception('call undefined function '+str(n))
                st.append(s.callf(f,this,args))
            elif op==0x52:
                n=pop(); o=pop(); c=int(pop()); args=[pop() for _ in range(c)]
                if o is UNDEF or o is None:
                    st.append(UNDEF); continue
                f=s.getm(o,n)
                if f is UNDEF: raise Exception('call undefined method %s on %r'%(n,o))
                st.append(s.callf(f,o,args))
            elif op==0x40:
                n=pop(); c=int(pop()); args=[pop() for _ in range(c)]
                st.append(s.g['__new__'][n](args))
            elif op==0x42: c=int(pop()); st.append(Arr([pop() for _ in range(c)]))
            elif op==0x43:
                c=int(pop()); o=Obj()
                for _ in range(c): v=pop(); k=pop(); o.p[k]=v
                st.append(o)
            elif op==0x9B:
                name,ps,body=arg; f=Func(ps,body,sc)
                if name: s.setvar(name,f,sc)
                else: st.append(f)
            elif op==0x47:
                b=pop(); a=pop()
                if isinstance(a,str) or isinstance(b,str) or isinstance(a,Obj) or isinstance(b,Obj): st.append(tostr(a)+tostr(b))
                else: st.append(tonum(a)+tonum(b))
            elif op==0x0B: b=pop(); a=pop(); st.append(tonum(a)-tonum(b))
            elif op==0x0C: b=pop(); a=pop(); st.append(tonum(a)*tonum(b))
            elif op==0x0D: b=pop(); a=pop(); st.append(tonum(a)/tonum(b))
            elif op==0x3F: b=pop(); a=pop(); st.append(math.fmod(tonum(a),tonum(b)))
            elif op==0x49: b=pop(); a=pop(); st.append(loose_eq(a,b))
            elif op==0x66: b=pop(); a=pop(); st.append(a is b or (type(a)==type(b) and a==b and not isinstance(a,Obj)))
            elif op==0x48:
                b=pop(); a=pop()
                if isinstance(a,str) and isinstance(b,str): st.append(a<b)
                else:
                    x,y=tonum(a),tonum(b); st.append(x<y)
            elif op==0x67:
                b=pop(); a=pop()
                if isinstance(a,str) and isinstance(b,str): st.append(a>b)
                else: st.append(tonum(a)>tonum(b))
            elif op==0x12:
                v=pop(); st.append(not truthy(v))
            elif op==0x99: i=idx.get(end+arg,len(acts))
            elif op==0x9D:
                if truthy(pop()): i=idx.get(end+arg,len(acts))
            elif op==0x3E: return pop()
            else: raise Exception('unsupported op %#x'%op)
        return UNDEF
def truthy(v):
    if v is UNDEF or v is None: return False
    if isinstance(v,str): return tonum(v)!=0 and tonum(v)==tonum(v)
    if isinstance(v,(int,float)): return v!=0 and v==v
    return bool(v)
# ---- mock MovieClip API
def mc_create(vm,o,args):
    n=args[0]; c=MC(n); o.kids[n]=c; c.p['_parent']=o; o.ops.append(('mc',n)); return c
def mc_text(vm,o,args):
    n=args[0]; t=Obj(); t.p['_isTF']=True; o.kids[n]=t; return UNDEF
def mc_remove(vm,o,args):
    par=o.p.get('_parent')
    if par is not None and isinstance(par,MC): par.kids.pop(o.p['_name'],None)
    return UNDEF
MCMETHODS={'createEmptyMovieClip':mc_create,'createTextField':mc_text,'removeMovieClip':mc_remove,
  'beginFill':lambda vm,o,a:UNDEF,'moveTo':lambda vm,o,a:UNDEF,'lineTo':lambda vm,o,a:UNDEF,'endFill':lambda vm,o,a:UNDEF}
MCMETHODS['setNewTextFormat']=lambda vm,o,a:UNDEF

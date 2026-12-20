exec(open('/home/claude/vmtest3.py').read())
for k in ('PCstats_1','PCstats_2','PCstats_3'): root.p.pop(k,None)
keycode[0]=192; vm.callf(listeners[0].p['onKeyDown'],listeners[0],[])
def btnl(): return [b for b in buttons() if 't' in b.kids]
for tab in ['Stats','Items','Spells','Forge','Party','World','Battle','Saves']:
    for b in btnl():
        if b.kids['t'].p.get('text')==tab: click(b); break
    print(tab,'ok',len(btnl()))
tick(); tick(); print('tick ok')

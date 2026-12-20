exec(open('/home/claude/vmtest3.py').read())
fails=[]
def check(n,c):
    print(('PASS ' if c else 'FAIL ')+n)
    if not c: fails.append(n)
def speak(t,a):
    for e in a[0].a:
        if not isinstance(e,Arr): vm.callf(e,root,[])
root.p['speak']=speak
pv=root.p['plotVars']; pv.p['CHAPTER']=6
P=root.p['PCstats_1']; P.p['weapon']='Axe'; P.p['armour']='Platemail'; root.p['money']=777
vm.callf(root.kids['slvTick'].p['onEnterFrame'],root.kids['slvTick'],[])
root.p['area']='temp_house'; root.p['A_sprites']=A(); vm.callf(root.p['DrawParty'],root,[True])
t=root.p['A_sprites'].a[0]; vm.callf(t.p['ExecuteScript'],t,[])
check('stripped',P.p['weapon']=='none' and root.p['money']==0)
key=lambda k:(keycode.__setitem__(0,k),vm.callf(listeners[0].p['onKeyDown'],listeners[0],[]))
def btn(l):
    for b in buttons():
        if 't' in b.kids and b.kids['t'].p.get('text','').startswith(l): return b
key(192)
for l in ['World','Story']: vm.callf(btn(l).p['onRelease'],btn(l),[])
b=btn('Slaver chapter'); check('rescue button present in chapter build',b is not None)
vm.callf(b.p['onRelease'],b,[])
check('belongings returned',P.p['weapon']=='Axe' and P.p['armour']=='Platemail' and root.p['money']==777)
check('allies returned',root.p['PCstats_2'].p.get('model')=='dyn_Wlf')
check('chapter ended',pv.p['SLV']==5)
print('FAILS:',fails or 'none')

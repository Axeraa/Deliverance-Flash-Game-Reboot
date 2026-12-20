exec(open('/home/claude/vmtest3.py').read())
fails=[]
def check(name,cond):
    print(('PASS ' if cond else 'FAIL ')+name)
    if not cond: fails.append(name)
convlog=[]
def speak(t,a):
    conv=a[0]; who=a[1] if len(a)>1 else None
    convlog.append(('SPEAK',who,len(conv.a)))
    for e in conv.a:
        if isinstance(e,Arr): convlog.append(('LINE',tostr(e.a[1]) if len(e.a)>1 else ''))
        else:
            r=vm.callf(e,root,[])
            if r is not True: convlog.append(('FNRET',r))
root.p['speak']=speak
pv=root.p['plotVars']; pv.p['CHAPTER']=6
P=root.p['PCstats_1']
P.p['weapon']=O(blade='IronAxe',hilt='WoodenGrip',gems=A(),name='x'); P.p['armour']='Platemail'; P.p['spells']=A(O(name='Heal I')); P.p['inventory']=Arr([O(item='Potion',amount=3)]+[None]*23)
root.p['money']=5000
vm.callf(root.kids['slvTick'].p['onEnterFrame'],root.kids['slvTick'],[])
check('DrawParty wrapped by chapter hook',root.p['DrawParty'] is not None and root.p['CHT'].p.get('o_DrawParty') is not None)
def enter(area):
    root.p['area']=area; root.p['A_sprites']=A(O(name='junk')); log.append(('ENTER',area))
    vm.callf(root.p['DrawParty'],root,[True])
    return root.p['A_sprites'].a
def names(sp): return [s.p.get('name') for s in sp]
def find(sp,n): return [s for s in sp if s.p.get('name')==n][0]
def talk(spr):
    chk=spr.p.get('PlotConvChecks')
    if chk is not None: vm.callf(chk,spr,[])
    convlog.clear(); speak(None,[spr.p['conv'],spr.p.get('name')])
    return [c[1] for c in convlog if c[0]=='LINE']
# not in chapter -> untouched
sp=enter('tropicia'); check('island areas untouched before capture',names(sp)==['junk'])
sp=enter('villageville'); check('other areas untouched',names(sp)==['junk'])
# capture
pv.p['CHAPTER']=5; sp=enter('temp_house'); check('no trigger before chapter 6',names(sp)==['junk'])
pv.p['CHAPTER']=6; sp=enter('temp_house'); check('capture trigger added in Porton house',names(sp)==['junk','SLV_CAPTURE'])
trig=find(sp,'SLV_CAPTURE'); check('trigger placed on arrival tile (4,10)',trig.p['x']==4 and trig.p['y']==10)
convlog.clear(); vm.callf(trig.p['ExecuteScript'],trig,[])
check('capture dialogue ran',any(c[0]=='SPEAK' for c in convlog))
check('gear stripped: weapon none, tunic, no spells',P.p['weapon']=='none' and P.p['armour']=='Tunic' and len(P.p['spells'].a)==0)
check('gold taken',root.p['money']==0)
check('inventory emptied (24 empty slots)',len(P.p['inventory'].a)==24 and all(x is None for x in P.p['inventory'].a))
check('allies separated',root.p['PCstats_2'].p['model'] is None and root.p['PCstats_3'].p['model'] is None)
check('transition to barracks queued',[l for l in log if l[0]=='TRANS'][-1][1:3]==('tr_Inn',2) or [l for l in log if l[0]=='TRANS'][-1][1]=='tr_Inn')
check('stage 1',pv.p['SLV']==1)
trig2=enter('temp_house'); check('capture does not repeat',names(trig2)==['junk'])
# barracks
sp=enter('tr_Inn'); check('barracks replaced',names(sp)[:1]==['Exit'] and 'Mara' in names(sp) and 'junk' not in names(sp))
wk=find(sp,'SLV_WAKE'); convlog.clear(); vm.callf(wk.p['ExecuteScript'],wk,[]); check('wake scene once',any(c[0]=='SPEAK' for c in convlog))
convlog.clear(); vm.callf(wk.p['ExecuteScript'],wk,[]); check('wake scene not repeated',not convlog)
check('btlChance zeroed on island',root.p['btlChance']==0)
# camp jobs
sp=enter('tropicia'); check('camp has barracks door, no world exit',('Barracks' in names(sp)) and 'ExitToWM' not in names(sp) and 'Hall' in names(sp))
check('hall door locked by day (no door model)',find(sp,'Hall').p['model']=='s_object')
mara_t=lambda sp: talk(find(sp,'Mara'))
for n,nm in [(1,'Crates'),(2,'Well'),(3,'Woodpile')]:
    sp=enter('tropicia'); talk(find(sp,nm)); 
check('3 jobs -> stage 2',pv.p['SLV']==2 and pv.p['SLV_JOBS']==3)
sp=enter('tropicia'); l=talk(find(sp,'Crates')); check('job not repeatable',pv.p['SLV_JOBS']==3)
sp=enter('tr_Inn'); check('before mat scene cot is Sleeping mat',find(sp,'Sleeping Mat') is not None)
wk=find(sp,'SLV_WAKE'); convlog.clear(); vm.callf(wk.p['ExecuteScript'],wk,[])
lines=' '.join(c[1] for c in convlog if c[0]=='LINE')
check('mat + blanket confiscation scene plays',pv.p['SLV_MAT']==True and 'mat and the blanket' in lines)
convlog.clear(); vm.callf(wk.p['ExecuteScript'],wk,[]); check('mat scene not repeated',not convlog)
sp=enter('tr_Inn'); check('cot becomes Bare floor',find(sp,'Bare floor') is not None)
l=mara_t(sp); check('Mara plan -> stage 3',pv.p['SLV']==3)
check('mat at night only',pv.p.get('SLV_NIGHT') is None or pv.p.get('SLV_NIGHT')==UNDEF)
sp=enter('tr_Inn'); talk(find(sp,'Bare floor')); check('sleeping starts night',pv.p['SLV_NIGHT']==True)
check('mat confiscated',pv.p['SLV_MAT']==True)
txt=talk(find(enter('tr_Inn'),'Bare floor')); check('bare floor text afterwards (%s)'%txt[:1],any('used to be' in x for x in txt))
sp=enter('tropicia'); check('hall door open at night',find(sp,'Hall').p['model']=='DOOR1')
check('storeroom still locked',find(sp,'Storeroom').p['model']=='s_object')
sp=enter('tr_townhall'); talk(find(sp,'Desk')); check('key taken',pv.p['SLV_KEY']==True)
sp=enter('tropicia'); check('storeroom opens with key',find(sp,'Storeroom').p['model']=='DOOR1')
sp=enter('tr_house2'); check('storeroom has chest + exit',names(sp)==['Exit','Chest'])
talk(find(sp,'Chest'))
check('gear returned: gold %s'%root.p['money'],root.p['money']==5000 and P.p['armour']=='Platemail' and P.p['weapon']!='none' and len(P.p['spells'].a)==1 and P.p['inventory'].a[0].p['item']=='Potion')
check('stage 4',pv.p['SLV']==4)
sp=enter('tropicia'); talk(find(sp,'Boat')); check('boat refuses before everyone freed',pv.p['SLV']==4)
sp=enter('tr_Inn')
for n in ['Edda','Joss','Tobin']: talk(find(sp,n))
check('3 captives freed',pv.p['SLV_FREED']==3)
for n in ['Edda','Joss','Tobin']: talk(find(sp,n))
check('freeing is idempotent',pv.p['SLV_FREED']==3)
sp=enter('tropicia'); talk(find(sp,'Boat'))
check('finale: stage 5',pv.p['SLV']==5)
check('finale: chapter 7 card queued',pv.p['TRANS_TO_CHAPTER']==7)
check('finale: warp to world map',[l for l in log if l[0]=='TRANS'][-1][1]=='worldmap')
check('finale: allies restored',root.p['PCstats_2'].p.get('model')=='dyn_Wlf')
sp=enter('tropicia'); check('island untouched after chapter',names(sp)==['junk'])
# game redefines DrawParty -> hook re-installs
newdp=lambda t,a: log.append(('DRAW2',))
root.p['DrawParty']=newdp
vm.callf(root.kids['slvTick'].p['onEnterFrame'],root.kids['slvTick'],[]); vm.callf(root.kids['slvTick'].p['onEnterFrame'],root.kids['slvTick'],[])
pv.p['SLV']=undefined if False else UNDEF
pv.p['CHAPTER']=6; root.p['area']='temp_house'; root.p['A_sprites']=A(); vm.callf(root.p['DrawParty'],root,[True])
check('hook re-wraps after game redefines DrawParty, no double wrap, original still called',len(root.p['A_sprites'].a)==1 and ('DRAW2',) in log)
# panel still works
key(192) if False else None
print('\nFAILS:',fails if fails else 'none')

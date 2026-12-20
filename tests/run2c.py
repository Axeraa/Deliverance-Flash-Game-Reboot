exec(open('/home/claude/vmtest3.py').read())
fails=[]
def check(name,cond):
    print(('PASS ' if cond else 'FAIL ')+name)
    if not cond: fails.append(name)
def key(k): keycode[0]=k; vm.callf(listeners[0].p['onKeyDown'],listeners[0],[])
def btnl(): return [b for b in buttons() if 't' in b.kids]
def lab(b): return b.kids['t'].p.get('text')
def cse(x):
    m=[b for b in btnl() if lab(b)==x]; click(m[0])
def cs(prefix,n=0):
    m=[b for b in btnl() if str(lab(b)).startswith(prefix)]
    if len(m)<=n: raise Exception('no button '+prefix+'; have '+str([lab(b) for b in btnl()]))
    click(m[n])
C=root.p['CHT']; P=root.p['PCstats_1']; P2=root.p['PCstats_2']
# ---- open / cursor
key(192); check('opens','cheatUI' in root.kids)
tick()
check('cursor forced visible while open',cur.p['_visible']==True)
check('cursor above panel',cur.p['_depth']>root.kids['cheatUI'].p['_depth'])
blk=root.kids['cheatUI'].kids['blk']; check('blocker exists with handler','onRelease' in blk.p and 'onPress' in blk.p)
key(45); check('closes','cheatUI' not in root.kids)
check('cursor restored (vis false, depth 26000987)',cur.p['_visible']==False and cur.p['_depth']==26000987)
key(192)
# ---- stats
cs('+10'); check('STR+10',P.p['STR']==19)
root.kids['cheatUI'].kids['content'].kids['inp'].p['text']='77'
cs('=',0); check('typed = on STR -> 77',P.p['BASE'].p['STR']==77)
root.kids['cheatUI'].kids['content'].kids['inp'].p['text']='555'
cs('=',5); check('typed = on gold -> 555',root.p['money']==555)
root.kids['cheatUI'].kids['content'].kids['inp'].p['text']=''
cs('=',0); check('empty typed -> message',C.p['msg']=='Type a number first')
cs('Change'); check('element cycles',P.p.get('element')=='FIRE')
cs('Max whole party'); check('max party',P2.p['level']==99)
# ---- items
cs('Items'); cs('Key'); cs('All keys'); check('all keys given (%s)'%plot,plot==['WorldMap'])
cse('Item'); cs('Qty'); cs('Potion'); check('potion given',len(P.p['inventory'].a)==1)
cse('Blade'); cs('Equip',1); check('equip axe',P.p['weapon'].p['hilt']=='WoodenGrip')
# ---- spells
cs('Spells'); cs('Learn all'); check('12 spells',len(P.p['spells'].a)==12)
cs('Forget all'); check('forget',len(P.p['spells'].a)==0)
# ---- forge
cs('Forge')
cs('>',1); # next blade (nav buttons: char '>' first, then rows)
txt=' | '.join(tostr(x) for x in alltext()); check('forge weapon preview shows',('DMG 5-9' in txt))
cs('Equip on'); check('forge equip custom',P.p['weapon'].p['name'].startswith('Custom'))
cse('Spell'); txt=' | '.join(tostr(x) for x in alltext()); check('spell preview',('ELEM FIRE' in txt))
cs('Learn spell on'); check('forge learn spell',len(P.p['spells'].a)==1 and P.p['spells'].a[0].p['name']=='Ember F1')
cs('Learn spell on'); check('second forged name unique',P.p['spells'].a[1].p['name']=='Ember F2')
# ---- party
cs('Party'); cs('Dismiss'); check('dismiss calls LEAVEPARTY',('LEAVE','Ally') in log)
root.p['PCstats_2']=O(model=None)
cs('Add'); check('Add ally fills slot 2 (%s)'%root.p['PCstats_2'].p.get('name'),root.p['PCstats_2'].p.get('name')=='Kerah')
check('DrawParty called',('DRAW',) in log)
cs('Add'); check('Add into slot 3',root.p['PCstats_3'].p.get('name')=='Quillon')
# ---- world
cs('World'); first=root.p['CHT'].p['areas'].a[0].a[1].a[0].a[0]
cs(first); print(first, log[-3:]); check('warp -> TRANS',log[-1][0]=='TRANS' and log[-1][1]==first and log[-1][3]==False)
check('panel closes after warp','cheatUI' not in root.kids)
key(192); cs('World'); root.p['battling']=True; cs(first); n=len(log); check('warp refused in battle', 'cheatUI' in root.kids and C.p['msg']=='Not during battle'); root.p['battling']=False
cs('>',0)
cs('Quests'); cs('Give',0); cs('Done',1); check('quests given/done',('GIVEQ','MISSION') in log and ('DONEQ','ALLIES') in log)
cs('Story'); cs('+'); check('chapter +',root.p['plotVars'].p['CHAPTER']==4)
cs('Show title'); check('chapter card',('CHAP',4) in log)
key(192); cs('World'); cs('Story'); cs('Reset boss'); check('bosses cleared',len(root.p['defeatedBosses'].a)==0)
cs('+10'); check('floor +10',root.p['ID_floor']==14)
# ---- battle
cs('Battle')
cs('God mode'); cs('One-hit'); cs('Infinite'); cs('Always hit'); cs('Always crit'); cs('Status immune'); cs('Element immune'); cs('No random'); cs('Walk thru')
cs('XP gain'); cs('Gold gain'); cs('Enemy strength'); cs('Attack element')
check('xp x2 gm x2 es x0.25 elem AUTO',C.p['xp']==2 and C.p['gm']==2 and C.p['es']==0.25 and C.p['elem']=='AUTO')
mk=lambda n: O(_name=n)
tick()
check('god',vm.callf(root.p['dmgFormula'],root,[mk('e1'),mk('p1'),0])==0)
check('onehit',vm.callf(root.p['dmgFormula'],root,[mk('p1'),mk('e1'),0])==99999)
check('always hit/crit',(lambda r:(r.p['hit']==999 and r.p['critical']==999))(vm.callf(root.p['GetWeaponStats'],root,[P.p['weapon']])))
check('no boost for other weapon',(lambda r:r.p['hit']==80)(vm.callf(root.p['GetWeaponStats'],root,['none'])))
check('xp wrap x2',vm.callf(root.p['GiveEXP'],root,[10,0,0])==20)
check('noclip',vm.callf(root.p['IsValidTile'],root,['t'])==True and vm.callf(root.p['IsValidTile'],root,[UNDEF])==False)
e1=root.kids['e1'].p['stats']; check('enemy scaled once',e1.p['hp'].a[0]==25 and e1.p['ATK'].a[0]==2)
tick(); tick(); check('not rescaled',e1.p['hp'].a[0]==25)
t=O(_name='e1',stats=e1); elog.clear(); vm.callf(root.p['ElemModifier'],root,[t,'FIRE',10]); check('AUTO elem picks lowest RESIST (WATER): %s'%elog,elog==['WATER'])
check('status immunity clears bad status',P.p['status']==0 and P.p['RESIST'].p['PSN']==100)
check('elem immunity',P.p['RESIST'].p['FIRE']==100)
check('no random battles',root.p['btlChance']==0)
root.p['money']=1000; C.p['lm']=1000; root.p['money']=1100; tick(); check('gold x2 on gain (%s)'%root.p['money'],root.p['money']==1200)
cs('Escape'); check('escape refused outside battle',not any(l[0]=='FLEE' for l in log))
root.p['battling']=True; cs('Escape'); check('escape in battle',('FLEE',True) in log)
key(192); cs('Battle'); cs('Kill all'); check('kill all hits 3 enemies',len([l for l in log if l[0]=='HIT'])==3)
key(192); cs('Battle')
# toggles off restore
cs('God mode'); cs('One-hit'); cs('Always hit'); cs('Always crit'); cs('Walk thru'); tick()
root.p['dmgFormula']=lambda t,a: 7; tick()
check('formulas unwrapped when off',vm.callf(root.p['dmgFormula'],root,[mk('p1'),mk('e1'),0])==7)
# ---- saves
cs('Saves'); cs('Max gold'); check('empty slot message',C.p['msg']=='That slot is empty')
sod=getlocal(None,['G_20_sg_1']) if False else None
so=getlocal(None,['G__sg_1']); d=so.p['data']; d.p['PCstats_1']=mkchar('Saved','m'); d.p['PCstats_2']=O(model=None); d.p['PCstats_3']=O(model=None)
d.p['cash']=10; d.p['plotV']=O(ITEMS=A()); d.p['defeatedBosses']=A('x'); d.p['Carea']='Town'
cs('Max gold'); check('slot gold',d.p['cash']==99999999 and ('FLUSH','G__sg_1') in log)
cs('Max stats'); check('slot max',d.p['PCstats_1'].p['level']==99)
cs('Learn all'); check('slot spells',len(d.p['PCstats_1'].p['spells'].a)==12)
cs('Give all key'); check('slot keys',d.p['plotV'].p['ITEMS'].a==['WorldMap'])
cs('Clear boss'); check('slot bosses',len(d.p['defeatedBosses'].a)==0)
cs('OVERWRITE'); check('save current to slot',('SAVE',1) in log and ('STORELOC',) in log)

root.p['battling']=False; cs('World'); cs('Chapters')
cs('5. The Howling'); check('skip ch5 sets chapter',root.p['plotVars'].p['CHAPTER']==5)
check('skip warps to Howlwood1',[l for l in log if l[0]=='TRANS'][-1][1]=='Howlwood1')
check('skip completes earlier quests',('DONEQ','EARTHCRYSTAL') in log and ('DONEQ','AIRCRYSTAL') not in log)
check('skip shows card',('CHAP',5) in log)
key(192); cs('World'); cs('Chapters'); cs('9. The Tempest'); check('ch9 title-only sets number only+warps world',root.p['plotVars'].p['CHAPTER']==9)
key(192)
cs('X'); check('X closes','cheatUI' not in root.kids)
print('\nFAILS:',fails if fails else 'none')

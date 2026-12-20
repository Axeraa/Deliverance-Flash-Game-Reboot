import sys; sys.path.insert(0,'/home/claude')
import asc, avmvm as V
from avmvm import *
code=open('/home/claude/chapter_full.bin','rb').read()
print('compiled',len(code),'bytes')
acts=V.parse(code,0,len(code))

root=MC('_root'); root.p['_root']=root
def O(**kw):
    o=Obj(); o.p.update(kw); return o
def A(*a): return Arr(list(a))
def py2as(x):
    if isinstance(x,dict): return O(**{k:py2as(v) for k,v in x.items()})
    if isinstance(x,list): return Arr([py2as(v) for v in x])
    return x
items=[
 dict(name='BronzeBlade',type='blad',wpnType='SWORD',dmg=[4,12],cost=50),
 dict(name='IronAxe',type='blad',wpnType='AXE',dmg=[18,35]),
 dict(name='IronSpeartip',type='blad',wpnType='SPEAR',dmg=[20,33]),
 dict(name='Revolver',type='blad',wpnType='GUN',dmg=[0,0]),
 dict(name='LeatherHilt',type='hilt',hilt='SWORD'),dict(name='WoodenGrip',type='hilt',hilt='S_POLE'),
 dict(name='OakShaft',type='hilt',hilt='L_POLE'),dict(name='IronShaft',type='hilt',hilt='L_POLE'),
 dict(name='LeadBullet',type='hilt',hilt='BULLET'),dict(name='LaserCell',type='hilt',hilt='P_CELL'),
 dict(name='WoodenShield',type='shld',def_=1,mdef=0),dict(name='Platemail',type='armr',def_=20,mdef=0),
 dict(name='SteelHelm',type='helm',def_=5,mdef=0),dict(name='RingOfSTR',type='accs',def_=0,mdef=0),
 dict(name='Potion',type='item',desc='restores 50HP'),dict(name='Ruby',type='gems',desc='gem'),
 dict(name='Bone',type='misc',desc='bone'),dict(name='EmberSoul',type='soul',desc='soul'),
 dict(name='WorldMap',type='plot',desc='map')]
for it in items:
    if 'def_' in it: it['def']=it.pop('def_')
root.p['ItemList']=py2as(items)
root.p['PremadeWeapons']=py2as([dict(gems=[],hilt='LeatherHilt',blade='BronzeBlade',name='BronzeSword'),
    dict(gems=['Jade'],hilt='OakShaft',blade='IronSpeartip',name='Spear')])
def getinfo(t,a):
    for it in root.p['ItemList'].a:
        if it.p['name']==a[0]: return it
    return None
root.p['GetItemInfo']=getinfo
def mkchar(name,m):
    return O(model=m,name=name,level=1,exp=0,STR=9,SPR=22,VIT=11,AGL=16,hp=A(120,120),mp=A(20,20),
             weapon='none',shield='none',armour='none',helmet='none',accessory='none',accessory2='none',spells=A(),inventory=A(),
             BASE=O(STR=9,SPR=22,VIT=11,AGL=16),BONUS=O(STR=0,SPR=0,VIT=0,AGL=0))
root.p['PCstats_1']=mkchar('Pseudolonewolf','pseudo'); root.p['PCstats_2']=mkchar('Ally','dyn_Wlf'); root.p['PCstats_3']=O(model=None)
root.p['money']=100
calls=[]
def calc(t,a):
    s=a[0]; calls.append('calc')
    for k in ('STR','SPR','VIT','AGL'): s.p[k]=s.p['BASE'].p[k]+s.p['BONUS'].p[k]
    s.p['hp'].a[0]=int(s.p['VIT']*2.5+(s.p['level']-1)*s.p['VIT'])
    s.p['mp'].a[0]=int(s.p['SPR']*2+(s.p['level']-1)*s.p['SPR'])
root.p['calculateStats']=calc
def rest(t,a): s=a[0]; s.p['hp'].a[1]=s.p['hp'].a[0]; s.p['mp'].a[1]=s.p['mp'].a[0]
root.p['RestoreHPMP']=rest
root.p['hasPlotItem']=lambda t,a: 1 if a[0] in plot else 0
plot=[]
def pick(t,a):
    name=a[0]; amt=a[1] if len(a)>1 else 1
    it=getinfo(None,[name])
    if it is not None and it.p.get('type')=='plot': plot.append(name); return True
    inv=root.p['PCstats_1'].p['inventory']
    if len(inv.a)>=24: return False
    inv.a.append(O(item=name,amount=amt)); return True
root.p['pickupItem']=pick
dm=lambda t,a: 25; root.p['dmgFormula']=dm
root.p['MdmgFormula']=lambda t,a: 40
Math=O(); Math.p.update(max=lambda t,a:max(a),min=lambda t,a:min(a),ceil=lambda t,a:math.ceil(a[0]),floor=lambda t,a:math.floor(a[0]))
Key=O(); listeners=[]; keycode=[0]
Key.p['addListener']=lambda t,a:listeners.append(a[0]); Key.p['getCode']=lambda t,a:keycode[0]
import math
g={'Math':Math,'Key':Key,'isNaN':lambda t,a: a[0]!=a[0] if isinstance(a[0],float) else (a[0] is UNDEF),
   '__new__':{'TextFormat':lambda a:Obj(),'Object':lambda a:Obj(),'Array':lambda a:Arr([None]*int(a[0]))}}
V.MCMETHODS['createTextField']=lambda vm,o,a:(lambda c:(o.kids.__setitem__(a[0],c),c.p.__setitem__('_name',a[0]),c)[2])(MC(a[0]))

# ---------- extra mocks for v2
import json
def mc_create2(vm_,o,args):
    n=args[0]; c=MC(n); o.kids[n]=c; c.p['_parent']=o; c.p['_depth']=args[1] if len(args)>1 else 0; return c
V.MCMETHODS['createEmptyMovieClip']=mc_create2
V.MCMETHODS['getDepth']=lambda vm_,o,a:o.p.get('_depth',0)
V.MCMETHODS['swapDepths']=lambda vm_,o,a:o.p.__setitem__('_depth',a[0])
V.MCMETHODS['removeMovieClip']=lambda vm_,o,a:((o.p['_parent'].kids.pop(o.p['_name'],None) if isinstance(o.p.get('_parent'),MC) else None),UNDEF)[1]
cur=MC('CURSOR_'); cur.p['_visible']=False; cur.p['_depth']=26000987; cur.p['_parent']=root; root.kids['CURSOR_']=cur
g['Number']=lambda t,a: tonum(a[0])
g['String']=lambda t,a: tostr(a[0])
g['ELEMENTS_']=A('FIRE','WATER','EARTH','AIR','DARK','LIGHT','ETHER','FIG')
g['STATUSES_']=A('PSN','CNF','CRS','DRK','SIL','SLP','PAR','RGN','PSH','MSH')
g['GoodSTATUSES_']=O(MSH=1,PSH=1,RGN=1)
log=[]
g['TRANS']=lambda t,a: log.append(('TRANS',a[0],a[1],a[3] if len(a)>3 else None))
g['GIVEQUEST']=lambda t,a: (log.append(('GIVEQ',a[0])), root.p['quests'].a.append(O(ID=a[0],done=False)))
def doneq(t,a):
    log.append(('DONEQ',a[0]))
    for q in root.p['quests'].a:
        if q.p['ID']==a[0]: q.p['done']=True
g['DONEQUEST']=doneq
g['LEAVEPARTY']=lambda t,a: log.append(('LEAVE',a[0]))
sos={}
def getlocal(t,a):
    if a[0] not in sos:
        so=Obj(); d=Obj(); so.p['data']=d; so.p['flush']=lambda t2,a2: log.append(('FLUSH',a[0])); sos[a[0]]=so
    return sos[a[0]]
SO=O(); SO.p['getLocal']=getlocal; g['SharedObject']=SO
root.p['gameID']='G_'
root.p['QuestData']=py2as([dict(ID='MISSION',title='Find the Cure'),dict(ID='ALLIES',title='Find allies')])
root.p['quests']=A()
root.p['Allies']=O(STOREDGOLD=5,Kerah=mkchar('Kerah','kerah'),Quillon=mkchar('Quillon','quil'))
root.p['Allies'].p['Kerah'].p['level']=3
root.p['Clone']=lambda t,a: a[0]
root.p['DrawParty']=lambda t,a: log.append(('DRAW',))
cont=MC('cont'); pc=MC('PC'); pc.p['_x']=10; pc.p['_y']=20; brain=O(lastMoves=A(),StoreLocation=lambda t,a: log.append(('STORELOC',))); pc.p['brain']=brain
cont.kids['PC']=pc; root.kids['cont']=cont
root.p['plotVars']=O(CHAPTER=3,ITEMS=A())
root.p['defeatedBosses']=A('a','b')
root.p['ID_floor']=4
root.p['NewChapter']=lambda t,a: log.append(('CHAP',a[0]))
root.p['SaveGame']=lambda t,a: log.append(('SAVE',a[0]))
root.p['battling']=False
root.p['btlChance']=7
root.p['GetItemInfo']=lambda t,a: getinfo(t,a) if getinfo(t,a) is not None else O(wpnType='SWORD',dmg=A(1,2),gems=3,desc='d',**{'def':0,'mdef':0})
def gws(t,a):
    w=a[0]; return O(wpnType='SWORD',dmg=A(5,9),hit=80,critical=5,elem='')
root.p['GetWeaponStats']=gws
root.p['GetSpellStats']=lambda t,a: O(elem='FIRE',dmg=A(3,4),mpCost=2,desc='boom')
root.p['ElemModifier']=lambda t,a: tonum(a[2])*1.0 if True else 0
elog=[]
root.p['ElemModifier']=lambda t,a: (elog.append(a[1]), a[2])[1]
root.p['GiveEXP']=lambda t,a: a[0]
root.p['IsValidTile']=lambda t,a: False
root.p['Flee']=lambda t,a: log.append(('FLEE',a[0]))
root.p['InflictDamage']=lambda t,a: log.append(('HIT',tostr(root.p.get('Target')),a[0]))
for i in (1,2,3):
    pcl=MC('p%d'%i); pcl.p['stats']=root.p['PCstats_%d'%i] if i<3 else UNDEF; root.kids['p%d'%i]=pcl
    e=MC('e%d'%i); e.p['_visible']=True
    e.p['stats']=O(hp=A(100,100),ATK=A(10,20),RESIST=O(FIRE=50,WATER=-20,EARTH=0,AIR=0,DARK=0,LIGHT=0,ETHER=0,FIG=0)); root.kids['e%d'%i]=e
root.p['PCstats_1'].p['RESIST']=O(FIRE=0); root.p['PCstats_1'].p['status']=3
vm=V.VM(root,g)
vm.run(acts,Scope({}),root)
print('boot ok; listeners:',len(listeners),' tick clip:', 'cheatTick' in root.kids)

def walk(mc,out):
    for n,k in list(mc.kids.items()):
        if isinstance(k,MC):
            if 'onRelease' in k.p: out.append(k)
            walk(k,out)
    return out
def buttons(): return walk(root.kids['cheatUI'],[]) if 'cheatUI' in root.kids else []
def label_of(b): return b.p.get('fn')
def click(b):
    f=b.p['onRelease']; vm.callf(f,b,[])
def texts(mc,out):
    for n,k in mc.kids.items():
        if isinstance(k,MC):
            if 'text' in k.p: out.append(k.p['text'])
            texts(k,out)
    return out
def alltext(): return texts(root.kids['cheatUI'],[])
def clickbylabel(lbl):
    for b in buttons():
        t=b.kids.get('t')
        if t is not None and t.p.get('text')==lbl: click(b); return True
    raise Exception('no button '+lbl+'; have '+str([b.kids['t'].p.get('text') for b in buttons()]))
def tick(): vm.callf(root.kids['cheatTick'].p['onEnterFrame'],root.kids['cheatTick'],[])

// =====================================================================
//  Deliverance cheat panel v2  -  injected as an extra frame-1 DoAction.
//  Open/close:  `  (backtick / tilde)  or  Insert.   Everything is mouse driven.
//
//  Tabs: Stats | Items | Spells | Forge | Party | World | Battle | Saves
// =====================================================================
_root.CHT = {
  open: false, tab: 'stats', ch: 1, cat: 'wpn', page: 0, amt: 1, msg: '', n: 10,
  numtxt: '', cvis: true,
  god: false, onehit: false, inf: false, hit: false, crit: false, imm: false, eimm: false,
  noenc: false, noclip: false, elem: null, eli: 0, xp: 1, gm: 1, es: 1, lm: undefined,
  ftab: 'weapon', fb: 0, fh: 0, fg: [0, 0, 0], fs: 0, fp: [0, 0, 0], fc: 1,
  wtab: 'warp', reg: 0, apage: 0, slot: 1
};
_root.CHT.areas = /*AREAS*/;
var chtf = new TextFormat();
chtf.font = '_sans';
chtf.size = 10;
_root.CHT.fmt = chtf;

function chtMsg(s) {
  _root.CHT.msg = s;
}

function chtWrap(i, n, d) {
  i = i + d;
  if (i < 0) i = n - 1;
  if (i >= n) i = 0;
  return i;
}

// ---------------------------------------------------------- party helpers
function chtParty() {
  var a = [];
  for (var i = 1; i <= 3; i++) {
    if (_root['PCstats_' + i].model != null) a.push(i);
  }
  return a;
}

function chtChar(d) {
  var p = chtParty();
  if (p.length == 0) return;
  var idx = 0;
  for (var i = 0; i < p.length; i++) {
    if (p[i] == _root.CHT.ch) idx = i;
  }
  idx = idx + d;
  if (idx < 0) idx = p.length - 1;
  if (idx >= p.length) idx = 0;
  _root.CHT.ch = p[idx];
  chtDraw();
}

// The game recomputes STR/SPR/VIT/AGL as BASE + BONUS inside calculateStats,
// so primary stats must be edited on st.BASE, not on st itself.
function chtEnsureBase(st) {
  if (st.BASE == null) {
    st.BASE = {STR: st.STR, SPR: st.SPR, VIT: st.VIT, AGL: st.AGL};
  }
}

function chtApplyStat(st, k, v) {
  var mx = 999;
  if (k == 'level') mx = 99;
  if (v < 1) v = 1;
  if (v > mx) v = mx;
  if (k == 'level') {
    st.level = v;
    st.exp = 0;
  } else {
    chtEnsureBase(st);
    st.BASE[k] = v;
  }
  _root.calculateStats(st);
  _root.RestoreHPMP(st);
  return v;
}

function chtStat(a) {
  var st = _root['PCstats_' + _root.CHT.ch];
  if (st == undefined) return;
  var k = a[0];
  var v;
  if (k == 'level') v = a[2] ? a[1] : st.level + a[1];
  else {
    chtEnsureBase(st);
    v = a[2] ? a[1] : st.BASE[k] + a[1];
  }
  v = chtApplyStat(st, k, v);
  chtMsg(k + ' = ' + v);
  chtDraw();
}

// typed number box (Stats tab)
function chtNum() {
  var C = _root.CHT;
  var f = _root.cheatUI.content.inp;
  if (f != undefined) C.numtxt = f.text;
  if (C.numtxt == '') return -1;
  var n = Number(C.numtxt);
  if (isNaN(n)) return -1;
  return n;
}

function chtTyped(k) {
  var n = chtNum();
  if (n < 0) {
    chtMsg('Type a number first');
    chtDraw();
    return;
  }
  chtStat([k, n, true]);
}

function chtMaxOn(st) {
  chtEnsureBase(st);
  st.BASE.STR = 99;
  st.BASE.SPR = 99;
  st.BASE.VIT = 99;
  st.BASE.AGL = 99;
  st.level = 99;
  st.exp = 0;
  _root.calculateStats(st);
  _root.RestoreHPMP(st);
}

function chtHeal(all) {
  var p = chtParty();
  for (var i = 0; i < p.length; i++) {
    if (all || p[i] == _root.CHT.ch) _root.RestoreHPMP(_root['PCstats_' + p[i]]);
  }
  chtMsg(all ? 'Party healed' : 'Healed');
  chtDraw();
}

function chtMaxParty() {
  var p = chtParty();
  for (var i = 0; i < p.length; i++) chtMaxOn(_root['PCstats_' + p[i]]);
  chtMsg('Party maxed out');
  chtDraw();
}

function chtGold(n) {
  var m = _root.money;
  if (isNaN(m)) m = 0;
  m = m + n;
  if (m > 99999999) m = 99999999;
  _root.money = m;
  _root.CHT.lm = m;
  chtMsg('Gold: ' + m);
  chtDraw();
}

function chtSetGold() {
  var n = chtNum();
  if (n < 0) {
    chtMsg('Type a number first');
    chtDraw();
    return;
  }
  if (n > 99999999) n = 99999999;
  _root.money = n;
  _root.CHT.lm = n;
  chtMsg('Gold = ' + n);
  chtDraw();
}

function chtElemCycle() {
  var st = _root['PCstats_' + _root.CHT.ch];
  if (st == undefined) return;
  var idx = -1;
  for (var i = 0; i < ELEMENTS_.length; i++) {
    if (ELEMENTS_[i] == st.element) idx = i;
  }
  idx = chtWrap(idx, ELEMENTS_.length, 1);
  st.element = ELEMENTS_[idx];
  _root.calculateStats(st);
  chtMsg('Element = ' + st.element);
  chtDraw();
}

// ---------------------------------------------------------- items / gear
function chtItems(cat) {
  var out = [];
  if (cat == 'wpn') {
    var pw = _root.PremadeWeapons;
    for (var i = 0; i < pw.length; i++) out.push(pw[i].name);
    return out;
  }
  var il = _root.ItemList;
  for (var j = 0; j < il.length; j++) {
    if (il[j].type == cat) out.push(il[j].name);
  }
  return out;
}

function chtInfo(cat, nm) {
  if (cat == 'wpn') {
    var pw = _root.PremadeWeapons;
    for (var i = 0; i < pw.length; i++) {
      if (pw[i].name == nm) return pw[i].blade + ' + ' + pw[i].hilt;
    }
    return '';
  }
  var it = _root.GetItemInfo(nm);
  if (cat == 'blad') return 'DMG ' + it.dmg[0] + '-' + it.dmg[1] + ' ' + it.wpnType;
  if (cat == 'shld' || cat == 'armr' || cat == 'helm' || cat == 'accs') return 'DEF ' + it.def + ' MDEF ' + it.mdef;
  return it.desc;
}

function chtHiltType(t) {
  var need = 'SWORD';
  if (t == 'AXE' || t == 'WAND') need = 'S_POLE';
  else if (t == 'SPEAR' || t == 'STAFF') need = 'L_POLE';
  else if (t == 'GUN') need = 'BULLET';
  else if (t == 'BLASTER') need = 'P_CELL';
  return need;
}

function chtHilts(blade) {
  var need = chtHiltType(_root.GetItemInfo(blade).wpnType);
  var il = _root.ItemList;
  var out = [];
  for (var i = 0; i < il.length; i++) {
    if (il[i].type == 'hilt' && il[i].hilt == need) out.push(il[i].name);
  }
  return out;
}

function chtHilt(blade) {
  var hl = chtHilts(blade);
  if (hl.length == 0) return 'LeatherHilt';
  return hl[hl.length - 1];
}

function chtGive(nm) {
  var C = _root.CHT;
  var cat = C.cat;
  if (cat == 'plot') {
    if (_root.hasPlotItem(nm) > 0) {
      chtMsg('Already have ' + nm);
    } else {
      _root.pickupItem(nm, 1);
      chtMsg('Got ' + nm);
    }
    chtDraw();
    return;
  }
  var stack = (cat == 'item' || cat == 'gems' || cat == 'misc');
  var ok = true;
  if (stack) {
    ok = _root.pickupItem(nm, C.amt);
  } else {
    for (var i = 0; i < C.amt; i++) {
      if (!_root.pickupItem(nm, 1)) ok = false;
    }
  }
  chtMsg(ok ? 'Gave ' + C.amt + ' x ' + nm : 'Inventory full!');
  chtDraw();
}

function chtAllKeys() {
  var il = _root.ItemList;
  var n = 0;
  for (var i = 0; i < il.length; i++) {
    if (il[i].type == 'plot' && _root.hasPlotItem(il[i].name) == 0) {
      _root.pickupItem(il[i].name, 1);
      n++;
    }
  }
  chtMsg('Added ' + n + ' key items');
  chtDraw();
}

function chtEquip(nm) {
  var C = _root.CHT;
  var st = _root['PCstats_' + C.ch];
  if (st == undefined) return;
  var cat = C.cat;
  if (cat == 'wpn') {
    var pw = _root.PremadeWeapons;
    for (var i = 0; i < pw.length; i++) {
      if (pw[i].name == nm) {
        var g = [];
        for (var k = 0; k < pw[i].gems.length; k++) g.push(pw[i].gems[k]);
        st.weapon = {gems: g, hilt: pw[i].hilt, blade: pw[i].blade, name: pw[i].name};
      }
    }
  } else if (cat == 'blad') {
    st.weapon = {gems: [], hilt: chtHilt(nm), blade: nm, name: nm};
  } else if (cat == 'shld') {
    st.shield = nm;
  } else if (cat == 'armr') {
    st.armour = nm;
  } else if (cat == 'helm') {
    st.helmet = nm;
  } else if (cat == 'accs') {
    if (st.accessory == 'none' || st.accessory == undefined) st.accessory = nm;
    else if (st.accessory2 == 'none' || st.accessory2 == undefined) st.accessory2 = nm;
    else st.accessory = nm;
  }
  _root.calculateStats(st);
  chtMsg('Equipped ' + nm);
  chtDraw();
}

// ---------------------------------------------------------- spells
function chtSpellDefs() {
  return [
    {name: 'Heal I', soul: 'PureSoul', parts: ['Mugwort', 'Mugwort', 'WaspStinger']},
    {name: 'Cure I', soul: 'PureSoul', parts: ['LightEssence', 'Mugwort', 'Mugwort']},
    {name: 'Flame I', soul: 'EmberSoul', parts: ['FireEssence', 'Bone', 'Bone']},
    {name: 'Bubble I', soul: 'BubbleSoul', parts: ['WaterEssence', 'Bone', 'Bone']},
    {name: 'Bolt I', soul: 'ThunderSoul', parts: ['AirEssence', 'Bone', 'Bone']},
    {name: 'Stone I', soul: 'StoneSoul', parts: ['EarthEssence', 'Bone', 'Bone']},
    {name: 'Blue Flame', soul: 'EmberSoul', parts: ['WaterEssence', 'Bone', 'Bone']},
    {name: 'Green Flame', soul: 'EmberSoul', parts: ['EarthEssence', 'Bone', 'Bone']},
    {name: 'Soul Flame', soul: 'EmberSoul', parts: ['EtherealEssence', 'Bone', 'Bone']},
    {name: 'Mind Charge', soul: 'FocusSoul', parts: ['CrystalTears', 'CrystalTears', 'Moonstone']},
    {name: 'Drain I', soul: 'FocusSoul', parts: ['VampireFang', 'VampireFang', 'DarkBone']},
    {name: 'Boost', soul: 'FocusSoul', parts: ['Ruby', 'Ruby', 'Moonstone']}
  ];
}

function chtKnows(st, nm) {
  for (var i = 0; i < st.spells.length; i++) {
    if (st.spells[i].name == nm) return true;
  }
  return false;
}

function chtLearn(i) {
  var st = _root['PCstats_' + _root.CHT.ch];
  var d = chtSpellDefs()[i];
  if (st == undefined) return;
  if (st.spells == undefined) st.spells = [];
  if (chtKnows(st, d.name)) {
    chtMsg('Already knows ' + d.name);
  } else {
    st.spells.push({name: d.name, soul: d.soul, parts: d.parts, level: 1, exp: 0});
    chtMsg('Learned ' + d.name);
  }
  chtDraw();
}

function chtLearnOn(st) {
  if (st.spells == undefined) st.spells = [];
  var defs = chtSpellDefs();
  for (var i = 0; i < defs.length; i++) {
    if (!chtKnows(st, defs[i].name)) st.spells.push({name: defs[i].name, soul: defs[i].soul, parts: defs[i].parts, level: 1, exp: 0});
  }
}

function chtLearnAll() {
  var st = _root['PCstats_' + _root.CHT.ch];
  if (st == undefined) return;
  chtLearnOn(st);
  chtMsg('Learned all spells');
  chtDraw();
}

function chtForgetAll() {
  var st = _root['PCstats_' + _root.CHT.ch];
  if (st == undefined) return;
  st.spells = [];
  chtMsg('Forgot all spells');
  chtDraw();
}

// ---------------------------------------------------------- forge
function chtGems() {
  var out = ['none'];
  var il = _root.ItemList;
  for (var i = 0; i < il.length; i++) {
    if (il[i].type == 'gems') out.push(il[i].name);
  }
  return out;
}

function chtParts() {
  var out = [];
  var il = _root.ItemList;
  for (var i = 0; i < il.length; i++) {
    if (il[i].reagent != undefined && il[i].type != 'soul') out.push(il[i].name);
  }
  return out;
}

function chtFnav(a) {
  var C = _root.CHT;
  var w = a[0];
  var d = a[1];
  if (w == 'b') {
    var bl = chtItems('blad');
    C.fb = chtWrap(C.fb, bl.length, d);
    C.fh = 0;
  } else if (w == 'h') {
    var hl = chtHilts(chtItems('blad')[C.fb]);
    C.fh = chtWrap(C.fh, hl.length, d);
  } else if (w == 's') {
    var so = chtItems('soul');
    C.fs = chtWrap(C.fs, so.length, d);
  } else if (w.charAt(0) == 'g') {
    var gl = chtGems();
    var gi = Number(w.charAt(1));
    C.fg[gi] = chtWrap(C.fg[gi], gl.length, d);
  } else if (w.charAt(0) == 'p') {
    var pl = chtParts();
    var pi = Number(w.charAt(1));
    C.fp[pi] = chtWrap(C.fp[pi], pl.length, d);
  }
  chtDraw();
}

function chtFtab(t) {
  _root.CHT.ftab = t;
  chtDraw();
}

function chtBuildW() {
  var C = _root.CHT;
  var blade = chtItems('blad')[C.fb];
  var hl = chtHilts(blade);
  if (C.fh >= hl.length) C.fh = 0;
  var gl = chtGems();
  var g = [];
  for (var i = 0; i < 3; i++) {
    var nm = gl[C.fg[i]];
    if (nm != 'none' && nm != undefined) g.push(nm);
  }
  return {gems: g, hilt: hl[C.fh], blade: blade, name: 'Custom ' + blade};
}

function chtWPreview() {
  var w = chtBuildW();
  var ws = _root.GetWeaponStats(w);
  var el = (ws.elem == undefined || ws.elem == '') ? 'none' : ws.elem;
  return ws.wpnType + '   DMG ' + ws.dmg[0] + '-' + ws.dmg[1] + '   HIT ' + ws.hit + '   CRIT ' + ws.critical + '   ELEM ' + el + '\nGems used: ' + w.gems.length + '  (this hilt normally holds ' + _root.GetItemInfo(w.hilt).gems + ')';
}

function chtEquipBuilt() {
  var st = _root['PCstats_' + _root.CHT.ch];
  if (st == undefined) return;
  st.weapon = chtBuildW();
  _root.calculateStats(st);
  chtMsg('Equipped custom weapon');
  chtDraw();
}

function chtSBuild() {
  var C = _root.CHT;
  var so = chtItems('soul');
  var pl = chtParts();
  return {name: 'Forged', soul: so[C.fs], parts: [pl[C.fp[0]], pl[C.fp[1]], pl[C.fp[2]]], level: 1, exp: 0};
}

function chtSPreview() {
  var sp = _root.GetSpellStats(chtSBuild());
  var el = (sp.elem == undefined || sp.elem == '') ? 'none' : sp.elem;
  var dm = sp.dmg != undefined ? sp.dmg[0] + '-' + sp.dmg[1] : '0';
  return 'ELEM ' + el + '   DMG ' + dm + '   MP ' + sp.mpCost + '\n' + String(sp.desc).substr(0, 120);
}

function chtLearnBuilt() {
  var C = _root.CHT;
  var st = _root['PCstats_' + C.ch];
  if (st == undefined) return;
  if (st.spells == undefined) st.spells = [];
  var sp = chtSBuild();
  var base = sp.soul;
  if (base.substr(base.length - 4, 4) == 'Soul') base = base.substr(0, base.length - 4);
  var nm = base + ' F' + C.fc;
  while (chtKnows(st, nm)) {
    C.fc = C.fc + 1;
    nm = base + ' F' + C.fc;
  }
  C.fc = C.fc + 1;
  sp.name = nm;
  st.spells.push(sp);
  chtMsg('Learned ' + nm);
  chtDraw();
}

// ---------------------------------------------------------- party
function chtInParty(nm) {
  var p = chtParty();
  for (var i = 0; i < p.length; i++) {
    if (_root['PCstats_' + p[i]].name == nm) return true;
  }
  return false;
}

function chtDismiss(nm) {
  if (_root.cont.PC == undefined) {
    chtMsg('Only on the field map');
    chtDraw();
    return;
  }
  LEAVEPARTY(nm);
  chtMsg('Dismissed ' + nm);
  chtDraw();
}

function chtAddAlly(nm) {
  var a = _root.Allies[nm];
  var slot = 0;
  if (_root.PCstats_2.model == null) slot = 2;
  else if (_root.PCstats_3.model == null) slot = 3;
  if (slot == 0) {
    chtMsg('Party is full');
    chtDraw();
    return;
  }
  var c = _root.Clone(a);
  _root['PCstats_' + slot] = c;
  _root.calculateStats(c);
  _root.RestoreHPMP(c);
  if (_root.cont.PC != undefined) {
    _root.cont.PC.brain.lastMoves = [[0, 0], [0, 0], [0, 0], [0, 0]];
    _root.DrawParty(2, _root.cont.PC._x, _root.cont.PC._y);
    chtMsg('Added ' + nm);
  } else {
    chtMsg('Added ' + nm + ' (shows on next map)');
  }
  chtDraw();
}

// ---------------------------------------------------------- world
function chtWtab(t) {
  _root.CHT.wtab = t;
  _root.CHT.apage = 0;
  chtDraw();
}

function chtReg(d) {
  var C = _root.CHT;
  C.reg = chtWrap(C.reg, C.areas.length, d);
  C.apage = 0;
  chtDraw();
}

function chtApage(d) {
  _root.CHT.apage = _root.CHT.apage + d;
  chtDraw();
}

function chtWarp(a) {
  if (_root.battling) {
    chtMsg('Not during battle');
    chtDraw();
    return;
  }
  TRANS(a[0], a[1], a[2], false);
  chtMsg('Warping to ' + a[0]);
  chtClose();
}

function chtQuestState(id) {
  var q = _root.quests;
  for (var i = 0; i < q.length; i++) {
    if (q[i].ID == id) return q[i].done ? 'Done' : 'Active';
  }
  return '-';
}

function chtQGive(id) {
  GIVEQUEST(id);
  chtMsg('Quest given');
  chtDraw();
}

function chtQDone(id) {
  GIVEQUEST(id);
  DONEQUEST(id);
  chtMsg('Quest completed');
  chtDraw();
}

function chtChap(d) {
  var pv = _root.plotVars;
  if (pv == undefined) {
    chtMsg('Start a game first');
    chtDraw();
    return;
  }
  var c = pv.CHAPTER;
  if (isNaN(c)) c = 1;
  c = c + d;
  if (c < 1) c = 1;
  if (c > 15) c = 15;
  pv.CHAPTER = c;
  chtMsg('Chapter = ' + c);
  chtDraw();
}

function chtChapCard() {
  var pv = _root.plotVars;
  if (pv == undefined) return;
  _root.NewChapter(pv.CHAPTER);
  chtClose();
}

function chtSkip(n) {
  var pv = _root.plotVars;
  if (pv == undefined) {
    chtMsg('Start a game first');
    chtDraw();
    return;
  }
  var qs = [[2, 'ALLIES'], [2, 'QUAKECAVE'], [3, 'CULTLING'], [5, 'EARTHCRYSTAL'], [6, 'AIRCRYSTAL']];
  for (var i = 0; i < qs.length; i++) {
    if (n >= qs[i][0]) {
      GIVEQUEST(qs[i][1]);
      DONEQUEST(qs[i][1]);
    }
  }
  if (n >= 6) {
    GIVEQUEST('PORTON_SHIP');
    pv.PORTON_PLOT = 1;
  }
  pv.CHAPTER = n;
  var dest = [['villageville', 20, 27], ['Swampland', 14, 22], ['aldea', 6, 19], ['aldea', 6, 19], ['Howlwood1', 5, 9], ['tropicia', 20, 10]];
  var d = n <= 6 ? dest[n - 1] : ['worldmap', 43, 19];
  if (_root.battling) {
    chtMsg('Chapter set (no warp in battle)');
    chtDraw();
    return;
  }
  TRANS(d[0], d[1], d[2], false);
  chtMsg('Skipped to chapter ' + n);
  chtClose();
  _root.NewChapter(n);
}

function chtSlvEnd() {
  _root.slvRescue();
  chtMsg('Belongings returned, chapter ended');
  chtDraw();
}

function chtResetBosses() {
  _root.defeatedBosses = [];
  chtMsg('Boss flags cleared');
  chtDraw();
}

function chtFloor(d) {
  var f = _root.ID_floor;
  if (isNaN(f)) f = 0;
  f = f + d;
  if (f < 0) f = 0;
  _root.ID_floor = f;
  chtMsg('Next dungeon floor: ' + (f + 1));
  chtDraw();
}

// ---------------------------------------------------------- battle toggles
function chtFlip(k) {
  _root.CHT[k] = !_root.CHT[k];
  chtMsg(k + (_root.CHT[k] ? ' ON' : ' OFF'));
  chtDraw();
}

function chtCyc(k) {
  var C = _root.CHT;
  var lists = {xp: [1, 2, 5, 10, 50, 100], gm: [1, 2, 5, 10, 100], es: [1, 0.25, 0.5, 2, 4]};
  var l = lists[k];
  var idx = 0;
  for (var i = 0; i < l.length; i++) {
    if (l[i] == C[k]) idx = i;
  }
  C[k] = l[chtWrap(idx, l.length, 1)];
  chtMsg(k + ' x' + C[k]);
  chtDraw();
}

function chtElemOver() {
  var C = _root.CHT;
  var l = ['OFF', 'AUTO', 'FIRE', 'WATER', 'EARTH', 'AIR', 'DARK', 'LIGHT', 'ETHER', 'FIG'];
  C.eli = chtWrap(C.eli, l.length, 1);
  C.elem = C.eli == 0 ? null : l[C.eli];
  chtMsg('Attack element: ' + l[C.eli]);
  chtDraw();
}

function chtEscape() {
  if (!_root.battling) {
    chtMsg('Not in a battle');
    chtDraw();
    return;
  }
  _root.Flee(true);
  chtClose();
}

function chtKillAll() {
  if (!_root.battling) {
    chtMsg('Not in a battle');
    chtDraw();
    return;
  }
  for (var i = 1; i <= 3; i++) {
    var e = _root['e' + i];
    if (e != undefined && e._visible && e.stats.hp[1] > 0) {
      _root.Target = 'e' + i;
      if (_root.Acting == undefined) _root.Acting = 'p1';
      _root.InflictDamage(99999, true);
    }
  }
  chtMsg('Hit all enemies for 99999');
  chtClose();
}

// ---------------------------------------------------------- saves
function chtSlotStep(d) {
  var C = _root.CHT;
  C.slot = chtWrap(C.slot, 20, d);
  chtDraw();
}

function chtSlotSO() {
  return SharedObject.getLocal(_root.gameID + '_sg_' + _root.CHT.slot, '/');
}

function chtSoAct(which) {
  var so = chtSlotSO();
  var d = so.data;
  if (d.PCstats_1.model == undefined) {
    chtMsg('That slot is empty');
    chtDraw();
    return;
  }
  if (which == 'gold') {
    d.cash = Math.min(99999999, d.cash + 1000000);
  } else if (which == 'maxg') {
    d.cash = 99999999;
  } else if (which == 'max') {
    for (var i = 1; i <= 3; i++) {
      var st = d['PCstats_' + i];
      if (st.model != null) chtMaxOn(st);
    }
  } else if (which == 'spells') {
    chtLearnOn(d.PCstats_1);
  } else if (which == 'heal') {
    for (var j = 1; j <= 3; j++) {
      var s2 = d['PCstats_' + j];
      if (s2.model != null) _root.RestoreHPMP(s2);
    }
  } else if (which == 'keys') {
    if (d.plotV.ITEMS == undefined) d.plotV.ITEMS = [];
    var il = _root.ItemList;
    var have = d.plotV.ITEMS;
    for (var k = 0; k < il.length; k++) {
      if (il[k].type == 'plot') {
        var found = false;
        for (var m = 0; m < have.length; m++) {
          if (have[m] == il[k].name) found = true;
        }
        if (!found) have.push(il[k].name);
      }
    }
  } else if (which == 'bosses') {
    d.defeatedBosses = [];
  }
  so.flush();
  chtMsg('Slot ' + _root.CHT.slot + ' updated');
  chtDraw();
}

function chtSaveHere() {
  if (_root.cont.PC == undefined) {
    chtMsg('Only on the field map');
    chtDraw();
    return;
  }
  _root.cont.PC.brain.StoreLocation();
  _root.SaveGame(_root.CHT.slot);
  chtMsg('Saved to slot ' + _root.CHT.slot);
  chtDraw();
}

// ---------------------------------------------------------- UI plumbing
function chtTab(t) {
  _root.CHT.tab = t;
  _root.CHT.page = 0;
  chtDraw();
}

function chtCat(c) {
  _root.CHT.cat = c;
  _root.CHT.page = 0;
  chtDraw();
}

function chtPage(d) {
  _root.CHT.page = _root.CHT.page + d;
  chtDraw();
}

function chtAmt() {
  var a = [1, 5, 10, 25, 99];
  var idx = 0;
  for (var i = 0; i < a.length; i++) {
    if (a[i] == _root.CHT.amt) idx = i;
  }
  _root.CHT.amt = a[(idx + 1) % a.length];
  chtDraw();
}

function chtBtn(p, x, y, w, h, label, fn, arg, col) {
  var C = _root.CHT;
  var d = C.n;
  C.n = d + 1;
  var b = p.createEmptyMovieClip('b' + d, d);
  b._x = x;
  b._y = y;
  b.beginFill(col, 100);
  b.moveTo(0, 0);
  b.lineTo(w, 0);
  b.lineTo(w, h);
  b.lineTo(0, h);
  b.lineTo(0, 0);
  b.endFill();
  b.createTextField('t', 1, 2, 0, w - 4, h);
  var t = b.t;
  t.selectable = false;
  t.setNewTextFormat(C.fmt);
  t.text = label;
  t.textColor = 0xffffff;
  b.fn = fn;
  b.arg = arg;
  b.onRelease = function () {
    this.fn(this.arg);
  };
}

function chtLabel(p, x, y, w, h, txt, col) {
  var C = _root.CHT;
  var d = C.n;
  C.n = d + 1;
  p.createTextField('t' + d, d, x, y, w, h);
  var t = p['t' + d];
  t.selectable = false;
  t.multiline = true;
  t.wordWrap = true;
  t.setNewTextFormat(C.fmt);
  t.text = txt;
  t.textColor = col;
}

function chtInput(p, x, y, w, h) {
  var C = _root.CHT;
  p.createTextField('inp', 900, x, y, w, h);
  var t = p.inp;
  t.type = 'input';
  t.border = true;
  t.background = true;
  t.backgroundColor = 0xffffff;
  t.textColor = 0x000000;
  t.restrict = '0-9';
  t.maxChars = 9;
  t.setNewTextFormat(C.fmt);
  t.text = C.numtxt;
}

// a prev/value/next row used by the forge
function chtRow(p, y, title, val, which) {
  chtLabel(p, 10, y + 2, 60, 14, title, 0xa0d0ff);
  chtBtn(p, 70, y, 18, 16, '<', chtFnav, [which, -1], 0x2a3f66);
  chtLabel(p, 92, y + 2, 250, 14, val, 0xffffff);
  chtBtn(p, 346, y, 18, 16, '>', chtFnav, [which, 1], 0x2a3f66);
}

function chtDrawStats(p, st) {
  var keys = ['STR', 'SPR', 'VIT', 'AGL', 'level'];
  var names = ['Strength', 'Spirit', 'Vitality', 'Agility', 'Level'];
  for (var i = 0; i < 5; i++) {
    var y = 64 + i * 22;
    var k = keys[i];
    chtLabel(p, 10, y + 2, 115, 14, names[i] + ': ' + st[k], 0xffffff);
    chtBtn(p, 130, y, 34, 18, '-10', chtStat, [k, -10, false], 0x2a3f66);
    chtBtn(p, 168, y, 34, 18, '-1', chtStat, [k, -1, false], 0x2a3f66);
    chtBtn(p, 206, y, 34, 18, '+1', chtStat, [k, 1, false], 0x2e7d4f);
    chtBtn(p, 244, y, 34, 18, '+10', chtStat, [k, 10, false], 0x2e7d4f);
    chtBtn(p, 282, y, 44, 18, 'Max', chtStat, [k, 99, true], 0x7a5a1e);
    chtBtn(p, 330, y, 24, 18, '=', chtTyped, k, 0x4a7acc);
  }
  chtBtn(p, 10, 176, 100, 18, 'Heal this char', chtHeal, false, 0x2a3f66);
  chtBtn(p, 114, 176, 100, 18, 'Heal party', chtHeal, true, 0x2a3f66);
  chtBtn(p, 218, 176, 110, 18, 'Max whole party', chtMaxParty, 0, 0x7a5a1e);
  chtLabel(p, 10, 202, 115, 14, 'Gold: ' + _root.money, 0xffe080);
  chtBtn(p, 130, 200, 40, 18, '+1k', chtGold, 1000, 0x2e7d4f);
  chtBtn(p, 172, 200, 40, 18, '+10k', chtGold, 10000, 0x2e7d4f);
  chtBtn(p, 214, 200, 40, 18, '+100k', chtGold, 100000, 0x2e7d4f);
  chtBtn(p, 256, 200, 40, 18, '+1M', chtGold, 1000000, 0x2e7d4f);
  chtBtn(p, 298, 200, 36, 18, 'Max', chtGold, 99999999, 0x7a5a1e);
  chtBtn(p, 338, 200, 24, 18, '=', chtSetGold, 0, 0x4a7acc);
  chtLabel(p, 10, 226, 120, 14, 'Element: ' + st.element, 0xa0d0ff);
  chtBtn(p, 130, 224, 54, 18, 'Change', chtElemCycle, 0, 0x2a3f66);
  chtLabel(p, 198, 226, 46, 14, 'Number:', 0xffffff);
  chtInput(p, 244, 224, 76, 18);
  chtLabel(p, 10, 248, 370, 14, 'Type a number, then press = on a row to set that value exactly.', 0xa0d0ff);
}

function chtDrawItems(p, st) {
  var C = _root.CHT;
  var cats = [['Wpn', 'wpn'], ['Blade', 'blad'], ['Shield', 'shld'], ['Armor', 'armr'], ['Helm', 'helm'], ['Acc', 'accs'], ['Item', 'item'], ['Gem', 'gems'], ['Misc', 'misc'], ['Soul', 'soul'], ['Key', 'plot']];
  for (var i = 0; i < 11; i++) {
    var cx = 10 + (i % 6) * 61;
    var cy = 64 + Math.floor(i / 6) * 18;
    chtBtn(p, cx, cy, 58, 16, cats[i][0], chtCat, cats[i][1], C.cat == cats[i][1] ? 0x4a7acc : 0x2a3f66);
  }
  chtBtn(p, 315, 82, 58, 16, 'Qty x' + C.amt, chtAmt, 0, 0x7a5a1e);
  if (C.cat == 'plot') chtBtn(p, 315, 64, 58, 16, 'All keys', chtAllKeys, 0, 0x2e7d4f);
  var list = chtItems(C.cat);
  var per = 7;
  var pages = Math.max(1, Math.ceil(list.length / per));
  if (C.page >= pages) C.page = pages - 1;
  if (C.page < 0) C.page = 0;
  var equip = (C.cat == 'blad' || C.cat == 'shld' || C.cat == 'armr' || C.cat == 'helm' || C.cat == 'accs');
  for (var r = 0; r < per; r++) {
    var idx = C.page * per + r;
    if (idx >= list.length) break;
    var nm = list[idx];
    var y = 104 + r * 17;
    var lab = (nm + ' - ' + chtInfo(C.cat, nm)).substr(0, 54);
    if (C.cat == 'wpn') {
      chtBtn(p, 10, y, 300, 15, lab, chtEquip, nm, 0x1f3a52);
      chtLabel(p, 316, y, 60, 15, '<- equip', 0x80ff9c);
    } else {
      chtBtn(p, 10, y, equip ? 250 : 300, 15, lab, chtGive, nm, 0x1f3a52);
      if (equip) chtBtn(p, 264, y, 46, 15, 'Equip', chtEquip, nm, 0x2e7d4f);
    }
  }
  chtBtn(p, 10, 228, 50, 16, '< Prev', chtPage, -1, 0x2a3f66);
  chtLabel(p, 66, 230, 100, 14, 'Page ' + (C.page + 1) + '/' + pages, 0xffffff);
  chtBtn(p, 170, 228, 50, 16, 'Next >', chtPage, 1, 0x2a3f66);
  chtLabel(p, 10, 248, 370, 14, 'Click a name to add it to the bag; Equip puts it on ' + st.name + '.', 0xa0d0ff);
}

function chtDrawSpells(p, st) {
  var defs = chtSpellDefs();
  for (var i = 0; i < defs.length; i++) {
    var cx = 10 + Math.floor(i / 6) * 190;
    var cy = 64 + (i % 6) * 19;
    var known = chtKnows(st, defs[i].name);
    chtBtn(p, cx, cy, 184, 17, (known ? '* ' : '') + defs[i].name, chtLearn, i, known ? 0x2e7d4f : 0x2a3f66);
  }
  chtBtn(p, 10, 184, 90, 18, 'Learn all', chtLearnAll, 0, 0x2e7d4f);
  chtBtn(p, 104, 184, 90, 18, 'Forget all', chtForgetAll, 0, 0x8a3030);
  var nms = [];
  for (var j = 0; j < st.spells.length; j++) nms.push(st.spells[j].name);
  chtLabel(p, 10, 208, 370, 14, 'Known spells (' + nms.length + '):', 0xffe080);
  chtLabel(p, 10, 222, 370, 40, nms.join(', '), 0xffffff);
}

function chtDrawForge(p, st) {
  var C = _root.CHT;
  chtBtn(p, 10, 64, 70, 16, 'Weapon', chtFtab, 'weapon', C.ftab == 'weapon' ? 0x4a7acc : 0x2a3f66);
  chtBtn(p, 84, 64, 70, 16, 'Spell', chtFtab, 'spell', C.ftab == 'spell' ? 0x4a7acc : 0x2a3f66);
  if (C.ftab == 'weapon') {
    var bl = chtItems('blad');
    var blade = bl[C.fb];
    var hl = chtHilts(blade);
    if (C.fh >= hl.length) C.fh = 0;
    var gl = chtGems();
    chtRow(p, 86, 'Blade', blade + '  (' + _root.GetItemInfo(blade).wpnType + ')', 'b');
    chtRow(p, 106, 'Hilt', hl[C.fh], 'h');
    chtRow(p, 126, 'Gem 1', gl[C.fg[0]], 'g0');
    chtRow(p, 146, 'Gem 2', gl[C.fg[1]], 'g1');
    chtRow(p, 166, 'Gem 3', gl[C.fg[2]], 'g2');
    chtLabel(p, 10, 190, 370, 30, chtWPreview(), 0xffe080);
    chtBtn(p, 10, 226, 150, 18, 'Equip on ' + st.name, chtEquipBuilt, 0, 0x2e7d4f);
    chtLabel(p, 10, 248, 370, 14, 'Any blade + matching hilt + up to 3 gems, ignoring slot limits.', 0xa0d0ff);
  } else {
    var so = chtItems('soul');
    var pl = chtParts();
    chtRow(p, 86, 'Soul', so[C.fs], 's');
    chtRow(p, 106, 'Part 1', pl[C.fp[0]], 'p0');
    chtRow(p, 126, 'Part 2', pl[C.fp[1]], 'p1');
    chtRow(p, 146, 'Part 3', pl[C.fp[2]], 'p2');
    chtLabel(p, 10, 172, 370, 44, chtSPreview(), 0xffe080);
    chtBtn(p, 10, 226, 150, 18, 'Learn spell on ' + st.name, chtLearnBuilt, 0, 0x2e7d4f);
    chtLabel(p, 10, 248, 370, 14, 'A spell = one soul + three ingredients (the game computes its power).', 0xa0d0ff);
  }
}

function chtDrawParty(p) {
  chtLabel(p, 10, 46, 370, 14, 'Current party', 0xffe080);
  for (var i = 1; i <= 3; i++) {
    var s = _root['PCstats_' + i];
    var y = 62 + (i - 1) * 20;
    if (s.model != null) {
      chtLabel(p, 10, y + 2, 270, 14, i + ': ' + s.name + '   Lv ' + s.level + '   HP ' + s.hp[1] + '/' + s.hp[0], 0xffffff);
      if (i > 1) chtBtn(p, 300, y, 70, 17, 'Dismiss', chtDismiss, s.name, 0x8a3030);
    } else {
      chtLabel(p, 10, y + 2, 270, 14, i + ': (empty)', 0x8090a0);
    }
  }
  chtLabel(p, 10, 128, 370, 14, 'Allies who can be added back', 0xffe080);
  var n = 0;
  for (var k in _root.Allies) {
    var a = _root.Allies[k];
    if (a.model != null && a.name != undefined && !chtInParty(a.name) && n < 6) {
      var ay = 144 + n * 19;
      chtLabel(p, 10, ay + 2, 270, 14, a.name + '   Lv ' + a.level, 0xffffff);
      chtBtn(p, 300, ay, 70, 17, 'Add', chtAddAlly, k, 0x2e7d4f);
      n++;
    }
  }
  if (n == 0) chtLabel(p, 10, 146, 370, 14, 'None yet - allies you have recruited and dismissed show here.', 0x8090a0);
}

function chtDrawWorld(p) {
  var C = _root.CHT;
  var wt = ['warp', 'quests', 'story', 'skip'];
  var wl = ['Warp', 'Quests', 'Story', 'Chapters'];
  for (var i = 0; i < 4; i++) {
    chtBtn(p, 10 + i * 64, 44, 60, 16, wl[i], chtWtab, wt[i], C.wtab == wt[i] ? 0x4a7acc : 0x2a3f66);
  }
  if (C.wtab == 'warp') {
    chtBtn(p, 10, 66, 18, 16, '<', chtReg, -1, 0x2a3f66);
    chtLabel(p, 32, 68, 200, 14, C.areas[C.reg][0] + '  (' + C.areas[C.reg][1].length + ')', 0xffe080);
    chtBtn(p, 236, 66, 18, 16, '>', chtReg, 1, 0x2a3f66);
    var list = C.areas[C.reg][1];
    var per = 12;
    var pages = Math.max(1, Math.ceil(list.length / per));
    if (C.apage >= pages) C.apage = pages - 1;
    if (C.apage < 0) C.apage = 0;
    for (var r = 0; r < per; r++) {
      var idx = C.apage * per + r;
      if (idx >= list.length) break;
      var cx = 10 + (r % 2) * 186;
      var cy = 88 + Math.floor(r / 2) * 19;
      chtBtn(p, cx, cy, 180, 17, list[idx][0], chtWarp, list[idx], 0x1f3a52);
    }
    chtBtn(p, 10, 208, 50, 16, '< Prev', chtApage, -1, 0x2a3f66);
    chtLabel(p, 66, 210, 100, 14, 'Page ' + (C.apage + 1) + '/' + pages, 0xffffff);
    chtBtn(p, 170, 208, 50, 16, 'Next >', chtApage, 1, 0x2a3f66);
    chtLabel(p, 10, 232, 370, 28, 'Warps use the game\'s own door coordinates. Not during battle. The panel closes so you can watch the transition.', 0xa0d0ff);
  } else if (C.wtab == 'quests') {
    var qd = _root.QuestData;
    for (var q = 0; q < qd.length; q++) {
      var qy = 66 + q * 19;
      chtLabel(p, 10, qy + 2, 190, 14, String(qd[q].title).substr(0, 32), 0xffffff);
      chtLabel(p, 204, qy + 2, 50, 14, chtQuestState(qd[q].ID), 0xffe080);
      chtBtn(p, 262, qy, 50, 17, 'Give', chtQGive, qd[q].ID, 0x2a3f66);
      chtBtn(p, 316, qy, 50, 17, 'Done', chtQDone, qd[q].ID, 0x2e7d4f);
    }
  } else if (C.wtab == 'skip') {
    var tt = ['All Alone...', 'Become One With YALORT', 'From another perspective', 'Zombies!!!', 'The Howling Winds', 'Pirates!!!', 'The Plot Thickens', 'Ninjas!!!', 'The Tempest Tower', 'The Communicator', 'Fall From Grace', 'Crystal Quests', 'The Finale?', 'The Finale!', 'Conclusion'];
    chtLabel(p, 10, 64, 370, 14, 'Current chapter: ' + _root.plotVars.CHAPTER + '  - click to jump (sets chapter, completes earlier quests, warps, shows card)', 0xffe080);
    for (var c = 0; c < 15; c++) {
      var cx2 = 10 + (c % 2) * 186;
      var cy2 = 82 + Math.floor(c / 2) * 19;
      chtBtn(p, cx2, cy2, 180, 17, (c + 1) + '. ' + tt[c] + (c > 5 ? '  (title only)' : ''), chtSkip, c + 1, c > 5 ? 0x3a3a46 : 0x1f3a52);
    }
    chtLabel(p, 190, 236, 190, 28, 'Quest completion is best-effort; chapters 7+ only set the number.', 0xa0d0ff);
  } else {
    var pv = _root.plotVars;
    var ch = pv.CHAPTER;
    chtLabel(p, 10, 68, 150, 14, 'Chapter: ' + ch, 0xffffff);
    chtBtn(p, 130, 66, 24, 18, '-', chtChap, -1, 0x2a3f66);
    chtBtn(p, 158, 66, 24, 18, '+', chtChap, 1, 0x2a3f66);
    chtBtn(p, 188, 66, 120, 18, 'Show title card', chtChapCard, 0, 0x4a7acc);
    chtLabel(p, 10, 94, 160, 14, 'Bosses defeated: ' + _root.defeatedBosses.length, 0xffffff);
    chtBtn(p, 188, 92, 120, 18, 'Reset boss flags', chtResetBosses, 0, 0x8a3030);
    chtLabel(p, 10, 120, 160, 14, 'Key items', 0xffffff);
    chtBtn(p, 188, 118, 120, 18, 'Give all key items', chtAllKeys, 0, 0x2e7d4f);
    chtLabel(p, 10, 148, 170, 14, 'Infinite dungeon: next floor ' + (_root.ID_floor + 1), 0xffffff);
    chtBtn(p, 188, 146, 34, 18, '-10', chtFloor, -10, 0x2a3f66);
    chtBtn(p, 226, 146, 30, 18, '-1', chtFloor, -1, 0x2a3f66);
    chtBtn(p, 260, 146, 30, 18, '+1', chtFloor, 1, 0x2e7d4f);
    chtBtn(p, 294, 146, 34, 18, '+10', chtFloor, 10, 0x2e7d4f);
    if (_root.slvRescue != undefined) chtBtn(p, 10, 236, 250, 18, 'Slaver chapter: return belongings + end', chtSlvEnd, 0, 0x8a3030);
    chtLabel(p, 10, 178, 370, 50, 'Chapter changes what NPCs say and which events trigger, so it is mostly useful for replaying or skipping scenes. The game defines 15 chapter titles; story content exists through chapter 6.\nDungeon floor only has an effect while you are inside the infinite dungeon.', 0xa0d0ff);
  }
}

function chtTog(p, x, y, label, k) {
  var C = _root.CHT;
  chtBtn(p, x, y, 178, 20, label + ': ' + (C[k] ? 'ON' : 'OFF'), chtFlip, k, C[k] ? 0x2e7d4f : 0x8a3030);
}

function chtDrawBattle(p) {
  var C = _root.CHT;
  chtTog(p, 10, 44, 'God mode', 'god');
  chtTog(p, 196, 44, 'One-hit kills', 'onehit');
  chtTog(p, 10, 66, 'Infinite HP/MP', 'inf');
  chtTog(p, 196, 66, 'Always hit', 'hit');
  chtTog(p, 10, 88, 'Always crit', 'crit');
  chtTog(p, 196, 88, 'Status immune', 'imm');
  chtTog(p, 10, 110, 'Element immune', 'eimm');
  chtTog(p, 196, 110, 'No random battles', 'noenc');
  chtTog(p, 10, 132, 'Walk thru walls', 'noclip');
  var el = C.elem == null ? 'OFF' : C.elem;
  chtBtn(p, 196, 132, 178, 20, 'Attack element: ' + el, chtElemOver, 0, C.elem == null ? 0x2a3f66 : 0x4a7acc);
  chtBtn(p, 10, 158, 178, 20, 'XP gain: x' + C.xp, chtCyc, 'xp', C.xp == 1 ? 0x2a3f66 : 0x4a7acc);
  chtBtn(p, 196, 158, 178, 20, 'Gold gain: x' + C.gm, chtCyc, 'gm', C.gm == 1 ? 0x2a3f66 : 0x4a7acc);
  chtBtn(p, 10, 184, 178, 20, 'Enemy strength: x' + C.es, chtCyc, 'es', C.es == 1 ? 0x2a3f66 : 0x4a7acc);
  chtBtn(p, 10, 212, 178, 20, 'Escape battle', chtEscape, 0, 0x7a5a1e);
  chtBtn(p, 196, 212, 178, 20, 'Kill all enemies (beta)', chtKillAll, 0, 0x8a3030);
  chtLabel(p, 10, 238, 370, 26, 'Gold x applies to every gain, including selling. Enemy strength scales HP and attack when a fight begins. Walk-thru-walls and Kill all are best-effort.', 0xa0d0ff);
}

function chtDrawSaves(p) {
  var C = _root.CHT;
  var so = chtSlotSO();
  var d = so.data;
  chtBtn(p, 10, 44, 18, 16, '<', chtSlotStep, -1, 0x2a3f66);
  chtLabel(p, 32, 46, 80, 14, 'Slot ' + C.slot, 0xffe080);
  chtBtn(p, 112, 44, 18, 16, '>', chtSlotStep, 1, 0x2a3f66);
  var info = 'Empty slot';
  if (d.PCstats_1.model != undefined) info = d.PCstats_1.name + '  Lv ' + d.PCstats_1.level + '   Gold ' + d.cash + '   ' + d.Carea;
  chtLabel(p, 140, 46, 240, 14, info, 0xffffff);
  chtLabel(p, 10, 70, 370, 14, 'Edit the saved slot directly (no need to load it):', 0xa0d0ff);
  chtBtn(p, 10, 88, 178, 20, '+1,000,000 gold', chtSoAct, 'gold', 0x2e7d4f);
  chtBtn(p, 196, 88, 178, 20, 'Max gold', chtSoAct, 'maxg', 0x2e7d4f);
  chtBtn(p, 10, 112, 178, 20, 'Max stats + level (party)', chtSoAct, 'max', 0x7a5a1e);
  chtBtn(p, 196, 112, 178, 20, 'Learn all spells (leader)', chtSoAct, 'spells', 0x7a5a1e);
  chtBtn(p, 10, 136, 178, 20, 'Heal party', chtSoAct, 'heal', 0x2a3f66);
  chtBtn(p, 196, 136, 178, 20, 'Give all key items', chtSoAct, 'keys', 0x2a3f66);
  chtBtn(p, 10, 160, 178, 20, 'Clear boss flags', chtSoAct, 'bosses', 0x8a3030);
  chtLabel(p, 10, 188, 370, 14, 'Back up your current game into this slot (field map only):', 0xa0d0ff);
  var lab = d.PCstats_1.model != undefined ? 'OVERWRITE slot ' + C.slot + ' with current game' : 'Save current game to slot ' + C.slot;
  chtBtn(p, 10, 206, 260, 20, lab, chtSaveHere, 0, d.PCstats_1.model != undefined ? 0x8a3030 : 0x2e7d4f);
  chtLabel(p, 10, 234, 370, 28, 'Slot 0 is the game\'s autosave. Edits to a slot are written immediately; load it from the title screen as usual.', 0xa0d0ff);
}

function chtDraw() {
  var C = _root.CHT;
  if (!C.open) return;
  var ui = _root.cheatUI;
  var oldp = ui.content;
  if (oldp.inp != undefined) C.numtxt = oldp.inp.text;
  ui.content.removeMovieClip();
  C.n = 10;
  var p = ui.createEmptyMovieClip('content', 1);
  p.beginFill(0x0b1220, 95);
  p.moveTo(4, 4);
  p.lineTo(386, 4);
  p.lineTo(386, 266);
  p.lineTo(4, 266);
  p.lineTo(4, 4);
  p.endFill();
  chtLabel(p, 10, 6, 170, 14, 'CHEAT PANEL  ( ` or Ins = close )', 0xffe080);
  chtLabel(p, 185, 6, 175, 14, C.msg, 0x80ff9c);
  chtBtn(p, 364, 6, 18, 14, 'X', chtToggle, 0, 0x8a3030);
  var tabs = ['stats', 'items', 'spells', 'forge', 'party', 'world', 'battle', 'saves'];
  var tl = ['Stats', 'Items', 'Spells', 'Forge', 'Party', 'World', 'Battle', 'Saves'];
  for (var i = 0; i < 8; i++) {
    chtBtn(p, 10 + i * 46, 22, 44, 16, tl[i], chtTab, tabs[i], C.tab == tabs[i] ? 0x4a7acc : 0x2a3f66);
  }
  if (C.tab == 'battle') {
    chtDrawBattle(p);
    return;
  }
  if (C.tab == 'saves') {
    chtDrawSaves(p);
    return;
  }
  if (C.tab == 'world') {
    chtDrawWorld(p);
    return;
  }
  if (C.tab == 'party') {
    chtDrawParty(p);
    return;
  }
  var st = _root['PCstats_' + C.ch];
  if (st.model == null) {
    var party = chtParty();
    if (party.length > 0) {
      C.ch = party[0];
      st = _root['PCstats_' + C.ch];
    }
  }
  if (st.model == null) {
    chtLabel(p, 10, 60, 370, 40, 'No character yet - start or load a game first.', 0xffffff);
    return;
  }
  chtBtn(p, 10, 42, 18, 16, '<', chtChar, -1, 0x2a3f66);
  chtLabel(p, 32, 43, 180, 14, st.name + '  Lv ' + st.level + '  [' + C.ch + ']', 0xffffff);
  chtBtn(p, 216, 42, 18, 16, '>', chtChar, 1, 0x2a3f66);
  chtLabel(p, 240, 43, 145, 14, 'HP ' + st.hp[1] + '/' + st.hp[0] + '  MP ' + st.mp[1] + '/' + st.mp[0], 0xa0d0ff);
  if (C.tab == 'stats') chtDrawStats(p, st);
  else if (C.tab == 'items') chtDrawItems(p, st);
  else if (C.tab == 'spells') chtDrawSpells(p, st);
  else chtDrawForge(p, st);
}

function chtOpen() {
  var C = _root.CHT;
  C.open = true;
  C.cvis = _root.CURSOR_._visible;
  var ui = _root.createEmptyMovieClip('cheatUI', 2100000000);
  // invisible full-stage blocker so clicks on the panel never reach the game below
  var b = ui.createEmptyMovieClip('blk', 0);
  b.beginFill(0x000000, 1);
  b.moveTo(0, 0);
  b.lineTo(390, 0);
  b.lineTo(390, 270);
  b.lineTo(0, 270);
  b.lineTo(0, 0);
  b.endFill();
  b.onPress = function () {};
  b.onRelease = function () {};
  b.useHandCursor = false;
  chtDraw();
}

function chtClose() {
  var C = _root.CHT;
  C.open = false;
  _root.cheatUI.removeMovieClip();
  var cu = _root.CURSOR_;
  if (cu != undefined) {
    cu._visible = C.cvis;
    cu.swapDepths(26000987);
  }
}

function chtToggle() {
  if (_root.CHT.open) chtClose();
  else chtOpen();
}

// ---------------------------------------------------------- hooks
// The game re-defines its battle functions each time the battle frame is
// entered, so wrappers are (re)installed from a per-frame tick.
function chtHook(n, w, on) {
  var C = _root.CHT;
  if (on) {
    if (_root[n] != undefined && _root[n] != w) {
      C['o_' + n] = _root[n];
      _root[n] = w;
    }
  } else {
    if (_root[n] == w) _root[n] = C['o_' + n];
  }
}

function chtIsPW(w) {
  if (w == 'none' || w == undefined) return false;
  for (var i = 1; i <= 3; i++) {
    var pw = _root['PCstats_' + i].weapon;
    if (pw == 'none' || pw == undefined) continue;
    if (w == pw) return true;
    if (w.blade != undefined && w.blade == pw.blade && w.hilt == pw.hilt) return true;
  }
  return false;
}

_root.CHT.wD = function (a, t, x) {
  var C = _root.CHT;
  var d = C.o_dmgFormula.call(_root, a, t, x);
  if (d > 0 && t._name != undefined) {
    var s = t._name.charAt(0);
    if (C.god && s == 'p') return 0;
    if (C.onehit && s == 'e') return 99999;
  }
  return d;
};

_root.CHT.wM = function (a, t, sp, el) {
  var C = _root.CHT;
  var d = C.o_MdmgFormula.call(_root, a, t, sp, el);
  if (d > 0 && t._name != undefined) {
    var s = t._name.charAt(0);
    if (C.god && s == 'p') return 0;
    if (C.onehit && s == 'e') return 99999;
  }
  return d;
};

_root.CHT.wE = function (t, e, d) {
  var C = _root.CHT;
  var el = e;
  if (C.elem != null && t._name.charAt(0) == 'e') {
    el = C.elem;
    if (el == 'AUTO') {
      el = e;
      var best = 1000;
      for (var i = 0; i < ELEMENTS_.length; i++) {
        var rv = t.stats.RESIST[ELEMENTS_[i]];
        if (rv < best) {
          best = rv;
          el = ELEMENTS_[i];
        }
      }
    }
  }
  return C.o_ElemModifier.call(_root, t, el, d);
};

_root.CHT.wG = function (a, r, t) {
  var C = _root.CHT;
  return C.o_GiveEXP.call(_root, a * C.xp, r, t);
};

_root.CHT.wW = function (w) {
  var C = _root.CHT;
  var r = C.o_GetWeaponStats.call(_root, w);
  if ((C.hit || C.crit) && chtIsPW(w)) {
    if (C.hit) r.hit = 999;
    if (C.crit) r.critical = 999;
  }
  return r;
};

_root.CHT.wV = function (tile) {
  var C = _root.CHT;
  if (C.noclip && tile != undefined) return true;
  return C.o_IsValidTile.call(_root, tile);
};

function chtTick() {
  var C = _root.CHT;
  chtHook('dmgFormula', C.wD, C.god || C.onehit);
  chtHook('MdmgFormula', C.wM, C.god || C.onehit);
  chtHook('ElemModifier', C.wE, C.elem != null);
  chtHook('GiveEXP', C.wG, C.xp != 1);
  chtHook('GetWeaponStats', C.wW, C.hit || C.crit);
  chtHook('IsValidTile', C.wV, C.noclip);
  // keep the game's own cursor visible and on top of the panel
  if (C.open) {
    var cu = _root.CURSOR_;
    if (cu != undefined) {
      cu._visible = true;
      var pd = _root.cheatUI.getDepth();
      if (cu.getDepth() < pd) cu.swapDepths(pd + 1);
    }
  }
  // gold multiplier: boost any gain seen since the previous frame
  var m = _root.money;
  if (C.gm > 1 && !isNaN(m) && C.lm != undefined && m > C.lm) {
    m = m + Math.floor((m - C.lm) * (C.gm - 1));
    _root.money = m;
  }
  C.lm = m;
  if (C.noenc) _root.btlChance = 0;
  for (var i = 1; i <= 3; i++) {
    var s = _root['PCstats_' + i];
    if (s.model != null) {
      if (C.inf) {
        s.hp[1] = s.hp[0];
        s.mp[1] = s.mp[0];
      }
      if (C.imm || C.eimm) chtProtect(s);
      var bc = _root['p' + i].stats;
      if (bc != undefined && bc != s && (C.imm || C.eimm)) chtProtect(bc);
    }
    if (C.es != 1) {
      var e = _root['e' + i];
      if (e != undefined && e._visible && e.stats != undefined && e.stats.chtDone != true) {
        var f = C.es;
        e.stats.hp[0] = Math.max(1, Math.floor(e.stats.hp[0] * f));
        e.stats.hp[1] = Math.max(1, Math.floor(e.stats.hp[1] * f));
        if (e.stats.ATK != undefined) {
          e.stats.ATK[0] = Math.floor(e.stats.ATK[0] * f);
          e.stats.ATK[1] = Math.floor(e.stats.ATK[1] * f);
        }
        e.stats.chtDone = true;
      }
    }
  }
}

function chtProtect(s) {
  var C = _root.CHT;
  if (s.RESIST == undefined) return;
  if (C.imm) {
    for (var i = 0; i < STATUSES_.length; i++) s.RESIST[STATUSES_[i]] = 100;
    if (s.status != 0 && s.status != undefined && !GoodSTATUSES_[s.status]) s.status = 0;
  }
  if (C.eimm) {
    for (var j = 0; j < ELEMENTS_.length; j++) s.RESIST[ELEMENTS_[j]] = 100;
  }
}

// ---------------------------------------------------------- boot
var chtKL = new Object();
chtKL.onKeyDown = function () {
  var k = Key.getCode();
  if (k == 192 || k == 45) chtToggle();
};
Key.addListener(chtKL);
var chtTK = _root.createEmptyMovieClip('cheatTick', 2099999999);
chtTK.onEnterFrame = chtTick;

// =====================================================================
//  Chapter 6b - "Slaver's Cove"  (injected after the cheat panel code)
//  Trigger: step into the Porton house (temp_house) with chapter >= 6.
//  Stages in plotVars.SLV:  1 workday | 2 plan | 3 night/steal key |
//                           4 break-out | 5 finished
//  Re-uses existing map frames: tropicia (camp), tr_Inn (barracks),
//  tr_townhall (overseer's hall), tr_House2 (storeroom).
// =====================================================================

// ------------------------------------------------------------ helpers
function slvPlain(em, txt) {
  return [em, txt];
}

function slvStrip() {
  var pv = _root.plotVars;
  var P = _root.PCstats_1;
  var s = new Object();
  s.money = _root.money;
  s.weapon = P.weapon;
  s.shield = P.shield;
  s.armour = P.armour;
  s.helmet = P.helmet;
  s.accessory = P.accessory;
  s.accessory2 = P.accessory2;
  s.spells = P.spells;
  s.inventory = P.inventory;
  s.p2 = _root.PCstats_2;
  s.p3 = _root.PCstats_3;
  pv.SLV_STORE = s;
  P.weapon = 'none';
  P.shield = 'none';
  P.armour = 'Tunic';
  P.helmet = 'none';
  P.accessory = 'none';
  P.accessory2 = 'none';
  P.spells = [];
  P.inventory = new Array(24);
  _root.inventory = P.inventory;
  _root.money = 0;
  _root.PCstats_2 = {model: null};
  _root.PCstats_3 = {model: null};
  _root.calculateStats(P);
  _root.RestoreHPMP(P);
  pv.SLV = 1;
  pv.SLV_JOBS = 0;
  pv.SLV_FREED = 0;
}

function slvGiveBack() {
  var pv = _root.plotVars;
  var s = pv.SLV_STORE;
  var P = _root.PCstats_1;
  if (s == undefined) return false;
  P.weapon = s.weapon;
  P.shield = s.shield;
  P.armour = s.armour;
  P.helmet = s.helmet;
  P.accessory = s.accessory;
  P.accessory2 = s.accessory2;
  P.spells = s.spells;
  P.inventory = s.inventory;
  _root.inventory = P.inventory;
  _root.money = s.money;
  _root.calculateStats(P);
  _root.RestoreHPMP(P);
  pv.SLV_GEAR = 1;
  return true;
}

function slvGiveAllies() {
  var pv = _root.plotVars;
  var s = pv.SLV_STORE;
  if (s == undefined) return;
  if (s.p2 != undefined && s.p2.model != null) _root.PCstats_2 = s.p2;
  if (s.p3 != undefined && s.p3.model != null) _root.PCstats_3 = s.p3;
}

function slvGo(area, x, y) {
  TRANS(area, x, y, false);
  return true;
}

function slvSet(k, v) {
  _root.plotVars[k] = v;
  return true;
}

function slvTalk(conv, who) {
  _root.speak(conv, who);
}

function slvNpc(name, model, armour, face, x, y, dir, walk, conv) {
  return {conv: conv, counter: 'NULL', dir: dir, walkspeed: walk, y: y, x: x, stats: {armour: armour, face: face}, model: model, name: name};
}

function slvDoor(name, area, dx, dy, x, y) {
  return {dest: [area, dx, dy], dir: 's', y: y, x: x, model: 'DOOR1', name: name};
}

function slvObj(name, x, y, conv, chk) {
  var o = {conv: conv, type: 'examine', y: y, x: x, model: 's_object', name: name};
  if (chk != undefined) o.PlotConvChecks = chk;
  return o;
}

function slvTrigger(name, x, y, fn) {
  return {ExecuteScript: fn, y: y, x: x, model: '_trigger', name: name};
}

// ------------------------------------------------------------ scenes
function slvCapture() {
  var pv = _root.plotVars;
  if (_root.teleportingIN) return;
  if (pv.SLV != undefined) return;
  pv.SLV = 0;
  var c = [
    ['', 'You duck into the dockside house, hoping someone here can sell you passage to Charleston.'],
    ['', 'The door slams behind you. Four figures in dark armour and blank white masks fill the doorway.'],
    ['norm', 'This one. Young, no ship papers, no friends in port. Just as described.'],
    ['susp', 'PC:Who are you? What do you want?'],
    ['norm', 'Quiet, cargo.'],
    ['angr', 'PC:My father is the Captain of the Marauder! If you touch me, the Empire will--'],
    ['norm', 'The Empire is a long way from here. Nobody is coming for you.'],
    ['norm', 'Take everything. Weapons, purse, trinkets. Buyers pay full price for unmarked goods, and this one will fetch a good price in Charleston.'],
    function () {
      slvStrip();
      return true;
    },
    ['', 'They take your weapons, your gold, your gear. The clothes they leave you are rags, stiff with someone else\'s sweat.'],
    ['', 'Something heavy hits the back of your head, and the world goes dark.'],
    function () {
      return slvGo('tr_Inn', 2, 8);
    }
  ];
  slvTalk(c, 'Masked Soldier');
}

function slvWake() {
  var pv = _root.plotVars;
  if (_root.teleportingIN) return;
  var c;
  if (pv.SLV == 1 && pv.SLV_WOKE != true) {
    pv.SLV_WOKE = true;
    c = [
      ['', 'Cold floor. Salt in the air. A dozen people on straw mats, and none of them look at you.'],
      ['norm', 'Up. Everyone up. Day crews move in five minutes.'],
      ['susp', 'PC:Where am I? Where are my things?'],
      ['norm', 'Your things are company property now. So are you, until the Charleston boat comes in.'],
      ['angr', 'PC:I am not property!'],
      ['norm', 'You are whatever the buyer pays for. Work, and you stay fed and unbroken. Run, and you become a lesson for the others.'],
      ['', 'A guard tosses a thin straw mat and a threadbare blanket at your feet. They land in the dirt.'],
      ['norm', 'Crates by the road, water from the well, firewood by the east wall. Get moving.']
    ];
    slvTalk(c, 'Overseer Brann');
  } else if (pv.SLV == 2 && pv.SLV_MAT != true) {
    pv.SLV_MAT = true;
    c = [
      ['', 'You drag yourself back to the barracks, hands raw and shoulders aching. Brann is waiting beside your mat, arms crossed.'],
      ['norm', 'Three jobs done and nobody had to beat you. The buyer will like that. Now hand over the mat and the blanket.'],
      ['susp', 'PC:Why? I did everything you asked.'],
      ['norm', 'That is exactly why. Cargo that is comfortable gets ideas. Cargo that is cold and tired stays quiet.'],
      ['angr', 'PC:You can\'t treat people like this.'],
      ['norm', 'People. I keep ledgers, not people. A mat costs the company money. The floor is free.'],
      ['', 'He drags the mat and the blanket away. The cold of the stone seeps through your rags at once.'],
      ['', 'Mara, on the next mat over, catches your eye and gives the smallest shake of her head. Not now.']
    ];
    slvTalk(c, 'Overseer Brann');
  }
}

function slvNight() {
  var pv = _root.plotVars;
  var c = [
    ['', 'You lie down on the thin straw mat. There is no blanket, only the bare floor beneath it and the cold coming up through the boards.'],
    ['', 'You are just starting to drift when a guard stops over you and looks at the mat.'],
    ['norm', 'You finished early. Lucky you. Prisoners who finish early don\'t need comforts.'],
    ['sad', 'PC:It\'s just a mat...'],
    ['norm', 'Company property. Everything is company property, cargo. Including that.'],
    function () {
      slvSet('SLV_MAT', true);
      return true;
    },
    ['', 'He drags the mat out from under you and tosses it onto the pile by the door. Now there is only the floor.'],
    ['', 'You lie there in the dark until the guards\' boots fade, the snoring settles into a steady rhythm, and the torches outside gutter low.'],
    ['', 'Somewhere a chain scrapes. A guard laughs, then goes quiet. The camp is asleep.'],
    ['deep', 'PC:Now. While they\'re sleeping. The key is on the overseer\'s desk, in the hall.'],
    function () {
      slvSet('SLV_NIGHT', true);
      return true;
    }
  ];
  slvTalk(c, 'Guard');
}

// ------------------------------------------------------------ jobs
function slvJob(n) {
  var pv = _root.plotVars;
  var key = 'SLV_J' + n;
  if (pv[key] == true) return false;
  pv[key] = true;
  pv.SLV_JOBS = pv.SLV_JOBS + 1;
  if (pv.SLV_JOBS >= 3 && pv.SLV == 1) pv.SLV = 2;
  return true;
}

function slvJobCheck() {
  var pv = _root.plotVars;
  var n = this.jobn;
  var key = 'SLV_J' + n;
  if (pv.SLV != 1) {
    this.conv = [['', 'There is nothing more to do here.']];
    return;
  }
  if (pv[key] == true) {
    this.conv = [['', 'You have already done this job today.']];
    return;
  }
  var c;
  if (n == 1) {
    c = [['', 'You haul crate after crate along the road, stamped with a seal of a white mask. Splinters tear into your palms.'], ['norm', 'Faster. The company does not pay you to rest.']];
  } else if (n == 2) {
    c = [['', 'The well rope burns your hands. You carry bucket after bucket to the troughs until your arms shake.'], ['', 'A guard tips one out as he passes, just to watch you go back.']];
  } else {
    c = [['', 'You stack firewood by the east wall. Each log is cold and wet.'], ['deep', 'PC:Three days until the boat. I have to find a way out before then.']];
  }
  c.push(function () {
    slvJob(n);
    return true;
  });
  if (pv.SLV_JOBS == 2) {
    c.push(['', 'That is the last of the day\'s work. A guard barks at you to return to the barracks.']);
  }
  this.conv = c;
}

// ------------------------------------------------------------ plan
function slvMaraCheck() {
  var pv = _root.plotVars;
  var c;
  if (pv.SLV < 2) {
    c = [['sad', 'Keep your head down and do the work. Questions get you noticed.']];
  } else if (pv.SLV == 2) {
    c = [
      ['norm', 'You did all three jobs and nobody beat you. Good. I\'m Mara. I\'ve been here eleven weeks.'],
      ['susp', 'PC:Eleven weeks? Has anyone ever gotten out?'],
      ['norm', 'No. But nobody has had a plan, either. Listen.'],
      ['norm', 'The overseer keeps a key to the storeroom, where they lock up everything they\'ve taken. When he sleeps, he leaves it on his desk in the hall.'],
      ['norm', 'Sleep on your mat. When the camp is quiet, go to the hall, take the key, and get your things back.'],
      ['deep', 'PC:And then?'],
      ['norm', 'Then we cut the chains off everyone else and go to the boat at the dock. All of us. Nobody is left behind.'],
      ['norm', 'You\'re the first one in eleven weeks who has looked at the door like you meant it.'],
      function () {
        slvSet('SLV', 3);
        return true;
      }
    ];
  } else if (pv.SLV == 3) {
    c = [['norm', 'Sleep. Wait for the camp to go quiet. Then the hall, then the key.']];
  } else if (pv.SLV == 4) {
    c = [['grin', 'You did it. Free the others, quietly, then meet me at the dock.']];
  } else {
    c = [['grin', 'We\'re free. Thank you.']];
  }
  this.conv = c;
}

function slvCotCheck() {
  var pv = _root.plotVars;
  if (pv.SLV == 3 && pv.SLV_NIGHT != true) {
    this.conv = [['', 'You lie down on the bare floor. No mat, no blanket, nothing between you and the stone. You close your eyes anyway.'], function () {
      slvNight();
      return true;
    }];
  } else if (pv.SLV >= 4) {
    this.conv = [['', 'You will not be sleeping here again.']];
  } else if (pv.SLV_MAT == true) {
    this.conv = [['', 'A bare patch of floor where your mat used to be. The stone is cold.']];
  } else {
    this.conv = [['', 'Your sleeping mat and blanket, thin and stained. It is all you are allowed.']];
  }
}

function slvDeskCheck() {
  var pv = _root.plotVars;
  if (pv.SLV_NIGHT != true) {
    this.conv = [['', 'The overseer\'s desk. He is sitting right behind it.']];
  } else if (pv.SLV_KEY == true) {
    this.conv = [['', 'The desk drawer is empty now.']];
  } else {
    this.conv = [
      ['', 'The overseer snores in his chair, one hand over his belt. The key lies on a stack of ledgers.'],
      ['', 'The ledgers list names, ages, and prices. One of the names is yours, next to a number that makes your stomach turn.'],
      ['susp', 'PC:Prices. Like livestock.'],
      ['', 'You close your hand around the key and slide it off the desk. The overseer stirs, mutters, and settles.'],
      function () {
        slvSet('SLV_KEY', true);
        return true;
      }
    ];
  }
}

function slvChestCheck() {
  var pv = _root.plotVars;
  if (pv.SLV_GEAR == 1) {
    this.conv = [['', 'The chest is empty now.']];
    return;
  }
  this.conv = [
    ['', 'The key turns. Inside the storeroom chest, wrapped in oilcloth: your sword, your coin purse, your spellbook, everything.'],
    ['grin', 'PC:There you are.'],
    function () {
      slvGiveBack();
      slvSet('SLV', 4);
      return true;
    },
    ['', 'Gear returned. Next, free the others.']
  ];
}

// ------------------------------------------------------------ captives
function slvCaptiveCheck() {
  var pv = _root.plotVars;
  var k = 'SLV_F_' + this.name;
  if (pv.SLV < 4) {
    this.conv = [[this.hint, this.line]];
    return;
  }
  if (pv[k] == true) {
    this.conv = [['norm', 'Go. I\'ll follow you to the dock.']];
    return;
  }
  var nm = this.name;
  this.conv = [
    [this.hint, this.free],
    function () {
      pv['SLV_F_' + nm] = true;
      pv.SLV_FREED = pv.SLV_FREED + 1;
      return true;
    }
  ];
}

// ------------------------------------------------------------ boat
function slvBoatCheck() {
  var pv = _root.plotVars;
  if (pv.SLV == 4 && pv.SLV_FREED >= 3) {
    this.conv = [
      ['', 'The captives crowd onto the boat, shaking and silent, then not so silent.'],
      ['grin', 'Mara: We\'re free. We are actually free.'],
      ['norm', 'PC:Keep your voices down and keep rowing. Charleston is next, and I have a lot of questions for the people who ran this.'],
      ['', 'The camp shrinks behind you. In the morning a bell will ring and an empty barracks will answer it.'],
      function () {
        slvGiveAllies();
        slvSet('SLV', 5);
        slvSet('TRANS_TO_CHAPTER', 7);
        TRANS('worldmap', 42, 54, false);
        return true;
      }
    ];
  } else if (pv.SLV == 4) {
    this.conv = [['susp', 'PC:Not yet. Nobody gets left behind. I have to free everyone in the barracks first.']];
  } else {
    this.conv = [['', 'A small boat tied to the dock. A guard stands nearby.']];
  }
}

function slvGuardCheck() {
  var pv = _root.plotVars;
  if (pv.SLV_NIGHT == true) {
    this.conv = [['', 'The guard is slumped against the post, asleep. His keys rattle with every breath.']];
  } else {
    this.conv = [['norm', 'Eyes down. Back to work.']];
  }
}

function slvBrannCheck() {
  var pv = _root.plotVars;
  if (pv.SLV_NIGHT == true) {
    this.conv = [['', 'Overseer Brann is asleep in his chair.']];
  } else if (pv.SLV == 2 || pv.SLV == 3) {
    this.conv = [['norm', 'Good. You\'re worth more working than dead. Back to the barracks and sleep.'], ['norm', 'The boat comes in three days. Be ready.']];
  } else {
    this.conv = [['norm', 'You have work to do.']];
  }
}

// ------------------------------------------------------------ area hook
function slvSprites() {
  var pv = _root.plotVars;
  var A = _root.A_sprites;
  var a = _root.area;
  if (pv == undefined || A == undefined) return;
  if (a == 'temp_house') {
    if (pv.CHAPTER >= 6 && pv.SLV == undefined) A.push(slvTrigger('SLV_CAPTURE', 4, 10, slvCapture));
    return;
  }
  var st = pv.SLV;
  if (st == undefined || st < 1 || st > 4) return;
  var isIsland = (a == 'tropicia' || a == 'tr_Inn' || a == 'tr_townhall' || a == 'tr_house2' || a == 'tr_house1');
  if (!isIsland) return;
  while (A.length > 0) A.pop();
  _root.btlChance = 0;
  var night = (pv.SLV_NIGHT == true);
  if (a == 'tropicia') {
    _root.areaname = 'Slaver\'s Cove';
    A.push(slvDoor('Barracks', 'tr_Inn', 2, 8, 19, 15));
    if (night) A.push(slvDoor('Hall', 'tr_townhall', 3, 8, 12, 10));
    else A.push(slvObj('Hall', 12, 10, [['', 'The overseer\'s hall. Locked, with a guard in front.']]));
    if (pv.SLV_KEY == true) A.push(slvDoor('Storeroom', 'tr_House2', 2, 5, 12, 17));
    else A.push(slvObj('Storeroom', 12, 17, [['', 'A reinforced door with a heavy lock. This is where they keep everything they take.']]));
    var o1 = slvObj('Crates', 6, 17, [['', 'Stacks of crates.']], slvJobCheck);
    o1.jobn = 1;
    A.push(o1);
    var o2 = slvObj('Well', 11, 12, [['', 'A well.']], slvJobCheck);
    o2.jobn = 2;
    A.push(o2);
    var o3 = slvObj('Woodpile', 14, 19, [['', 'A woodpile.']], slvJobCheck);
    o3.jobn = 3;
    A.push(o3);
    var g1 = slvNpc('Guard', 's_dyn_huM', 'Platemail', 2, 16, 19, 's', -1, [['norm', 'Eyes down.']]);
    g1.PlotConvChecks = slvGuardCheck;
    A.push(g1);
    var g2 = slvNpc('Dockhand Guard', 's_dyn_huM', 'LeatherArmour', 4, 11, 22, 's', -1, [['norm', 'Eyes down.']]);
    g2.PlotConvChecks = slvGuardCheck;
    A.push(g2);
    var gate = slvObj('Gate', 20, 10, [['', 'The gate is chained shut. Beyond it, only water.']]);
    A.push(gate);
    var boat = slvObj('Boat', 11, 23, [['', 'A boat.']], slvBoatCheck);
    A.push(boat);
  } else if (a == 'tr_Inn') {
    _root.areaname = 'Slaver\'s Cove - Barracks';
    A.push(slvDoor('Exit', 'tropicia', 19, 16, 2, 9));
    A.push(slvTrigger('SLV_WAKE', 2, 8, slvWake));
    var cot = slvObj(pv.SLV_MAT == true ? 'Bare floor' : 'Sleeping Mat', 7, 2, [['', '...']], slvCotCheck);
    A.push(cot);
    var mara = slvNpc('Mara', 's_dyn_huF', 'Tunic', 3, 3, 6, 's', -1, [['norm', '...']]);
    mara.PlotConvChecks = slvMaraCheck;
    A.push(mara);
    var c1 = slvNpc('Edda', 's_dyn_huF', 'HempenRobe', 6, 0, 7, 's', -1, [['sad', '...']]);
    c1.PlotConvChecks = slvCaptiveCheck;
    c1.hint = 'sad';
    c1.line = 'I stopped counting days. Don\'t talk to me about boats.';
    c1.free = 'You really mean it? ... Yes. Yes, I\'ll come.';
    A.push(c1);
    var c2 = slvNpc('Joss', 's_dyn_huM', 'Tunic', 5, 5, 6, 's', -1, [['sad', '...']]);
    c2.PlotConvChecks = slvCaptiveCheck;
    c2.hint = 'sad';
    c2.line = 'They sold my brother last month. I don\'t know where.';
    c2.free = 'Get me out and I\'ll find him. I swear it.';
    A.push(c2);
    var c3 = slvNpc('Tobin', 's_dyn_huM', 'Tunic', 1, 7, 1, 's', -1, [['sad', '...']]);
    c3.PlotConvChecks = slvCaptiveCheck;
    c3.hint = 'sad';
    c3.line = 'Old men don\'t fetch much. They\'ll probably work me until I drop.';
    c3.free = 'Too old to run, they say. Well, let\'s see how old I am.';
    A.push(c3);
  } else if (a == 'tr_townhall') {
    _root.areaname = 'Slaver\'s Cove - Hall';
    A.push(slvDoor('Exit', 'tropicia', 12, 11, 3, 9));
    var br = slvNpc('Overseer Brann', 's_dyn_huM', 'Platemail', 2, 3, 3, 's', -1, [['norm', '...']]);
    br.PlotConvChecks = slvBrannCheck;
    A.push(br);
    A.push(slvObj('Desk', 4, 4, [['', '...']], slvDeskCheck));
  } else if (a == 'tr_house2') {
    _root.areaname = 'Slaver\'s Cove - Storeroom';
    A.push(slvDoor('Exit', 'tropicia', 12, 18, 2, 6));
    A.push(slvObj('Chest', 2, 3, [['', '...']], slvChestCheck));
  } else if (a == 'tr_house1') {
    A.push(slvDoor('Exit', 'tropicia', 7, 16, 2, 6));
  }
}

function slvDrawParty(n, x, y) {
  var C = _root.CHT;
  if (n == true) slvSprites();
  return C.o_DrawParty.call(_root, n, x, y);
}

function slvHook() {
  var C = _root.CHT;
  if (_root.DrawParty != undefined && _root.DrawParty != slvDrawParty) {
    C.o_DrawParty = _root.DrawParty;
    _root.DrawParty = slvDrawParty;
  }
}

var slvTK = _root.createEmptyMovieClip('slvTick', 2099999998);
slvTK.onEnterFrame = slvHook;

function slvRescue() {
  var pv = _root.plotVars;
  if (pv.SLV_STORE != undefined && pv.SLV_GEAR != 1) slvGiveBack();
  slvGiveAllies();
  pv.SLV = 5;
  return true;
}

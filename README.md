# Deliverance Flash Game Reboot

Mods for the Flash RPG *Deliverance* (AS1/AS2 SWF, 390x270). Nothing here contains the game itself; you supply your own copy of the SWF.

## What is in here
- `src/cheat_panel.tpl.as` - in-game cheat/admin panel (open with ` or Insert). Tabs: Stats, Items, Spells, Forge, Party, World (warp, quests, chapter skip), Battle, Saves. `/*AREAS*/` is replaced with `data/areas.as.txt` at build time.
- `src/chapter_slavers_cove.as` - new chapter 6b "Slaver's Cove" (capture, forced labor, escape). Appended after the panel code.
- `tools/asc.py` - small ActionScript-1 to AVM1 bytecode compiler (only the subset these scripts use).
- `tools/swfparse.py`, `tools/patch.py` - unpack the SWF and insert the compiled script as one extra DoAction tag before the first ShowFrame.
- `tools/avmvm.py`, `tests/` - a test interpreter and click-through test suites. These run against a mock game, **not** a real Flash player.
- `data/areas.json`, `data/areas.as.txt` - teleport table built from the game's frame labels and door data.

## Status
Never run in a real Flash player or Ruffle. The scripts pass the mock-game tests only. Battle hooks, the cursor fix and the chapter's NPC injection rely on behavior inferred from decompiled code.

## Builds
`builds/` has ready-to-run patched SWFs (each is the original game plus the injected script):
- `Deliverance_cheat.swf` - cheat panel, normal speed (20 fps)
- `Deliverance_cheat_fast.swf` - cheat panel, 30 fps
- `Deliverance_chapter.swf` - cheat panel + Slaver's Cove chapter (start: set chapter 6, warp to `temp_house`)

Note: these contain the original game. The game is not mine; remove `builds/` if that is a problem for you.

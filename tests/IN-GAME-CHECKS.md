# In-game checks for the 1.1.13 features

The headless tests prove the logic and that the addon boots. These are the things only the live client can answer.
Run `/console scriptErrors 1` and `/console taintLog 1` first; check `Logs/taint.log` for KkthnxUI after.

## Quick `/dump` answers (settle several unknowns at once)
- `/run local a,b=UnitInRange("party1") print(issecretvalue(a),issecretvalue(b),a,b)` (in a party)
- `/dump LOOT_ROLL_NEED, LOOT_ROLL_GREED, LOOT_ROLL_PASSED, LOOT_ROLL_WON, LOOT_ROLL_ROLLED_NEED` (do these strings exist?)
- `/dump C_Spell.GetSpellName(25898), C_Spell.GetSpellName(25890), C_Spell.GetSpellName(25899)` (Greater Blessing IDs; the full unverified list is in the Reminders handoff)
- `/dump C_Map.GetMapLevels(C_Map.GetBestMapForUnit("player"))` (AFK zone-level fact)
- `/dump select(2, UnitCreatureType("target"))` on a totem (expect 11)

## Bags
- Search: `ilvl>=50`, `boe & ring`, `junk | quest`, `done`, `!quest`. Plain text still works.
- Spell targeting: hold a sharpening stone / Disenchant cursor at a merchant and click Sell twice. Nothing may be sold or targeted.
- Timed moves: Move 12+ matches into bank, mail and trade. Watch for "Interface action failed" (then it falls back to one item per click).
- Walk away / Escape mid-run at bank, mail, trade, merchant: no item may be used or equipped.
- Combine Stacks button and Stack on Open; not during trade/mail/AH.
- Quest sweep: with the quest log open on quest A, loot a quest item; A stays selected. Open Abandon on quest B, loot a quest item; popup still names B (click No).

## Nameplates (Range Fade defaults off)
- Turn Range Fade on, stand ~35 yd from a pack: plates fade; your target goes full at once (also a target picked behind the camera).
- Shaman totems: round badges, element-coloured rings. A plate reused after a totem dies gets its health bar back.
- Power bar on caster / warrior / beast plates.

## Reminders
- In a party: group buff icon shows "N of M lack it" (not "1 of 1"), click casts.
- Dungeon/raid: Well Fed icon; flask icon only when that option is on.
- Keep in Combat on: row stays and clicks work in a fight; no "Interface action failed".

## Loot rolls (group)
- Counts on buttons, names + rolls in the hover tooltip, winner on the bar, bar clears ~5 s after.
- Repeat during a boss fight (chat lines may be secret there).

## Move Blizzard Windows
- Drag talents, character, collections; Ctrl+wheel resizes; plain wheel still zooms the camera over them.
- Calendar and merchant wheel paging still work and do not resize.
- In combat: open/close spellbook, talents, character by keybind; Escape. Then check taint.log.
- A dragged window goes back to Blizzard's spot when another panel opens or closes (no position is kept).

## Chat
- Stranger whispers `cheap gold www.goldshop.com`: hidden. Friend / guild / group sending the same: shown.
- Add a blocked word; a stranger saying it in /say is hidden.
- `/w Firstname Surname hi` works; note what `/w Firstname hi` does (Forever names are two words).

## Tooltip
- Hover a +crit item with Shift for compare tooltips: Equip line shortened in all three; money line aligned.

## Death log
- Die in the open world: `/kkdeath`, `/kk deaths`, and the button while dead.
- Die in an instance fight: does the "some details were hidden" note appear, and clear after combat?
- Get a party invite while a ghost: the button stays put.

## AFK screen
- `/kk afktest`: facts rotate every 18 s, click the card for the next one.
- Press Right (bound to turn): the screen closes. D-pad right if unbound: next fact.
- Real `/afk` while levelling: "Rested Gained" row; receive mail: a message line.

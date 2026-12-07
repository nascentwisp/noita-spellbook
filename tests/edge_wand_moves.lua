-- One of the spellbook's cards moved into an empty wand slot without the press on it being seen
-- (the mouse reached it in the same frame, or a gamepad): one copy goes into the wand. Only a wand
-- spell arriving in the card's slot at the same time makes it a swap (the spellbook's card is then
-- taken back out: wand_to_spellbook.lua).
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
effects.EDIT_WANDS_EVERYWHERE = 1
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
SB.add("SPLITTER", -1, 3)
inventory_open = true; step(3)

-- one of the spellbook's cards moved into an empty wand slot, the press on it not seen
click = { match = "Projectiles" }; step(3)
local sp = group("SPLITTER", -1)
local card; for _, c in pairs(row()) do if c.id == "SPLITTER" then card = c.e end end
hover_none(); step(); mouse_down = true; step()
set_parent(card, WAND); set_slot(card, 1); mouse_down = false; step(4)
check(wand_cards()[1] and wand_cards()[1].id == "SPLITTER" and sp.count == 2 and where("SPLITTER").total == 3,
  "a card moved into an empty wand slot, its press not seen: one copy in the wand, 2 left")

-- the same with no mouse button at all (a gamepad)
for _, c in pairs(row()) do if c.id == "SPLITTER" then card = c.e end end
set_parent(card, WAND); set_slot(card, 2); step(4)
check(wand_cards()[2] and wand_cards()[2].id == "SPLITTER" and sp.count == 1 and where("SPLITTER").total == 3,
  "moved with no mouse button (a gamepad): one more in the wand, 1 left")

-- a card that left the inventory (thrown) with no press seen, while a wand spell arrives in its
-- slot: not a swap, since the card isn't in a wand. It stays on the ground, counted once.
local slot
for s, c in pairs(row()) do if c.id == "SPLITTER" then card, slot = c.e, s end end
local bomb = in_wand("BOMB", -1, 5)
set_parent(card, nil); set_parent(bomb, INV_FULL); set_slot(bomb, slot); step(6)
check(not ents[card].dead and where("SPLITTER").ground == 1 and not group("SPLITTER", -1) and where("SPLITTER").total == 3,
  "thrown as a wand spell lands in its slot: the thrown card is left on the ground")
check(group("BOMB", -1) and group("BOMB", -1).count == 1 and where("BOMB").total == 1, "and the wand spell is stored")
print("\nall checks passed")

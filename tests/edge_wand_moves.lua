-- One of the spellbook's cards moved into an empty wand slot without the press on it being seen
-- (the mouse reached it in the same frame, or a gamepad): one copy goes into the wand. Only a wand
-- spell arriving in the card's slot at the same time makes it a swap (the spellbook's card is then
-- taken back out: wand_to_spellbook.lua).
dofile("tests/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "AbilityComponent", { ["gun_config.deck_capacity"] = 10 })
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
effects.EDIT_WANDS_EVERYWHERE = 1
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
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
print("\nall checks passed")

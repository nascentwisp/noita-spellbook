-- Left Shift + click on a spell in a wand stores it, as a double-click does. The game moves a
-- Shift-clicked wand spell into an empty slot of the row (then it is stored like any card put in
-- the row); on a full page there is none, and the game does nothing (seen in play), so the
-- spellbook stores it itself. (The stand-in game never moves it, as on a full page.)
dofile("tests/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "AbilityComponent", { ["gun_config.deck_capacity"] = 10 })
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
effects.EDIT_WANDS_EVERYWHERE = 1
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
local KEY_LSHIFT, KEY_RSHIFT = 225, 229
local function over_wand_slot(slot) hover_none(); mouse_at_ui(26 + (slot - 1) * 20 + 9, 81 + 9) end
local function shift_click()
  keys_down[KEY_LSHIFT] = true
  mouse_down = true; step(); mouse_down = false; step(4)
  keys_down[KEY_LSHIFT] = nil
end
step()
SB.add("SPLITTER", -1, 1)
inventory_open = true; step(3)

local w = in_wand("DAMAGE", -1, 2); step()
over_wand_slot(3); step(); shift_click()
check(ents[w].dead and group("DAMAGE", -1) and where("DAMAGE").total == 1, "Shift-clicked: stored, gone from the wand")
check(SB.selected == "2:1" and SB.shown == "2:1", "and its page, Modifiers 1, selected and shown")

-- a click without Shift: nothing
local w2 = in_wand("LIGHT_BULLET", -1, 4); step(40)
over_wand_slot(5); step(); mouse_down = true; step(); mouse_down = false; step(4)
check(EntityGetParent(w2) == WAND and not group("LIGHT_BULLET", -1), "a click without Shift: stays in the wand")

-- a slot takes presses from 2 left of its box, for 20 pixels (seen in play: a press at x 24 picked
-- up the first slot's spell); the fifth slot's box starts at 106
check(SB.wand_card_at(PLAYER, 104, 90) and SB.wand_card_at(PLAYER, 104, 90).entity == w2 and SB.wand_card_at(PLAYER, 123, 90).entity == w2,
  "the spell in the fifth slot is found from x 104 to 123")
check(not SB.wand_card_at(PLAYER, 103, 90) and not SB.wand_card_at(PLAYER, 124, 90) and not SB.wand_card_at(PLAYER, 23, 90), "not at 103 or 124, nor left of the first slot at 23")

-- Right Shift: nothing (the game's shortcut is Left Shift)
step(40)
keys_down[KEY_RSHIFT] = true
mouse_down = true; step(); mouse_down = false; step(4)
keys_down[KEY_RSHIFT] = nil
check(EntityGetParent(w2) == WAND and not group("LIGHT_BULLET", -1), "Right Shift + click: stays in the wand")

-- Shift held while dragging the spell away: a drag, not a Shift-click
step(40)
keys_down[KEY_LSHIFT] = true
mouse_down = true; step(); mouse_at_ui(200, 200); step(); mouse_down = false; step(4)
keys_down[KEY_LSHIFT] = nil
check(EntityGetParent(w2) == WAND and not group("LIGHT_BULLET", -1), "Shift + drag: not stored")

-- the game moved it into the row itself (a free slot on the page): stored once, not twice
over_wand_slot(5); step(40)
keys_down[KEY_LSHIFT] = true
mouse_down = true; step()
set_parent(w2, INV_FULL); set_slot(w2, 10)
mouse_down = false; step(4)
keys_down[KEY_LSHIFT] = nil
check(ents[w2].dead and group("LIGHT_BULLET", -1).count == 1 and where("LIGHT_BULLET").total == 1, "moved into the row by the game: stored once")

-- where wands can't be edited: a message, and the spell stays
local w3 = in_wand("ACID_TRAIL", -1, 5); step(40)
effects.EDIT_WANDS_EVERYWHERE = nil; step(40)
over_wand_slot(6); step(); shift_click()
check(EntityGetParent(w3) == WAND and printed[#printed]:find("only be edited in a Holy Mountain"), "outside a Holy Mountain: stays, with a message")
print("\nall checks passed")

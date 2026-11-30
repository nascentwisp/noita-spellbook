-- Left Shift + click on a wand spell while the page shown fills the row. The game moves a
-- Shift-clicked wand spell into an empty slot of the row and does nothing when there is none (seen
-- in play), so while Left Shift is held on a full page the spellbook takes the last card out of its
-- slot and draws it there instead: the game then moves the spell itself, from any wand (here one
-- with more than 26 slots, where the spellbook can't tell which spell is under the mouse).
EXTRA_ACTIONS = {}
for i = 1, 14 do EXTRA_ACTIONS[i] = { id = "P" .. i, name = "p" .. i, description = "", sprite = "p" .. i .. ".png", type = 0 } end
dofile("tests/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "AbilityComponent", { ["gun_config.deck_capacity"] = 10 })
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
effects.EDIT_WANDS_EVERYWHERE = 1
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
print = function() end
local W = SB.widgets
local KEY_LSHIFT = 225
local function filled() local n = 0 for _ in pairs(row()) do n = n + 1 end return n end
local function drawn_in(slot)
  local x, y = W.slot_pos(SB.row_snapshot(PLAYER), slot)
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[6] == W.ID.FREE_ICON and w[3] == x + 1 and w[4] == y + 1 then return w end
  end
end
step()
-- 16 projectiles: Projectiles 0 fills the row; the last, P14, has 3 copies
SB.add("LIGHT_BULLET", -1, 1); SB.add("BOMB", 3, 1)
for i = 1, 14 do SB.add("P" .. i, -1, i == 14 and 3 or 1) end
inventory_open = true; step(3)
check(filled() == 16 and row()[16].id == "P14", "a full page: 16 cards, P14 last")

-- a wand with more than 26 slots: the spellbook can't find the spell under the mouse
comps[EntityGetFirstComponentIncludingDisabled(WAND, "AbilityComponent")].f["gun_config.deck_capacity"] = 27
local w = in_wand("DAMAGE", -1, 2)
hover_none(); mouse_at_ui(26 + 2 * 20 + 9, 81 + 9); step(2)
check(SB.wand_card_at(PLAYER, 75, 90) == nil, "the wand has 27 slots: no spell found under the mouse")

-- Left Shift held: the last slot is freed, its card drawn there, its copies still counted
keys_down[KEY_LSHIFT] = true; step(3)
check(filled() == 15 and not row()[16] and SB.free_slot == 16, "Left Shift held: slot 16 is free")
local icon = drawn_in(16)
check(icon and icon[2] == "p14.png" and find_count("^3$"), "its card is drawn there, with its count")
check(group("P14", -1).count == 3 and where("P14").total == 3, "and its 3 copies are still counted")
step(5)
check(filled() == 15, "it stays free while Shift is held")

-- the game moves the Shift-clicked spell into the free slot: stored, once
mouse_down = true; step()
set_parent(w, INV_FULL); set_slot(w, 16)
mouse_down = false; step(4)
check(ents[w].dead and group("DAMAGE", -1).count == 1 and where("DAMAGE").total == 1, "the game moved the wand spell there: stored once")
check(SB.shown == "2:1" and SB.free_slot == nil, "its page, Projectile modifiers 0, is shown (not full: no slot freed)")

-- back on the full page with Shift still held: freed again; a second spell stored the same way
-- stays on the page with "Keep the currently selected page"
settings["spellbook.on_store"] = "keep"
SB.switch_page(PLAYER, "0:1"); step(4)
check(SB.shown == "0:1" and filled() == 15 and SB.free_slot == 16, "the full page again, Shift still held: slot 16 free again")
local w2 = in_wand("DAMAGE", -1, 3); step()
mouse_down = true; step()
set_parent(w2, INV_FULL); set_slot(w2, 16)
mouse_down = false; step(4)
check(ents[w2].dead and group("DAMAGE", -1).count == 2 and SB.shown == "0:1", "a second one: stored, the page stays")
check(filled() == 15 and SB.free_slot == 16 and drawn_in(16), "and slot 16 is free again for the next")

-- the mouse over the row: the real card is back (a Shift-click on it must find it)
local x16, y16 = W.slot_pos(SB.row_snapshot(PLAYER), 16)
mouse_at_ui(x16 + 9, y16 + 9); step(3)
check(filled() == 16 and row()[16].id == "P14" and SB.free_slot == nil and not drawn_in(16), "the mouse over the row: the card is back in its slot")
mouse_at_ui(75, 90); step(3)
check(filled() == 15, "off the row: free again")

-- not changed while a mouse button is held
keys_down[KEY_LSHIFT] = nil
mouse_down = true; step(3)
check(filled() == 15 and drawn_in(16), "Shift let go with a button held: nothing changes yet, the card still drawn")
mouse_down = false; step(3)
check(filled() == 16 and row()[16].id == "P14" and SB.free_slot == nil, "the button let go: the card is back")
check(group("P14", -1).count == 3 and where("P14").total == 3, "its copies counted once throughout")

-- while the search box has the keyboard, Shift types capitals: no slot freed
SB.ui.search_focus = true
keys_down[KEY_LSHIFT] = true; step(3)
check(filled() == 16, "typing in the search box with Shift: the row stays")
SB.ui.search_focus = false; step(3)
check(filled() == 15, "(and freed once the box gives the keyboard back)")

-- the inventory closed with Shift held: the row is emptied as usual; opened again: 16 cards, then 15
inventory_open = false; step(2)
check(filled() == 0 and SB.free_slot == nil, "the inventory closed: the row empty")
keys_down[KEY_LSHIFT] = nil
inventory_open = true; step(3)
check(filled() == 16 and where("P14").total == 3 and where("DAMAGE").total == 2, "opened again: the full page, every copy counted once")

-- a page with an empty slot: nothing is freed
SB.switch_page(PLAYER, "2:1"); step(4)
keys_down[KEY_LSHIFT] = true; step(3)
check(filled() == 1 and SB.free_slot == nil, "a page with empty slots: Shift frees nothing")
io.write("\nall checks passed\n")

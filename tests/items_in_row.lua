-- Items the game keeps in the spell row (the Sampo: an item with no spell, preferred_inventory
-- FULL) stay where they are, and every page leaves their slot free, so no card is put under one.
-- The player can drag one to another slot (the end of the row) and the pages follow. The open
-- slot (the row's last slot, left empty on every page so the game always has somewhere to put a
-- spell) is the last slot no item is in.
EXTRA_ACTIONS = {}
for i = 1, 14 do EXTRA_ACTIONS[i] = { id = "P" .. i, name = "$action_p" .. i, description = "", sprite = "p" .. i .. ".png", type = 0 } end
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
local ids = { "LIGHT_BULLET", "BOMB", "SPLITTER", "ACID_TRAIL" }
for i = 1, 14 do ids[#ids + 1] = "P" .. i end
for _, id in ipairs(ids) do SB.add(id, -1, 1) end   -- 18 projectiles: 15 on page 1, 3 on page 2
local function all_counted()
  for _, id in ipairs(ids) do if where(id).total ~= 1 then return false, id end end
  return true
end
local function row_count() local n = 0 for _ in pairs(row()) do n = n + 1 end return n end

inventory_open = true; step(3)
check(row_count() == 15 and row()[16] == nil and SB.open_slot == 16 and page_str("0:2") == "P12#-1 P13#-1 P14#-1",
  "no item: 15 spells on page 1, slot 16 left open, 3 on page 2")
inventory_open = false; step(3)

-- the Sampo picked up (with the inventory closed the row is empty: the game puts it in slot 1)
local sampo = new_entity("sampo", INV_FULL)
add_comp(sampo, "ItemComponent", { uses_remaining = -1, inventory_slot = { 0, 0 } })
step(2)
inventory_open = true; step(4)
local r = row()
check(r[1] == nil and r[2] and r[2].id == "LIGHT_BULLET" and r[16] == nil and row_count() == 14, "the Sampo in slot 1: no card under it, the spells from slot 2, slot 16 still open: " .. row_str())
check(page_str("0:1"):sub(1, 2) == "# " and page_str("0:2") == "# P11#-1 P12#-1 P13#-1 P14#-1", "page 1 leaves slot 1 free; page 2 too (its first slot), then its 4 spells: " .. page_str("0:2"))
check(#SB.page("0:2").entries == 5, "page 2: the free slot and 4 spells")
check(all_counted(), "every copy counted once")

-- the player drags the Sampo to the last slot (the open one, empty): the open slot is then 15
set_slot(sampo, 16); step(5)
r = row()
check(r[16] == nil and r[15] == nil and SB.open_slot == 15 and r[1] and r[1].id == "LIGHT_BULLET" and r[14] and r[14].id == "P10" and row_count() == 14,
  "the Sampo dragged to slot 16: the spells in slots 1 to 14, slot 15 left open: " .. row_str())
check(page_str("0:2") == "P11#-1 P12#-1 P13#-1 P14#-1", "page 2: the 4 left, from slot 1: " .. page_str("0:2"))
check(all_counted(), "every copy still counted once")

-- the inventory closed and opened again: it is still kept free
inventory_open = false; step(3); inventory_open = true; step(4)
check(row()[16] == nil and row()[15] == nil and row_count() == 14, "after closing and opening the inventory, slots 15 and 16 are still free")

-- the Sampo dragged one slot left, to 15, and back onto the bookmark in 16 (seen in play: the
-- bookmark stayed under the Sampo, as the same two slots were kept free before and after)
set_slot(sampo, 15); step(5)
check(SB.open_slot == 16 and row()[15] == nil and row()[16] == nil and row_count() == 14, "the Sampo in slot 15: the open slot is 16 again")
set_slot(sampo, 16); step(5)
check(SB.open_slot == 15 and row()[15] == nil and row()[16] == nil and row_count() == 14, "the Sampo dragged onto the bookmark in 16: the open slot is 15")
check(all_counted(), "every copy counted once")

-- unowned spells shown: nothing drawn in the Sampo's slot either
settings["spellbook.show_unowned"] = true; step(4)
local drawn, bookmark = false, nil
for _, w in ipairs(gui_log) do
  if w[1] == "image" and w[2] == "mods/spellbook/files/gfx/bookmark_icon.png" then bookmark = w
  elseif w[1] == "image" and (w[3] == 191 + 15 * 20 + 1 or w[3] == 191 + 14 * 20 + 1) and w[4] == 22 then drawn = true end
end
check(not drawn and page_str(SB.shown):match("# #$"), "unowned shown: no faded spell drawn in its slot, or in the open slot")
check(bookmark and bookmark[3] == 191 + 14 * 20 + 1.5 and bookmark[4] == 21, "the bookmark is in the open slot, 15, beside the Sampo")
settings["spellbook.show_unowned"] = false; step(4)

-- the Sampo taken out of the row (thrown): the slot is used again
set_parent(sampo, nil); step(5)
check(row_count() == 15 and SB.open_slot == 16 and page_str("0:2") == "P12#-1 P13#-1 P14#-1", "the Sampo gone: 15 spells again, slot 16 open: " .. row_str())
check(all_counted(), "every copy counted once")

-- the slots kept free, worked out from a row with more items than the game has been seen to
-- put there: with one slot left it is for spells and none is kept open; with an item in every
-- slot nothing is kept free (a page with no slot at all would lose its spells)
local function row_with(n)
  local items = {}
  for s = 1, n do items[s] = { entity = 9000 + s, slot = s } end
  return { items = items, cards = {}, cap = 16 }
end
SB.set_reserved(row_with(15))
check(SB.open_slot == nil and SB.reserved[15] and not SB.reserved[16], "15 items: slot 16 is for spells, and no slot is kept open")
SB.set_reserved(row_with(16))
check(SB.open_slot == 16 and SB.reserved[16] and not SB.reserved[1] and not SB.reserved[15], "16 items: as with none, only the open slot 16 is kept free")
print("\nall checks passed")

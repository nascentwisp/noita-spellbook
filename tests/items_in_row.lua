-- Items the game keeps in the spell row (the Sampo: an item with no spell, preferred_inventory
-- FULL) stay where they are, and every page leaves their slot free, so no card is put under one.
-- The player can drag one to another slot (the end of the row) and the pages follow.
EXTRA_ACTIONS = {}
for i = 1, 14 do EXTRA_ACTIONS[i] = { id = "P" .. i, name = "$action_p" .. i, description = "", sprite = "p" .. i .. ".png", type = 0 } end
dofile("tests/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
step()
local ids = { "LIGHT_BULLET", "BOMB", "SPLITTER", "ACID_TRAIL" }
for i = 1, 14 do ids[#ids + 1] = "P" .. i end
for _, id in ipairs(ids) do SB.add(id, -1, 1) end   -- 18 projectiles: 16 on page 1, 2 on page 2
local function all_counted()
  for _, id in ipairs(ids) do if where(id).total ~= 1 then return false, id end end
  return true
end
local function row_count() local n = 0 for _ in pairs(row()) do n = n + 1 end return n end

inventory_open = true; step(3)
check(row_count() == 16 and page_str("0:2") == "P13#-1 P14#-1", "no item: 16 spells on page 1, 2 on page 2")
inventory_open = false; step(3)

-- the Sampo picked up (with the inventory closed the row is empty: the game puts it in slot 1)
local sampo = new_entity("sampo", INV_FULL)
add_comp(sampo, "ItemComponent", { uses_remaining = -1, inventory_slot = { 0, 0 } })
step(2)
inventory_open = true; step(4)
local r = row()
check(r[1] == nil and r[2] and r[2].id == "LIGHT_BULLET" and row_count() == 15, "the Sampo in slot 1: no card under it, the spells from slot 2: " .. row_str())
check(page_str("0:1"):sub(1, 2) == "# " and page_str("0:2") == "# P12#-1 P13#-1 P14#-1", "page 1 leaves slot 1 free; page 2 too (its first slot), then its 3 spells: " .. page_str("0:2"))
check(#SB.page("0:2").entries == 4, "page 2: the free slot and 3 spells")
check(all_counted(), "every copy counted once")

-- the player drags the Sampo onto the last slot: the game swaps it with the card there
local last = r[16].e
set_slot(sampo, 16); set_slot(last, 1); step(5)
r = row()
check(r[16] == nil and r[1] and r[1].id == "LIGHT_BULLET" and r[15] and r[15].id == "P11" and row_count() == 15,
  "the Sampo dragged to slot 16: the spells in slots 1 to 15, none under it: " .. row_str())
check(page_str("0:2") == "P12#-1 P13#-1 P14#-1", "page 2: the 3 left, from slot 1: " .. page_str("0:2"))
check(all_counted(), "every copy still counted once")

-- the inventory closed and opened again: it is still kept free
inventory_open = false; step(3); inventory_open = true; step(4)
check(row()[16] == nil and row_count() == 15, "after closing and opening the inventory, slot 16 is still free")

-- unowned spells shown: nothing drawn in the Sampo's slot either
settings["spellbook.hide_unowned"] = false; step(4)
local drawn = false
for _, w in ipairs(gui_log) do if w[1] == "image" and w[3] == 191 + 15 * 20 + 1 and w[4] == 22 then drawn = true end end
check(not drawn and page_str(SB.shown):match("#$"), "unowned shown: no faded spell drawn in its slot")
settings["spellbook.hide_unowned"] = true; step(4)

-- the Sampo taken out of the row (thrown): the slot is used again
set_parent(sampo, nil); step(5)
check(row_count() == 16 and page_str("0:2") == "P13#-1 P14#-1", "the Sampo gone: 16 spells again: " .. row_str())
check(all_counted(), "every copy counted once")
print("\nall checks passed")

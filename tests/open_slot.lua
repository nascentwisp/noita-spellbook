-- The open slot: the row's last slot is left empty on every page (a page holds 15 spells), so the
-- game always has somewhere to put a spell: one double-clicked or Shift-clicked in a wand (with no
-- empty slot the game does nothing, seen in play). The player can't pick a spell up with the
-- inventory open, but a script or another mod can put one in the inventory then. Whatever arrives
-- there is stored, so the slot is empty again a moment later. The spellbook never puts a card
-- there; it draws a faint red bookmark in it, whose tooltip says why (in the author's words).
EXTRA_ACTIONS = {}
for i = 1, 14 do EXTRA_ACTIONS[i] = { id = "P" .. i, name = "p" .. i, description = "", sprite = "p" .. i .. ".png", type = 0 } end
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
effects.EDIT_WANDS_EVERYWHERE = 1
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
local W = SB.widgets
local function ok(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local function filled() local n = 0 for _ in pairs(row()) do n = n + 1 end return n end
local BOOKMARK = "mods/spellbook/files/gfx/bookmark_icon.png"
-- what is drawn in a slot (images and text, apart from the transparent areas over cards)
local function drawn_in(slot)
  local x = W.slot_pos(SB.row_snapshot(PLAYER), slot)
  local list = {}
  for _, w in ipairs(gui_log) do
    if (w[1] == "image" or w[1] == "text") and w[3] >= x - 1 and w[3] < x + 19 and w[4] >= 20 and w[4] < 40 and w[2] ~= HB then list[#list + 1] = w end
  end
  return list
end
-- only the bookmark, faint: its picture 1.5 right of the slot box's corner and level with its top,
-- which puts the bookmark's body (9 x 12 of the picture's 16 x 16) in the middle of the box
local function only_bookmark(slot)
  local list, x, y = drawn_in(slot), W.slot_pos(SB.row_snapshot(PLAYER), slot)
  return #list == 1 and list[1][2] == BOOKMARK and list[1][3] == x + 1.5 and list[1][4] == y and list[1][5] == 0.55
end
step()
-- 16 projectiles: 15 on Projectiles 0, the 16th on Projectiles 1
SB.add("LIGHT_BULLET", -1, 1); SB.add("BOMB", 3, 1)
for i = 1, 14 do SB.add("P" .. i, -1, 1) end
inventory_open = true; step(3)
ok(filled() == 15 and row()[15].id == "P13" and not row()[16] and SB.open_slot == 16, "a page holds 15 spells: slot 16 is left open")
ok(page_str("0:2") == "P14#-1" and only_bookmark(16), "the 16th spell is on the next page; in the open slot only a faint bookmark is drawn, its body in the middle of the slot")
ok(find_tip("SPELLBOOK BOOKMARK", "^This bookmark stops the SPELLS inventory from filling up completely\nThe game can't move a spell into a full inventory,\neven one organised by a magical spellbook$"),
  "its tooltip: SPELLBOOK BOOKMARK, and the three lines saying why the slot is kept empty")

-- Left Shift held: nothing changes (the real cards stay, so they keep moving as the game moves them)
local last = row()[15].e
keys_down[225] = true; step(5)
ok(filled() == 15 and row()[15].e == last and not row()[16], "Left Shift held: the row is as it was, every card the same card")

-- the game moves a Shift-clicked wand spell into the open slot: stored, and the slot is open again
local w = in_wand("DAMAGE", -1, 2); step()
mouse_down = true; step()
set_parent(w, INV_FULL); set_slot(w, 16); step()
ok(#drawn_in(16) == 0, "while the spell is in the open slot, no bookmark is drawn over it")
mouse_down = false; step(4)
keys_down[225] = nil
ok(ents[w].dead and group("DAMAGE", -1).count == 1 and where("DAMAGE").total == 1, "a wand spell the game moved into the open slot: stored once")
ok(SB.shown == "2:1" and filled() == 1 and not row()[16] and only_bookmark(16), "its page is shown, with its own open slot and the bookmark in it")

-- with "Keep the currently selected page" the full page stays, the slot open for the next one
settings["spellbook.on_store"] = "keep"
SB.switch_page(PLAYER, "0:1"); step(4)
local w2 = in_wand("DAMAGE", -1, 3); step()
mouse_down = true; step()
set_parent(w2, INV_FULL); set_slot(w2, 16)
mouse_down = false; step(4)
ok(ents[w2].dead and group("DAMAGE", -1).count == 2 and SB.shown == "0:1" and filled() == 15 and not row()[16], "a second one, the page kept: stored, 15 cards, slot 16 open again")

-- a spell a script or another mod puts in the inventory while it is open (the game doesn't let
-- the player pick one up then): the game puts it in the first empty slot, the open one
local picked = world_pickup("ACID_TRAIL", -1)
ok(card_info(picked) == "ACID_TRAIL" and select(3, card_info(picked)) == 15, "a spell added with the inventory open lands in slot 16")
step(4)
ok(ents[picked].dead and group("ACID_TRAIL", -1).count == 1 and not row()[16], "and is stored; the slot is open again")

-- every copy counted once
local all = true
for i = 1, 14 do if where("P" .. i).total ~= 1 then all = false end end
ok(all and where("LIGHT_BULLET").total == 1 and where("BOMB").total == 1, "every copy counted once")
io.write("\nall checks passed\n")

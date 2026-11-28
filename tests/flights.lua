-- A spell the spellbook stores itself (a double-clicked or Shift-clicked wand spell on a full
-- page, which the game leaves in the wand) plays the game's sound for moving a spell, and is drawn
-- flying from its wand slot to where it went: its slot in the row if the page shown holds it,
-- otherwise its page's button in the panel, which then blinks. With "Keep the currently selected
-- page", a spell the game put in the row that belongs to another page flies from that slot.
dofile("tests/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "AbilityComponent", { ["gun_config.deck_capacity"] = 10 })
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
effects.EDIT_WANDS_EVERYWHERE = 1
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
local W = SB.widgets
local KEY_LSHIFT = 225
local function over_wand_slot(slot) hover_none(); mouse_at_ui(26 + (slot - 1) * 20 + 9, 81 + 9) end
local function wand_centre(slot) return 26 + (slot - 1) * 20 + 9, 81 + 9 end
local function slot_centre(slot) local x, y = W.slot_pos(SB.row_snapshot(PLAYER), slot); return x + 9, y + 9 end
-- the centre of a line's card in the panel (from the transparent button over it, 1 in from the card)
local function line_card(type)
  for _, w in ipairs(gui_log) do
    if w[1] == "imagebutton" and w[5] == W.ID.ROW_BUTTON + type then return w[3] + 9, w[4] + 9 end
  end
end
local function near(x, y, tx, ty, d) return math.abs(x - tx) <= (d or 1) and math.abs(y - ty) <= (d or 1) end

-- the flying card's icon drawn this frame (its centre), or nil
local function flight(sprite)
  for _, w in ipairs(gui_log) do
    if w[1] == "image" and w[6] and w[6] >= W.ID.FLIGHT and w[6] < W.ID.FLIGHT + 100 and w[2] == sprite then
      return w[3] + 8 * w.sx, w[4] + 8 * w.sx, w.sx
    end
  end
end
-- steps until the flight of sprite ends; returns its centres, one a frame
local function follow(sprite)
  local path = {}
  for _ = 1, 30 do
    local x, y, s = flight(sprite)
    if not x and #path > 0 then break end
    if x then path[#path + 1] = { x, y, s } end
    step()
  end
  return path
end
local function heads_to(path, tx, ty)
  local last = path[#path]
  local d0 = math.abs(path[1][1] - tx) + math.abs(path[1][2] - ty)
  local d1 = math.abs(last[1] - tx) + math.abs(last[2] - ty)
  return #path >= 3 and d1 < d0 and d1 <= 6
end

step()
SB.add("SPLITTER", -1, 1)
inventory_open = true; step(3)

-- Shift-click on a full page (the game leaves it in the wand): the sound, and the card flies from
-- its wand slot to its slot in the row (its page, Modifiers 1, shown)
local w = in_wand("DAMAGE", -1, 2); step()
over_wand_slot(3); step()
keys_down[KEY_LSHIFT] = true
mouse_down = true; step(); mouse_down = false
keys_down[KEY_LSHIFT] = nil
local path = follow("dmg.png")
check(ents[w].dead and group("DAMAGE", -1), "Shift-clicked: stored")
check(#sounds == 1 and sounds[1][1] == "data/audio/Desktop/ui.bank" and sounds[1][2] == "ui/item_move_success", "the game's sound for moving a spell")
local wx, wy = wand_centre(3)
check(#path > 0 and near(path[1][1], path[1][2], wx, wy, 25), "the flight starts at its wand slot: " .. (path[1] and (path[1][1] .. "," .. path[1][2]) or "none"))
local sx, sy = slot_centre(1)
check(SB.shown == "2:1" and heads_to(path, sx, sy) and path[#path][3] == 1, "and ends at its slot in the row, full size")
check(not flight("dmg.png") and #SB.flights == 0, "then it is gone")

-- "Keep the currently selected page": a double-clicked spell of another page flies to its page's
-- card in the panel (Utility, a line with one page), which then blinks
settings["spellbook.on_store"] = "keep"
click = { match = "Projectiles" }; step(3)
check(SB.selected == "0:1", "Projectiles 1 selected")
local t = in_wand("TELEPORT_PROJECTILE", -1, 4); step(40)
over_wand_slot(5); step()
mouse_down = true; step(); mouse_down = false; step(3)
mouse_down = true; step(); mouse_down = false
path = follow("tp.png")
check(ents[t].dead and group("TELEPORT_PROJECTILE", -1) and SB.shown == "0:1", "double-clicked: stored, Projectiles 1 still shown")
check(#sounds == 2, "the sound again")
local cx, cy = line_card(6)
check(cx and heads_to(path, cx, cy), "the flight ends at the Utility line's card in the panel")
local name = SB.TYPE_NAMES[6]
local lit, dark = 0, 0
for _ = 1, 40 do
  local b = find("button", name)
  if b and b.color and b.color[1] == W.VIEW[1] and b.color[3] == W.VIEW[3] then lit = lit + 1 else dark = dark + 1 end
  step()
end
check(lit >= 12 and lit <= 24 and dark > 0, "the Utility line's name blinks (lit " .. lit .. " of 40 frames)")
local b = find("button", name)
check(b and b.color and b.color[1] == W.DIM[1], "and is dark grey again after")

-- a wand spell of another page dropped into the row (the game moves it): it flies from that slot
-- to its page's card; no sound (the game played its own)
local d = in_wand("DAMAGE", -1, 6)
hover_none(); step(); mouse_down = true; step()
set_parent(d, INV_FULL); set_slot(d, 5); mouse_down = false
path = follow("dmg.png")
local x5, y5 = slot_centre(5)
local mx, my = line_card(2)
check(group("DAMAGE", -1).count == 2 and SB.shown == "0:1", "dropped into the row: stored, Projectiles 1 still shown")
check(#path > 0 and near(path[1][1], path[1][2], x5, y5, 25) and mx and heads_to(path, mx, my),
  "it flies from its slot to the Projectile modifiers line's card")
check(#sounds == 2, "no sound of the spellbook's own")

-- a spell of the page shown dropped into the row: no flight
local lb = in_wand("LIGHT_BULLET", -1, 7)
hover_none(); step(); mouse_down = true; step()
set_parent(lb, INV_FULL); set_slot(lb, 6); mouse_down = false
check(#follow("lb.png") == 0 and group("LIGHT_BULLET", -1), "a spell of the page shown: stored, no flight")

-- "Switch to that spell's page": a dropped spell needs no flight (its page is shown)
settings["spellbook.on_store"] = "switch"
local d2 = in_wand("DAMAGE", -1, 8)
hover_none(); step(); mouse_down = true; step()
set_parent(d2, INV_FULL); set_slot(d2, 5); mouse_down = false
check(#follow("dmg.png") == 0 and SB.shown == "2:1", "Switch: dropped into the row, its page shown, no flight")

-- the inventory closed mid-flight: the flight ends
settings["spellbook.on_store"] = "keep"
click = { match = "Projectiles" }; step(3)
local t2 = in_wand("TELEPORT_PROJECTILE", -1, 4); step(40)
over_wand_slot(5); step()
keys_down[KEY_LSHIFT] = true
mouse_down = true; step(); mouse_down = false; step(3)
keys_down[KEY_LSHIFT] = nil
check(#SB.flights == 1, "a flight under way")
inventory_open = false; step()
check(#SB.flights == 0, "the inventory closed: no flights left")
print("\nall checks passed")

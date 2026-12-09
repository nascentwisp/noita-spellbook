-- With "Keep the currently selected page", a spell the game put in the row (a wand spell
-- double-clicked or Shift-clicked, which goes to the open slot; one dropped there; a pickup) that
-- belongs to another page is drawn flying from that slot to its page's button in the panel, which
-- then blinks.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
effects.EDIT_WANDS_EVERYWHERE = 1
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local W = SB.widgets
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

-- "Keep the currently selected page": a wand spell of another page that the game moves into the
-- open slot (double-clicked or Shift-clicked) flies from there to its page's card in the panel
-- (Utility, a line with one page), which then blinks
settings["spellbook.on_store"] = "keep"
check(SB.selected == "0:1", "Projectiles 1 selected")
local t = in_wand("TELEPORT_PROJECTILE", -1, 4); step(40)
hover_none(); step(); mouse_down = true; step()
set_parent(t, INV_FULL); set_slot(t, 16); mouse_down = false
local path = follow("tp.png")
check(ents[t].dead and group("TELEPORT_PROJECTILE", -1) and SB.shown == "0:1" and not row()[16],
  "moved into the open slot by the game: stored, Projectiles 1 still shown, the slot open again")
local ox, oy = slot_centre(16)
check(#path > 0 and near(path[1][1], path[1][2], ox, oy, 25), "the flight starts at the open slot: " .. (path[1] and (path[1][1] .. "," .. path[1][2]) or "none"))
local cx, cy = line_card(6)
check(cx and heads_to(path, cx, cy), "and ends at the Utility line's card in the panel")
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
-- to its page's card
local d = in_wand("DAMAGE", -1, 6)
hover_none(); step(); mouse_down = true; step()
set_parent(d, INV_FULL); set_slot(d, 5); mouse_down = false
path = follow("dmg.png")
local x5, y5 = slot_centre(5)
local mx, my = line_card(2)
check(group("DAMAGE", -1).count == 1 and SB.shown == "0:1", "dropped into the row: stored, Projectiles 1 still shown")
check(#path > 0 and near(path[1][1], path[1][2], x5, y5, 25) and mx and heads_to(path, mx, my),
  "it flies from its slot to the Projectile modifiers line's card")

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
hover_none(); step(); mouse_down = true; step()
set_parent(t2, INV_FULL); set_slot(t2, 16); mouse_down = false; step(3)
check(#SB.flights == 1, "a flight under way")
inventory_open = false; step()
check(#SB.flights == 0, "the inventory closed: no flights left")
-- a spell the filter box's text leaves out, put in the row: it has no page to go to, so it flies
-- to the panel's title bar, whichever way "Upon storing a spell" is set
inventory_open = true; step(3)
settings["spellbook.filter_text"] = "bomb"; step(3)
for _, mode in ipairs({ "switch", "keep" }) do
  settings["spellbook.on_store"] = mode
  local shown = SB.shown
  local h = in_wand("DAMAGE", -1, 9)
  hover_none(); step(); mouse_down = true; step()
  set_parent(h, INV_FULL); set_slot(h, 5); mouse_down = false
  path = follow("dmg.png")
  check(ents[h].dead and not SB.layout().page_of[group("DAMAGE", -1).kind] and SB.shown == shown,
    mode .. ": a spell the filter leaves out, dropped into the row: stored, on no page, the page shown stays")
  local sx, sy = slot_centre(5)
  local tx, ty = SB.ui.title_spot[1], SB.ui.title_spot[2]
  check(#path > 0 and near(path[1][1], path[1][2], sx, sy, 25) and heads_to(path, tx, ty),
    mode .. ": it flies from its slot to the panel's title bar (" .. #path .. " frames drawn)")
  check(path[#path][3] < 1, mode .. ": getting smaller on the way")
end
print("\nall checks passed")

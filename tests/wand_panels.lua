-- Where the inventory draws each wand's spells, for finding the wand spell under the mouse
-- (double-clicks, and Shift-clicks the game leaves alone). Measured from screenshots: the first
-- panel's stats start at y 59; a panel's slots are 19 below its stats, or twice the wand's
-- picture's height and 7 if that is more; the next panel's stats are 40 below the slots. Which wand
-- is held changes nothing; a wand with an always-cast spell has the same panel as any other, with a
-- slot for each of its other spells.
dofile("tests/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "AbilityComponent", { ["gun_config.deck_capacity"] = 3 })
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
local WAND2 = new_entity("wand2", INV_QUICK)
add_tag(WAND2, "wand")
add_comp(WAND2, "AbilityComponent", { ["gun_config.deck_capacity"] = 5 })
add_comp(WAND2, "ItemComponent", { inventory_slot = { 1, 0 } })
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
print = function() end
local function held(w) comps[INV2].f.mActiveItem = w end
local function at(x, y) local c = SB.wand_card_at(PLAYER, x, y); return c and c.entity end
local function rows(x, y0, y1) local o = {} for y = y0, y1 do if at(x, y) then o[#o + 1] = y end end return o[1], o[#o] end
step()
local a = in_wand("LIGHT_BULLET", -1, 1)                       -- wand 1, second slot
local b = make_card("DAMAGE", -1); set_parent(b, WAND2)        -- wand 2, first slot
inventory_open = true; step(3)

-- wands whose picture's size isn't known are taken as 7 high, like most: the rows at 80 and 141,
-- with 2 of margin, whichever wand is held (or none)
local function ok(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
for _, h in ipairs({ false, WAND, WAND2 }) do
  held(h or nil)
  local y0, y1 = rows(55, 60, 120)
  local z0, z1 = rows(35, 120, 180)
  local who = h == WAND and "the first wand held" or h == WAND2 and "the second wand held" or "no wand held"
  ok(at(55, 90) == a and y0 == 78 and y1 == 100, who .. ": the first wand's row is found from 78 to 100")
  ok(at(35, 150) == b and z0 == 139 and z1 == 161, who .. ": the second wand's from 139 to 161")
end

-- four wands with pictures 5, 9, 13 and 17 high, as measured in a screenshot: their slot rows
-- started at 78.2, 143.2, 216.2 and 297.2
local heights = { ["h5.png"] = 5, ["h9.png"] = 9, ["h13.png"] = 13, ["h17.png"] = 17 }
local real_dims = GuiGetImageDimensions
function GuiGetImageDimensions(g, file, scale) if heights[file] then return 20, heights[file] end return real_dims(g, file, scale) end
local function sprite(w, file) comps[EntityGetFirstComponentIncludingDisabled(w, "AbilityComponent")].f.sprite_file = file end
local extra = {}
for i = 3, 4 do
  local w = new_entity("wand" .. i, INV_QUICK)
  add_tag(w, "wand")
  add_comp(w, "AbilityComponent", { ["gun_config.deck_capacity"] = 5 })
  add_comp(w, "ItemComponent", { inventory_slot = { i - 1, 0 } })
  extra[i] = w
  local c = make_card("SPLITTER", -1); set_parent(c, w)
end
sprite(WAND, "h5.png"); sprite(WAND2, "h9.png"); sprite(extra[3], "h13.png"); sprite(extra[4], "h17.png")
local found = {}
for _, x in ipairs({ 55, 35, 35, 35 }) do
  local first
  for y = (found[#found] or 0) + 30, 360 do if at(x, y) then first = y break end end
  found[#found + 1] = first
end
ok(found[1] == 76 and found[2] == 141 and found[3] == 214 and found[4] == 295,
  "pictures 5, 9, 13 and 17 high: the rows start at 78, 143, 216 and 297 (found from " .. table.concat(found, ", ") .. ", with the margin)")
ok(at(35, 297 + 17) == wand_cards(extra[4])[1].e and at(35, 297 + 21) == nil, "the fourth wand's spell is found to the bottom of its slot, not below")
sprite(WAND, nil); sprite(WAND2, nil)
for i = 3, 4 do EntityKill(extra[i]) end

-- an always-cast spell changes nothing: the wand of capacity 3 has 2 slots, its spell is found,
-- and so is the wand below
held(WAND)
local always = in_wand("ACID_TRAIL", -1, 0)
comps[EntityGetFirstComponentIncludingDisabled(always, "ItemComponent")].f.permanently_attached = true
step()
ok(at(55, 90) == a and at(35, 153) == b, "an always-cast spell on the first wand: its spells and the second wand's are found as before")
ok(at(35, 90) == nil and at(75, 90) == nil, "its first slot is empty (the always-cast spell isn't in it), and it has no third slot")
local _, _, _, why = SB.wand_card_at(PLAYER, 75, 90)
ok(why == "beside wand 1's slots", "the log is told why: " .. tostring(why))

-- more than 26 slots: not known, nor the wands below
comps[EntityGetFirstComponentIncludingDisabled(WAND, "AbilityComponent")].f["gun_config.deck_capacity"] = 28
_, _, _, why = SB.wand_card_at(PLAYER, 35, 153)
ok(at(55, 90) == nil and at(35, 153) == nil and why:find("wand 1 has more than 26 slots"), "a wand with 27 slots: nothing found in it or below it, and the log is told why")
io.write("\nall checks passed\n")

-- The page list with a spell list the size of the game's (422 spells), unowned spells shown: every
-- type and its page numbers fit on one line, and the list on the screen.
dofile("tests/stubs.lua")
-- text as wide as the game reports it (asked in the game): the panel's names and boxes, and digits
-- 6 wide, "1" 4 ("10": 10); other letters 4 wide
local MEASURED = { ["Projectiles"] = 41, ["Static projectiles"] = 67, ["Projectile modifiers"] = 74, ["Multicasts"] = 38,
  ["Materials"] = 34, ["Other"] = 22, ["Passives"] = 31, ["Copies"] = 24, ["Search"] = 26,
  ["[x] Merge categories"] = 82, ["[x] Hide unowned"] = 68 }
function GuiGetTextDimensions(g, s)
  if MEASURED[s] then return MEASURED[s], 9 end
  local _, digits = s:gsub("%d", ""); local _, ones = s:gsub("1", "")
  return #s * 4 + 2 * digits - 2 * ones, 9
end
local real = dofile_once
local counts = { [0] = 122, [1] = 45, [2] = 143, [3] = 14, [4] = 26, [5] = 42, [6] = 25, [7] = 5 }   -- the game's own (asked in the game)
function dofile_once(p)
  if p:match("gun_actions") then
    actions = {}
    for t = 0, 7 do
      for i = 1, counts[t] do actions[#actions + 1] = { id = "S" .. t .. "_" .. i, name = "s" .. i, sprite = "x.png", type = t } end
    end
  else real(p) end
end
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
settings["spellbook.hide_unowned"] = false
step(); inventory_open = true; step(3)
-- each type: its name, and under it its page numbers, all on one line
local px, right, bottom = find("panel")[2], 0, 0
local function label_y(l) for _, w in ipairs(gui_log) do if w[1] == "button" and w[2] == l then return w[4] end end end
local function nums_y(l)   -- the y of every page number under the type's name (one value if all on one line)
  local ys, n = {}, 0
  for _, w in ipairs(gui_log) do
    if w[1] == "button" and w[3] >= px and w[2]:match("^%d+$") and w[4] > label_y(l) and w[4] <= label_y(l) + 9 then
      if not ys[w[4]] then ys[w[4]] = true; n = n + 1 end
    end
  end
  return n, next(ys)
end
for _, w in ipairs(gui_log) do
  if w[1] == "button" and w[3] >= px then right = math.max(right, w[3] + #w[2] * 5); bottom = math.max(bottom, w[4]) end
end
-- the y of the "10" under Copies, if there is one
local function y_of_ten()
  for _, w in ipairs(gui_log) do if w[1] == "button" and w[2] == "10" and w[4] > label_y("Copies") then return w[4] end end
end
local TYPES = { "Projectiles", "Static projectiles", "Projectile modifiers", "Multicasts", "Materials", "Other", "Utility", "Passives" }
check(#SB.layout().by_type[0] == 9 and #SB.layout().by_type[2] == 10 and find("button", "9") and not find("button", "10"),
  "122 projectiles: 9 pages of 15; 143 modifiers: 10 (numbered 0 to 9)")
local one_line = true
for t, l in ipairs(TYPES) do
  local n, y = nums_y(l)
  local pages = #SB.layout().by_type[t - 1]
  if not label_y(l) or (pages == 1 and n ~= 0) or (pages > 1 and (n ~= 1 or y ~= label_y(l) + 9)) then
    one_line = false; print("  " .. l .. ": " .. pages .. " pages, " .. n .. " lines of numbers")
  end
end
check(one_line, "every type with more than one page: its page numbers on one line, under its name (none for one page: Passives)")
check(bottom + 11 <= 360 and right <= 640, "the list fits on the screen (bottom " .. bottom .. ", right edge " .. right .. ")")
-- the page numbers are spaced the same on every line, by the gap that fits the longest
local function num_x(n, row_y)
  for _, w in ipairs(gui_log) do if w[1] == "button" and w[2] == n and w[4] == row_y then return w[3] end end
end
local pitch = {}
for _, l in ipairs({ "Projectiles", "Static projectiles", "Projectile modifiers", "Other" }) do local y = label_y(l) + 9; pitch[l] = num_x("2", y) - num_x("1", y) end
check(pitch["Projectiles"] == pitch["Projectile modifiers"] and pitch["Static projectiles"] == pitch["Projectile modifiers"] and pitch["Other"] == pitch["Projectile modifiers"],
  "the same spacing on every line (" .. pitch["Projectiles"] .. ", " .. pitch["Static projectiles"] .. ", " .. pitch["Projectile modifiers"] .. ", " .. pitch["Other"] .. ")")
click = { match = "Projectile modifiers" }; step(3)
local faded = 0
for _, w in ipairs(gui_log) do if w[1] == "image" and w[2] == "x.png" and w[5] < 1 then faded = faded + 1 end end
check(SB.selected == "2:1" and row_str() == "" and faded == 15, "Projectile modifiers 1, with none owned: 15 faded spells (the last slot is left open)")

-- with the Sampo in the row (14 spells to a page), the modifiers have 11 pages: numbered 0 to 10,
-- still on one line, its numbers 1 apart; the other lines keep their spacing
local before = pitch["Projectiles"]
local sampo = new_entity("sampo", INV_FULL)
add_comp(sampo, "ItemComponent", { uses_remaining = -1, inventory_slot = { 15, 0 } })
step(4)
local n, y = nums_y("Projectile modifiers")
check(#SB.layout().by_type[2] == 11 and find("button", "10") and not find("text", "/10") and n == 1 and y == label_y("Projectile modifiers") + 9,
  "the Sampo in the row: the 143 modifiers take 11 pages (14 to a page), 0 to 10, on one line")
local ten, nine = find("button", "10"), num_x("9", y)
check(ten[3] == nine + 6 + 1 and ten[3] + 10 <= px + find("panel")[4], "its numbers 1 apart, the 10 inside the panel")
local py = label_y("Projectiles") + 9
check(num_x("2", py) - num_x("1", py) == before, "the other lines' numbers spaced as before")

-- at most 11 pages as numbers (0 to 10): a 12th means "< 00/11 >" (copies pages: 14 groups to a
-- page with the Sampo in the row and the last slot left open; copies with 1 to 154 uses, one
-- group each)
for u = 1, 154 do SB.add("S0_1", u, 1) end; SB.show_copies(PLAYER, "S0_1"); step(4)
local cn, cy = nums_y("Copies")
check(#SB.layout().by_type[9] == 11 and cn == 1 and y_of_ten() == label_y("Copies") + 9 and not find("text", "/10"),
  "11 copies pages: numbers 0 to 10 under Copies")
SB.add("S0_1", 155, 1); step(4)
check(#SB.layout().by_type[9] == 12 and y_of_ten() == nil and find("text", "/11") and find("text", "00"),
  "12 copies pages: \"< 00/11 >\", no numbers under Copies")
print("\nall checks passed")

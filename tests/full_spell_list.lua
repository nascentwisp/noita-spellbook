-- The page list with the game's own spells (422, by type) and text widths, unowned spells shown:
-- the panel is narrow enough to clear a 26-slot wand at the screen's right edge, each type's page
-- numbers go on one or two rows beside its card, a line with too many for that has arrows
-- instead, which fit, and the list fits on the screen.
dofile("tests/stubs.lua")
-- text as wide as the game reports it (asked in the game): the panel's names and boxes, and digits
-- 6 wide, "1" 4 ("10": 10); other letters 4 wide
local MEASURED = { ["Proj."] = 19, ["S. Proj."] = 30, ["Proj. Mod."] = 38, ["Multicasts"] = 38,
  ["Materials"] = 34, ["Other"] = 22, ["Passives"] = 31, ["Copies"] = 24, ["Search"] = 26,
  ["Utility"] = 24, ["[x] Merge types"] = 64, ["[x] Hide unowned"] = 68,
  ["\194\171"] = 6, ["\194\187"] = 6, ["<"] = 6, [">"] = 6, ["/30"] = 18 }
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
local pnl = find("panel")
local px, pw = pnl[2], pnl[4]
check(pw == 85 and 640 - 2 - pw - 2 == 544 + 7,
  "the panel is 85 wide (89 with its border): at the screen's right edge its border starts 7 after a 26-slot wand's last slot (which ends at x 544)")

-- a line's page numbers: its rows as text ("0 1 2 3 4 5 | 6 7 8"), each number's button, the rows' ys
local function label_y(l) local w = find("button", l); return w and w[4] end
local function nums(l, next_l)
  local top, bottom = label_y(l), next_l and label_y(next_l) or math.huge
  local by_n, ys, seen = {}, {}, {}
  for _, w in ipairs(gui_log) do
    if w[1] == "button" and w[2]:match("^%d+$") and w[4] > top and w[4] < bottom then
      by_n[tonumber(w[2])] = w
      if not seen[w[4]] then seen[w[4]] = true; ys[#ys + 1] = w[4] end
    end
  end
  table.sort(ys)
  local rows = {}
  for r, y in ipairs(ys) do
    local t = {}
    for n = 0, 60 do if by_n[n] and by_n[n][4] == y then t[#t + 1] = n end end
    rows[r] = table.concat(t, " ")
  end
  return table.concat(rows, " | "), by_n, ys
end
local function inside(by_n)
  for _, w in pairs(by_n) do
    if w[3] < px or w[3] + GuiGetTextDimensions(nil, w[2]) > px + pw then return false end
  end
  return true
end

check(#SB.layout().by_type[0] == 9 and #SB.layout().by_type[2] == 10, "122 projectiles: 9 pages of 15; 143 modifiers: 10")
local proj, pn, pys = nums("Proj.", "S. Proj.")
local mod, mn, mys = nums("Proj. Mod.", "Multicasts")
check(proj == "0 1 2 3 4 5 6 | 7 8" and mod == "0 1 2 3 4 5 6 | 7 8 9", "their numbers on two rows, as many to a row as fit: " .. proj .. "; " .. mod)
check(nums("S. Proj.", "Proj. Mod.") == "0 1 2" and nums("Other", "Utility") == "0 1 2" and nums("Passives") == "",
  "the shorter lines' numbers on one row; none for a line with one page (Passives)")
check(pys[1] == label_y("Proj.") + 9 and pys[2] == pys[1] + 9 and pn[7][3] == pn[0][3] and inside(pn) and inside(mn),
  "the first row under the name, the second 9 below it and starting under the 0, every number inside the panel")
check(pn[1][3] - pn[0][3] == 6 + 3 and pn[8][3] - pn[7][3] == 6 + 3, "the numbers 3 apart")
check(label_y("S. Proj.") - label_y("Proj.") == 29 and label_y("Proj. Mod.") - label_y("S. Proj.") == 20,
  "a line with two rows of numbers is 9 taller; the others 20")
check(pnl[3] + pnl[5] <= 358, "the list fits on the screen (the panel ends at " .. (pnl[3] + pnl[5]) .. ")")

-- the numbers' areas on a second row: its first number's reaches the panel's left edge, below
-- the card (beside the card's bottom edge the line is still its first page's); its last
-- number's, and the first row's, reach the right edge
local line_y = label_y("Proj.")
hover_none(); mouse_at_ui(px + 3, pys[2] + 5); step(12)
check(pys[2] + 5 >= line_y + 20 and SB.shown == "0:8", "the mouse under the card, on the second row: the 7's page shown")
mouse_at_ui(px + 3, line_y + 19); step(2)
check(SB.shown == "0:1", "beside the card's bottom edge: the first page")
mouse_at_ui(px + pw - 2, pys[2] + 5); step(2)
check(SB.shown == "0:9", "at the panel's right edge on the second row: the 8's page")
mouse_at_ui(px + pw - 2, pys[1] + 4); step(2)
check(SB.shown == "0:7", "and on the first row: the 6's page")
mouse_at_ui(-1000, -1000); step(3)

click = { match = "Proj. Mod." }; step(3)
local faded = 0
for _, w in ipairs(gui_log) do if w[1] == "image" and w[2] == "x.png" and w[5] < 1 then faded = faded + 1 end end
check(SB.selected == "2:1" and row_str() == "" and faded == 15, "Projectile modifiers 1, with none owned: 15 faded spells (the last slot is left open)")

-- with the Sampo in the row (14 spells to a page), the modifiers have 11 pages: the 10 goes on
-- the second row with the rest
local sampo = new_entity("sampo", INV_FULL)
add_comp(sampo, "ItemComponent", { uses_remaining = -1, inventory_slot = { 15, 0 } })
step(4)
mod, mn = nums("Proj. Mod.", "Multicasts")
check(#SB.layout().by_type[2] == 11 and mod == "0 1 2 3 4 5 6 | 7 8 9 10" and inside(mn),
  "the Sampo in the row: the 143 modifiers take 11 pages (14 to a page): " .. mod)

-- "Merge types": one line, All, with 31 pages (14 to a page): too many for two rows of numbers,
-- so it has the arrows and counter instead, which fit beside the card
click = { match = "[ ] Merge types" }; step(4)
pnl = find("panel")
local FIRST, LAST = "\194\171", "\194\187"
local first, last, total = find("text", FIRST), find("button", LAST), find("text", "/30")
check(#SB.layout().by_type[SB.ALL] == 31 and nums("All") == "" and total and find("text", "00") and find("button", ">"),
  "Merge types: the All line's 31 pages: no numbers, '< 00/30 >' instead")
check(first and last and first[3] == find("button", "All")[3] and last[3] + 6 <= px + pw and last[3] + 6 >= px + pw - 2
  and last[4] == label_y("All") + 9,
  "its arrows under the name, from the name's left edge to the panel's right edge, inside the panel")
check(pnl[4] == pw and pnl[3] + pnl[5] <= 358, "the panel as wide as before, and on the screen")
print("\nall checks passed")

-- For tests of the panel as the game lays it out: text as wide as the game reports it (asked in
-- the game with GuiGetTextDimensions), and the game's own number of spells of each type. Load
-- after stubs.lua and before init.lua; page_numbers needs helpers.lua by the time it
-- is called.

-- the panel's names, boxes and arrows; digits 6 wide, "1" 4 ("10": 10); other letters 4 wide
local MEASURED = {
  ["Projectiles"] = 41, ["Static projectiles"] = 67, ["Static proj."] = 45, ["Projectile modifiers"] = 74, ["Proj. modifiers"] = 56,
  ["Multicasts"] = 38, ["Materials"] = 34, ["Other"] = 22, ["Utility"] = 24, ["Passives"] = 31,
  ["[x] Merge chapters"] = 76, ["[ ] Merge chapters"] = 75, ["[x] Show unowned"] = 72, ["[ ] Show unowned"] = 71,
  ["[x] Group uses"] = 60, ["[ ] Group uses"] = 59, ["SPELLBOOK"] = 51, ["All spells"] = 33, ["x"] = 4,
  ["[x] Only show faves"] = 79, ["[ ] Only show faves"] = 78,
  ["\194\171"] = 6, ["\194\187"] = 6, ["<"] = 6, [">"] = 6, ["/14"] = 14, ["/30"] = 18,
}
function GuiGetTextDimensions(g, s)
  if MEASURED[s] then return MEASURED[s], 9 end
  local _, digits = s:gsub("%d", "")
  local _, ones = s:gsub("1", "")
  return #s * 4 + 2 * digits - 2 * ones, 9
end

-- 422 spells: the game's own number of each type (asked in the game), named S<type>_<n>
local counts = { [0] = 122, [1] = 45, [2] = 143, [3] = 14, [4] = 26, [5] = 42, [6] = 25, [7] = 5 }
local real_dofile_once = dofile_once
function dofile_once(p)
  if p:match("gun_actions") then
    actions = {}
    for t = 0, 7 do
      for i = 1, counts[t] do actions[#actions + 1] = { id = "S" .. t .. "_" .. i, name = "s" .. i, sprite = "x.png", type = t } end
    end
  else
    real_dofile_once(p)
  end
end

-- Where a line's name is drawn (its y), or nil.
function label_y(l) local w = find_label(l); return w and w[4] end

-- A line's page numbers, from its name l down to the next line's name (next_l; nil for the last
-- line): its rows as text ("0 1 2 3 4 5 6 | 7 8"), each number's button, and the rows' ys.
function page_numbers(l, next_l)
  local top, bottom = label_y(l), next_l and label_y(next_l) or math.huge
  local by_n, ys, seen = {}, {}, {}
  for _, w in ipairs(gui_log) do
    -- (buttons, or plain text while the mouse is held by a drag: see find_label)
    if (w[1] == "button" or (w[1] == "text" and SB.ui.grab and not w.font)) and w[2]:match("^%d+$") and w[4] > top and w[4] < bottom then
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

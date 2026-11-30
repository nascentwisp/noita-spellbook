-- Right-clicking a card opens its spell's copies pages (any spell, even one with unlimited uses): every group
-- of the spell (its copies with the same uses left), one slot each with its count, ordered by
-- uses left as in the settings. They close when another page is selected. Copies taken from them
-- are counted as from any page.
dofile("tests/stubs.lua")
add_tag(WAND, "wand")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
step()
SB.add("LIGHT_BULLET", -1, 1)
SB.add("BOMB", 3, 2); SB.add("BOMB", 1, 1); SB.add("BOMB", 0, 1)
inventory_open = true; step(3)
check(row_str() == "LIGHT_BULLET#-1 BOMB#3" and find_count("^4$"), "Projectiles 1: Bomb in one slot, 4 copies: " .. row_str())

local function right_click(slot) hover_slot(slot); step(); right_down = true; step(); right_down = false; hover_none(); step(4) end

-- a spell with unlimited uses: its copies pages too (one copy here)
right_click(1)
check(SB.selected == "9:1" and SB.copies_of == "LIGHT_BULLET" and row_str() == "LIGHT_BULLET#-1", "right-click on Spark bolt (unlimited): its copies page, one copy")
click = { match = "Proj." }; step(4)
check(not SB.copies_of and SB.selected == "0:1", "Projectiles clicked: closed")

right_click(2)
check(SB.selected == "9:1" and SB.shown == "9:1", "right-click on Bomb: its copies page selected and shown")
check(row_str() == "BOMB#3 BOMB#1 BOMB#0", "a slot for each number of uses, most uses first: " .. row_str())
check(find_count("^2$") and not find_count("^4$") and not find_count("^1$"), "the count of each: 2 with 3 uses (the others one each, no count)")
check(find("button", "Copies") and find("text", "Copies of bomb 0"), "listed as Copies in the page list; \"Page: Copies of bomb 0\"")
check(where("BOMB").total == 4, "every copy counted once")

-- a copy with 3 uses into a wand: the next one in its slot
local card = row()[1].e
press_on(1); set_parent(card, WAND); set_slot(card, 1); mouse_down = false; step(4)
check(group("BOMB", 3).count == 1 and where("BOMB").wand == 1 and where("BOMB").total == 4, "one copy into a wand: 1 left with 3 uses")
check(row_str() == "BOMB#3 BOMB#1 BOMB#0" and not find_count("^2$"), "the next one in its slot, no count now: " .. row_str())

-- a copy back from the wand: stored, and the copies page stays selected
press_on(5); mouse_down = false; set_parent(card, INV_FULL); set_slot(card, 6); step(6)
check(group("BOMB", 3).count == 2 and where("BOMB").total == 4, "back from the wand: stored")
check(SB.selected == "9:1" and row_str() == "BOMB#3 BOMB#1 BOMB#0" and find_count("^2$"), "the copies page stays, with it back (2 with 3 uses): " .. row_str())
check(SB.home == "0:1", "and Projectiles 1 is remembered as its spell type page")

-- fewest uses first
settings["spellbook.uses_order"] = "fewest"; SB.switch_page(PLAYER, "9:1"); step(4)
check(row_str() == "BOMB#0 BOMB#1 BOMB#3", "fewest uses first, as set: " .. row_str())
settings["spellbook.uses_order"] = nil

-- more numbers of uses than a row has slots: a second page (14 more copies, each with its own uses)
for u = 4, 17 do SB.add("BOMB", u, 1) end; step(4)
check(SB.layout().by_type[9][2] and #SB.layout().by_type[9][2].entries == 2, "17 groups: two pages (15 and 2: the row's last slot is left open)")
check(find("button", "1"), "page 2 (shown as 1) listed after Copies")

-- another page selected: the copies pages close
click = { match = "Proj." }; step(4)
check(not SB.copies_of and not find("button", "Copies") and SB.selected == "0:1", "Projectiles selected: the copies pages are gone")
check(where("BOMB").total == 18, "every copy counted once: " .. where("BOMB").total)

-- every copy taken out: the copies page stays, empty, and a copy put back shows on it
SB.add("ACID_TRAIL", -1, 2); step(3); right_click(3)
check(SB.selected == "9:1" and row_str() == "ACID_TRAIL#-1" and find_count("^2$"), "copies of Acid trail: one slot, 2: " .. row_str())
local a1 = row()[1].e
press_on(1); set_parent(a1, WAND); set_slot(a1, 1); mouse_down = false; step(4)
local a2 = row()[1].e
press_on(1); set_parent(a2, WAND); set_slot(a2, 2); mouse_down = false; step(4)
check(not group("ACID_TRAIL", -1) and SB.selected == "9:1" and SB.shown == "9:1" and row_str() == "" and find("button", "Copies"),
  "both copies into the wand: the copies page stays, empty")
press_on(5); mouse_down = false; set_parent(a1, INV_FULL); set_slot(a1, 3); step(6)
check(group("ACID_TRAIL", -1).count == 1 and SB.selected == "9:1" and row_str() == "ACID_TRAIL#-1", "one put back: it shows on the copies page: " .. row_str())
click = { match = "Proj." }; step(4)
check(not SB.copies_of and not find("button", "Copies"), "another page clicked: closed")

-- 375 copies, each with its own uses: 25 pages of 15. Their numbers go on as many rows as it
-- takes under Copies, as many to a row as fit beside the card (no arrows)
for u = 1, 375 do SB.add("SPLITTER", u, 1) end; step(3)
local sp_slot; for s, c in pairs(row()) do if c.id == "SPLITTER" then sp_slot = s end end
right_click(sp_slot)
local function col(w) return w and w.color and table.concat(w.color, ",") or "none" end
local name, pnl = find("button", "Copies"), find("panel")
local nums, ys, seen = {}, {}, {}
for _, w in ipairs(gui_log) do
  if w[1] == "button" and w[2]:match("^%d+$") and w[4] > name[4] then
    nums[tonumber(w[2])] = w
    if not seen[w[4]] then seen[w[4]] = true; ys[#ys + 1] = w[4] end
  end
end
table.sort(ys)
local all, inside = true, true
for n = 0, 24 do
  if not nums[n] then all = false elseif nums[n][3] < nums[0][3] or nums[n][3] + #nums[n][2] * 5 > pnl[2] + pnl[4] then inside = false end
end
check(#SB.layout().by_type[9] == 25 and all and not find("button", ">") and not find("text", "/24"),
  "25 copies pages: every number, 0 to 24, under Copies (no arrows)")
check(col(nums[0]) == "1,0.85,0.4" and col(name) == "1,0.85,0.4" and col(nums[1]) == "0.6,0.6,0.6",
  "the 0 and Copies gold (page 1 selected), the other numbers dark grey")
local even = #ys > 2 and ys[1] == name[4] + 9
for i = 2, #ys do if ys[i] ~= ys[i - 1] + 9 then even = false end end
local starts = true
for _, y in ipairs(ys) do
  local first = math.huge
  for n = 0, 24 do if nums[n][4] == y then first = math.min(first, nums[n][3]) end end
  if first ~= nums[0][3] then starts = false end
end
check(even and inside and starts, "on " .. #ys .. " rows 9 apart, the first under the name, each starting under the 0, every number inside the panel")
check(find("text", "Search...")[4] >= ys[#ys] + 9 and pnl[3] + pnl[5] <= 358, "the search box below the last row; the panel on the screen")
-- the numbers' areas: the first number of a lower row reaches the panel's left edge (below the
-- card), a row's last number its right edge
local third = {}
for n = 0, 24 do if nums[n][4] == ys[3] then third[#third + 1] = n end end
hover_none(); mouse_at_ui(pnl[2] + 2, ys[3] + 3); step(12)
check(SB.shown == "9:" .. (third[1] + 1), "the mouse at the panel's left edge on the third row: its first number's page (" .. third[1] .. ") shown")
mouse_at_ui(pnl[2] + pnl[4] - 2, ys[3] + 3); step(2)
check(SB.shown == "9:" .. (third[#third] + 1), "at the panel's right edge on that row: its last number's page (" .. third[#third] .. ") at once")
mouse_down = true; step(); mouse_down = false; step(4)
check(SB.selected == "9:" .. (third[#third] + 1), "a press there selects it")
mouse_at_ui(-1000, -1000); step(3)
click = { match = "24" }; step(4)
check(SB.selected == "9:25" and SB.shown == "9:25", "a click on 24: the last page")
click = { match = "Copies" }; step(4)
check(SB.selected == "9:1", "the line's name: page 1")
click = { match = "Proj." }; step(4)
check(not SB.copies_of, "closed")

-- the copies pages aren't saved; the spell type page is
right_click(2); SB.save()
check(globals["spellbank2_selected"] == "0:1", "saved: the spell type page, not the copies page")
print("\nall checks passed")

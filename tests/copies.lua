-- Right-clicking a card opens its spell's copies pages (any spell, even one with unlimited uses): every group
-- of the spell (its copies with the same uses left), one slot each with its count, ordered by
-- uses left as in the settings. They close when another page is selected. Copies taken from them
-- are counted as from any page.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
SB.add("LIGHT_BULLET", -1, 1)
SB.add("BOMB", 3, 2); SB.add("BOMB", 1, 1); SB.add("BOMB", 0, 1)
inventory_open = true; step(3)
check(row_str() == "LIGHT_BULLET#-1 BOMB#3" and find_count("^4$"), "Projectiles 1: Bomb in one slot, 4 copies: " .. row_str())

local function right_click(slot) hover_slot(slot); step(); right_down = true; step(); right_down = false; hover_none(); step(4) end

-- a spell with unlimited uses: its copies pages too (one copy here)
right_click(1)
check(SB.selected == "9:1" and SB.copies_of == "LIGHT_BULLET" and row_str() == "LIGHT_BULLET#-1", "right-click on Spark bolt (unlimited): its copies page, one copy")
click = { match = "Projectiles" }; step(4)
check(not SB.copies_of and SB.selected == "0:1", "Projectiles clicked: closed")

right_click(2)
check(SB.selected == "9:1" and SB.shown == "9:1", "right-click on Bomb: its copies page selected and shown")
check(row_str() == "BOMB#3 BOMB#1 BOMB#0", "a slot for each number of uses, most uses first: " .. row_str())
check(find_count("^2$") and not find_count("^4$") and not find_count("^1$"), "the count of each: 2 with 3 uses (the others one each, no count)")
check(find("button", "Copies") and find("text", "Copies of bomb 0"), "listed as Copies in the page list; above the row it says whose: \"Page: Copies of bomb 0\"")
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
click = { match = "Projectiles" }; step(4)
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
click = { match = "Projectiles" }; step(4)
check(not SB.copies_of and not find("button", "Copies"), "another page clicked: closed")

-- 375 copies, each with its own uses: 25 pages of 15, too many numbers for two rows: "< 00/24 >" instead
for u = 1, 375 do SB.add("SPLITTER", u, 1) end; step(3)
local sp_slot; for s, c in pairs(row()) do if c.id == "SPLITTER" then sp_slot = s end end
right_click(sp_slot)
local function col(w) return w and w.color and table.concat(w.color, ",") or "none" end
check(#SB.layout().by_type[9] == 25 and col(find("text", "<")) == "0.6,0.6,0.6" and col(find("button", ">")) == "1,1,1"
  and col(find("text", "00")) == "1,0.85,0.4" and col(find("text", "/24")) == "0.6,0.6,0.6" and col(find("button", "Copies")) == "1,0.85,0.4",
  "25 copies pages: \"Copies\", under it \"< 00/24 >\": > white (< grey on page 1), the number gold (selected) with a leading zero, \"/24\" dark grey; Copies gold (page 1's button)")
check(not find("button", "24") and find("button", ">")[4] == find("button", "Copies")[4] + 9, "no page numbers: \"< 00/24 >\" on the line under Copies")
do
  -- "<" is drawn 2 narrower than the font reports, so the number after it is 2 closer: the same
  -- visible gap on both sides. The number has as many digits as the last page's: "00"
  local lt, num, total, gt = find("text", "<"), find("text", "00"), find("text", "/24"), find("button", ">")
  check(num[3] - lt[3] == 5 + 3 - 2 and total[3] - lt[3] == 5 + 3 - 2 + 10 and gt[3] - total[3] == 15 + 3,
    "the gap after < is 2 less than the gap before >; \"00\", padded to the digits of \"24\"")
end
click = { match = ">" }; step(4)
check(SB.selected == "9:2" and find("text", "01") and find("text", "/24"), "> : page 2 (\"01\")")
hover_name(">"); step(12)
check(SB.shown == "9:2", "resting on > : no preview, the selected page stays shown")
-- « and »: the first and last pages ("« < 01/24 > »"), single characters of the game's font
-- (two chevrons close together; "<<" looked like two buttons). Like "<", ">" is drawn 2 narrower
-- than the font reports, so » is 2 closer to it.
local FIRST, LAST = "\194\171", "\194\187"
do
  local fl, lt, gt, ll = find("button", FIRST), find("button", "<"), find("button", ">"), find("button", LAST)
  check(fl and ll and col(fl) == "1,1,1" and col(ll) == "1,1,1" and fl[3] < lt[3] and gt[3] < ll[3] and ll[4] == gt[4],
    "on page 2: « and » white buttons, outside < and >")
  check(ll[3] - gt[3] == 5 + 3 - 2, "» one gap after >, less the 2 > is drawn narrower")
end
click = { match = LAST }; step(4)
check(SB.selected == "9:25" and find("text", LAST) and not find("button", LAST) and find("text", ">") and not find("button", ">"),
  "» : the last page; there » and > dark grey, not buttons")
click = { match = FIRST }; step(4)
check(SB.selected == "9:1" and find("text", FIRST) and not find("button", FIRST) and find("text", "<") and not find("button", "<"),
  "« : the first page; there « and < dark grey, not buttons")
click = { match = ">" }; step(4)
check(SB.selected == "9:2", "> : page 2 again")
-- » stands for the rest of its row, to the panel's right edge, like a line's last page number
do
  local pnl, ll = find("panel"), find("button", LAST)
  hover_none(); mouse_at_ui(pnl[2] + pnl[4] - 3, ll[4] + 3); step(2)
  check(col(find("button", LAST)) == "1,1,0.7" and col(find("button", ">")) == "1,1,1", "the mouse right of », near the panel's edge: » lit (not >)")
  check(SB.shown == "9:2", "and the selected page stays shown")
  mouse_down = true; step()
  click = { match = LAST }   -- (the game's click on » when the press is let go, if it is over »)
  mouse_down = false; step(4)
  check(SB.selected == "9:25", "a press there: the last page")
  click = { match = FIRST }; step(4); click = { match = ">" }; step(4)
  -- a press on » itself: the game's click on it turns the page, not the area
  ll = find("button", LAST)
  mouse_at_ui(ll[3] + 2, ll[4] + 3); step(2)
  mouse_down = true; step()
  check(SB.selected == "9:2", "a press on » itself: nothing until the game's click")
  click = { match = LAST }; mouse_down = false; step(4)
  check(SB.selected == "9:25", "its click: the last page")
  mouse_at_ui(-1000, -1000); step(2)
  click = { match = FIRST }; step(4); click = { match = ">" }; step(4)
  check(SB.selected == "9:2", "back to page 2")
end
hover_none(); step(2)
check(not find_tip("View page: Copies of splitter 2", ""), "no tooltips on the arrows (at the screen's edge they would cover them)")
click = { match = "<" }; step(4)
check(SB.selected == "9:1" and find("text", "00"), "< : page 1 again")
check(find("text", "<") and col(find("text", "<")) == "0.6,0.6,0.6" and not find("button", "<") and col(find("button", ">")) == "1,1,1",
  "on the first page: < dark grey and not a button, > white")
click = { match = "<" }; step(4)
check(SB.selected == "9:1", "< on page 1: stays")
for _ = 1, 25 do click = { match = ">" }; step(4) end
check(SB.selected == "9:25" and find("text", "24"), "> up to the last page, then stays")
check(find("text", ">") and not find("button", ">") and col(find("button", "<")) == "1,1,1", "on the last page: > dark grey and not a button, < white")
-- clicking > up to the last page with the mouse resting on it (seen in play: the row went back to
-- the page before and stayed there until the mouse left the window). The mouse is over the
-- window too, which keeps the page last looked at shown.
click = { match = "<" }; step(4)
check(SB.selected == "9:24", "back to page 24")
local p = find("panel")
mouse_point = { p[2] + 5, p[3] + p[5] - 3 }; hover_name(">"); step(12)
check(SB.shown == "9:24", "resting on > : page 24 still shown")
click = { match = ">" }; step(20)
check(SB.selected == "9:25" and SB.shown == "9:25", "> clicked, the mouse still there: page 25 selected and shown (shown: " .. tostring(SB.shown) .. ")")
mouse_point = nil; hover_none(); step(3)
-- The counter "11/24" isn't page 1's, and the arrows stay put whatever the number's width (seen in
-- play: from page 12, a press beside > on "/21" (numbered from 1 then) selected page 1; "1" being narrower, > moved under
-- the mouse, and the release clicked it: page 2).
for _ = 1, 13 do click = { match = "<" }; step(4) end
check(SB.selected == "9:12", "page 12")
local gt12, total12 = find("button", ">")[3], find("text", "/24")
mouse_at_ui(total12[3] + 2, total12[4] + 3); step(12)
check(SB.shown == "9:12", "resting on \"/24\": page 1 isn't shown, the selected page stays")
mouse_down = true; step(); mouse_down = false; step(4)
check(SB.selected == "9:12", "a press on \"/24\": the page stays")
mouse_at_ui(-1000, -1000); step(3)
click = { match = "Copies" }; step(4)
check(SB.selected == "9:1", "the line's name: page 1")
check(find("button", ">")[3] == gt12 and find("text", "/24")[3] == total12[3], "on page 1, > and \"/25\" where they were on page 12")
click = { match = "Projectiles" }; step(4)
check(not SB.copies_of, "closed")

-- the copies pages aren't saved; the spell type page is
right_click(2); SB.save()
check(globals["spellbank2_selected"] == "0:1", "saved: the spell type page, not the copies page")
print("\nall checks passed")

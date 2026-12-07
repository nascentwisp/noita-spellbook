-- A line with more pages than two rows of numbers hold has arrows and a counter instead,
-- "� < 00/24 > �": the arrows turn the pages, the counter isn't a button, and nothing moves as
-- the number changes.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
-- 375 groups of one spell (each copy with its own uses), a slot each with "Merge uses" unticked:
-- 25 pages of 15
settings["spellbook.merge_uses"] = false
for u = 1, 375 do SB.add("SPLITTER", u, 1) end
inventory_open = true; step(3)
local function col(w) return w and w.color and table.concat(w.color, ",") or "none" end
check(#SB.layout().by_type[0] == 25 and col(find("text", "<")) == "0.6,0.6,0.6" and col(find("button", ">")) == "1,1,1"
  and col(find("text", "00")) == "1,0.85,0.4" and col(find("text", "/24")) == "0.6,0.6,0.6" and col(find("button", "Projectiles")) == "1,0.85,0.4",
  "25 pages: \"Projectiles\", under it \"< 00/24 >\": > white (< grey on page 1), the number gold (selected) with a leading zero, \"/24\" dark grey; Projectiles gold (page 1's button)")
check(not find("button", "24") and find("button", ">")[4] == find("button", "Projectiles")[4] + 9, "no page numbers: \"< 00/24 >\" on the line under Projectiles")
do
  -- "<" is drawn 2 narrower than the font reports, so the number after it is 2 closer: the same
  -- visible gap on both sides. The number has as many digits as the last page's: "00"
  local lt, num, total, gt = find("text", "<"), find("text", "00"), find("text", "/24"), find("button", ">")
  check(num[3] - lt[3] == 5 + 3 - 2 and total[3] - lt[3] == 5 + 3 - 2 + 10 and gt[3] - total[3] == 15 + 3,
    "the gap after < is 2 less than the gap before >; \"00\", padded to the digits of \"24\"")
end
click = { match = ">" }; step(4)
check(SB.selected == "0:2" and find("text", "01") and find("text", "/24"), "> : page 2 (\"01\")")
hover_name(">"); step(12)
check(SB.shown == "0:2", "resting on > : no preview, the selected page stays shown")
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
check(SB.selected == "0:25" and find("text", LAST) and not find("button", LAST) and find("text", ">") and not find("button", ">"),
  "» : the last page; there » and > dark grey, not buttons")
click = { match = FIRST }; step(4)
check(SB.selected == "0:1" and find("text", FIRST) and not find("button", FIRST) and find("text", "<") and not find("button", "<"),
  "« : the first page; there « and < dark grey, not buttons")
click = { match = ">" }; step(4)
check(SB.selected == "0:2", "> : page 2 again")
-- » stands for the rest of its row, to the panel's right edge, like a line's last page number
do
  local pnl, ll = find("panel"), find("button", LAST)
  hover_none(); mouse_at_ui(pnl[2] + pnl[4] - 3, ll[4] + 3); step(2)
  check(col(find("button", LAST)) == "1,1,0.7" and col(find("button", ">")) == "1,1,1", "the mouse right of », near the panel's edge: » lit (not >)")
  check(SB.shown == "0:2", "and the selected page stays shown")
  mouse_down = true; step()
  click = { match = LAST }   -- (the game's click on » when the press is let go, if it is over »)
  mouse_down = false; step(4)
  check(SB.selected == "0:25", "a press there: the last page")
  click = { match = FIRST }; step(4); click = { match = ">" }; step(4)
  -- a press on » itself: the game's click on it turns the page, not the area
  ll = find("button", LAST)
  mouse_at_ui(ll[3] + 2, ll[4] + 3); step(2)
  mouse_down = true; step()
  check(SB.selected == "0:2", "a press on » itself: nothing until the game's click")
  click = { match = LAST }; mouse_down = false; step(4)
  check(SB.selected == "0:25", "its click: the last page")
  mouse_at_ui(-1000, -1000); step(2)
  click = { match = FIRST }; step(4); click = { match = ">" }; step(4)
  check(SB.selected == "0:2", "back to page 2")
end
hover_none(); step(2)
check(not find_tip("View page: Projectiles 2", ""), "no tooltips on the arrows (at the screen's edge they would cover them)")
click = { match = "<" }; step(4)
check(SB.selected == "0:1" and find("text", "00"), "< : page 1 again")
check(find("text", "<") and col(find("text", "<")) == "0.6,0.6,0.6" and not find("button", "<") and col(find("button", ">")) == "1,1,1",
  "on the first page: < dark grey and not a button, > white")
click = { match = "<" }; step(4)
check(SB.selected == "0:1", "< on page 1: stays")
for _ = 1, 25 do click = { match = ">" }; step(4) end
check(SB.selected == "0:25" and find("text", "24"), "> up to the last page, then stays")
check(find("text", ">") and not find("button", ">") and col(find("button", "<")) == "1,1,1", "on the last page: > dark grey and not a button, < white")
-- clicking > up to the last page with the mouse resting on it (seen in play: the row went back to
-- the page before and stayed there until the mouse left the window). The mouse is over the
-- window too, which keeps the page last looked at shown.
click = { match = "<" }; step(4)
check(SB.selected == "0:24", "back to page 24")
local p = find("panel")
mouse_point = { p[2] + 5, p[3] + p[5] - 3 }; hover_name(">"); step(12)
check(SB.shown == "0:24", "resting on > : page 24 still shown")
click = { match = ">" }; step(20)
check(SB.selected == "0:25" and SB.shown == "0:25", "> clicked, the mouse still there: page 25 selected and shown (shown: " .. tostring(SB.shown) .. ")")
mouse_point = nil; hover_none(); step(3)
-- The counter "11/24" isn't page 1's, and the arrows stay put whatever the number's width (seen in
-- play: from page 12, a press beside > on "/21" (numbered from 1 then) selected page 1; "1" being narrower, > moved under
-- the mouse, and the release clicked it: page 2).
for _ = 1, 13 do click = { match = "<" }; step(4) end
check(SB.selected == "0:12", "page 12")
local gt12, total12 = find("button", ">")[3], find("text", "/24")
mouse_at_ui(total12[3] + 2, total12[4] + 3); step(12)
check(SB.shown == "0:12", "resting on \"/24\": page 1 isn't shown, the selected page stays")
mouse_down = true; step(); mouse_down = false; step(4)
check(SB.selected == "0:12", "a press on \"/24\": the page stays")
mouse_at_ui(-1000, -1000); step(3)
click = { match = "Projectiles" }; step(4)
check(SB.selected == "0:1", "the line's name: page 1")
check(find("button", ">")[3] == gt12 and find("text", "/24")[3] == total12[3], "on page 1, > and \"/25\" where they were on page 12")
print("\nall checks passed")

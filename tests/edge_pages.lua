-- Edge cases in the pages (found by the review):
--   * copies pages open, and a spell stored selects another page: the copies pages close (as
--     when another page is clicked);
--   * a copies page selected, and a copy of that spell stored: the page with the new copy is
--     selected, so it is in view;
--   * "< 00/24 >" on a line whose page isn't selected: "<" is dark grey and not a button (it
--     would lead to the page 1 it already shows);
--   * a line keeps its page while another line's page is selected, and a line with the arrows
--     shows it and goes back to it;
--   * a spell unlocked during the run, with unowned spells shown: its placeholder appears.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
-- 400 spells named "q...", for a search with too many pages for numbers
EXTRA_ACTIONS = {}
for i = 1, 400 do EXTRA_ACTIONS[i] = { id = "Q" .. i, name = "q" .. i, sprite = "q.png", type = 6 } end
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
for u = 1, 18 do SB.add("BOMB", u, 1) end; SB.add("SPLITTER", -1, 1)   -- Bombs with 1 to 18 uses: 18 groups
inventory_open = true; step(3)

-- copies of Bomb: 18 groups, on two pages (18 to 3 uses, then 2 and 1); page 2 selected, an
-- 18-use Bomb stored: page 1 (where the 18-use copies are) is selected
SB.show_copies(PLAYER, "BOMB"); step(4)
click = { match = "1" }; step(4)
check(SB.selected == "9:2", "copies of Bomb, page 2")
local b = in_wand("BOMB", 18, 0); step()
set_parent(b, INV_FULL); set_slot(b, 3); step(4)
check(SB.copies_of == "BOMB" and SB.selected == "9:1" and where("BOMB").total == 19, "an 18-use Bomb stored: copies page 1, which has the 18-use copies: " .. SB.selected)

-- copies of Bomb open, a Damage stored: its page, and the copies pages close
local d = in_wand("DAMAGE", -1, 0); step()
set_parent(d, INV_FULL); set_slot(d, 4); step(4)
check(SB.selected == "2:1" and not SB.copies_of and not find("button", "Copies"), "a Damage stored: its page selected, the copies pages closed")

-- a search with 25 pages or more, its line not selected: "<" dark grey, not a button
SB.set_hide_unowned(PLAYER, false); SB.set_search(PLAYER, "q"); step(3)
click = { match = "Projectiles" }; step(3)
check(find("button", "Search Results") and SB.selected == "0:1" and #SB.layout().by_type[8] >= 25, "a search with many pages, Projectiles 1 selected")
check(not find("button", "<") and find("text", "<") and find("button", ">") and not find("button", "24"), "on its line: no numbers; < dark grey and not a button, > a button")

SB.set_search(PLAYER, ""); step(3)

-- Each line keeps the page of its that was selected last, while another line's page is selected.
-- A line with the arrows shows it: the counter, dark grey, is a button that selects it again, and
-- the arrows count from it. Here the Utility line (type 6), with the 400 unowned spells' pages
local function col(w) return w and w.color and (w.color[1] .. "," .. w.color[2] .. "," .. w.color[3]) end
local pages_u = #SB.layout().by_type[6]
check(pages_u >= 25 and SB.selected == "0:1" and find("button", "00") and col(find("button", "00")) == "0.6,0.6,0.6",
  "the Utility line has the arrows; none of its pages was selected: its counter, 00, is a dark grey button")
click = { match = ">" }; step(3); click = { match = ">" }; step(3)
check(SB.selected == "6:3" and find("text", "02") and not find("button", "02") and col(find("text", "02")) == "1,0.85,0.4",
  "> twice: Utility's page 3, the counter gold and not a button")
click = { match = "Projectiles" }; step(3)
check(SB.selected == "0:1" and find("button", "02") and col(find("button", "02")) == "0.6,0.6,0.6" and find("button", "<"),
  "Projectiles clicked: the Utility line still shows 02, dark grey, a button; < is a button too")
check(globals["spellbank2_line_pages"] == "0:1;2:1;6:3", "each line's page is saved with the run: " .. tostring(globals["spellbank2_line_pages"]))
hover_name("02"); step(12)
check(SB.shown == "6:3" and SB.selected == "0:1", "the mouse on the counter: its page is shown, as with the mouse on a page number")
hover_none(); step(3)
click = { match = "02" }; step(3)
check(SB.selected == "6:3" and find("text", "02") and not find("button", "02"), "the counter clicked: Utility's page 3 again")
click = { match = "Projectiles" }; step(3)
click = { match = ">" }; step(3)
check(SB.selected == "6:4", "Projectiles, then the Utility line's >: its page 4 (the one after the page it kept)")
click = { match = "Projectiles" }; step(3)
click = { match = "<" }; step(3)
check(SB.selected == "6:3", "and its <: the page before the one it kept")
-- a line with fewer pages than the number of the page it kept: its last page stands for it
click = { match = "Projectiles" }; step(3)
SB.line_page[6] = 99; step(3)
check(find("button", tostring(pages_u - 1)) and find("text", ">") and not find("button", ">"), "the page it kept is gone: the counter shows its last page, " .. (pages_u - 1))
click = { match = tostring(pages_u - 1) }; step(3)
check(SB.selected == "6:" .. pages_u, "and a click on it selects that page")
click = { match = "Projectiles" }; step(3)

-- a spell unlocked during the run (unowned spells shown, Show locked off): its placeholder appears
check(not page_str("0:1"):find("NUKE"), "Nuke not unlocked: no placeholder")
persistent_flags["card_unlocked_nuke"] = true; step(3)
check(page_str("0:1"):find("%-NUKE"), "unlocked: its placeholder appears: " .. page_str("0:1"))
print("\nall checks passed")

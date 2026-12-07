-- Edge cases in the pages (found by the review):
--   * "Merge uses" unticked, and a copy stored: the page its group is on is selected, so it is
--     in view;
--   * "< 00/24 >" on a line whose page isn't selected: "<" is dark grey and not a button (it
--     would lead to the page 1 it already shows);
--   * a line keeps its page while another line's page is selected, and a line with the arrows
--     shows it and goes back to it;
--   * a spell unlocked during the run, with unowned spells shown: its placeholder appears.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
-- 400 spells, for a line with too many pages for numbers
EXTRA_ACTIONS = {}
for i = 1, 400 do EXTRA_ACTIONS[i] = { id = "Q" .. i, name = "q" .. i, sprite = "q.png", type = 6 } end
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
for u = 1, 18 do SB.add("BOMB", u, 1) end; SB.add("SPLITTER", -1, 1)   -- Bombs with 1 to 18 uses: 18 groups
inventory_open = true; step(3)

-- "Merge uses" unticked: Bomb's 18 groups and Splitter on two pages (15 and 4); page 2 selected,
-- an 18-use Bomb stored: page 1 (where the 18-use copies are) is selected
settings["spellbook.merge_uses"] = false; step(4)
click = { match = "1" }; step(4)
check(SB.selected == "0:2" and SB.layout().page_of["BOMB#18"] == "0:1", "Merge uses unticked: Projectiles, page 2")
local b = in_wand("BOMB", 18, 0); step()
set_parent(b, INV_FULL); set_slot(b, 16); step(4)
check(SB.selected == "0:1" and where("BOMB").total == 19, "an 18-use Bomb stored: page 1, which has the 18-use copies: " .. SB.selected)
settings["spellbook.merge_uses"] = nil; step(4)

-- a Damage stored: its page
local d = in_wand("DAMAGE", -1, 0); step()
set_parent(d, INV_FULL); set_slot(d, 4); step(4)
check(SB.selected == "2:1", "a Damage stored: its page selected")

-- (unowned spells shown: the 400 spells' line has too many pages for numbers)
SB.set_hide_unowned(PLAYER, false); step(3)
click = { match = "Projectiles" }; step(3)
check(not find("button", "<") and find("text", "<") and find("button", ">") and not find("button", "24"),
  "a line with too many pages, none of them selected: no numbers; < dark grey and not a button, > a button")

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
-- loaded: the line's page comes back
SB.prepare(PLAYER); step(3)
check(SB.line_page[6] == 3 and SB.selected == "6:3", "saved and loaded: the Utility line's page 3 comes back")
-- a line with fewer pages than the number of the page it kept: its last page is kept instead
click = { match = "Projectiles" }; step(3)
SB.line_page[6] = 99; step(3)
check(SB.line_page[6] == pages_u, "the page it kept is gone: its last page is the one kept: " .. tostring(SB.line_page[6]))
check(find("button", tostring(pages_u - 1)) and find("text", ">") and not find("button", ">"), "the counter shows its last page, " .. (pages_u - 1))
click = { match = tostring(pages_u - 1) }; step(3)
check(SB.selected == "6:" .. pages_u, "and a click on it selects that page")
click = { match = "Projectiles" }; step(3)

-- a spell unlocked during the run (unowned spells shown, Show locked off): its placeholder appears
check(not page_str("0:1"):find("NUKE"), "Nuke not unlocked: no placeholder")
persistent_flags["card_unlocked_nuke"] = true; step(3)
check(page_str("0:1"):find("%-NUKE"), "unlocked: its placeholder appears: " .. page_str("0:1"))
print("\nall checks passed")

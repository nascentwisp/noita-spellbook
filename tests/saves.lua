-- Saving and loading: groups and the selected page. Cards shown in the row when the game was
-- saved aren't counted twice. A spell refresher refills limited-use groups, combining them
-- with full ones.
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
globals["spellbank2_stacks"] = "BOMB#3=4;DAMAGE#-1=1"
step()
check(group("BOMB", 3).count == 4 and group("DAMAGE", -1).count == 1, "loaded: " .. globals["spellbank2_stacks"])

-- saved with the inventory open, then loaded
inventory_open = true; step(3)
click = { match = "Proj. modifiers" }; step(3)
check(row_str() == "DAMAGE#-1" and globals["spellbank2_selected"] == "2:1", "Modifiers 1 shown; the selection is saved")
SB.groups, SB.selected = {}, nil
SB.prepare(PLAYER); step(3)
check(group("BOMB", 3).count == 4 and group("DAMAGE", -1).count == 1 and where("DAMAGE").total == 1,
  "loaded: the card that was in the row isn't counted twice")
check(SB.selected == "2:1" and row_str() == "DAMAGE#-1", "the selected page comes back")

-- each line's page that was selected last is saved too, and comes back; one of a page there
-- isn't (here a line with no spells) is left out
globals["spellbank2_line_pages"] = "0:1;2:1;6:4"
SB.groups, SB.selected, SB.line_page = {}, nil, {}
SB.prepare(PLAYER); step(3)
check(SB.line_page[2] == 1 and SB.line_page[0] == 1, "each line's page selected last comes back")
check(SB.line_page[6] == nil, "but not the page of a line that has none")
SB.save()
check(globals["spellbank2_line_pages"] == "0:1;2:1", "and they are saved again as they are: " .. tostring(globals["spellbank2_line_pages"]))

-- seen in play: a Spark bolt and an Unstable crystal, one copy each, both shown in the row; after
-- a save and load both were gone (the row's cards, killed while loading, are still listed by the
-- game until the end of the frame, and were taken for cards left on the cursor). Here a Spark
-- bolt and a 2-use Bomb
click = { match = "Projectiles" }; step(3)
SB.relayout(PLAYER, function()
  for _, g in pairs(SB.groups) do SB.change_count(g, -g.count) end
  SB.add("LIGHT_BULLET", -1, 1); SB.add("BOMB", 2, 1)
end); step(3)
check(row_str() == "LIGHT_BULLET#-1 BOMB#2", "one Spark bolt and one Bomb shown: " .. row_str())
for load = 1, 2 do
  SB.save(); SB.groups, SB.selected = {}, nil
  SB.prepare(PLAYER); step(3)
  check(globals["spellbank2_stacks"] == "BOMB#2=1;LIGHT_BULLET#-1=1" and row_str() == "LIGHT_BULLET#-1 BOMB#2"
    and where("LIGHT_BULLET").total == 1 and where("BOMB").total == 1,
    "loaded (" .. load .. "): one copy of each still, shown, counted once: " .. globals["spellbank2_stacks"])
end
SB.relayout(PLAYER, function()
  for _, g in pairs(SB.groups) do SB.change_count(g, -g.count) end
  SB.add("BOMB", 3, 4); SB.add("DAMAGE", -1, 1)
end); step(3)

-- spell refresher, during a drag: waits for the button
SB.relayout(PLAYER, function() SB.add("BOMB", 1, 2); SB.add("BOMB", -1, 1) end)
click = { match = "Projectiles" }; step(3)
local held = row()[1].e
press_on(1)
globals["spellbank_refresh_request"] = "r1"; step(3)
check(not ents[held].dead and group("BOMB", 1), "refresher during a drag: nothing changes yet")
mouse_down = false; hover_none(); step(4)
check(not group("BOMB", 1) and group("BOMB", 3).count == 6 and group("BOMB", -1).count == 1,
  "after the release: refilled and combined; unlimited stays unlimited")
check(where("BOMB").total == 7, "every copy counted once")

-- a saved spellbook with nothing in it, loaded over one with spells: the pages are worked out
-- again, with none of them on a page
local before = SB.layout()
globals["spellbank2_stacks"] = ""
SB.load()
local left = false
for _, page in pairs(SB.layout().by_key) do
  for _, e in ipairs(page.entries) do if e.group then left = true end end
end
check(next(SB.groups) == nil and SB.layout() ~= before and not left, "an empty spellbook loaded: no group is left on any page")

-- a run saved by an older version on a page of a kind there no longer is (search results were
-- 8, copies 9): it loads on the first page, and those lines' pages are dropped
globals["spellbank2_stacks"] = "BOMB#3=4"
globals["spellbank2_selected"] = "9:1"
globals["spellbank2_line_pages"] = "0:1;8:1;9:2"
SB.load()
check(SB.selected == "0:1" and SB.line_page[0] == 1 and SB.line_page[8] == nil and SB.line_page[9] == nil,
  "saved on a copies page by an older version: loaded on the first page, the old kinds' pages dropped")
print("\nall checks passed")

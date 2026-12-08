-- The box "Group uses": ticked, as it is to begin with, a spell has one slot whatever uses its
-- copies have left; unticked, a slot for each number of uses left (each group), with that
-- group's count, ordered by uses left as in the settings, on the same pages as before. Copies
-- taken from either are counted the same. With the search box it shows one spell's copies.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
SB.add("LIGHT_BULLET", -1, 1)
SB.add("BOMB", 3, 2); SB.add("BOMB", 1, 1); SB.add("BOMB", 0, 1)
inventory_open = true; step(3)
check(row_str() == "LIGHT_BULLET#-1 BOMB#3" and find_count("^4$"), "ticked: Bomb in one slot, 4 copies: " .. row_str())
check(find("button", "[x] Group uses") and not find("button", "Copies"), "the box is ticked to begin with")

-- unticked: a slot for each number of uses
click = { match = "[x] Group uses" }; step(4)
check(settings["spellbook.group_uses"] == false and find("button", "[ ] Group uses"), "a click unticks it, in the mod settings too")
check(row_str() == "LIGHT_BULLET#-1 BOMB#3 BOMB#1 BOMB#0", "a slot for each number of uses, most uses first: " .. row_str())
check(find_count("^2$") and not find_count("^4$") and not find_count("^1$"), "the count of each: 2 with 3 uses (the others one each, no count)")
check(SB.selected == "0:1" and find("text", "Projectiles 0"), "on the same page, with the same name")
check(where("BOMB").total == 4, "every copy counted once")

-- with unowned spells shown as well: one faded slot for a spell with no copies, whatever uses
-- it could have, and none for the numbers of uses a spell with copies has none of (chosen in
-- play: a slot for every number of uses is thousands of faded slots in the game's list)
SB.set_show_unowned(PLAYER, true); step(3)
do
  local page = " " .. page_str("0:1") .. " "
  local _, splitters = page:gsub(" %-SPLITTER ", "")
  check(splitters == 1, "a spell with no copies: one faded slot: " .. page)
  check(page:find(" BOMB#3 BOMB#1 BOMB#0 ", 1, true) and not page:find("BOMB#2", 1, true) and not page:find("-BOMB", 1, true),
    "Bomb, with copies at 3, 1 and 0 uses: those three slots, and no faded one for 2 uses: " .. page)
end
SB.set_show_unowned(PLAYER, false); step(3)

-- a copy with 3 uses into a wand: the next one in its slot
local card = row()[2].e
press_on(2); set_parent(card, WAND); set_slot(card, 1); mouse_down = false; step(4)
check(group("BOMB", 3).count == 1 and where("BOMB").wand == 1 and where("BOMB").total == 4, "one copy into a wand: 1 left with 3 uses")
check(row_str() == "LIGHT_BULLET#-1 BOMB#3 BOMB#1 BOMB#0" and not find_count("^2$"), "the next one in its slot, no count now: " .. row_str())

-- back from the wand: stored
press_on(6); mouse_down = false; set_parent(card, INV_FULL); set_slot(card, 7); step(6)
check(group("BOMB", 3).count == 2 and where("BOMB").total == 4, "back from the wand: stored")
check(row_str() == "LIGHT_BULLET#-1 BOMB#3 BOMB#1 BOMB#0" and find_count("^2$"), "in its group's slot again (2 with 3 uses): " .. row_str())

-- fewest uses first
settings["spellbook.uses_order"] = "fewest"; step(4)
check(row_str() == "LIGHT_BULLET#-1 BOMB#0 BOMB#1 BOMB#3", "fewest uses first, as set: " .. row_str())
settings["spellbook.uses_order"] = nil; step(4)

-- a group's last copy taken: its slot goes and the others close up
card = row()[3].e
press_on(3); set_parent(card, WAND); set_slot(card, 2); mouse_down = false; step(4)
check(not group("BOMB", 1) and row_str() == "LIGHT_BULLET#-1 BOMB#3 BOMB#0", "the one copy with 1 use into a wand: its slot is gone: " .. row_str())
press_on(6); mouse_down = false; set_parent(card, INV_FULL); set_slot(card, 7); step(6)
check(row_str() == "LIGHT_BULLET#-1 BOMB#3 BOMB#1 BOMB#0" and where("BOMB").total == 4, "put back: its slot is there again")

-- more slots than a page has: a second page, and a stored copy selects the page its group is on
for u = 4, 17 do SB.add("BOMB", u, 1) end; step(4)
local pages = SB.layout().by_type[0]
check(#pages == 2 and #pages[2].entries == 3, "18 slots: two pages (15 and 3: the row's last slot is left open)")
check(SB.layout().page_of["BOMB#17"] == "0:1" and SB.layout().page_of["BOMB#0"] == "0:2", "each group has its page")
local zero = in_wand("BOMB", 0, 5)
press_on(16); mouse_down = false; set_parent(zero, INV_FULL); set_slot(zero, 16); step(6)
check(group("BOMB", 0).count == 2 and SB.selected == "0:2" and row_str() == "BOMB#3 BOMB#1 BOMB#0",
  "a Bomb with 0 uses stored: its group's page, the second, is selected: " .. row_str())

-- with text in the search box: only that spell's slots
SB.set_search(PLAYER, "bomb"); step(4)
check(not page_str("0:1"):find("LIGHT_BULLET") and page_str("0:1"):find("^BOMB#17 ") and SB.selected == "0:2" and row()[2].id == "BOMB" and not row()[3],
  "\"bomb\" in the search box: Bomb's copies alone, the second page still selected, with the last two: " .. page_str("0:2"))
SB.set_search(PLAYER, ""); step(4)
check(SB.selected == "0:2" and page_str("0:1"):find("^LIGHT_BULLET"), "emptied: the selected page stays, with every spell again")

-- ticked again: one slot per spell
click = { match = "[ ] Group uses" }; step(4)
check(settings["spellbook.group_uses"] == true and SB.selected == "0:1" and row_str() == "LIGHT_BULLET#-1 BOMB#17" and find_count("^19$"),
  "ticked again: Bomb in one slot, 19 copies, on the one page left: " .. row_str())
check(where("BOMB").total == 19, "every copy counted once: " .. where("BOMB").total)

-- the mod settings: "Group uses", ticked to begin with; the right-click hint's setting is gone
load_settings()
local found, hint
for _, st in ipairs(mod_settings) do
  if st.id == "group_uses" then found = st end
  if st.id == "show_copies_hint" then hint = st end
end
check(found and found.ui_name == "Group uses" and found.value_default == true and not hint, "the mod setting \"Group uses\", on to begin with")
-- a right-click on a card does nothing
local before = SB.selected
hover_slot(1); step(); right_down = true; step(); right_down = false; hover_none(); step(4)
check(SB.selected == before and row_str() == "LIGHT_BULLET#-1 BOMB#17", "a right-click on a card: nothing changes")
print("\nall checks passed")

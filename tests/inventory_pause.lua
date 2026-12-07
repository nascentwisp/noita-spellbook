-- The game can be set to pause while the inventory is open. World updates stop then, so the
-- spellbook runs from the game's paused frames instead: OnPausedChanged says which pause it is,
-- and OnPausePreUpdate is each frame of it. On the pause screen (Escape) the spellbook doesn't
-- run, and nothing of its drawing is left on the screen.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
SB.add("LIGHT_BULLET", -1, 1); SB.add("BOMB", 3, 2); SB.add("DAMAGE", -1, 1)

-- the inventory is opened and the game pauses: from here only paused frames come
inventory_open = true; OnPausedChanged(true, true); step_paused(3)
check(row_str() == "LIGHT_BULLET#-1 BOMB#3" and find("panel") and find("button", "Projectiles"),
  "paused by the inventory: the row is filled and the panel drawn: " .. row_str())

-- a click on a page
click = { match = "Proj. modifiers" }; step_paused(3)
check(SB.selected == "2:1" and row_str() == "DAMAGE#-1", "a click on a chapter selects its page: " .. row_str())

-- a wand spell dropped into the row
local w = in_wand("SPLITTER", -1, 0)
hover_none(); step_paused(); mouse_down = true; step_paused()
set_parent(w, INV_FULL); set_slot(w, 5); mouse_down = false; step_paused(4)
check(group("SPLITTER", -1) and ents[w].dead and where("SPLITTER").total == 1, "a wand spell dropped into the row is stored")
check(globals["spellbank2_stacks"]:find("SPLITTER#-1=1", 1, true), "and saved: " .. globals["spellbank2_stacks"])

-- one of the spellbook's cards dragged onto the wand
local card = row()[3].e
check(row()[3].id == "SPLITTER", "(its page is shown: Splitter after the Bomb)")
local press_on_paused = function(slot) hover_slot(slot); step_paused(); mouse_down = true; step_paused() end
press_on_paused(3)
mouse_down = false; set_parent(card, WAND); step_paused(5)
check(not group("SPLITTER", -1) and where("SPLITTER").total == 1 and where("SPLITTER").wand == 1, "one dragged onto the wand: taken out of the spellbook, counted once")

-- the inventory closed: the game goes on, with world updates again
inventory_open = false; OnPausedChanged(false, false); step(2)
check(row_str() == "" and not find("panel"), "the inventory closed and the game going on: the row emptied, nothing drawn")
world_pickup("DAMAGE", -1); step()
check(group("DAMAGE", -1).count == 2, "a pickup is stored, as usual")

-- the pause screen: the spellbook doesn't run, and its drawing is cleared
local frame = SB.frame
OnPausedChanged(true, false)
gui_log[#gui_log + 1] = { "text", "left over from the last frame" }
world_pickup("NUKE", 1); step_paused(3)
check(SB.frame == frame and not group("NUKE", 1) and row_str() == "NUKE#1", "the pause screen: the spellbook doesn't run (a card put in the row meanwhile is left)")
check(#gui_log == 0, "and nothing of its drawing stays on the screen")
OnPausedChanged(false, false); step()
check(SB.frame == frame + 1 and group("NUKE", 1) and row_str() == "", "the game going on: it runs again, and stores the card")

-- opened again: the inventory's pause once more, after the pause screen
inventory_open = true; OnPausedChanged(true, true); step_paused(3)
check(find("panel") and row_str() ~= "", "the inventory's pause again: it runs: " .. row_str())
print("\nall checks passed")

-- Picked-up spells are stored with their group (same spell, same uses), and the page they are
-- on is selected. The game only lets the player pick one up with the inventory closed; a spell a
-- script or another mod adds while it is open goes into the row first, and is stored from there.
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
world_pickup("DAMAGE", -1); step()
check(group("DAMAGE", -1).count == 1 and row_str() == "", "picked up with the inventory closed: stored, the row stays empty")
check(SB.selected == "2:1" and printed[#printed] == "Spellbook: damage stored (Projectile modifiers 0)", "its page is selected; message: " .. printed[#printed])
world_pickup("DAMAGE", -1); world_pickup("BOMB", 3); world_pickup("BOMB", 1); step()
check(group("DAMAGE", -1).count == 2 and group("BOMB", 3).count == 1 and group("BOMB", 1).count == 1, "same uses: one group; different uses: two")
check(SB.selected == "0:1", "the last pickup's page is selected")

inventory_open = true; step(3)
check(row_str() == "BOMB#3" and find_count("^2$"), "opening the inventory shows the selected page, Bomb in one slot (2 copies): " .. row_str())
click = { match = "Proj. modifiers" }; step(3)
world_pickup("SPLITTER", -1); step(4)
check(group("SPLITTER", -1) and where("SPLITTER").total == 1 and SB.selected == "0:1" and row_str() == "BOMB#3 SPLITTER#-1",
  "added with the inventory open (by a script): stored, its page selected and shown: " .. row_str())

-- picked up on the frame the inventory is opened: the spellbook first sees it with the inventory
-- open. Stored as a pickup, with its message, and saved on that frame
inventory_open = false; step(3)
world_pickup("ACID_TRAIL", -1); inventory_open = true; step()
check(group("ACID_TRAIL", -1) and where("ACID_TRAIL").total == 1 and printed[#printed]:find("acid_trail stored"),
  "picked up as the inventory opens: stored at once, as a pickup: " .. printed[#printed])
check(globals["spellbank2_stacks"]:find("ACID_TRAIL#-1=1", 1, true), "and saved on that frame: " .. globals["spellbank2_stacks"])
print("\nall checks passed")

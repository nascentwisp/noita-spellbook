-- A spell another mod adds can have a type that isn't one of the game's eight (0 to 7): no type
-- at all, a word, a fraction, a negative number, or 8 and up. Each goes under Other, and none
-- stops the spell list from being read. (Found missing by dev/test_mutants.py: only spells with
-- one of the eight types were tested.)
dofile("tests/support/stubs.lua")
EXTRA_ACTIONS = {
  { id = "NO_TYPE", name = "no type", sprite = "a.png" },
  { id = "WORD_TYPE", name = "word type", sprite = "b.png", type = "projectile" },
  { id = "FRACTION_TYPE", name = "fraction type", sprite = "c.png", type = 2.5 },
  { id = "NEGATIVE_TYPE", name = "negative type", sprite = "d.png", type = -1 },
  { id = "EIGHT_TYPE", name = "eight type", sprite = "e.png", type = 8 },
  { id = "LAST_TYPE", name = "last type", sprite = "f.png", type = 7 },
}
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
for _, id in ipairs({ "NO_TYPE", "WORD_TYPE", "FRACTION_TYPE", "NEGATIVE_TYPE", "EIGHT_TYPE" }) do
  check(SB.info(id).type == SB.TYPE_OTHER, id .. ": taken as Other")
end
check(SB.info("LAST_TYPE").type == 7 and SB.info("LIGHT_BULLET").type == 0 and SB.info("DAMAGE").type == 2,
  "a spell with one of the eight types keeps it (0, 2, 7)")

for _, a in ipairs(EXTRA_ACTIONS) do SB.add(a.id, -1, 1) end
inventory_open = true; step(3)
local other = SB.TYPE_OTHER .. ":1"
check(page_str(other) == "NO_TYPE#-1 WORD_TYPE#-1 FRACTION_TYPE#-1 NEGATIVE_TYPE#-1 EIGHT_TYPE#-1",
  "they are on Other's page, in the order the mod listed them: " .. page_str(other))
check(page_str("7:1") == "LAST_TYPE#-1", "the spell of the last type has its own type's page")
print("ALL PASSED")

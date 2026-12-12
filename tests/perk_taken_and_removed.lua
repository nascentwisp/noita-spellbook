-- The Unlimited spells perk taken and removed, over and over (reported from play, with Black
-- hole: its slots went from four to two to one over two rounds, only the copies shown in the
-- row changing). What the game does to the cards the player carries, measured in the game
-- (GameRegenItemActionsInPlayer, which the perk's own functions call):
--   * the perk taken: a limited-uses spell becomes unlimited; one the perk never makes unlimited
--     (never_unlimited: Black hole) gets its full uses instead;
--   * the perk removed (the game's perk remover): every limited-uses spell with uses left to
--     count gets its full uses. That function leaves a card already unlimited as it is, but
--     without the perk the player carries no unlimited card of a limited-uses spell (seen in
--     play): one in a wand has its full uses at once, one on the ground stays unlimited until
--     it is picked up, and each card the spellbook placed for an unlimited Bomb read 3 uses a
--     frame later.
-- The spellbook's copies are counts, so the same is done to its groups: on taking, the ones the
-- perk leaves limited are refilled; on removing, every limited-uses spell is at full uses, the
-- unlimited copies too. A copy that arrives unlimited afterwards is kept as its card says
-- (tests/unlimited_by_mod.lua).
dofile("tests/support/stubs.lua")
EXTRA_ACTIONS = {
  { id = "HOLE", name = "Hole", sprite = "hole.png", type = 0, max_uses = 3, never_unlimited = true },
}
settings["spellbook.group_uses"] = false   -- a slot for each number of uses, as in the report
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
add_tag(WAND, "wand")

-- The game's part, as measured: the cards the player carries (the row's and the wands').
local MAX, NEVER = { BOMB = 3, HOLE = 3 }, { HOLE = true }
local function game_regen()
  local perk = comps[WORLD_STATE].f.perk_infinite_spells
  for _, parent in ipairs({ INV_FULL, WAND }) do
    for _, c in ipairs(EntityGetAllChildren(parent) or {}) do
      if EntityGetFirstComponentIncludingDisabled(c, "ItemActionComponent") then
        local id, uses = card_info(c)
        if MAX[id] and uses >= 0 then set_uses(c, (perk and not NEVER[id]) and -1 or MAX[id]) end
      end
    end
  end
end
local function take() comps[WORLD_STATE].f.perk_infinite_spells = true; game_regen() end
local function remove() comps[WORLD_STATE].f.perk_infinite_spells = false; game_regen() end
local function uses_of(id)
  local o = {}
  for _, g in ipairs(groups_of(id)) do o[#o + 1] = g.uses .. "x" .. g.count end
  return table.concat(o, " ")
end
local function both() return "Bomb " .. uses_of("BOMB") .. "; Hole " .. uses_of("HOLE") end
local function placed() local n = 0; for _, l in ipairs(SB.log_lines or {}) do if l:find("placed in slot") then n = n + 1 end end return n end

step()
SB.add("BOMB", 3, 2); SB.add("BOMB", 2, 1); SB.add("BOMB", 1, 2); SB.add("BOMB", 0, 1)
SB.add("HOLE", 3, 2); SB.add("HOLE", 2, 1); SB.add("HOLE", 1, 2); SB.add("HOLE", 0, 1)
SB.add("LIGHT_BULLET", -1, 1); SB.save()
inventory_open = true; step(3)
check(row_str() == "LIGHT_BULLET#-1 BOMB#3 BOMB#2 BOMB#1 BOMB#0 HOLE#3 HOLE#2 HOLE#1 HOLE#0", "before: " .. row_str())

-- Taken ------------------------------------------------------------------------------------
take(); step(4)
check(uses_of("BOMB") == "-1x6", "the perk taken: every Bomb unlimited: " .. uses_of("BOMB"))
check(uses_of("HOLE") == "3x6", "Hole, which the perk never makes unlimited: every copy at full uses, as the game gives the ones carried: " .. uses_of("HOLE"))
check(row_str() == "LIGHT_BULLET#-1 BOMB#-1 HOLE#3", "the row: " .. row_str())
check(where("BOMB").total == 6 and where("HOLE").total == 6 and where("LIGHT_BULLET").total == 1, "every copy counted once")
-- a copy with fewer uses stored afterwards keeps them: the refill is for the taking only
SB.add("HOLE", 1, 1); SB.save(); step(6)
check(uses_of("HOLE") == "3x6 1x1", "a Hole with 1 use stored later keeps it: " .. uses_of("HOLE"))

-- Removed ----------------------------------------------------------------------------------
remove(); step(2)
check(uses_of("BOMB") == "3x6" and uses_of("HOLE") == "3x7", "the perk removed: every copy of both at full uses, at once: " .. both())
check(row_str() == "LIGHT_BULLET#-1 BOMB#3 HOLE#3", "the row: " .. row_str())
local before = both()
step(10)
check(both() == before and where("BOMB").total == 6 and where("HOLE").total == 7, "and it stays so, every copy counted once")

-- Again, and again: the same each time ------------------------------------------------------
for round = 1, 3 do
  take(); step(4)
  check(uses_of("BOMB") == "-1x6" and uses_of("HOLE") == "3x7" and row_str() == "LIGHT_BULLET#-1 BOMB#-1 HOLE#3",
    "round " .. round .. ", taken: " .. both())
  remove(); step(4)
  check(uses_of("BOMB") == "3x6" and uses_of("HOLE") == "3x7" and row_str() == "LIGHT_BULLET#-1 BOMB#3 HOLE#3",
    "round " .. round .. ", removed: " .. both())
end
check(where("BOMB").total == 6 and where("HOLE").total == 7, "every copy counted once")

-- With a mouse button held nothing changes until it is let go ------------------------------
SB.add("HOLE", 0, 1); SB.add("BOMB", 1, 1); SB.save(); step(4)
mouse_down = true
take(); step(4)
check(uses_of("BOMB") == "3x6 1x1" and uses_of("HOLE") == "3x7 0x1", "taken with a button held: the groups wait: " .. both())
mouse_down = false; step(4)
check(uses_of("BOMB") == "-1x7" and uses_of("HOLE") == "3x8", "let go: " .. both())
SB.add("HOLE", 2, 1); SB.save(); step(4)
mouse_down = true
remove(); step(4)
check(uses_of("BOMB") == "-1x7" and uses_of("HOLE") == "3x8 2x1", "removed with a button held: the groups wait: " .. both())
mouse_down = false; step(4)
check(uses_of("BOMB") == "3x7" and uses_of("HOLE") == "3x9", "let go: " .. both())

-- With the inventory closed (the row is empty: only the groups change) ----------------------
inventory_open = false; step(3)
SB.add("HOLE", 1, 1); SB.add("BOMB", 2, 1); SB.save(); step(2)
take(); step(3)
check(uses_of("BOMB") == "-1x8" and uses_of("HOLE") == "3x10" and row_str() == "", "taken with the inventory closed: " .. both())
SB.add("HOLE", 1, 1); SB.save(); step(2)
remove(); step(3)
check(uses_of("BOMB") == "3x8" and uses_of("HOLE") == "3x11" and row_str() == "", "removed with the inventory closed: " .. both())
check(where("BOMB").total == 8 and where("HOLE").total == 11, "every copy counted once")

-- Without the perk, a Bomb left unlimited on the ground has its full uses once it is picked up:
-- the game's doing, so the card arrives with them
world_pickup("BOMB", 3); step(4)
check(uses_of("BOMB") == "3x9" and not group("BOMB", -1), "a Bomb picked up without the perk: with the others at full uses: " .. uses_of("BOMB"))
check(group("LIGHT_BULLET", -1) and group("LIGHT_BULLET", -1).count == 1, "(a spell with no limit is as it was)")

-- The perk's state last acted on is kept with the run: taken during a drag and saved, the
-- refill isn't lost on loading
check(globals["spellbank2_perk"] == "0", "kept with the run: " .. tostring(globals["spellbank2_perk"]))
take(); step(3)
check(globals["spellbank2_perk"] == "1", "and once taken: " .. tostring(globals["spellbank2_perk"]))
print("\nall checks passed")

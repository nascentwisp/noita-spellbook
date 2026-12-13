-- A spell another mod made unlimited stays unlimited in the spellbook. Reported for 1.3.2 by a
-- player with the Workshop mod "Unlimited Spells": a spell put into the spellbook had limited
-- uses from then on, also when it was put back into a wand. That mod (read on its Workshop
-- page) stops the game's gun.lua from handing a spell's max_uses to the game, so the game
-- limits no card, while gun_actions.lua, which the spellbook reads, still has the numbers, and
-- the perk isn't taken. The spellbook went by the list.
-- Now the game is asked what uses it gives a new card of the spell (SB.new_card_uses), and the
-- groups are given what the game gives its cards: with such a mod an unlimited copy stays so,
-- whatever happens, and a refresher makes a limited copy unlimited, as it does a carried one.
dofile("tests/support/stubs.lua")
GAME_MAX_USES = {}   -- the mod: the game has no limit for any spell
EXTRA_ACTIONS = {
  { id = "HOLE", name = "Hole", sprite = "hole.png", type = 0, max_uses = 3, never_unlimited = true },
}
add_tag(WAND, "wand")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
check(SB.limited_info("BOMB").max_uses == 3 and not SB.unlimited_spells(), "the spell list gives Bomb 3 uses, and the perk isn't taken")
local function uses_of(id)
  local o = {}
  for _, g in ipairs(groups_of(id)) do o[#o + 1] = g.uses .. "x" .. g.count end
  return table.concat(o, " ")
end

-- The report: an unlimited Bomb from a wand into the row, and back into the wand
inventory_open = true; step(3)
local w = in_wand("BOMB", -1, 0)
hover_none(); step(); mouse_down = true; step()
set_parent(w, INV_FULL); set_slot(w, 1); mouse_down = false; step(6)
check(uses_of("BOMB") == "-1x1", "an unlimited Bomb put in the row: stored as unlimited: " .. uses_of("BOMB"))
check(row_str() == "BOMB#-1", "the row shows it as unlimited: " .. row_str())
step(20)
check(uses_of("BOMB") == "-1x1" and row_str() == "BOMB#-1", "and it stays so")
local rep = row()[1].e
press_on(1); set_parent(rep, WAND); set_slot(rep, 1); mouse_down = false; step(6)
check(wand_cards()[1] and wand_cards()[1].id == "BOMB" and wand_cards()[1].uses == -1,
  "put back into the wand: still unlimited")
check(where("BOMB").total == 1 and where("BOMB").wand == 1, "one Bomb, in the wand, and none left lying about")

-- Picked up with the inventory closed
inventory_open = false; step(3)
world_pickup("BOMB", -1); step(4)
world_pickup("BOMB", -1); step(4)
check(uses_of("BOMB") == "-1x2", "two unlimited Bombs picked up with the inventory closed: both unlimited: " .. uses_of("BOMB"))

-- The game is asked once for a spell, not every frame
local made = cards_made
step(30)
check(cards_made == made, "the game isn't asked again while nothing changes")
local asked
for _, l in ipairs(SB.log_lines or {}) do if l:find("the game gives a new card -1 uses, the spell list 3", 1, true) then asked = l end end
check(asked, "the log says what the game answered, and what the spell list has")

-- A copy with uses left keeps them, until a spell refresher: the game then gives a carried
-- card the spell's max uses as it has them, which is none
world_pickup("BOMB", 2); step(4)
check(uses_of("BOMB") == "2x1 -1x2", "a Bomb with 2 uses picked up: kept at 2: " .. uses_of("BOMB"))
globals["spellbank_refresh_request"] = "r1"; step(4)
check(uses_of("BOMB") == "-1x3", "a spell refresher: every Bomb unlimited: " .. uses_of("BOMB"))

-- The Unlimited spells perk taken, and removed again, with copies that have uses left: one of
-- Bomb and one of Hole (which the perk never makes unlimited), stored, and the same two
-- carried in the wand. The game's part for the carried ones, as read in its program
-- (GameRegenItemActionsInPlayer): a card with uses left to count gets the spell's max uses as
-- the game has them (none, with the mod), then the perk makes it unlimited unless the spell
-- is never_unlimited. What is stored must come out the same as what is carried, each time.
clear_wand()
local carried_bomb, carried_hole = in_wand("BOMB", 2, 0), in_wand("HOLE", 2, 1)
world_pickup("BOMB", 2); step(4)
world_pickup("HOLE", 2); step(4)
check(uses_of("BOMB") == "2x1 -1x3" and uses_of("HOLE") == "2x1", "before: stored " .. uses_of("BOMB") .. "; Hole " .. uses_of("HOLE"))
local NEVER = { HOLE = true }
local function game_regen()
  local perk = comps[WORLD_STATE].f.perk_infinite_spells
  for _, c in ipairs(EntityGetAllChildren(WAND) or {}) do
    local id, uses = card_info(c)
    if uses >= 0 then uses = game_max_uses(id) end
    if perk and not NEVER[id] then uses = -1 end
    set_uses(c, uses)
  end
end
local function carried() return select(2, card_info(carried_bomb)) .. " " .. select(2, card_info(carried_hole)) end
local function same(when)
  local cb, ch = select(2, card_info(carried_bomb)), select(2, card_info(carried_hole))
  local sb, sh = groups_of("BOMB"), groups_of("HOLE")
  check(#sb == 1 and sb[1].uses == cb and #sh == 1 and sh[1].uses == ch,
    when .. ": stored as carried (Bomb " .. uses_of("BOMB") .. ", carried " .. cb .. "; Hole " .. uses_of("HOLE") .. ", carried " .. ch .. ")")
end
comps[WORLD_STATE].f.perk_infinite_spells = true; game_regen(); step(4)
same("the perk taken")
check(uses_of("BOMB") == "-1x4" and uses_of("HOLE") == "-1x1", "every copy unlimited")
comps[WORLD_STATE].f.perk_infinite_spells = false; game_regen(); step(4)
same("the perk removed")
check(uses_of("BOMB") == "-1x4" and uses_of("HOLE") == "-1x1", "still unlimited")
for round = 1, 2 do
  comps[WORLD_STATE].f.perk_infinite_spells = true; game_regen(); step(4)
  same("round " .. round .. ", taken")
  comps[WORLD_STATE].f.perk_infinite_spells = false; game_regen(); step(4)
  same("round " .. round .. ", removed")
end
-- (a copy with uses left stored after all that is kept as it is: no perk, no refresher)
world_pickup("HOLE", 1); step(4)
check(uses_of("HOLE") == "1x1 -1x1", "a Hole with 1 use stored afterwards keeps it: " .. uses_of("HOLE"))
clear_wand()

-- Saved and loaded: still unlimited
SB.save()
check(globals["spellbank2_stacks"]:find("BOMB#%-1=4"), "saved: " .. globals["spellbank2_stacks"])
SB.groups, SB.selected, SB.log_lines = {}, nil, nil
SB.prepare(PLAYER); step(6)
check(uses_of("BOMB") == "-1x4", "the run loaded: still unlimited: " .. uses_of("BOMB"))
inventory_open = true; step(6)
check(row_str():find("BOMB#-1", 1, true) and where("BOMB").total == 4, "shown so with the inventory open, every copy counted once: " .. row_str())

-- The mod turned off (the game started again without it): the game limits Bomb again, and
-- gives an unlimited card its 3 uses; so does the spellbook, at once
inventory_open = false; step(3)
GAME_MAX_USES = nil
SB.groups, SB.selected, SB.log_lines = {}, nil, nil
SB.prepare(PLAYER); step(6)
check(uses_of("BOMB") == "3x4", "without the mod: the Bombs have the 3 uses the game gives them: " .. uses_of("BOMB"))
check(uses_of("HOLE") == "3x1 1x1", "and Hole: the unlimited copy its 3, the 1-use copy as it is: " .. uses_of("HOLE"))
check(where("BOMB").total == 4 and where("BOMB").ground == 0, "every copy counted once, none left lying about")
print("\nall checks passed")

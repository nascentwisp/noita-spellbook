-- A spell made unlimited by something other than the Unlimited spells perk stays unlimited in the
-- spellbook. Reported for 1.3.2 by a player with the Workshop mod "Unlimited Spells": a spell
-- put into the spellbook had limited uses from then on, also when it was put back into a wand.
-- That mod (read on its Workshop page) stops the game's gun.lua from telling the game a spell's
-- max_uses, so the game makes every card unlimited, while gun_actions.lua, which the spellbook
-- reads, still has the number, and the perk isn't taken. The spellbook took such a copy for
-- one the perk had left behind and gave it the spell's full uses.
-- So: what a card says is kept. Only the perk being removed gives unlimited copies their uses
-- back (tests/perk_taken_and_removed.lua), and what the game itself does to a card the
-- spellbook placed is followed, as ever.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
check(SB.limited_info("BOMB").max_uses == 3 and not SB.unlimited_spells(), "the spell list gives Bomb 3 uses, and the perk isn't taken")

-- The report: an unlimited Bomb from a wand into the row, and back into the wand
inventory_open = true; step(3)
local w = in_wand("BOMB", -1, 0)
hover_none(); step(); mouse_down = true; step()
set_parent(w, INV_FULL); set_slot(w, 1); mouse_down = false; step(6)
check(group("BOMB", -1) and group("BOMB", -1).count == 1 and not group("BOMB", 3),
  "an unlimited Bomb put in the row: stored as unlimited")
check(row_str() == "BOMB#-1", "the row shows it as unlimited: " .. row_str())
step(20)
check(group("BOMB", -1) and not group("BOMB", 3) and row_str() == "BOMB#-1", "and it stays so")
local rep = row()[1].e
press_on(1); set_parent(rep, WAND); set_slot(rep, 1); mouse_down = false; step(6)
check(wand_cards()[1] and wand_cards()[1].id == "BOMB" and wand_cards()[1].uses == -1,
  "put back into the wand: still unlimited")
check(where("BOMB").total == 1 and where("BOMB").wand == 1, "one Bomb, in the wand")

-- Picked up with the inventory closed, several of them
inventory_open = false; step(3)
world_pickup("BOMB", -1); step(4)
world_pickup("BOMB", -1); step(4)
check(group("BOMB", -1) and group("BOMB", -1).count == 2 and not group("BOMB", 3),
  "two unlimited Bombs picked up with the inventory closed: both unlimited")

-- A spell refresher leaves them alone
globals["spellbank_refresh_request"] = "r1"; step(4)
check(group("BOMB", -1).count == 2 and not group("BOMB", 3), "a spell refresher: still unlimited")

-- A copy with uses left is a group of its own, as it is without such a mod
world_pickup("BOMB", 2); step(4)
check(group("BOMB", 2) and group("BOMB", 2).count == 1 and group("BOMB", -1).count == 2,
  "a Bomb with 2 uses picked up: kept at 2, beside the unlimited ones")

-- Saved and loaded: still unlimited
SB.save()
check(globals["spellbank2_stacks"]:find("BOMB#%-1=2"), "saved: " .. globals["spellbank2_stacks"])
SB.groups, SB.selected, SB.log_lines = {}, nil, nil
SB.prepare(PLAYER); step(6)
check(group("BOMB", -1) and group("BOMB", -1).count == 2 and group("BOMB", 2).count == 1 and not group("BOMB", 3),
  "the run loaded: the unlimited Bombs are still unlimited")
inventory_open = true; step(6)
check(row_str():find("BOMB#-1", 1, true) and group("BOMB", -1).count == 2, "and shown so with the inventory open: " .. row_str())
check(where("BOMB").total == 4, "every copy counted once (" .. where("BOMB").total .. ")")

-- What the game does to a card is still followed. Without such a mod and without the perk, the
-- game gives a card placed as unlimited its full uses a frame later (seen in play): the copy
-- is then stored as what the card says.
local function shown_unlimited()
  for _, c in pairs(row()) do if c.id == "BOMB" and c.uses == -1 then return c.e end end
end
for _ = 1, 30 do
  local e = shown_unlimited()
  if e then set_uses(e, 3) end   -- (the game)
  step()
end
check(not group("BOMB", -1) and group("BOMB", 3) and group("BOMB", 3).count == 2,
  "the game gives each unlimited card it is shown 3 uses: the copies are stored with 3")
check(where("BOMB").total == 4 and group("BOMB", 2).count == 1, "every copy counted once")
print("\nall checks passed")

-- With the multiplayer mod Entangled Worlds, a spell another player dropped is, on this player's
-- side, a copy that mod manages: it has the tag "ew_des". Entangled Worlds looks at its copies
-- every so often (it may be a few frames late); when it finds one in this player's inventory it
-- takes the tag off and tells the owner to remove the original. A copy that is dead by then is
-- taken for lost and made again from the owner's data, so the spell stays on the ground.
-- Reported on GitHub (Spellbook 1.1.0, Entangled Worlds 1.6.8): the Spellbook stored such a spell
-- and killed its card the frame it was picked up, so every pickup duplicated it.
-- The Spellbook leaves a card with that tag alone, like an item in the row (no card is put in
-- its slot), and stores it once the tag is gone.
-- A wand another player dropped has the tag too until that mod has taken it over (seen with two
-- games: gone by the time the wand was looked at). Store all leaves such a wand alone until then.
-- The last guard is SB.remove_card, the one place the mod removes a spell card: it never removes
-- one that has the tag, or whose wand has it.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
comps[EntityGetFirstComponentIncludingDisabled(PLAYER, "Inventory2Component")].f.mActiveItem = WAND
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()

-- picked up with the inventory closed: the copy is left in the row, alive, not counted yet
local c = world_pickup("DAMAGE", -1)
add_tag(c, "ew_des")
step(5)
check(not ents[c].dead and EntityGetParent(c) == INV_FULL and not group("DAMAGE", -1),
  "another player's spell picked up: its card is left alive in the row, and nothing is stored yet")
local logged = 0
for _, line in ipairs(SB.log_lines or {}) do if line:find("Entangled Worlds") then logged = logged + 1 end end
check(logged == 1, "the log says once that it is waiting for Entangled Worlds: " .. logged)

-- Entangled Worlds takes it over (the tag goes): now it is stored, once
tags[c]["ew_des"] = nil
step(3)
check(ents[c].dead and group("DAMAGE", -1).count == 1 and where("DAMAGE").total == 1 and row_str() == "",
  "Entangled Worlds has taken it over (the tag is gone): stored once, its card removed")
check(printed[#printed] == "Spellbook: damage stored (Projectile modifiers 0)", "with the usual message: " .. printed[#printed])

-- the inventory opened while a copy waits: it stays where it is, no spell is put under it, and
-- it is stored when the tag goes
SB.add("LIGHT_BULLET", -1, 1); SB.add("BOMB", 3, 1)
local d = world_pickup("BOMB", 3)
add_tag(d, "ew_des")
step(2)
inventory_open = true; click = nil; step(4)
SB.switch_page(PLAYER, "0:1"); step(4)
local r = row()
check(not ents[d].dead and r[1] and r[1].e == d and r[2] and r[2].id == "LIGHT_BULLET" and r[3] and r[3].id == "BOMB" and group("BOMB", 3).count == 1,
  "the inventory opened while it waits: the copy stays in slot 1, the page's spells are from slot 2, and it isn't counted: " .. row_str())
tags[d]["ew_des"] = nil
step(5)
r = row()
check(ents[d].dead and group("BOMB", 3).count == 2 and where("BOMB").total == 2 and r[1] and r[1].id == "LIGHT_BULLET" and r[2] and r[2].id == "BOMB",
  "the tag gone: stored (2 Bombs now), and the page is back in slots 1 and 2: " .. row_str())

-- another player's wand, just picked up: Store all is grey and says why, and does nothing if
-- used anyway (a shortcut); once the tag is gone it works
effects.EDIT_WANDS_EVERYWHERE = 1
local s1 = in_wand("SPLITTER", -1, 0); in_wand("SPLITTER", -1, 1)
add_tag(WAND, "ew_des")
step(3)
local WHY = "^Entangled Worlds has not handed this wand over yet$"
local function greyed(label, why)
  local tip = false
  for _, w in ipairs(gui_log) do if w[1] == "tooltip" and w[2]:find(why) and w[3] == "" then tip = true end end
  return find("text", label) ~= nil and not find("button", label) and tip
end
check(greyed("Held wand", WHY) and greyed("All wands", "^Entangled Worlds has not handed one of your wands over yet$"),
  "another player's wand, not handed over yet: both Store all buttons are grey text, the tooltip says why")
SB.from_wands(PLAYER, "held"); step(3)
check(#(EntityGetAllChildren(WAND) or {}) == 2 and not group("SPLITTER", -1) and printed[#printed]:find("Entangled Worlds"),
  "Held wand used anyway: nothing taken, a message says why: " .. printed[#printed])
SB.from_wands(PLAYER, "all"); step(3)
check(#(EntityGetAllChildren(WAND) or {}) == 2 and not group("SPLITTER", -1), "All wands used anyway: nothing taken")

-- the last guard: the mod's one function that removes a card refuses such a card, whoever asks
check(SB.other_mod_has(s1) == "Entangled Worlds" and SB.other_mod_has(WAND) == "Entangled Worlds",
  "a card in another player's wand counts as that mod's, like the wand")
check(SB.remove_card(s1) == false and not ents[s1].dead and EntityGetParent(s1) == WAND,
  "SB.remove_card refuses it: the card is alive and still in the wand")

tags[WAND]["ew_des"] = nil
step(2)
check(find("button", "Held wand") ~= nil and find("button", "All wands") ~= nil, "the tag gone: both are buttons again")
click = { match = "Held wand" }; step(3); click = nil
check(group("SPLITTER", -1).count == 2 and #(EntityGetAllChildren(WAND) or {}) == 0 and where("SPLITTER").total == 2,
  "Held wand: its two spells are stored, once each")
print("\nall checks passed")

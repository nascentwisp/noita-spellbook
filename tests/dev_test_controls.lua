-- The dev tools' test controls for the uses of spells (dev/spellbook_dev/in_spellbook.lua). They
-- aren't part of the released mod: init.lua loads that file only while the mod "Spellbook dev
-- tools" is enabled, and it then runs in here, where it can reach SB. With the inventory open
-- it draws a few buttons at the bottom left of the screen:
--   * take or remove the Unlimited spells perk (what the perk's own script does: the world
--     state's perk_infinite_spells, and the game's GameRegenItemActionsInPlayer);
--   * spawn a spell refresher where the player stands, to be picked up as any other;
--   * give copies of a limited-uses spell with various numbers of uses left, as pickups, one
--     at a time;
--   * Undo: the perk, and the uses of every copy in the spellbook and in the wands, as they
--     were before the last of the first two was pressed.
-- Nothing is done while a mouse button is held. What is checked here above all: Undo changes
-- the uses of copies and never how many there are.
dofile("tests/support/stubs.lua")
mods_enabled.spellbook_dev = true
EXTRA_ACTIONS = {
  { id = "BLACK_HOLE", name = "Black hole", sprite = "hole.png", type = 0, max_uses = 3, never_unlimited = true },
}
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")

-- The game, as far as the controls use it ---------------------------------------------------
local MAX = { BOMB = 3, NUKE = 1, BLACK_HOLE = 3 }
local NEVER = { BLACK_HOLE = true }
-- (the game's own words for it, in the perk's script: "this goes through the items player is
-- holding and sets their uses_remaining": full uses, or unlimited with the perk)
local regens = 0
function GameRegenItemActionsInPlayer(player)
  regens = regens + 1
  local perk = comps[WORLD_STATE].f.perk_infinite_spells
  for _, parent in ipairs({ INV_FULL, WAND }) do
    for _, c in ipairs(EntityGetAllChildren(parent) or {}) do
      if EntityGetFirstComponentIncludingDisabled(c, "ItemActionComponent") then
        local id = card_info(c)
        if MAX[id] then set_uses(c, (perk and not NEVER[id]) and -1 or MAX[id]) end
      end
    end
  end
end
local run_flags, loaded = {}, {}
function GameAddFlagRun(f) run_flags[f] = true end
function GameRemoveFlagRun(f) run_flags[f] = nil end
function EntityLoad(file, x, y) loaded[#loaded + 1] = { file, x, y }; return new_entity("loaded") end
function EntityCreateNew(name) return new_entity(name) end
function EntityAddTag(e, t) add_tag(e, t) end
function EntityAddChild(parent, e) set_parent(e, parent) end
-- (the player picking the refresher up: the game's script, and the line the mod appends to it)
local function refresher_picked_up()
  GameRegenItemActionsInPlayer(PLAYER)
  globals["spellbank_refresh_request"] = tostring(frame_num) .. "_refresher"
end
local function perk_icons()
  local n = 0
  for _, c in ipairs(EntityGetAllChildren(PLAYER) or {}) do
    if EntityGetFirstComponentIncludingDisabled(c, "UIIconComponent") then n = n + 1 end
  end
  return n
end
local function perk() return comps[WORLD_STATE].f.perk_infinite_spells end
local function press(label) check(find("button", label) ~= nil, "(the button: " .. label .. ")"); click = { match = label } end
local function bombs()
  local o = {}
  for _, g in ipairs(groups_of("BOMB")) do o[#o + 1] = g.uses .. "x" .. g.count end
  return table.concat(o, " ")
end

local TAKE, REMOVE, REFRESHER = "Take the Unlimited spells perk", "Remove the Unlimited spells perk", "Spawn a spell refresher"
local GIVE_BOMB = "Give 6 bomb: 3, 3, 2, 1, 1, 0 uses"

step()
check(find("button", TAKE) ~= nil, "(the first frame draws them once, so an error in the drawing is in the log from the start)")
SB.add("BOMB", 3, 2); SB.add("BOMB", 1, 1); SB.add("BOMB", 0, 1); SB.add("BLACK_HOLE", 2, 1); SB.add("LIGHT_BULLET", -1, 1); SB.save()
add_tag(WAND, "wand")
local wand_bomb = in_wand("BOMB", 2, 0)
step(2)
check(not find_text("Dev tools") and not find("button", TAKE), "the inventory closed: no controls")
inventory_open = true; step(3)
check(find_text("^Dev tools: uses of spells$") and find("button", TAKE) and find("button", REFRESHER) and find("button", GIVE_BOMB)
  and find("button", "Give 6 Black hole: 3, 3, 2, 1, 1, 0 uses") and find("text", "Nothing to undo"),
  "the inventory open: the perk, the refresher, a Give for each test spell the game has, and nothing to undo")
check(not find_text("^Give 6 Firebolt"), "(a test spell this game doesn't have gets no button)")
check(bombs() == "3x2 1x1 0x1" and where("BOMB").total == 5, "before: " .. bombs())

-- A spell refresher, and Undo ------------------------------------------------------------------
press(REFRESHER); step(2)
check(#loaded == 1 and loaded[1][1] == "data/entities/items/pickup/spell_refresh.xml", "Spawn a spell refresher: the game's own refresher, where the player stands")
check(bombs() == "3x2 1x1 0x1", "(nothing yet: it has to be picked up)")
refresher_picked_up(); step(4)
check(bombs() == "3x4" and group("BLACK_HOLE", 3) and card_info(wand_bomb) == "BOMB" and select(2, card_info(wand_bomb)) == 3,
  "picked up: every copy full, the wand's too: " .. bombs())
-- Undo waits while a mouse button is held
press("Undo: spell refresher"); mouse_down = true; step(3)
check(bombs() == "3x4", "Undo with a mouse button held: nothing yet")
mouse_down = false; step(4)
check(bombs() == "3x2 1x1 0x1" and group("BLACK_HOLE", 2) and group("BLACK_HOLE", 2).count == 1 and not group("BLACK_HOLE", 3),
  "let go: the spellbook's copies have the uses they had: " .. bombs())
check(select(2, card_info(wand_bomb)) == 2, "and the wand's copy")
check(where("BOMB").total == 5 and where("BLACK_HOLE").total == 1 and where("LIGHT_BULLET").total == 1, "every copy counted once")
check(row_str():find("BOMB#3") and find("text", "Nothing to undo"), "the row is filled again, and there is nothing more to undo: " .. row_str())

-- The Unlimited spells perk, and Undo ---------------------------------------------------------
local before = regens
press(TAKE); step(5)
check(perk() == true and regens == before + 1 and run_flags["PERK_PICKED_UNLIMITED_SPELLS"] and perk_icons() == 1,
  "Take the perk: the world state's perk_infinite_spells, the game's cards made unlimited, the run's flag and the perk's icon")
check(bombs() == "-1x4" and group("BLACK_HOLE", 2) and select(2, card_info(wand_bomb)) == -1 and where("BOMB").total == 5,
  "the spellbook's Bombs are unlimited, Black hole (never unlimited) is not: " .. bombs())
check(find("button", REMOVE) and not find("button", TAKE), "the button is now Remove")
press(REMOVE); step(5)
check(perk() == false and not run_flags["PERK_PICKED_UNLIMITED_SPELLS"] and perk_icons() == 0, "Remove the perk: all three undone")
check(where("BOMB").total == 5 and where("BLACK_HOLE").total == 1, "every copy still counted once, whatever uses they have now")
-- two steps back: the removal, then the taking
press("Undo: perk removed"); step(5)
check(perk() == true and perk_icons() == 1 and bombs() == "-1x4" and select(2, card_info(wand_bomb)) == -1 and where("BOMB").total == 5,
  "Undo: the perk is on again, the copies unlimited as they were: " .. bombs())
press("Undo: perk taken"); step(5)
check(perk() == false and perk_icons() == 0 and not run_flags["PERK_PICKED_UNLIMITED_SPELLS"], "Undo again: the perk is off")
check(bombs() == "3x2 1x1 0x1" and group("BLACK_HOLE", 2).count == 1 and select(2, card_info(wand_bomb)) == 2 and where("BOMB").total == 5,
  "and every copy has the uses it had before it was taken: " .. bombs())
step(10)
check(bombs() == "3x2 1x1 0x1" and where("BOMB").total == 5, "and it stays so")

-- Undo changes uses, never how many copies there are -------------------------------------------
press(REFRESHER); step(2); refresher_picked_up(); step(4)
SB.add("BOMB", 3, 1); SB.save()          -- one more copy since
EntityKill(wand_bomb); step(2)           -- and the wand's copy gone
press("Undo: spell refresher"); step(5)
check(where("BOMB").book == 5 and bombs() == "3x3 1x1 0x1", "a copy more than then: it keeps its uses, the others get theirs back: " .. bombs())
check(SB.dev.error == nil, "no error in the controls: " .. tostring(SB.dev.error))

-- Give ------------------------------------------------------------------------------------------
press(GIVE_BOMB); step(60)
check(bombs() == "3x5 2x1 1x3 0x2" and where("BOMB").total == 11 and where("BOMB").loose == 0,
  "Give 6 Bombs with the inventory open: each stored with its uses: " .. bombs())
-- with the inventory closed right after the click: the rest arrive as pickups
press("Give 6 Black hole: 3, 3, 2, 1, 1, 0 uses"); step(2)
inventory_open = false; step(60)
check(where("BLACK_HOLE").book == 7 and group("BLACK_HOLE", 3).count == 2 and group("BLACK_HOLE", 2).count == 2
  and group("BLACK_HOLE", 1).count == 2 and group("BLACK_HOLE", 0).count == 1 and where("BLACK_HOLE").loose == 0,
  "Give with the inventory then closed: all six stored")
check(SB.dev.error == nil, "no error in the controls: " .. tostring(SB.dev.error))
print("\nall checks passed")

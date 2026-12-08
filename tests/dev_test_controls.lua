-- The dev tools' test controls for the uses of spells (dev/spellbook_dev/test_controls.lua). They
-- aren't part of the mod: the dev tools' own mod loads that file, in a Lua of its own, and calls
-- its test_controls_frame() each frame, after Spellbook's frame (it is the later mod). Here the
-- file is loaded beside Spellbook and called the same way. With the inventory open it draws a
-- few buttons at the bottom left of the screen:
--   * take the Unlimited spells perk: the perk's own function, the run's flag, the perk's icon;
--   * remove it, as the game's perk remover does for a perk: the flag and the pickup count
--     cleared, the perk's own func_remove, its icon killed;
--   * spawn a spell refresher where the player stands, to be picked up as any other;
--   * give copies of a limited-uses spell with various numbers of uses left, as pickups, one
--     at a time.
-- Nothing is done while a mouse button is held. There is no way here to put uses back.
dofile("tests/support/stubs.lua")
EXTRA_ACTIONS = {
  { id = "BLACK_HOLE", name = "Black hole", sprite = "hole.png", type = 0, max_uses = 3, never_unlimited = true },
}
add_tag(PLAYER, "player_unit")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
check(io.open("init.lua"):read("*a"):find("spellbook_dev", 1, true) == nil, "the mod's init.lua loads nothing of the dev tools")

-- The game, as far as the controls use it ---------------------------------------------------
local MAX = { BOMB = 3, NUKE = 1, BLACK_HOLE = 3 }
local NEVER = { BLACK_HOLE = true }
-- (the game's own words for it, in the perk's script: "this goes through the items player is
-- holding and sets their uses_remaining": full uses, or unlimited with the perk; a card
-- already unlimited is left so, measured in the game)
function GameRegenItemActionsInPlayer(player)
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
-- the game's entry for the perk (data/scripts/perks/perk_list.lua), as far as it matters here:
-- both functions set the world state and call GameRegenItemActionsInPlayer
local calls = {}
perk_list = {
  { id = "EXTRA_PERK" },
  { id = "UNLIMITED_SPELLS", ui_name = "$perk_unlimited_spells", ui_description = "$perkdesc_unlimited_spells",
    ui_icon = "data/ui_gfx/perk_icons/unlimited_spells.png",
    func = function(item, who, name)
      calls[#calls + 1] = "func"
      comps[WORLD_STATE].f.perk_infinite_spells = true
      GameRegenItemActionsInPlayer(who)
    end,
    func_remove = function(who)
      calls[#calls + 1] = "func_remove"
      comps[WORLD_STATE].f.perk_infinite_spells = false
      GameRegenItemActionsInPlayer(who)
    end },
}
function get_perk_picked_flag_name(id) return "PERK_PICKED_" .. id end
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
-- another perk's icon, which the removal must leave alone
local other_icon = new_entity("", PLAYER)
add_comp(other_icon, "UIIconComponent", { icon_sprite_file = "data/ui_gfx/perk_icons/extra_perk.png" })
add_tag(other_icon, "perk_entity")
local function perk_icons(file)
  local n = 0
  for _, c in ipairs(EntityGetAllChildren(PLAYER) or {}) do
    local ui = EntityGetFirstComponentIncludingDisabled(c, "UIIconComponent")
    if ui and comps[ui].f.icon_sprite_file == file then n = n + 1 end
  end
  return n
end
local ICON, OTHER_ICON = "data/ui_gfx/perk_icons/unlimited_spells.png", "data/ui_gfx/perk_icons/extra_perk.png"
local FLAG = "PERK_PICKED_UNLIMITED_SPELLS"
local function perk() return comps[WORLD_STATE].f.perk_infinite_spells end
local function press(label) check(find("button", label) ~= nil, "(the button: " .. label .. ")"); click = { match = label } end
local function bombs()
  local o = {}
  for _, g in ipairs(groups_of("BOMB")) do o[#o + 1] = g.uses .. "x" .. g.count end
  return table.concat(o, " ")
end

dofile("dev/spellbook_dev/test_controls.lua")
local spellbooks_frame = OnWorldPostUpdate
function OnWorldPostUpdate() spellbooks_frame(); test_controls_frame() end

local TAKE, REMOVE, REFRESHER = "Take the Unlimited spells perk", "Remove the Unlimited spells perk", "Spawn a spell refresher"
local GIVE_BOMB = "Give 6 bomb: 3, 3, 2, 1, 1, 0 uses"

step()
check(find("button", TAKE) ~= nil, "(the first frame draws them once, so an error in the drawing shows from the start)")
SB.add("BOMB", 3, 2); SB.add("BOMB", 1, 1); SB.add("BOMB", 0, 1); SB.add("BLACK_HOLE", 2, 1); SB.add("LIGHT_BULLET", -1, 1); SB.save()
add_tag(WAND, "wand")
local wand_bomb = in_wand("BOMB", 2, 0)
step(2)
check(not find_text("Dev tools") and not find("button", TAKE), "the inventory closed: no controls")
inventory_open = true; step(3)
check(find_text("^Dev tools: uses of spells$") and find("button", TAKE) and find("button", REFRESHER) and find("button", GIVE_BOMB)
  and find("button", "Give 6 Black hole: 3, 3, 2, 1, 1, 0 uses"),
  "the inventory open: the perk, the refresher, and a Give for each test spell the game has")
check(not find_text("^Give 6 Firebolt") and not find_text("[Uu]ndo"), "(a test spell this game doesn't have gets no button; there is no Undo)")
check(bombs() == "3x2 1x1 0x1" and where("BOMB").total == 5, "before: " .. bombs())

-- A spell refresher ----------------------------------------------------------------------------
press(REFRESHER); step(2)
check(#loaded == 1 and loaded[1][1] == "data/entities/items/pickup/spell_refresh.xml", "Spawn a spell refresher: the game's own refresher, where the player stands")
check(bombs() == "3x2 1x1 0x1", "(nothing yet: it has to be picked up)")
refresher_picked_up(); step(4)
check(bombs() == "3x4" and group("BLACK_HOLE", 3) and select(2, card_info(wand_bomb)) == 3 and where("BOMB").total == 5,
  "picked up: every copy full, the wand's too: " .. bombs())

-- The Unlimited spells perk taken, then removed as the game's perk remover does ---------------
press(TAKE); mouse_down = true; step(3)
check(perk() == false and #calls == 0, "Take with a mouse button held: nothing yet")
mouse_down = false; step(5)
check(perk() == true and #calls == 1 and calls[1] == "func" and run_flags[FLAG] and globals[FLAG .. "_PICKUP_COUNT"] == "1" and perk_icons(ICON) == 1,
  "let go: the perk's own function, the run's flag, the pickup count and the perk's icon")
check(bombs() == "-1x4" and group("BLACK_HOLE", 3) and select(2, card_info(wand_bomb)) == -1 and where("BOMB").total == 5,
  "the spellbook's Bombs are unlimited, Black hole (never unlimited) is not: " .. bombs())
check(find("button", REMOVE) and not find("button", TAKE), "the button is now Remove")
press(REMOVE); step(5)
check(perk() == false and #calls == 2 and calls[2] == "func_remove", "Remove: the perk's own func_remove, as the game's perk remover calls it")
check(not run_flags[FLAG] and globals[FLAG .. "_PICKUP_COUNT"] == "0" and perk_icons(ICON) == 0, "the run's flag and the pickup count cleared, the perk's icon gone")
check(perk_icons(OTHER_ICON) == 1, "another perk's icon is left alone")
check(where("BOMB").total == 5 and where("BLACK_HOLE").total == 1 and where("LIGHT_BULLET").total == 1, "every copy still counted once, whatever uses they have now")
check(find("button", TAKE) and not find("button", REMOVE), "the button is Take again")

-- Give ------------------------------------------------------------------------------------------
local had = where("BOMB").book
press(GIVE_BOMB); step(60)
check(where("BOMB").book == had + 6 and where("BOMB").loose == 0, "Give 6 Bombs with the inventory open: all six stored, one at a time: " .. bombs())
check(group("BOMB", 2) and group("BOMB", 2).count == 1 and group("BOMB", 0) and group("BOMB", 1), "with their uses: " .. bombs())
-- with the inventory closed right after the click: the rest arrive as pickups
local holes = where("BLACK_HOLE").book
press("Give 6 Black hole: 3, 3, 2, 1, 1, 0 uses"); step(2)
inventory_open = false; step(60)
check(where("BLACK_HOLE").book == holes + 6 and where("BLACK_HOLE").loose == 0 and group("BLACK_HOLE", 0).count == 1 and group("BLACK_HOLE", 1).count == 2,
  "Give with the inventory then closed: all six stored")
print("\nall checks passed")

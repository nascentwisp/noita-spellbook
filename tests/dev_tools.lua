-- The development tools (dev/dev_tools.lua): loaded only while the "Spellbook dev tools" mod is
-- enabled, and only if the file is there. A line of DEV buttons in the inventory: an always-cast spell onto the held wand
-- and off it again, a copy of every spell on the page shown that you have none of, and the state
-- written to the log.
local function load_mod(dev_mod)
  dofile("tests/stubs.lua")
  add_tag(WAND, "wand")
  add_comp(WAND, "AbilityComponent", { ["gun_config.deck_capacity"] = 3 })
  add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
  comps[EntityGetFirstComponentIncludingDisabled(PLAYER, "Inventory2Component")].f.mActiveItem = WAND
  function ModIsEnabled(id) return dev_mod and id == "spellbook_dev" end
  function ModDoesFileExist(p) return p == "mods/spellbook/dev/dev_tools.lua" end
  function EntityAddChild(p, c) set_parent(c, p) end
  function EntitySetComponentsWithTagEnabled() end
  function ComponentObjectSetValue2(c, obj, field, v) comps[c].f[obj .. "." .. field] = v end
  SB = nil
  dofile(MOD_ROOT .. "init.lua")
  dofile("tests/helpers.lua")
  print = function() end
end
local real_print = print

-- without the dev tools mod: not loaded
load_mod(false)
step(); inventory_open = true; step(3)
print = real_print
check(SB.dev_draw == nil and not find_text("^DEV:"), "without the dev tools mod: no development tools")

-- with it enabled
load_mod(true)
settings["spellbook.hide_unowned"] = false
step()
SB.add("LIGHT_BULLET", -1, 1)
inventory_open = true; step(3)
print = real_print
check(SB.dev_draw ~= nil and find_text("^DEV:") and find("button", "Always cast +"), "with it: a line of DEV buttons in the inventory")
print = function() end

local ability = EntityGetFirstComponentIncludingDisabled(WAND, "AbilityComponent")
local function capacity() return comps[ability].f["gun_config.deck_capacity"] end
in_wand("DAMAGE", -1, 0); step()
click = { match = "Always cast +" }; step(2)
local cards, usable, always = SB.wand_layout(WAND)
print = real_print
check(always == 1 and capacity() == 4 and usable == 3 and #cards == 1, "Always cast +: the held wand has an always-cast spell and one more of capacity, its 3 slots as before")
check(SB.wand_card_at(PLAYER, 35, 90) ~= nil, "(the spell in its first slot is still found under the mouse)")
print = function() end
click = { match = "Always cast -" }; step(2)
cards, usable, always = SB.wand_layout(WAND)
print = real_print
check(always == 0 and capacity() == 3 and #cards == 1 and SB.wand_card_at(PLAYER, 35, 90) ~= nil, "Always cast -: gone again, the capacity back")

-- Own this page: every spell on the page shown that you have none of
check(page_str("0:1"):find("%-BOMB") and page_str("0:1"):find("%-SPLITTER"), "the page shown has spells you own none of")
print = function() end
click = { match = "Own this page" }; step(3)
print = real_print
check(not page_str("0:1"):find("%-%u") and group("BOMB", 3) and group("BOMB", 3).count == 1 and group("SPLITTER", -1).count == 1,
  "Own this page: one copy of each (a limited-uses spell with its full uses)")
check(group("LIGHT_BULLET", -1).count == 1 and row()[1] ~= nil, "the ones you had are as they were, and the row shows the page")

print = function() end
click = { match = "Log state" }; step(2)
print = real_print
local log = table.concat(SB.log_lines, "\n")
check(log:find("dev: wand 1 %(held%), entity %d+, slots 3, always%-cast 0, spells by slot: 1:DAMAGE") and log:find("dev: row: 1:LIGHT_BULLET"), "Log state: the wands and the row in the log")
print("\nall checks passed")

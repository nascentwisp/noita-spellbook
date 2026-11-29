-- The "Upon storing a spell" setting ("Switch to that spell's page" to begin with). With "Keep the
-- currently selected page", storing a spell leaves the page shown as it was; the message for a pickup still says which page the spell went to.
dofile("tests/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "AbilityComponent", { ["gun_config.deck_capacity"] = 10 })
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
effects.EDIT_WANDS_EVERYWHERE = 1
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
local function over_wand_slot(slot) hover_none(); mouse_at_ui(26 + (slot - 1) * 20 + 9, 81 + 9) end

-- the setting: on to begin with
local real_dofile = dofile
dofile = function(p) if p:match("mod_settings") then return end return real_dofile(p) end
real_dofile("settings.lua")
dofile = real_dofile
local found
for _, st in ipairs(mod_settings) do if st.id == "on_store" then found = st end end
check(found and found.ui_name == "Upon storing a spell" and found.value_default == "switch"
  and found.values[1][1] == "switch" and found.values[1][2] == "Switch to that spell's page"
  and found.values[2][1] == "keep" and found.values[2][2] == "Keep the currently selected page", "the setting is there: Switch to that spell's page to begin with")

step()
SB.add("SPLITTER", -1, 1)
settings["spellbook.on_store"] = "keep"
world_pickup("DAMAGE", -1); step()
check(group("DAMAGE", -1) and SB.selected == "0:1", "Keep: picked up with the inventory closed: Projectiles 1 stays selected")
check(printed[#printed] == "Spellbook: damage stored (Projectile modifiers 0)", "the message says the page it went to: " .. printed[#printed])

inventory_open = true; step(3)
local w = in_wand("BOMB", 3, 0)
hover_none(); step(); mouse_down = true; step()
set_parent(w, INV_FULL); set_slot(w, 5); mouse_down = false; step(4)
click = { match = "Projectile modifiers" }; step(3)
check(SB.selected == "2:1", "Projectile modifiers 1 selected by clicking it")
local w2 = in_wand("LIGHT_BULLET", -1, 2); step()
hover_none(); step(); mouse_down = true; step()
set_parent(w2, INV_FULL); set_slot(w2, 5); mouse_down = false; step(4)
check(group("LIGHT_BULLET", -1) and where("LIGHT_BULLET").total == 1, "Keep: a wand spell dropped into the row: stored")
check(SB.selected == "2:1" and SB.shown == "2:1" and row_str() == "DAMAGE#-1", "and Projectile modifiers 1 stays shown: " .. row_str())

local w3 = in_wand("TELEPORT_PROJECTILE", -1, 3); step()
over_wand_slot(4); step()
mouse_down = true; step(); mouse_down = false; step(3)
mouse_down = true; step(); mouse_down = false; step(4)
check(ents[w3].dead and group("TELEPORT_PROJECTILE", -1) and SB.selected == "2:1", "Keep: a double-clicked wand spell: stored, the page stays")

-- Switch again: storing selects the spell's page
settings["spellbook.on_store"] = "switch"
local w4 = in_wand("BOMB", 3, 6); step()
hover_none(); step(); mouse_down = true; step()
set_parent(w4, INV_FULL); set_slot(w4, 5); mouse_down = false; step(4)
check(SB.selected == "0:1" and SB.shown == "0:1", "Switch: dropped into the row, Projectiles 1 selected and shown")
print("\nall checks passed")

-- The mod settings menu: the button "Reset all settings", and the settings carried over from
-- an older version ("Hide unowned spells" and its shortcut, to 1.2.2, are now "Show unowned
-- spells").
dofile("tests/support/stubs.lua")
settings["spellbook.show_unowned"] = nil   -- (as it is to begin with)
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
step()
load_settings()
local by_id, order = {}, {}
for i, st in ipairs(mod_settings) do if st.id then by_id[st.id], order[st.id] = st, i end end

-- The order of the first settings (the author's own): "Group uses" right above the setting for
-- which of a slot's copies is shown, then "Show unowned spells" and "Show locked spells"
local FIRST = { "merge_categories", "group_uses", "uses_order", "show_unowned", "show_locked", "only_faves", "faves", "on_store" }
for i, id in ipairs(FIRST) do check(order[id] == i, "setting " .. i .. " in the menu is " .. id .. " (it is number " .. tostring(order[id]) .. ")") end

-- Reset all settings: after every setting, above the log
local reset = by_id.reset_all
check(reset and reset.not_setting and reset.ui_name == "Reset all settings", "the menu has a line \"Reset all settings\", which isn't a setting itself")
for id, i in pairs(order) do
  local st = by_id[id]
  if not st.not_setting and not st.hidden then check(i < order.reset_all, id .. " is above it") end
end
check(order.reset_all < order.heading_log and order.reset_all < order.version, "it is above the log and the version")
local TIP = "This button resets every setting of the mod to its default,\nincluding the keyboard shortcuts and the panel's position and size."
for line in (TIP .. "\n"):gmatch("(.-)\n") do check(#line <= 74, "its tooltip's lines fit in the menu: " .. #line) end
local function draw() gui_log = {}; reset.ui_fn("spellbook", 1, false, 1, reset) end

-- every setting at its default: plain grey text, its tooltip saying so
draw()
local text = find("text", "Reset all settings")
check(text and not find("button", "Reset all settings") and find_tip(TIP, "^%(Every setting is already at its default%.%)$"),
  "nothing changed: greyed out (plain grey text), its tooltip saying so")
-- (a tick box that was never touched has no value: that is its default too)
check(settings["spellbook.merge_categories"] == nil, "(Merge chapters has no value yet)")

-- settings changed: a button. Each kind of setting, a shortcut, and the panel's place and size
local CHANGED = {
  merge_categories = true, group_uses = false, show_unowned = false, show_locked = true, uses_order = "fewest", on_store = "keep", show_options = false, only_faves = true,
  panel_z = "-650", panel_pad = 6.4, key_store_all = "10", key_search = "9", keep_log = false,
  panel_pos = "100,80", panel_width = "150", panel_height = "120",
}
local function change() for id, v in pairs(CHANGED) do settings["spellbook." .. id], next_settings["spellbook." .. id] = v, v end end
local function all_default()
  for id in pairs(CHANGED) do
    local want = by_id[id].value_default
    if settings["spellbook." .. id] ~= want or next_settings["spellbook." .. id] ~= want then return id end
  end
  return nil
end
-- (the panel's being collapsed, the favourite spells and the log's lines aren't settings to reset)
settings["spellbook.panel_collapsed"], settings["spellbook.log_view"], settings["spellbook.faves"] = true, "a line", "BOMB"
for id in pairs(CHANGED) do
  settings["spellbook." .. id], next_settings["spellbook." .. id] = CHANGED[id], CHANGED[id]
  draw()
  check(find("button", "Reset all settings") and find_tip(TIP, "^Right%-click a single setting to reset only that one%.$"),
    id .. " changed: a button, its tooltip saying how to reset one setting")
  settings["spellbook." .. id], next_settings["spellbook." .. id] = by_id[id].value_default, by_id[id].value_default
  draw()
  check(not find("button", "Reset all settings"), id .. " back at its default: greyed out again")
end

-- one click asks for another; the second resets everything
change(); draw()
hover_label = "Reset all settings"; click = { match = hover_label }; draw()
check(all_default() ~= nil, "one click: nothing is reset yet")
click = nil; hover_label = "Click again to reset all settings"; draw()
check(find("button", "Click again to reset all settings") and not find("button", "Reset all settings"), "the button asks for a second click")
click = { match = "Click again to reset all settings" }; draw()
check(all_default() == nil, "the second click: every setting at its default, in the menu too (" .. tostring(all_default()) .. ")")
check(settings["spellbook.panel_collapsed"] == true and settings["spellbook.log_view"] == "a line", "the panel stays collapsed, and the log's lines stay")
click = nil; draw()
check(find("text", "Reset all settings") and not find("button", "Reset all settings"), "and it is greyed out again")

-- the mouse moved off it after the first click: the next click is a first click again
change(); draw()
hover_label = "Reset all settings"; click = { match = hover_label }; draw()
click = nil; hover_label = nil; draw(); draw()
check(find("button", "Reset all settings"), "one click, then the mouse off the button: it says Reset all settings again")
hover_label = "Reset all settings"; click = { match = hover_label }; draw()
check(all_default() ~= nil, "a click then: still nothing reset")
click = nil; hover_label = nil; draw()
for id in pairs(CHANGED) do settings["spellbook." .. id], next_settings["spellbook." .. id] = nil, nil end

-- Carried over from 1.2.2: "Hide unowned spells" ticked is "Show unowned spells" unticked, and
-- its shortcut keeps its key. Done when the game reads the settings (settings.lua), and when a
-- run begins (SB.carry_over_settings)
mod_settings_update = function() end   -- (the game's own; not loaded here)
local function old_settings()
  settings["spellbook.hide_unowned"], settings["spellbook.show_unowned"] = true, true   -- (the new one at its default)
  settings["spellbook.key_hide_unowned"], settings["spellbook.key_show_unowned"] = "11", ""
  next_settings["spellbook.show_unowned"], next_settings["spellbook.key_show_unowned"] = nil, nil
end
local function carried(by)
  check(settings["spellbook.show_unowned"] == false and next_settings["spellbook.show_unowned"] == false and settings["spellbook.hide_unowned"] == false,
    by .. ": Hide unowned was ticked: Show unowned is unticked, in the menu too, and the old setting is off")
  check(settings["spellbook.key_show_unowned"] == "11" and next_settings["spellbook.key_show_unowned"] == "11" and settings["spellbook.key_hide_unowned"] == "",
    by .. ": the shortcut keeps its key")
  check(SB.show_unowned() == false, by .. ": unowned spells aren't shown")
end
old_settings(); ModSettingsUpdate(0); carried("the settings menu")
settings["spellbook.show_unowned"], next_settings["spellbook.show_unowned"] = true, true
ModSettingsUpdate(0)
check(settings["spellbook.show_unowned"] == true, "ticked again later: it stays ticked (carried over once)")
old_settings(); SB.prepare(PLAYER); carried("a run beginning")
-- one who never ticked it: Show unowned stays as it is to begin with
settings["spellbook.hide_unowned"], settings["spellbook.show_unowned"], next_settings["spellbook.show_unowned"] = false, nil, nil
settings["spellbook.key_hide_unowned"], settings["spellbook.key_show_unowned"], next_settings["spellbook.key_show_unowned"] = "", "12", nil
ModSettingsUpdate(0); SB.prepare(PLAYER)
check(settings["spellbook.show_unowned"] == nil and SB.show_unowned() == true and settings["spellbook.key_show_unowned"] == "12",
  "Hide unowned never ticked: unowned spells are shown, and the new shortcut's key is left alone")
print = _G.print
io.write("\nall checks passed\n")

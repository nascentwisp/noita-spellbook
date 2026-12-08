-- The mod settings menu: the buttons "Reset all settings" and "Remove all favorites", and the settings carried over from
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

-- The order of the first settings (the author's own): the panel expanded or collapsed, its
-- options shown, then the panel's five controls in the panel's order (the filter's text and
-- the four boxes); then everything else, "Group uses" still right above the setting for
-- which of a slot's copies is shown
local FIRST = { "panel_collapsed", "show_options", "filter_text", "show_unowned", "only_faves", "merge_categories", "group_uses",
  "uses_order", "show_locked", "faves", "on_store" }
for i, id in ipairs(FIRST) do check(order[id] == i, "setting " .. i .. " in the menu is " .. id .. " (it is number " .. tostring(order[id]) .. ")") end

-- Reset all settings: after every setting but "Keep a log", which is at the bottom with the log
local reset = by_id.reset_all
check(reset and reset.not_setting and reset.ui_name == "Reset all settings", "the menu has a line \"Reset all settings\", which isn't a setting itself")
for id, i in pairs(order) do
  local st = by_id[id]
  if not st.not_setting and not st.hidden and id ~= "keep_log" then check(i < order.reset_all, id .. " is above it") end
end
check(order.reset_all < order.heading_log and order.reset_all < order.version, "it is above the log and the version")
-- (the author's own order) right under it, the two buttons for what it leaves alone
check(order.reset_panel_pos == order.reset_all + 1 and order.remove_faves == order.reset_all + 2 and order.remove_faves < order.heading_log,
  "right under it: Reset panel position and size, then Remove all favorites, above the log")
-- (the author's own order) "Keep a log" under those, the last line above the log (only the
-- hidden setting that holds the log's lines is between them)
check(order.keep_log == order.remove_faves + 1 and order.log_view == order.keep_log + 1 and by_id.log_view.hidden
  and order.heading_log == order.log_view + 1, "Keep a log is under them, just above the log")
local TIP = "Resets every setting to its default, including the keyboard shortcuts.\nLeft alone: the unmanaged spells, and the panel's position and size\nand your favorites, which have buttons of their own below."
for line in (TIP .. "\n"):gmatch("(.-)\n") do check(#line <= 74, "its tooltip's lines fit in the menu: " .. #line) end
local function draw() gui_log = {}; reset.ui_fn("spellbook", 1, false, 1, reset) end

-- every setting at its default: plain grey text, its tooltip saying so
draw()
local text = find("text", "Reset all settings")
check(text and not find("button", "Reset all settings") and find_tip(TIP, "^%(Every setting is already at its default%.%)$"),
  "nothing changed: greyed out (plain grey text), its tooltip saying so")
-- (a tick box that was never touched has no value: that is its default too)
check(settings["spellbook.merge_categories"] == nil, "(Merge chapters has no value yet)")

-- settings changed: a button. Each kind of setting, and a shortcut
local CHANGED = {
  merge_categories = true, group_uses = false, show_unowned = false, show_locked = true, uses_order = "fewest", on_store = "keep", show_options = false, only_faves = true,
  panel_z = "-650", panel_pad = 6.4, key_store_all = "10", key_search = "9", keep_log = false,
  panel_collapsed = true, filter_text = "bo",
}
-- (the panel's place and size and the favourite spells have buttons of their own: not reset
-- here. Nor is the list of unmanaged spells, which is emptied line by line)
local OWN_BUTTON = { panel_pos = "100,80", panel_width = "150", panel_height = "120", faves = "BOMB,DAMAGE", unmanaged = "bom\nred magic" }
local function kept()
  for id, v in pairs(OWN_BUTTON) do
    if settings["spellbook." .. id] ~= v or next_settings["spellbook." .. id] ~= v then return false end
  end
  return true
end
local function change() for id, v in pairs(CHANGED) do settings["spellbook." .. id], next_settings["spellbook." .. id] = v, v end end
local function all_default()
  for id in pairs(CHANGED) do
    local want = by_id[id].value_default
    if settings["spellbook." .. id] ~= want or next_settings["spellbook." .. id] ~= want then return id end
  end
  return nil
end
-- (the log's lines aren't a setting to reset)
settings["spellbook.log_view"] = "a line"
for id, v in pairs(OWN_BUTTON) do settings["spellbook." .. id], next_settings["spellbook." .. id] = v, v end
draw()
check(find("text", "Reset all settings") and not find("button", "Reset all settings"),
  "the panel moved and resized, two favourites, and two unmanaged spells: still greyed out (those aren't its to reset)")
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
-- (a second click at once is the second half of a double-click, not an answer: it counts only
-- once the button has asked for half a second, 30 frames)
click = { match = "Click again to reset all settings" }; draw()
check(all_default() ~= nil and find("button", "Click again to reset all settings"), "a second click at once (a double-click): nothing is reset, and it still asks")
click = nil; for _ = 1, 27 do draw() end
click = { match = "Click again to reset all settings" }; draw()
check(all_default() ~= nil, "a click after 29 frames: still nothing")
click = nil; draw()
click = { match = "Click again to reset all settings" }; draw()
check(all_default() == nil, "the second click: every setting at its default, in the menu too (" .. tostring(all_default()) .. ")")
check(settings["spellbook.panel_collapsed"] == false and settings["spellbook.filter_text"] == "" and settings["spellbook.log_view"] == "a line",
  "the panel is expanded and the filter has no text, as the menu's other lines are reset; the log's lines stay")
check(kept(), "the panel's place and size, the favourites and the unmanaged spells stay as they were, in the menu too")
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
for id in pairs(OWN_BUTTON) do settings["spellbook." .. id], next_settings["spellbook." .. id] = nil, nil end

-- Remove all favorites. Plain grey text while there is no favourite; a
-- button while there are some, which asks for a second click and then removes them all
local remove, F = by_id.remove_faves, "spellbook.faves"
local RTIP = "Remove the star from every spell you have marked as a favorite."
check(remove and remove.not_setting and remove.ui_name == "Remove all favorites" and remove.ui_description == RTIP,
  "the menu has a line \"Remove all favorites\", which isn't a setting itself")
for line in (RTIP .. "\n"):gmatch("(.-)\n") do check(#line <= 74, "its tooltip's lines fit in the menu: " .. #line) end
local function draw_remove() gui_log = {}; remove.ui_fn("spellbook", 1, false, 2, remove) end
local function faves(text) settings[F], next_settings[F] = text, text end
for _, none in ipairs({ "", false }) do
  faves(none or nil); draw_remove()
  check(find("text", "Remove all favorites") and not find("button", "Remove all favorites") and find_tip(RTIP, "^%(You have no favorites%.%)$"),
    "no favourites (" .. (none and "none left" or "never any") .. "): greyed out (plain grey text), its tooltip saying so")
end
faves("BOMB"); draw_remove()
check(find("button", "Remove all favorites") and find_tip(RTIP, "^You have 1 favorite%.$"), "one favourite: a button, its tooltip saying how many")
faves("BOMB,DAMAGE,LIGHT_BULLET"); draw_remove()
check(find("button", "Remove all favorites") and find_tip(RTIP, "^You have 3 favorites%.$"), "three: You have 3 favorites.")
hover_label = "Remove all favorites"; click = { match = hover_label }; draw_remove()
check(settings[F] == "BOMB,DAMAGE,LIGHT_BULLET" and SB.is_fave("DAMAGE"), "one click: nothing is removed yet")
click = nil; hover_label = "Click again to remove all favorites"; draw_remove()
check(find("button", "Click again to remove all favorites") and not find("button", "Remove all favorites"), "the button asks for a second click")
click = { match = "Click again to remove all favorites" }; draw_remove()
check(settings[F] == "BOMB,DAMAGE,LIGHT_BULLET" and find("button", "Click again to remove all favorites"),
  "a second click at once (a double-click): nothing is removed, and it still asks")
click = nil; for _ = 1, 30 do draw_remove() end
click = { match = "Click again to remove all favorites" }; draw_remove()
check(settings[F] == "" and next_settings[F] == "" and not SB.is_fave("DAMAGE") and next(SB.faves()) == nil,
  "the second click: no favourite is left, in the menu and in the run")
click = nil; draw_remove()
check(find("text", "Remove all favorites") and not find("button", "Remove all favorites"), "and it is greyed out again")
-- the mouse moved off it after the first click: the next click is a first click again
faves("BOMB"); draw_remove()
hover_label = "Remove all favorites"; click = { match = hover_label }; draw_remove()
click = nil; hover_label = nil; draw_remove(); draw_remove()
check(find("button", "Remove all favorites"), "one click, then the mouse off the button: it says Remove all favorites again")
hover_label = "Remove all favorites"; click = { match = hover_label }; draw_remove()
check(settings[F] == "BOMB", "a click then: still nothing removed")
click = nil; hover_label = nil; draw_remove()
-- one button asking for its second click doesn't make the other's first click a second
hover_label = "Remove all favorites"; click = { match = hover_label }; draw_remove()
settings["spellbook.merge_categories"], next_settings["spellbook.merge_categories"] = true, true
click = { match = "Reset all settings" }; hover_label = "Reset all settings"; draw()
check(settings["spellbook.merge_categories"] == true and settings[F] == "BOMB", "Remove all favorites clicked once, then Reset all settings once: nothing reset or removed")
click = nil; hover_label = nil; draw(); draw_remove()
settings["spellbook.merge_categories"], next_settings["spellbook.merge_categories"] = nil, nil
faves(nil)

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

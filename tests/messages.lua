-- The messages the spellbook prints at the bottom left of the screen ("Spellbook: ..."), one
-- for each thing the player does: a page selected, a spell made a favourite or no longer one,
-- a box ticked or unticked, the panel collapsed or expanded and its options hidden or shown,
-- by a click or by a shortcut. Nothing is printed for what the player didn't do: a page only
-- looked at, a page that went away, the filter box's text, the inventory opened or closed.
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
local function ok(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
step()
SB.add("LIGHT_BULLET", -1, 2); SB.add("BOMB", 3, 1); SB.add("DAMAGE", -1, 1); SB.add("TELEPORT_PROJECTILE", -1, 1)
inventory_open = true; step(3)
-- the messages printed since the last look
local seen = #printed
local function new()
  local list = {}
  for i = seen + 1, #printed do list[#list + 1] = printed[i] end
  seen = #printed
  return table.concat(list, " | ")
end
local function name(id) return SB.info(id).name end
local function bind(id, code) settings["spellbook.key_" .. id] = tostring(code) end
local function press(code) keys_down[code] = true; step(); keys_down[code] = nil; step(2) end
ok(new() == "" and SB.selected == "0:1", "the inventory opened on Projectiles 0: no message")

-- a page selected: by a click on its name, by a shortcut
local mods = find("button", "Projectile modifiers") and "Projectile modifiers" or "Proj. modifiers"
click = { match = mods }; step(3)
ok(SB.selected == "2:1" and new() == "Spellbook: Projectile modifiers 0 selected", "a chapter's name clicked: its page selected, and a message says which")
click = { match = mods }; step(3)
ok(new() == "", "the selected page clicked again: no message")
bind("line_next", 15); press(15)
ok(SB.selected == "6:1" and new() == "Spellbook: Utility 0 selected", "the shortcut Next chapter: " .. printed[#printed])
SB.switch_page(PLAYER, "0:1"); step(3)
ok(new() == "Spellbook: Projectiles 0 selected", "(Projectiles 0 again)")
-- a page only looked at (the mouse resting on its name): none
hover_name(mods); step(12)
ok(SB.shown == "2:1" and SB.selected == "0:1" and new() == "", "a page looked at by resting the mouse on its name: no message")
hover_none(); step(3)

-- a favourite made and unmade (the star in a spell's slot)
local function click_star(slot)
  hover_slot(slot); mouse_at_ui(191 + (slot - 1) * 20 + 16, 22); step(); mouse_down = true; step(); mouse_down = false; step(5)
  hover_none(); mouse_at_ui(100, 300); step()
end
click_star(1)
ok(SB.is_fave("LIGHT_BULLET") and new() == "Spellbook: " .. name("LIGHT_BULLET") .. " added to favorites", "a star clicked: " .. printed[#printed])
click_star(1)
ok(not SB.is_fave("LIGHT_BULLET") and new() == "Spellbook: " .. name("LIGHT_BULLET") .. " removed from favorites", "clicked again: " .. printed[#printed])
click_star(2)
ok(new() == "Spellbook: " .. name("BOMB") .. " added to favorites", "(Bomb a favourite)")

-- the boxes, by a click and by a shortcut
for _, b in ipairs({
  { "Show unowned", "show_unowned", SB.show_unowned }, { "Favorites only", "only_faves", SB.only_faves },
  { "Merge chapters", "merge_categories", function() return not SB.categorize() end }, { "Group uses", "group_uses", SB.group_uses },
}) do
  local label, id, on = b[1], b[2], b[3]()   -- (on: whether it is ticked now)
  local after = on and " unticked" or " ticked"
  local back = on and " ticked" or " unticked"
  click = { match = (on and "[x] " or "[ ] ") .. label }; step(4)
  ok(new() == "Spellbook: " .. label .. after, "the box " .. label .. " clicked: " .. printed[#printed])
  bind(id, 9); press(9)
  ok(new() == "Spellbook: " .. label .. back, "its shortcut: " .. printed[#printed])
  settings["spellbook.key_" .. id] = ""
end

-- a page that goes away isn't one the player selected: no message of its own
SB.switch_page(PLAYER, "2:1"); step(3); new()
click = { match = "[ ] Favorites only" }; step(4)
ok(SB.selected ~= "2:1" and new() == "Spellbook: Favorites only ticked", "Favorites only ticked on a page with no favourite: only the box's message")
click = { match = "[x] Favorites only" }; step(4); new()

-- the filter box's text: none
SB.set_search(PLAYER, "bo"); step(4); SB.set_search(PLAYER, ""); step(4)
ok(new() == "", "text put in the filter box and taken out: no message")

-- the panel: its options hidden and shown, collapsed and expanded
SB.set_show_options(PLAYER, false); step(2)
ok(new() == "Spellbook: panel options hidden", "the panel's options hidden: " .. printed[#printed])
bind("show_options", 9); press(9)
ok(new() == "Spellbook: panel options shown", "shown again, by the shortcut: " .. printed[#printed])
settings["spellbook.key_show_options"] = ""
SB.set_panel_collapsed(PLAYER, true); step(2)
ok(new() == "Spellbook: panel collapsed", "the panel collapsed: " .. printed[#printed])
bind("collapse", 9); press(9)
ok(new() == "Spellbook: panel expanded", "expanded, by the shortcut: " .. printed[#printed])

-- the inventory closed and opened: none
inventory_open = false; step(3); inventory_open = true; step(4)
ok(new() == "", "the inventory closed and opened: no message")

-- every message fits on a line of the game's (they are short: under 60 characters here)
for _, line in ipairs(printed) do ok(#line < 60 and line:sub(-1) ~= ".", "short, with no full stop: " .. line) end
io.write("\nall checks passed\n")

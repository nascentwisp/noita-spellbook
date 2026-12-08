-- The panel's boxes "Show unowned" and "Merge chapters" (with "Group uses", tests/group_uses.lua,
-- under them), and where the boxes are: under the search box, above the page list, each with
-- rows of its own. Here they are as they are to begin with, Show unowned ticked and Merge
-- chapters not: a line per spell type, with every unlocked spell, faded where you own none, so
-- the panel reads as a table of contents. "Show unowned" unticked: only the spells you own.
-- "Merge chapters" ticked: one line for all the spells, "All spells", in the same order as the type
-- pages give (by type, then the game's order).
dofile("tests/support/stubs.lua")
settings["spellbook.show_unowned"] = nil   -- the defaults: Show unowned ticked, Merge chapters not
EXTRA_ACTIONS = {
  { id = "EXPLOSION", name = "Explosion", sprite = "explosion.png", type = 1 },
  { id = "ALL_SPELLS", name = "All spells", sprite = "all_spells.png", type = 5 },
  { id = "ENERGY_SHIELD", name = "Energy shield", sprite = "energy_shield.png", type = 7 },
}
-- 14 more projectiles, for a second page with unowned spells shown
for i = 1, 14 do EXTRA_ACTIONS[#EXTRA_ACTIONS + 1] = { id = "P" .. i, name = "p" .. i, sprite = "p.png", type = 0 } end
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
SB.add("ENERGY_SHIELD", -1, 1); SB.add("DAMAGE", -1, 2); SB.add("EXPLOSION", -1, 1)
SB.add("BOMB", 3, 1); SB.add("LIGHT_BULLET", -1, 1)
inventory_open = true; step(3)

-- the defaults: a line per type, every unlocked spell (Nuke isn't), faded where you own none
check(find("button", "Projectiles") and find("button", "Utility") and find("button", "Passives") and not find("button", "All spells"),
  "to begin with: a line per type, Utility too (you own none)")
check(page_str("0:1"):find("^LIGHT_BULLET#%-1 BOMB#3 %-SPLITTER %-ACID_TRAIL %-P1 ") ~= nil and not page_str("0:1"):find("NUKE"),
  "Projectiles 1: yours and the ones you own none of: " .. page_str("0:1"))
-- Under the title bar, above the page list: the search box, then the four boxes, in the order
-- chosen in play: which spells are listed (Show unowned, Favorites only), then how they are
-- laid out (Merge chapters, Group uses)
local hide, faves, collapse, uses = find("button", "[x] Show unowned"), find("button", "[ ] Favorites only"),
  find("button", "[ ] Merge chapters"), find("button", "[x] Group uses")
local title, input = find("text", "SPELLBOOK"), find("input")
check(hide and faves and collapse and uses and input.y > title[4] and hide[4] + 2 == input.y + 11 + 4 and faves[4] == hide[4] + 10
  and collapse[4] == faves[4] + 10 and uses[4] == collapse[4] + 10 and uses[4] < find("button", "Projectiles")[4],
  "under the title bar: the search box, Show unowned, Favorites only, Merge chapters, Group uses, their letters 4 apart, then the list")
check(hide[3] == faves[3] and faves[3] == collapse[3] and collapse[3] == uses[3], "the boxes start at the same place")
check(table.concat(hide.color, ",") == "1,1,1" and table.concat(faves.color, ",") == "0.6,0.6,0.6"
  and table.concat(collapse.color, ",") == "0.6,0.6,0.6" and table.concat(uses.color, ",") == "1,1,1",
  "the ticked ones white, the unticked ones dark grey")
check(not find_text("^Show all spells") and not find("tooltip", "Show placeholders in the SPELLS inventory for spells you don't own"),
  "they have no tooltips")
check(collapse[3] + #"[x] Merge chapters" * 5 <= find("panel")[2] + find("panel")[4], "the panel wide enough for \"[x] Merge chapters\"")

-- The boxes' letters are 4 apart, so the boxes are 10 apart, and the game takes a line of text
-- to be 11 tall: on the rows two texts share it has the mouse on the first box, and reports a
-- click there on it (seen in play with the padding at 2, where they share three rows: Merge
-- chapters lit up there, and a click did nothing). So each box has rows of its own, from the
-- middle between its letters and what is above them to the middle between them and the next
-- box's, and with the mouse on the panel's other rows it is plain text (tests/own_rows.lua has
-- the same for the page list).
local function ticked()
  return (settings["spellbook.merge_categories"] == true and "merge " or "") .. (settings["spellbook.group_uses"] == false and "uses off " or "")
    .. (settings["spellbook.show_unowned"] == false and "hide" or "") .. (settings["spellbook.only_faves"] == true and "faves" or "")
end
local function untick()
  settings["spellbook.merge_categories"], settings["spellbook.group_uses"], settings["spellbook.show_unowned"] = false, true, true
  settings["spellbook.only_faves"] = false
  click = nil; mouse_at_ui(-1000, -1000); step(2)
end
local PAIRS = {   -- two boxes, one under the other, and what ticked() says after a click on each
  { "[x] Show unowned", "[ ] Favorites only", "hide", "faves" },
  { "[ ] Favorites only", "[ ] Merge chapters", "faves", "merge " },
  { "[ ] Merge chapters", "[x] Group uses", "merge ", "uses off " },
}
for _, pad in ipairs({ 4, 2, 3 }) do
  settings["spellbook.panel_pad"] = pad; mouse_at_ui(-1000, -1000); step(2)
  local box = find("input")
  local h, f, m, u = find("button", "[x] Show unowned"), find("button", "[ ] Favorites only"), find("button", "[ ] Merge chapters"), find("button", "[x] Group uses")
  check(h and f and m and u and h[4] + 2 == box.y + 11 + pad and f[4] - h[4] == 6 + pad and m[4] - f[4] == 6 + pad and u[4] - m[4] == 6 + pad,
    "padding " .. pad .. ", the mouse elsewhere: the four boxes are buttons, their letters " .. pad .. " under the search box and apart")
  for _, pair in ipairs(PAIRS) do
    local a, b = find("button", pair[1]), find("button", pair[2])
    local middle = a[4] + 2 + 6 + pad / 2
    -- just below the middle: a row both texts hold
    check(middle + 0.25 < a[4] + 11 and middle + 0.25 >= b[4], "padding " .. pad .. ": just below the middle between their letters is a row both texts hold")
    mouse_at_ui(b[3] + 10, middle + 0.25); step(2)
    check(find("button", pair[2]) and not find("button", pair[1]) and find("text", pair[1])
      and find("text", pair[1])[3] == a[3] and find("text", pair[1])[4] == a[4],
      "the mouse there: " .. pair[2] .. " is the button, " .. pair[1] .. " plain text in the same place")
    click = { at_mouse = true }; step(3)
    check(ticked() == pair[4], "a click there changes the lower box and nothing else (" .. ticked() .. ")")
    untick()
    -- just above the middle
    mouse_at_ui(a[3] + 10, middle - 0.25); step(2)
    check(find("button", pair[1]) and not find("button", pair[2]) and find("text", pair[2])[4] == b[4],
      "the mouse just above the middle: " .. pair[1] .. " is the button, " .. pair[2] .. " plain text")
    click = { at_mouse = true }; step(3)
    check(ticked() == pair[3], "a click there changes the upper box and nothing else (" .. ticked() .. ")")
    untick()
  end
  -- the search box and Show unowned under it: its rows start in the middle between them
  local middle = box.y + 11 + pad / 2
  mouse_at_ui(h[3] + 10, middle - 0.25); step(2)
  check(not find("button", "[x] Show unowned") and find("text", "[x] Show unowned") and find("text", "[x] Show unowned")[4] == h[4],
    "the mouse just above the middle between the search box and its letters: Show unowned is plain text")
  click = { at_mouse = true }; step(3)
  check(ticked() == "", "a click there ticks nothing (" .. ticked() .. ")")
  click = nil
  mouse_at_ui(h[3] + 10, middle + 0.25); step(2)
  check(find("button", "[x] Show unowned"), "just below it: a button")
  click = { at_mouse = true }; step(3)
  check(ticked() == "hide", "a click there unticks Show unowned and nothing else (" .. ticked() .. ")")
  untick()
end
settings["spellbook.panel_pad"] = nil; mouse_at_ui(-1000, -1000); step(2)

-- Show unowned unticked: only yours (Utility goes)
click = { match = "[x] Show unowned" }; step(3)
check(settings["spellbook.show_unowned"] == false and next_settings["spellbook.show_unowned"] == false
  and find("button", "[ ] Show unowned") and not find("button", "Utility"), "Show unowned unticked: only the spells you own (and the menu's next value)")
check(table.concat(find("button", "[ ] Show unowned").color, ",") == "0.6,0.6,0.6", "dark grey while unticked")

-- Merge categories ticked: one line, All: every spell, by type, then the game's order
click = { match = "[ ] Merge chapters" }; step(3)
check(settings["spellbook.merge_categories"] == true and next_settings["spellbook.merge_categories"] == true
  and find("button", "[x] Merge chapters"), "Merge categories ticked (and the menu's next value)")
check(page_str("10:1") == "LIGHT_BULLET#-1 BOMB#3 EXPLOSION#-1 DAMAGE#-1 ENERGY_SHIELD#-1",
  "All 1: projectiles, static projectiles, modifiers, passives, in order: " .. page_str("10:1"))
check(SB.resolve(SB.selected) == "10:1" and row_str() == "LIGHT_BULLET#-1 BOMB#3 EXPLOSION#-1 DAMAGE#-1 ENERGY_SHIELD#-1", "the row shows it: " .. row_str())
check(find("button", "All spells") and not find("button", "Projectiles") and not find("button", "Proj. modifiers"), "the page list: All spells, no type lines")
check(find("text", "All spells 0") and not find("text", "All 0"), "\"Page: All spells 0\" beside SPELLS")
local card, icon
for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == 410 then card = w elseif w[1] == "image" and w[6] == 430 then icon = w end end
check(card and icon and icon[2] == "all_spells.png" and card[2] == "data/ui_gfx/inventory/item_bg_other.png", "its card: the All spells spell, on its card background")

-- a spell stored: All is selected
inventory_open = false; step(2)
world_pickup("SPLITTER", -1); step(4)
check(SB.selected == "10:1" and printed[#printed]:find("%(All spells 0%)"), "picked up: stored, All 1 selected: " .. printed[#printed])
inventory_open = true; step(3)
check(page_str("10:1") == "LIGHT_BULLET#-1 BOMB#3 SPLITTER#-1 EXPLOSION#-1 DAMAGE#-1 ENERGY_SHIELD#-1", "in its place among the projectiles: " .. page_str("10:1"))

-- more than 16: All 2 (with unowned spells shown)
SB.set_show_unowned(PLAYER, true); step(3)
check(#SB.layout().by_type[SB.ALL] == 2 and find("button", "1") and find("button", "0"), "unowned shown: All 1 and 2, the numbers under it")
SB.set_show_unowned(PLAYER, false); step(3)

-- the other boxes and the search box as usual: All's pages
settings["spellbook.group_uses"] = false; SB.add("DAMAGE", 2, 1); step(4)
check(page_str("10:1") == "LIGHT_BULLET#-1 BOMB#3 SPLITTER#-1 EXPLOSION#-1 DAMAGE#-1 DAMAGE#2 ENERGY_SHIELD#-1",
  "Group uses unticked: a slot for each of Damage's groups, on All 0: " .. page_str("10:1"))
SB.set_search(PLAYER, "o"); step(3)
check(SB.selected == "10:1" and page_str("10:1") == "BOMB#3 EXPLOSION#-1", "\"o\" in the search box: All 0 with the two spells that have it: " .. page_str("10:1"))
SB.set_search(PLAYER, ""); step(3)
SB.change_count(SB.groups["DAMAGE#2"], -1); settings["spellbook.group_uses"] = nil; step(4)
check(SB.selected == "10:1" and page_str("10:1") == "LIGHT_BULLET#-1 BOMB#3 SPLITTER#-1 EXPLOSION#-1 DAMAGE#-1 ENERGY_SHIELD#-1", "emptied, and Group uses ticked: as before")

-- unticked again: a line per type; the selected page is the first one there is
click = { match = "[x] Merge chapters" }; step(3)
check(settings["spellbook.merge_categories"] == false and find("button", "Projectiles") and find("button", "Proj. modifiers") and not find("button", "All spells"),
  "unticked: the type lines, no All")
check(SB.resolve(SB.selected) == "0:1" and row_str() == "LIGHT_BULLET#-1 BOMB#3 SPLITTER#-1", "All 1 is gone: the first page, Projectiles 1: " .. row_str())
click = { match = "Proj. modifiers" }; step(3)
check(SB.selected == "2:1", "Projectile modifiers 1 selected")
-- and ticked again: All 1
SB.set_merge_categories(PLAYER, true); step(3)
check(SB.resolve(SB.selected) == "10:1" and find("button", "All spells"), "ticked again: All 1")

-- saved and loaded: All 1 still
click = { match = "All spells" }; step(3)
SB.save()
check(globals["spellbank2_selected"] == "10:1", "the selection saved: " .. globals["spellbank2_selected"])
SB.groups, SB.selected = {}, nil
SB.prepare(PLAYER); step(3)
check(SB.selected == "10:1" and SB.resolve(SB.selected) == "10:1", "loaded: All 1 selected")
check(where("DAMAGE").total == 2 and where("LIGHT_BULLET").total == 1, "every copy counted once")

-- the mod settings: Show unowned spells above Merge chapters, as the panel's boxes are; the first on to begin with, the second off
load_settings()
local collapse_i, hide_i
for i, st in ipairs(mod_settings) do
  if st.id == "merge_categories" then collapse_i = i; check(st.ui_name == "Merge chapters" and st.value_default == false, "\"Merge categories\", off to begin with") end
  if st.id == "show_unowned" then hide_i = i; check(st.ui_name == "Show unowned spells" and st.value_default == true, "\"Show unowned spells\", on to begin with") end
end
check(collapse_i and hide_i and hide_i < collapse_i, "Show unowned spells above Merge chapters")
print("\nall checks passed")

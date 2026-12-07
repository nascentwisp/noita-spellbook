-- The panel's two boxes and their defaults. To begin with neither is ticked: a line per spell
-- type, with every unlocked spell, faded where you own none, so the panel reads as a table of
-- contents. "Merge categories" ticked: one line for all the spells, "All", in the same order as
-- the type pages give (by type, then the game's order); the Copies and Search lines are as usual.
-- "Hide unowned" ticked: only the spells you own.
dofile("tests/support/stubs.lua")
settings["spellbook.hide_unowned"] = nil   -- the defaults: neither box ticked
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
check(find("button", "Projectiles") and find("button", "Utility") and find("button", "Passives") and not find("button", "All"),
  "to begin with: a line per type, Utility too (you own none)")
check(page_str("0:1"):find("^LIGHT_BULLET#%-1 BOMB#3 %-SPLITTER %-ACID_TRAIL %-P1 ") ~= nil and not page_str("0:1"):find("NUKE"),
  "Projectiles 1: yours and the ones you own none of: " .. page_str("0:1"))
-- Above the page list, the two boxes for how the spells are laid out; below it, with the search
-- box, the one for which spells are listed
local collapse, uses, hide = find("button", "[ ] Merge chapters"), find("button", "[x] Merge uses"), find("button", "[ ] Hide unowned")
check(collapse and uses and collapse[3] == uses[3] and collapse[4] < uses[4] and uses[4] < find("button", "Projectiles")[4]
  and table.concat(collapse.color, ",") == "0.6,0.6,0.6" and table.concat(uses.color, ",") == "1,1,1",
  "\"[ ] Merge chapters\" above \"[x] Merge uses\", above the list: the first unticked, dark grey; the second ticked, white")
check(hide and hide[3] == collapse[3] and hide[4] > find("button", "Passives")[4] and hide[4] + 2 + 6 + 4 == find("input").y
  and table.concat(hide.color, ",") == "0.6,0.6,0.6",
  "\"[ ] Hide unowned\" below the list, its letters 4 above the search box: unticked, dark grey")
check(not find_text("^Show all spells") and not find("tooltip", "Hide the placeholders for spells you own no copies of"),
  "they have no tooltips")
local title = find("text", "SPELLBOOK")
check(collapse[4] > title[4], "under the title bar")
check(collapse[3] + #"[x] Merge chapters" * 5 <= find("panel")[2] + find("panel")[4], "the panel wide enough for \"[x] Merge chapters\"")

-- The top boxes' letters are 4 apart, so the boxes are 10 apart, and the game takes a line of
-- text to be 11 tall: on the rows the two texts share it has the mouse on the first box, and
-- reports a click there on it (seen in play with the padding at 2, where they share three rows:
-- Merge chapters lit up there, and a click did nothing). So each box has rows of its own, up to
-- the middle between their letters, and with the mouse on the panel's other rows it is plain
-- text (tests/own_rows.lua has the same for the page list). Hide unowned has its rows too: down
-- to the middle between its letters and the search box.
check(uses[4] - collapse[4] == 10, "the top boxes are 10 apart")
local function ticked()
  return (settings["spellbook.merge_categories"] == true and "merge " or "") .. (settings["spellbook.merge_uses"] == false and "uses off " or "")
    .. (settings["spellbook.hide_unowned"] == true and "hide" or "")
end
local function untick()
  settings["spellbook.merge_categories"], settings["spellbook.merge_uses"], settings["spellbook.hide_unowned"] = false, true, false
  click = nil; step(2)
end
for _, pad in ipairs({ 4, 2, 3 }) do
  settings["spellbook.panel_pad"] = pad; mouse_at_ui(-1000, -1000); step(2)
  local m, u = find("button", "[ ] Merge chapters"), find("button", "[x] Merge uses")
  check(m and u and u[4] - m[4] == 6 + pad, "padding " .. pad .. ", the mouse elsewhere: both top boxes are buttons, " .. (6 + pad) .. " apart")
  local middle = m[4] + 2 + 6 + pad / 2
  -- just below the middle: a row both texts hold
  check(middle + 0.25 < m[4] + 11 and middle + 0.25 >= u[4], "padding " .. pad .. ": just below the middle between their letters is a row both texts hold")
  mouse_at_ui(u[3] + 10, middle + 0.25); step(2)
  check(find("button", "[x] Merge uses") and not find("button", "[ ] Merge chapters") and find("text", "[ ] Merge chapters")
    and find("text", "[ ] Merge chapters")[3] == m[3] and find("text", "[ ] Merge chapters")[4] == m[4],
    "the mouse there: Merge uses is the button, Merge chapters plain text in the same place")
  click = { at_mouse = true }; step(3)
  check(ticked() == "uses off ", "a click there unticks Merge uses and nothing else (" .. ticked() .. ")")
  untick()
  -- just above the middle
  mouse_at_ui(m[3] + 10, middle - 0.25); step(2)
  check(find("button", "[ ] Merge chapters") and not find("button", "[x] Merge uses") and find("text", "[x] Merge uses")[4] == u[4],
    "the mouse just above the middle: Merge chapters is the button, Merge uses plain text")
  click = { at_mouse = true }; step(3)
  check(ticked() == "merge ", "a click there ticks Merge chapters and nothing else (" .. ticked() .. ")")
  untick()
  -- Hide unowned and the search box under it
  mouse_at_ui(-1000, -1000); step(2)
  local h, box = find("button", "[ ] Hide unowned"), find("input")
  check(h and box.y - h[4] == 2 + 6 + pad, "padding " .. pad .. ": Hide unowned's letters are " .. pad .. " above the search box")
  middle = h[4] + 2 + 6 + pad / 2
  mouse_at_ui(h[3] + 10, middle + 0.25); step(2)
  check(not find("button", "[ ] Hide unowned") and find("text", "[ ] Hide unowned") and find("text", "[ ] Hide unowned")[4] == h[4],
    "the mouse just below the middle between its letters and the search box: Hide unowned is plain text")
  click = { at_mouse = true }; step(3)
  check(ticked() == "", "a click there ticks nothing (" .. ticked() .. ")")
  click = nil
  mouse_at_ui(h[3] + 10, middle - 0.25); step(2)
  check(find("button", "[ ] Hide unowned"), "just above it: a button")
  click = { at_mouse = true }; step(3)
  check(ticked() == "hide", "a click there ticks Hide unowned and nothing else (" .. ticked() .. ")")
  untick()
end
settings["spellbook.panel_pad"] = nil; mouse_at_ui(-1000, -1000); step(2)

-- Hide unowned ticked: only yours (Utility goes)
click = { match = "[ ] Hide unowned" }; step(3)
check(settings["spellbook.hide_unowned"] == true and next_settings["spellbook.hide_unowned"] == true
  and find("button", "[x] Hide unowned") and not find("button", "Utility"), "Hide unowned ticked: only the spells you own (and the menu's next value)")
check(table.concat(find("button", "[x] Hide unowned").color, ",") == "1,1,1", "white while ticked")

-- Merge categories ticked: one line, All: every spell, by type, then the game's order
click = { match = "[ ] Merge chapters" }; step(3)
check(settings["spellbook.merge_categories"] == true and next_settings["spellbook.merge_categories"] == true
  and find("button", "[x] Merge chapters"), "Merge categories ticked (and the menu's next value)")
check(page_str("10:1") == "LIGHT_BULLET#-1 BOMB#3 EXPLOSION#-1 DAMAGE#-1 ENERGY_SHIELD#-1",
  "All 1: projectiles, static projectiles, modifiers, passives, in order: " .. page_str("10:1"))
check(SB.resolve(SB.selected) == "10:1" and row_str() == "LIGHT_BULLET#-1 BOMB#3 EXPLOSION#-1 DAMAGE#-1 ENERGY_SHIELD#-1", "the row shows it: " .. row_str())
check(find("button", "All") and not find("button", "Projectiles") and not find("button", "Proj. modifiers"), "the page list: All, no type lines")
check(find("text", "All 0"), "\"Page: All 1\" beside SPELLS")
local card, icon
for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == 410 then card = w elseif w[1] == "image" and w[6] == 430 then icon = w end end
check(card and icon and icon[2] == "all_spells.png" and card[2] == "data/ui_gfx/inventory/item_bg_other.png", "its card: the All spells spell, on its card background")

-- a spell stored: All is selected
inventory_open = false; step(2)
world_pickup("SPLITTER", -1); step(4)
check(SB.selected == "10:1" and printed[#printed]:find("%(All 0%)"), "picked up: stored, All 1 selected: " .. printed[#printed])
inventory_open = true; step(3)
check(page_str("10:1") == "LIGHT_BULLET#-1 BOMB#3 SPLITTER#-1 EXPLOSION#-1 DAMAGE#-1 ENERGY_SHIELD#-1", "in its place among the projectiles: " .. page_str("10:1"))

-- more than 16: All 2 (with unowned spells shown)
SB.set_hide_unowned(PLAYER, false); step(3)
check(#SB.layout().by_type[SB.ALL] == 2 and find("button", "1") and find("button", "0"), "unowned shown: All 1 and 2, the numbers under it")
SB.set_hide_unowned(PLAYER, true); step(3)

-- the other boxes and the search box as usual: All's pages
settings["spellbook.merge_uses"] = false; SB.add("DAMAGE", 2, 1); step(4)
check(page_str("10:1") == "LIGHT_BULLET#-1 BOMB#3 SPLITTER#-1 EXPLOSION#-1 DAMAGE#-1 DAMAGE#2 ENERGY_SHIELD#-1",
  "Merge uses unticked: a slot for each of Damage's groups, on All 0: " .. page_str("10:1"))
SB.set_search(PLAYER, "o"); step(3)
check(SB.selected == "10:1" and page_str("10:1") == "BOMB#3 EXPLOSION#-1", "\"o\" in the search box: All 0 with the two spells that have it: " .. page_str("10:1"))
SB.set_search(PLAYER, ""); step(3)
SB.change_count(SB.groups["DAMAGE#2"], -1); settings["spellbook.merge_uses"] = nil; step(4)
check(SB.selected == "10:1" and page_str("10:1") == "LIGHT_BULLET#-1 BOMB#3 SPLITTER#-1 EXPLOSION#-1 DAMAGE#-1 ENERGY_SHIELD#-1", "emptied, and Merge uses ticked: as before")

-- unticked again: a line per type; the selected page is the first one there is
click = { match = "[x] Merge chapters" }; step(3)
check(settings["spellbook.merge_categories"] == false and find("button", "Projectiles") and find("button", "Proj. modifiers") and not find("button", "All"),
  "unticked: the type lines, no All")
check(SB.resolve(SB.selected) == "0:1" and row_str() == "LIGHT_BULLET#-1 BOMB#3 SPLITTER#-1", "All 1 is gone: the first page, Projectiles 1: " .. row_str())
click = { match = "Proj. modifiers" }; step(3)
check(SB.selected == "2:1", "Projectile modifiers 1 selected")
-- and ticked again: All 1
SB.set_merge_categories(PLAYER, true); step(3)
check(SB.resolve(SB.selected) == "10:1" and find("button", "All"), "ticked again: All 1")

-- saved and loaded: All 1 still
click = { match = "All" }; step(3)
SB.save()
check(globals["spellbank2_selected"] == "10:1", "the selection saved: " .. globals["spellbank2_selected"])
SB.groups, SB.selected = {}, nil
SB.prepare(PLAYER); step(3)
check(SB.selected == "10:1" and SB.resolve(SB.selected) == "10:1", "loaded: All 1 selected")
check(where("DAMAGE").total == 2 and where("LIGHT_BULLET").total == 1, "every copy counted once")

-- the mod settings: Merge categories above Hide unowned spells, both off to begin with
load_settings()
local collapse_i, hide_i
for i, st in ipairs(mod_settings) do
  if st.id == "merge_categories" then collapse_i = i; check(st.ui_name == "Merge chapters" and st.value_default == false, "\"Merge categories\", off to begin with") end
  if st.id == "hide_unowned" then hide_i = i; check(st.ui_name == "Hide unowned spells" and st.value_default == false, "\"Hide unowned spells\", off to begin with") end
end
check(collapse_i and hide_i and collapse_i < hide_i, "Merge categories above Hide unowned spells")
print("\nall checks passed")

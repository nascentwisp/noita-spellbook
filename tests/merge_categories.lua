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
local collapse, hide = find("button", "[ ] Merge chapters"), find("button", "[ ] Hide unowned")
check(collapse and hide and collapse[3] == hide[3] and collapse[4] < hide[4]
  and table.concat(collapse.color, ",") == "0.6,0.6,0.6" and table.concat(hide.color, ",") == "0.6,0.6,0.6",
  "\"[ ] Merge chapters\" above \"[ ] Hide unowned\", both unticked, dark grey")
check(not find_text("^Show all spells") and not find("tooltip", "Hide the placeholders for spells you own no copies of"),
  "they have no tooltips")
local title = find("text", "SPELLBOOK")
check(collapse[4] > title[4], "under the title bar")
check(collapse[3] + #"[x] Merge chapters" * 5 <= find("panel")[2] + find("panel")[4], "the panel wide enough for \"[x] Merge chapters\"")

-- The boxes' letters are 4 apart, so the boxes are 10 apart, and the game takes a line of text
-- to be 11 tall: on the rows the two texts share it has the mouse on the first box, and reports
-- a click there on it (seen in play with the padding at 2, where they share three rows: Merge
-- chapters lit up there, and a click did nothing). So with the mouse on those rows only the box
-- on the mouse's side of the middle between their letters is a button; the other is plain text.
check(hide[4] - collapse[4] == 10, "the boxes are 10 apart")
local function ticked() return (settings["spellbook.merge_categories"] == true and "merge " or "") .. (settings["spellbook.hide_unowned"] == true and "hide" or "") end
local function untick() settings["spellbook.merge_categories"], settings["spellbook.hide_unowned"] = false, false; click = nil; step(2) end
for _, pad in ipairs({ 4, 2, 3 }) do
  settings["spellbook.panel_pad"] = pad; mouse_at_ui(-1000, -1000); step(2)
  local m, h = find("button", "[ ] Merge chapters"), find("button", "[ ] Hide unowned")
  check(m and h and h[4] - m[4] == 6 + pad, "padding " .. pad .. ", the mouse elsewhere: both boxes are buttons, " .. (6 + pad) .. " apart")
  local middle = m[4] + 2 + 6 + pad / 2
  -- just below the middle: a row both texts hold
  check(middle + 0.25 < m[4] + 11 and middle + 0.25 >= h[4], "padding " .. pad .. ": just below the middle between their letters is a row both texts hold")
  mouse_at_ui(h[3] + 10, middle + 0.25); step(2)
  check(find("button", "[ ] Hide unowned") and not find("button", "[ ] Merge chapters") and find("text", "[ ] Merge chapters")
    and find("text", "[ ] Merge chapters")[3] == m[3] and find("text", "[ ] Merge chapters")[4] == m[4],
    "the mouse there: Hide unowned is the button, Merge chapters plain text in the same place")
  click = { at_mouse = true }; step(3)
  check(ticked() == "hide", "a click there ticks Hide unowned and nothing else (ticked: " .. ticked() .. ")")
  untick()
  -- just above the middle
  mouse_at_ui(m[3] + 10, middle - 0.25); step(2)
  -- (a row both texts hold only while the letters are less than 4 apart)
  local both = middle - 0.25 >= h[4]
  check(both == (pad < 4), "padding " .. pad .. ": just above the middle is " .. (both and "a row both texts hold" or "Merge chapters' row alone"))
  check(find("button", "[ ] Merge chapters") and (find("button", "[ ] Hide unowned") ~= nil) == not both
    and (not both or find("text", "[ ] Hide unowned")[4] == h[4]),
    "the mouse just above the middle: Merge chapters is the button" .. (both and ", Hide unowned plain text" or " (and Hide unowned, which the mouse isn't on)"))
  click = { at_mouse = true }; step(3)
  check(ticked() == "merge ", "a click there ticks Merge chapters and nothing else (ticked: " .. ticked() .. ")")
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

-- copies and search as usual: the lines All, Copies, Search Results
SB.show_copies(PLAYER, "DAMAGE"); step(4)
check(SB.selected == "9:1" and row_str() == "DAMAGE#-1" and find_count("^2$"), "right-click: the copies page as usual (one group: 2)")
SB.set_search(PLAYER, "o"); step(3)
SB.show_copies(PLAYER, "DAMAGE"); step(4)
local all, copies, search = find("button", "All"), find("button", "Copies"), find("button", "Search Results")
check(all and copies and search and all[4] < copies[4] and copies[4] < search[4], "All, then Copies, then Search Results")
SB.set_search(PLAYER, ""); click = { match = "All" }; step(4)
check(SB.selected == "10:1" and not SB.copies_of, "All clicked: back to All 1, copies closed")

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

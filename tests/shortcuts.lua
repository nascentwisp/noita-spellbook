-- Keyboard shortcuts (files/keys.lua): a key for each of the spellbook's buttons, none to begin
-- with. In the mod settings a shortcut's line is a button: click it, then press the key;
-- right-click for none. A shortcut acts once when its key goes down, and only while the inventory
-- is open (storing a wand's spells too: a key pressed during play must not empty a wand); none
-- while the search box has the keyboard or a mouse button is held.
EXTRA_ACTIONS = {}
for i = 1, 20 do EXTRA_ACTIONS[i] = { id = "P" .. i, name = "p" .. i, description = "", sprite = "p" .. i .. ".png", type = 0 } end
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
comps[EntityGetFirstComponentIncludingDisabled(PLAYER, "Inventory2Component")].f.mActiveItem = WAND
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
local function press(code, frames) keys_down[code] = true; step(frames or 1); keys_down[code] = nil; step() end
local function bind(id, code) settings["spellbook.key_" .. id] = code and tostring(code) or "" end
local K = { J = 13, L = 15, I = 12, K = 14, G = 10, M = 16, H = 11, C = 6, F = 9, U = 24 }

-- the mod settings: a folded group, every shortcut with no key; set by a click and a key press
load_settings()
local head, by_id, n = nil, {}, 0
for _, st in ipairs(mod_settings) do
  if st.id == "heading_shortcuts" then head = st end
  if st.id and st.id:match("^key_") then
    n = n + 1
    by_id[st.id] = st
    check(head and st.id == "key_" .. SB.SHORTCUTS[n] and st.value_default == "", st.ui_name .. ": under the heading, no key to begin with")
  end
end
check(n == #SB.SHORTCUTS, "a line for each shortcut")
-- the heading: one button, "+ Keyboard shortcuts", white and with no tooltip; folded to begin with
local function draw_head() gui_log = {}; head.ui_fn("spellbook", 1, false, 3, head) end
draw_head()
local name = find("button", "+ Keyboard shortcuts")
check(name and name.color == nil and #name.options == 0 and #gui_log == 1, "the heading: one button, + Keyboard shortcuts, in white, nothing else (no tooltip)")
gui_log = {}; by_id.key_store_held.ui_fn("spellbook", 1, false, 7, by_id.key_store_held)
check(#gui_log == 0, "folded to begin with: its lines aren't drawn")
click = { match = "+ Keyboard shortcuts" }; draw_head(); draw_head()
check(find("button", "- Keyboard shortcuts"), "a click on the heading unfolds it: - Keyboard shortcuts")
local just_down = {}
function InputIsKeyJustDown(k) return just_down[k] == true end
local st = by_id.key_store_held
local function draw() gui_log = {}; st.ui_fn("spellbook", 1, false, 7, st) end
draw()
check(find("button", "Store all: Held wand: none"), "its line says it has none")
check(find_tip("Stores every spell in your held wand", "^Left%-click, then press a key%. Right%-click to unbind$"),
  "its tooltip: what it does, then how to set its key")
for _, id in ipairs(SB.SHORTCUTS) do
  local one = by_id["key_" .. id]
  gui_log = {}; one.ui_fn("spellbook", 1, false, 7, one)
  local tip = find("tooltip", one.ui_description)
  check(tip and not one.ui_description:find("\n") and tip[3] == "Left-click, then press a key. Right-click to unbind",
    one.ui_name .. ": one line saying what it does, and the same second line")
end
draw()
hover_label = "Store all: Held wand: none"; click = { match = hover_label }; draw()
hover_label = "Store all: Held wand: press a key..."; draw()
check(find("button", "Store all: Held wand: press a key..."), "clicked: it waits for a key")
just_down[K.G] = true; draw(); just_down = {}
draw()
check(settings["spellbook.key_store_held"] == "10" and next_settings["spellbook.key_store_held"] == "10" and find("button", "Store all: Held wand: G"),
  "a key pressed: it is the shortcut's key, and its line names it")
just_down[K.H] = true; draw(); just_down = {}
check(settings["spellbook.key_store_held"] == "10", "a key pressed without a click first: nothing changes")
hover_label = "Store all: Held wand: G"; click = { match = hover_label }; draw()
hover_label = nil; draw()
just_down[K.H] = true; draw(); just_down = {}
check(settings["spellbook.key_store_held"] == "10", "clicked, then the mouse moved off the line: it stops waiting")
hover_label = "Store all: Held wand: G"; click = { match = hover_label }; draw()
hover_label = "Store all: Held wand: press a key..."
just_down[41] = true; draw(); just_down = {}
check(settings["spellbook.key_store_held"] == "10", "Escape isn't taken as a key")
click = { match = hover_label, right = true }; draw(); draw()
check(settings["spellbook.key_store_held"] == "" and find("button", "Store all: Held wand: none"), "right-click: no key")
hover_label = nil
gui_log = {}

-- in the game. 22 projectiles (2 pages), a modifier and a utility spell: three lines
step()
SB.add("LIGHT_BULLET", -1, 1); SB.add("BOMB", 3, 1)
for i = 1, 20 do SB.add("P" .. i, -1, 1) end
SB.add("DAMAGE", -1, 1); SB.add("TELEPORT_PROJECTILE", -1, 1)
inventory_open = true; step(3)
check(SB.selected == "0:1", "Projectiles 0 selected")
press(K.L)
check(SB.selected == "0:1", "no shortcut has a key: a key press does nothing")

bind("page_next", K.L); bind("page_prev", K.J); bind("line_next", K.K); bind("line_prev", K.I)
press(K.L)
check(SB.selected == "0:2" and SB.shown == "0:2", "Next page: Projectiles 1, shown")
press(K.L, 20)
check(SB.selected == "0:1", "again, held for a while: one page on, and from the line's last page that is round to its first")
press(K.J)
check(SB.selected == "0:2", "Previous page from a line's first page: round to its last")
press(K.J)
check(SB.selected == "0:1", "again: the page before")
press(K.K); press(K.L); press(K.J)
check(SB.selected == "2:1", "on a line with one page (Projectile modifiers), Next page and Previous page stay on it")
press(K.I); press(K.L)
check(SB.selected == "0:2", "(Projectiles 1 again)")
press(K.K)
check(SB.selected == "2:1", "Next line: the first page of the line below")
press(K.I)
check(SB.selected == "0:1", "Previous line: the first page of the line above")
press(K.I)
check(SB.selected == "6:1", "Previous line from the first line: round to the last")
press(K.K)
check(SB.selected == "0:1", "Next line from the last: round to the first")

-- the boxes, the panel's arrow
bind("merge_categories", K.M); bind("group_uses", K.U); bind("show_unowned", K.H); bind("collapse", K.C)
press(K.M)
check(settings["spellbook.merge_categories"] == true and SB.key_type(SB.selected) == SB.ALL, "Merge categories: ticked, the All line selected")
press(K.L)
check(SB.selected == "10:2", "Next page goes along the All line")
press(K.M)
check(settings["spellbook.merge_categories"] == false and SB.key_type(SB.selected) == 0, "again: unticked")
press(K.U)
check(settings["spellbook.group_uses"] == false and SB.group_uses() == false, "Group uses: unticked (it is ticked to begin with)")
press(K.U)
check(settings["spellbook.group_uses"] == true, "again: ticked")
press(K.H)
check(settings["spellbook.show_unowned"] == true, "Show unowned: ticked (it was unticked)")
press(K.H)
check(settings["spellbook.show_unowned"] == false, "again: unticked")
press(K.C)
check(settings["spellbook.panel_collapsed"] == true, "Collapse: the panel collapsed")
press(K.C)
check(settings["spellbook.panel_collapsed"] == false, "again: expanded")

-- not while a mouse button is held; not with the inventory closed
SB.switch_page(PLAYER, "0:1"); step(2)
mouse_down = true; step(); press(K.L); mouse_down = false; step(2)
check(SB.selected == "0:1", "a mouse button held: the key does nothing")
inventory_open = false; step(2)
press(K.L)
check(SB.selected == "0:1", "the inventory closed: Next page does nothing")

-- Store all, with the inventory closed: nothing either, where wands can be edited too, and no
-- message (chosen in play: a key pressed during play can't empty a wand)
bind("store_held", K.G)
bind("store_all", K.F)
local always = in_wand("ACID_TRAIL", -1, 0)
comps[EntityGetFirstComponentIncludingDisabled(always, "ItemComponent")].f.permanently_attached = true
local a, b = in_wand("DAMAGE", -1, 1), in_wand("BOMB", 2, 2)
step()
effects.EDIT_WANDS_EVERYWHERE = 1
local said = #printed
press(K.G)
press(K.F)
check(EntityGetParent(a) == WAND and EntityGetParent(b) == WAND and group("DAMAGE", -1).count == 1 and not group("BOMB", 2),
  "the inventory closed: Store all: Held wand and Store all: All wands store nothing")
check(#printed == said and next(row()) == nil, "and say nothing; the row stays empty")
effects.EDIT_WANDS_EVERYWHERE = nil
inventory_open = true; step(3)
check(SB.shown == "0:1" and row()[1].id == "LIGHT_BULLET", "the inventory opened: the selected page as usual")

-- Store all: Held wand, with the inventory open, as the button does
press(K.G)
check(EntityGetParent(a) == WAND and printed[#printed]:find("only be edited in a Holy Mountain"), "where wands can't be edited: a message, the spells stay")
effects.EDIT_WANDS_EVERYWHERE = 1
comps[INV2].f.mForceRefresh, comps[INV2].f.mActualActiveItem = false, 7
press(K.G)
check(ents[a].dead and ents[b].dead and EntityGetParent(always) == WAND, "where they can: the held wand's spells are stored, the always-cast spell stays")
check(group("DAMAGE", -1).count == 2 and group("BOMB", 2).count == 1 and where("DAMAGE").total == 2 and where("BOMB").total == 2, "each counted once")
check(printed[#printed] == "Spellbook: stored 2 spells from your held wand", "a message says what was stored")
check(comps[INV2].f.mActualActiveItem == 0 and comps[INV2].f.mForceRefresh == true, "the game is told to reload the wand and show the change")

-- Store all: All wands
local c = in_wand("DAMAGE", -1, 1); step()
press(K.F)
check(ents[c].dead and group("DAMAGE", -1).count == 3 and where("DAMAGE").total == 3
  and printed[#printed] == "Spellbook: stored 1 spell from your wands", "Store all: All wands: stored")

-- Search: the box takes the keyboard (the key itself isn't typed); the shortcuts then type
bind("search", K.F)
press(K.F)
check(SB.ui.search_focus == true and comps[CONTROLS].f.enabled == false and SB.search_text == "", "Filter by name: the search box has the keyboard, nothing typed yet")
check(SB.ui.panel_focus == true, "and the panel has focus, as after a click on the box")
press(K.L)
check(SB.search_text == "l", "then L is typed, not Next page")
press(40)
check(SB.ui.search_focus == false and comps[CONTROLS].f.enabled == true, "Enter gives the keyboard back")
settings["spellbook.panel_collapsed"] = true; step(2)
press(K.F); step()
check(SB.ui.search_focus == true and settings["spellbook.panel_collapsed"] == false and SB.search_text == "l", "with the panel collapsed: it is expanded, the key still not typed")
io.write("\nall checks passed\n")

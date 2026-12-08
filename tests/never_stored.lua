-- The spells never stored: a list in the mod settings, "Spells never stored", each entry part of
-- a spell's name (any case, as the filter box matches). A spell on it is treated as the Sampo
-- is: picked up, its card stays in the row, alive and not counted, and every page leaves its
-- slot free; Store all leaves it in its wand. It is for spells of other mods that keep
-- something of their own on the card (which spells a compressed spell holds), which a stored
-- copy would lose: the spellbook keeps a spell's id and its uses, nothing else.
-- Copies stored before the spell was put on the list stay in the spellbook, as its own cards.
-- Taken off the list, a card in the row is stored like any other.
-- The list's lines in the menu: "Sampo" first, grey, which can't be removed; an entry, removed
-- by a right-click; "Add a spell...", clicked and then typed into, Enter adding what was typed.
-- (a spell whose name has capitals, as the game's names have: the stand-in's own are lower case)
EXTRA_ACTIONS = { { id = "RED_MAGIC", name = "Red Magic", description = "", sprite = "red.png", type = 0 } }
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
comps[EntityGetFirstComponentIncludingDisabled(PLAYER, "Inventory2Component")].f.mActiveItem = WAND
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
local K = "spellbook.never_store"
local function list(text) settings[K], next_settings[K] = text, text end
local function listed(ids)
  local o = {}
  for _, id in ipairs({ "LIGHT_BULLET", "BOMB", "DAMAGE", "NUKE", "SPLITTER", "ACID_TRAIL", "TELEPORT_PROJECTILE", "RED_MAGIC" }) do
    if SB.never_stored(id) then o[#o + 1] = id end
  end
  return table.concat(o, " ")
end

-- which spells an entry names
check(listed() == "", "no list: no spell is on it")
list("Bom")
check(listed() == "BOMB", "Bom: the spell whose name has it, in any case: " .. listed())
list("zzz\nlight\nacid")
check(listed() == "LIGHT_BULLET ACID_TRAIL", "three entries, one on each line: the spells any of them names: " .. listed())
list("red magic")
check(listed() == "RED_MAGIC", "red magic: the spell named Red Magic, capitals or not: " .. listed())
list("t")
check(listed() == "LIGHT_BULLET SPLITTER ACID_TRAIL TELEPORT_PROJECTILE", "t: every spell with a t in its name: " .. listed())
list("")
check(listed() == "", "the list emptied: none again")

-- picked up with the inventory closed: the card stays in the row, alive, and nothing is stored
SB.add("BOMB", 3, 1)   -- (a copy stored before the spell was put on the list)
list("bomb")
local said = #printed
local c = world_pickup("BOMB", 3)
step(5)
check(not ents[c].dead and EntityGetParent(c) == INV_FULL and group("BOMB", 3).count == 1 and not SB.reps[c],
  "a Bomb picked up while Bomb is on the list: its card is left alive in the row, and isn't stored")
check(#printed == said, "with no message")
local logged = 0
for _, line in ipairs(SB.log_lines or {}) do if line:find("never stored") then logged = logged + 1 end end
check(logged == 1, "the log says once that it is left alone: " .. logged)
-- another spell picked up then is stored as usual
local d = world_pickup("LIGHT_BULLET", -1)
step(3)
check(ents[d].dead and group("LIGHT_BULLET", -1).count == 1 and printed[#printed]:find("^Spellbook: light_bullet stored"),
  "a Spark bolt picked up then: stored as usual: " .. printed[#printed])

-- the inventory opened: it stays in its slot, and every page leaves that slot free, as for the
-- Sampo. The copy stored before is on its page, one of the spellbook's own cards
inventory_open = true; click = nil; step(4)
SB.switch_page(PLAYER, "0:1"); step(4)
local r = row()
check(r[1] and r[1].e == c and r[2] and r[2].id == "LIGHT_BULLET" and r[3] and r[3].id == "BOMB" and SB.reps[r[3].e] and not r[4],
  "the inventory opened: it stays in slot 1, the page's spells are from slot 2, the stored Bomb among them: " .. row_str())
check(page_str("0:1") == "# LIGHT_BULLET#-1 BOMB#3" and SB.open_slot == 16, "the page leaves slot 1 free: " .. page_str("0:1"))
step(10)
r = row()
check(not ents[c].dead and r[1] and r[1].e == c and r[3] and SB.reps[r[3].e] and group("BOMB", 3).count == 1,
  "ten frames on: both as they were (the spellbook's own Bomb is still its own)")
check(where("BOMB").book == 1 and where("BOMB").loose == 1 and where("BOMB").total == 2, "every Bomb counted once: one stored, one in the row")
-- moved to another slot by the player: the pages follow, as for the Sampo
set_slot(c, 16); step(5)
r = row()
check(r[16] and r[16].e == c and r[1] and r[1].id == "LIGHT_BULLET" and r[2] and r[2].id == "BOMB" and SB.open_slot == 15,
  "dragged to the last slot: the page's spells are from slot 1, and the open slot is 15: " .. row_str())
set_slot(c, 1); step(5)

-- Store all leaves a spell on the list in its wand
effects.EDIT_WANDS_EVERYWHERE = 1
local w1 = in_wand("BOMB", 2, 0)
local w2 = in_wand("SPLITTER", -1, 1)
step(3)
click = { match = "Held wand" }; step(3); click = nil
check(not ents[w1].dead and EntityGetParent(w1) == WAND and not group("BOMB", 2), "Store all, a Bomb and a Splitter in the wand: the Bomb stays in it")
check(ents[w2].dead and group("SPLITTER", -1).count == 1, "the Splitter is stored")
check(printed[#printed] == "Spellbook: stored 1 spell from your held wand", "the message counts what was stored: " .. printed[#printed])
step(2)
local why = false
for _, w in ipairs(gui_log) do if w[1] == "tooltip" and w[2]:find("has no spells to store") then why = true end end
check(find("text", "Held wand") and not find("button", "Held wand") and why, "only the Bomb left in the wand: Held wand is grey, with nothing to store")
SB.from_wands(PLAYER, "all"); step(3)
check(not ents[w1].dead and EntityGetParent(w1) == WAND and not group("BOMB", 2), "All wands used anyway (a shortcut): the Bomb stays")

-- taken off the list: the card in the row is stored like any other, and Store all takes the
-- wand's
list("")
step(5)
r = row()
check(ents[c].dead and group("BOMB", 3).count == 2 and r[1] and r[1].id == "LIGHT_BULLET", "Bomb taken off the list: the card in the row is stored: " .. row_str())
click = { match = "Held wand" }; step(3); click = nil
check(ents[w1].dead and group("BOMB", 2).count == 1 and where("BOMB").total == 3, "and Store all takes the one in the wand")
-- (with the inventory closed too: stored as a pickup is)
inventory_open = false; step(3)
list("damage")
local e = world_pickup("DAMAGE", -1)
step(4)
check(not ents[e].dead and not group("DAMAGE", -1), "Damage plus on the list, one picked up: left in the row")
list("")
step(3)
check(ents[e].dead and group("DAMAGE", -1).count == 1 and printed[#printed]:find("^Spellbook: damage stored"), "taken off the list with the inventory closed: stored, with the usual message")

-- a game loaded with one in the row: it is left alone, and the spellbook's own card of the
-- same spell (a copy stored before) is still its own
list("splitter")
local s = world_pickup("SPLITTER", -1)
step(3)
inventory_open = true; step(4)
SB.switch_page(PLAYER, "0:1"); step(4)
local function splitters()
  local n, own = 0, 0
  for _, card in pairs(row()) do
    if card.id == "SPLITTER" then n = n + 1; if SB.reps[card.e] then own = own + 1 end end
  end
  return n, own
end
local n, own = splitters()
check(not ents[s].dead and n == 2 and own == 1 and group("SPLITTER", -1).count == 1,
  "a Splitter picked up while Splitter is on the list, with one stored before: both in the row, one the spellbook's own: " .. row_str())
-- (a loaded game has a new Lua state: the spellbook has no record of its own cards then, only
-- the mark on each)
for card in pairs(SB.reps) do SB.reps[card] = nil end
SB.prepare(PLAYER); step(4)
n, own = splitters()
check(not ents[s].dead and EntityGetParent(s) == INV_FULL and n == 2 and own == 1 and group("SPLITTER", -1).count == 1 and where("SPLITTER").total == 2,
  "the game loaded: the same, every Splitter counted once: " .. row_str())
list("")
inventory_open = false; step(4)

-- The list in the mod settings ------------------------------------------------------------------
load_settings()
local by_id, order = {}, {}
for i, st in ipairs(mod_settings) do if st.id then by_id[st.id], order[st.id] = st, i end end
local head, lines = by_id.heading_never_store, by_id.never_store_list
check(head and lines and head.not_setting and lines.not_setting and by_id.never_store and by_id.never_store.hidden,
  "the menu has a heading and the list's lines, neither a setting, and a hidden setting that holds the list")
check(order.heading_never_store == order.panel_pad + 1 and order.never_store_list == order.heading_never_store + 1
  and order.heading_shortcuts > order.never_store_list and order.heading_shortcuts <= order.never_store_list + 2,
  "they are under Panel padding and above the keyboard shortcuts")
local just_down = {}
function InputIsKeyJustDown(k) return just_down[k] == true end
local function draw() gui_log = {}; lines.ui_fn("spellbook", 1, false, 1, lines) end
local function draw_head() gui_log = {}; head.ui_fn("spellbook", 1, false, 1, head) end
local function saved() return settings[K] end
-- (the line being typed into: "Add: text_", with spaces after it up to the width it has with
-- every character typed, so that it stays under the mouse)
local function typing(text)
  local label = "Add: " .. text .. "_"
  while GuiGetTextDimensions(nil, label) < GuiGetTextDimensions(nil, "Add: " .. string.rep("0", 24) .. "_") do label = label .. " " end
  return label
end
local ADD = "Add a spell..."
local KEY = { back = 42, enter = 40, keypad_enter = 88, [" "] = 44, ["-"] = 45, ["'"] = 52, [","] = 54, ["."] = 55, ["0"] = 39 }
for i = 0, 25 do KEY[string.char(97 + i)] = 4 + i end
for i = 1, 9 do KEY[tostring(i)] = 29 + i end
-- (a key goes down for a frame, with the mouse on the line as it is drawn then)
local function tap(key, shown) hover_label = typing(shown); just_down[KEY[key]] = true; draw(); just_down = {} end
-- (a word typed, key by key, after what the line shows)
local function type_word(word, shown)
  for i = 1, #word do tap(word:sub(i, i), shown .. word:sub(1, i - 1)) end
end
local function start() hover_label = ADD; click = { match = ADD }; draw(); click = nil end

-- folded to begin with, as the other groups are: only the heading
draw_head()
check(find("button", "+ Spells never stored") and #gui_log == 1, "the heading: + Spells never stored")
draw()
check(#gui_log == 0, "folded: none of its lines is drawn")
click = { match = "+ Spells never stored" }; draw_head(); click = nil
draw_head()
check(find("button", "- Spells never stored"), "clicked: - Spells never stored")
draw()
local sampo = find("text", "Sampo")
check(sampo and sampo.color and sampo.color[1] == 0.6 and not find("button", "Sampo") and gui_log[1] == sampo,
  "its first line is Sampo, grey text and no button: it can't be removed")
check(find("button", ADD) and #gui_log == 4, "then the line Add a spell..., and each of the two has a tooltip")
check(find_tip(lines.ui_description, "^Left%-click, type part of a spell's name, then press Enter$"), "the Add line's tooltip: what the list is for, then how to add to it")
local function tips_fit()
  for _, w in ipairs(gui_log) do
    if w[1] == "tooltip" then
      for line in (w[2] .. "\n" .. w[3] .. "\n"):gmatch("(.-)\n") do if #line > 74 then return false, line end end
    end
  end
  return true
end
check(tips_fit(), "the tooltips' lines fit in the menu")

-- keys with no click first do nothing
tap("b", ""); hover_label = ADD; draw()
check(find("button", ADD) and (saved() or "") == "", "a key with no click first: nothing")
-- a click, then a name typed and Enter: the entry is on the list, in the menu and in the run
start(); hover_label = typing(""); draw()
check(find("button", typing("")) and not find("button", ADD), "clicked: the line is Add: _, where typing goes")
type_word("bom", "")
hover_label = typing("bom"); draw()
check(find("button", typing("bom")) and (saved() or "") == "", "b, o, m: Add: bom_, and nothing is on the list yet")
tap("x", "bom"); tap("back", "bomx")
tap(" ", "bom")
tap("enter", "bom ")
hover_label = nil; draw()
check(saved() == "bom" and next_settings[K] == "bom", "x, Backspace, a space, Enter: bom is on the list (without the space at its end), in the menu too")
check(find("button", "bom") and find("button", ADD) and gui_log[3][2] == "bom" and #gui_log == 6,
  "the list: Sampo, bom, Add a spell..., each with its tooltip")
check(find_tip(gui_log[4][2], "^Right%-click to remove$") and gui_log[4][1] == "tooltip" and tips_fit(), "an entry's tooltip ends with how to remove it, and its lines fit")
check(SB.never_stored("BOMB") and not SB.never_stored("LIGHT_BULLET"), "and in the run: Bomb is never stored")
-- a second entry goes under the first; one already there isn't added twice; nothing typed adds nothing
start(); type_word("red magic", ""); tap("keypad_enter", "red magic")
check(saved() == "bom\nred magic", "red magic typed, and the keypad's Enter: under bom, the space in it kept")
start(); type_word("bom", ""); tap("enter", "bom")
check(saved() == "bom\nred magic", "bom typed again: not added twice")
start(); tap("enter", "")
hover_label = nil; draw()
check(saved() == "bom\nred magic" and find("button", ADD), "Enter with nothing typed: nothing added, and the typing is over")
start(); tap(" ", ""); tap(" ", " "); tap("enter", "  ")
check(saved() == "bom\nred magic", "only spaces typed: nothing added")
-- the other characters it takes, and at most 24 of them
start(); type_word("a-b'c,d.e 0189", ""); tap("enter", "a-b'c,d.e 0189")
check(saved() == "bom\nred magic\na-b'c,d.e 0189", "letters, digits, space, - ' , . are typed: " .. saved():match("[^\n]+$"))
start(); type_word(string.rep("z", 24), ""); tap("z", string.rep("z", 24)); tap("enter", string.rep("z", 24))
check(saved() == "bom\nred magic\na-b'c,d.e 0189\n" .. string.rep("z", 24), "at most 24 characters: a 25th isn't typed")

-- a right-click on an entry removes it; a left-click does nothing
hover_label = "red magic"; click = { match = "red magic" }; draw(); click = nil
check(saved():find("red magic", 1, true), "a left-click on an entry: nothing")
click = { match = "red magic", right = true }; draw(); click = nil
check(saved() == "bom\na-b'c,d.e 0189\n" .. string.rep("z", 24) and next_settings[K] == saved(), "a right-click on it: removed, the others in their order, in the menu too")
click = { match = string.rep("z", 24), right = true }; draw(); click = nil
click = { match = "a-b'c,d.e 0189", right = true }; draw(); click = nil
hover_label = nil; draw()
check(saved() == "bom" and not find("button", "red magic") and #gui_log == 6, "two more removed: only bom is left")
check(not find("button", "Sampo"), "(Sampo is still text: nothing to right-click)")

-- typing is given up by the mouse leaving the line, a right-click on it, or folding the group:
-- nothing is added, and the next click starts with nothing typed
start(); type_word("li", "")
hover_label = nil; draw(); draw()
check(saved() == "bom" and find("button", ADD), "l, i, then the mouse off the line: nothing added, the line is Add a spell... again")
tap("g", "li")
check(saved() == "bom" and find("button", ADD), "keys after that do nothing")
start(); hover_label = typing(""); draw()
check(find("button", typing("")), "clicked again: nothing typed yet")
type_word("li", "")
hover_label = typing("li"); click = { match = typing("li"), right = true }; draw(); click = nil
hover_label = ADD; draw()
check(saved() == "bom" and find("button", ADD), "l, i, then a right-click on the line: nothing added")
start(); type_word("li", "")
click = { match = "- Spells never stored" }; draw_head(); click = nil
hover_label = typing("li"); draw()
check(#gui_log == 0 and saved() == "bom", "l, i, then the group folded: nothing added, nothing drawn")
click = { match = "+ Spells never stored" }; draw_head(); click = nil
hover_label = ADD; draw()
check(find("button", ADD), "unfolded: the line is Add a spell... again")
-- a second click on the line adds what was typed, as Enter does
start(); type_word("light", "")
hover_label = typing("light"); click = { match = typing("light") }; draw(); click = nil
check(saved() == "bom\nlight" and SB.never_stored("LIGHT_BULLET"), "l, i, g, h, t, then a second click on the line: added")

-- a key held down repeats, as in the menu's layer line: after 18 drawings of the line, then
-- every 3
-- (a key held for n drawings, the mouse staying on the line as it changes; then one more
-- drawing, which shows what was typed)
local function hold(key, drawings)
  hover_label, hover_pattern = nil, "^Add: "
  for i = 1, drawings do
    just_down[KEY[key]] = (i == 1) or nil; keys_down[KEY[key]] = true; draw()
  end
  just_down = {}; keys_down[KEY[key]] = nil
  draw()
end
start()
hold("a", 18)
check(find("button", typing("a")), "a held for 18 drawings: typed once so far")
hold("c", 25)
check(find("button", typing("acccc")), "c held for 25: typed, then again after 18 and every 3 after that")
hold("back", 25)
check(find("button", typing("a")), "Backspace held as long: four characters gone")
-- a key that was let go doesn't go on repeating, and one still down when the typing starts does nothing
just_down[KEY.d] = true; draw(); just_down = {}
for _ = 1, 30 do draw() end
check(find("button", typing("ad")), "a key pressed and let go: typed once")
hover_pattern = nil; draw(); draw()
-- (nor does one that was repeating when the typing was given up, still held at the next click)
start(); hover_pattern = "^Add: "
just_down[KEY.f] = true; keys_down[KEY.f] = true; draw(); just_down = {}
for _ = 1, 20 do draw() end
hover_pattern = nil; draw(); draw()
start(); hover_pattern = "^Add: "
for _ = 1, 30 do draw() end
keys_down[KEY.f] = nil
check(find("button", typing("")), "a key that was repeating when the typing was given up, held on into the next: nothing typed")
hover_pattern = nil; draw(); draw()
keys_down[KEY.e] = true
start(); hover_pattern = "^Add: "
for _ = 1, 30 do draw() end
keys_down[KEY.e] = nil
check(find("button", typing("")), "a key held since before the click: nothing typed")
hover_pattern = nil; draw(); draw()
check(saved() == "bom\nlight", "(given up: nothing added)")

-- "Reset all settings" leaves the list alone (tests/settings_menu.lua)
list("")
print("\nall checks passed")

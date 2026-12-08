-- The unmanaged spells: a list in the mod settings, "Unmanaged spells". An entry is a keyword,
-- part of a spell's name (any case, as the filter box matches), or, switched to it by a
-- left-click, an exact match: a spell's whole name. A spell on it is treated as the Sampo is:
-- picked up, its card stays in the row, alive and not counted, and every page leaves its slot
-- free; Store all leaves it in its wand. It is for spells of other mods that store extra data
-- on the card (which spells a compressed spell holds), which a copy in the spellbook would
-- lose: the spellbook keeps a spell's id and its uses, nothing else.
-- Copies stored before the spell was put on the list stay in the spellbook, as its own cards.
-- Taken off the list, a card in the row is stored like any other.
-- The list's lines in the menu: "Sampo (exact match)" first, written as an entry is but grey
-- and not a button, with an exact match's tooltip that says "Matches 1 spell: Sampo" and ends
-- "Sampo can't be removed from this list" where an entry's says what the clicks do; an entry (a
-- left-click switches it between part of a name and an exact match, a right-click removes
-- it); "Add a keyword...", clicked and then typed into, Enter adding what was typed. While a
-- game is running, an entry's tooltip, and the Add line's while it is typed into, say which
-- spells it matches.
-- (a spell whose name has capitals, as the game's names have: the stand-in's own are lower case)
EXTRA_ACTIONS = { { id = "RED_MAGIC", name = "Red Magic", description = "", sprite = "red.png", type = 0 } }
-- (and one whose name holds another spell's whole name, as Glitter bomb holds Bomb)
EXTRA_ACTIONS[2] = { id = "GLITTER_BOMB", name = "Glitter Bomb", description = "", sprite = "glitter.png", type = 0 }
-- (and spells with long names, eight and seventy of them, for the lines that say which spells an entry names)
for i = 1, 8 do EXTRA_ACTIONS[#EXTRA_ACTIONS + 1] = { id = "LONG" .. i, name = "Long spell name number " .. i, description = "", sprite = "long.png", type = 6 } end
for i = 1, 70 do EXTRA_ACTIONS[#EXTRA_ACTIONS + 1] = { id = "FILL" .. i, name = string.format("Filler spell number %02d", i), description = "", sprite = "fill.png", type = 6 } end
dofile("tests/support/stubs.lua")
add_tag(WAND, "wand")
add_comp(WAND, "ItemComponent", { inventory_slot = { 0, 0 } })
comps[EntityGetFirstComponentIncludingDisabled(PLAYER, "Inventory2Component")].f.mActiveItem = WAND
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
step()
local K = "spellbook.unmanaged"
local function list(text) settings[K], next_settings[K] = text, text end
local function listed(ids)
  local o = {}
  for _, id in ipairs({ "LIGHT_BULLET", "BOMB", "DAMAGE", "NUKE", "SPLITTER", "ACID_TRAIL", "TELEPORT_PROJECTILE", "RED_MAGIC", "GLITTER_BOMB" }) do
    if SB.unmanaged(id) then o[#o + 1] = id end
  end
  return table.concat(o, " ")
end

-- which spells an entry names
check(listed() == "", "no list: no spell is on it")
list("Bom")
check(listed() == "BOMB GLITTER_BOMB", "Bom: the spells whose name has it, in any case: " .. listed())
list("zzz\nlight\nacid")
check(listed() == "LIGHT_BULLET ACID_TRAIL", "three entries, one on each line: the spells any of them names: " .. listed())
list("red magic")
check(listed() == "RED_MAGIC", "red magic: the spell named Red Magic, capitals or not: " .. listed())
list("t")
check(listed() == "LIGHT_BULLET SPLITTER ACID_TRAIL TELEPORT_PROJECTILE GLITTER_BOMB", "t: every spell with a t in its name: " .. listed())
-- an entry for an exact match (kept with = before it): only the spell with exactly that name,
-- capitals or not. (Reported in play: "bomb" names Glitter bomb and the other bombs too, so
-- Bomb alone couldn't be named)
list("=bomb")
check(listed() == "BOMB", "=bomb: only the spell named Bomb, not Glitter Bomb: " .. listed())
list("=Glitter BOMB\n=bom")
check(listed() == "GLITTER_BOMB", "=Glitter BOMB and =bom: Glitter Bomb, capitals or not; no spell is named bom: " .. listed())
list("=bomb\nred")
check(listed() == "BOMB RED_MAGIC", "=bomb and red, one of each kind: Bomb and Red Magic: " .. listed())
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
for _, line in ipairs(SB.log_lines or {}) do if line:find("unmanaged") then logged = logged + 1 end end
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
local head, lines = by_id.heading_unmanaged, by_id.unmanaged_list
check(head and lines and head.not_setting and lines.not_setting and by_id.unmanaged and by_id.unmanaged.hidden,
  "the menu has a heading and the list's lines, neither a setting, and a hidden setting that holds the list")
local only_hidden = order.heading_shortcuts > order.unmanaged_list
for i = order.unmanaged_list + 1, order.heading_shortcuts - 1 do only_hidden = only_hidden and mod_settings[i].hidden == true end
check(order.heading_unmanaged == order.panel_pad + 1 and order.unmanaged_list == order.heading_unmanaged + 1 and only_hidden,
  "they are under Panel padding and above the keyboard shortcuts (only hidden settings between)")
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
local ADD = "Add a keyword..."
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
check(find("button", "+ Unmanaged spells") and #gui_log == 1, "the heading: + Unmanaged spells")
draw()
check(#gui_log == 0, "folded: none of its lines is drawn")
click = { match = "+ Unmanaged spells" }; draw_head(); click = nil
draw_head()
check(find("button", "- Unmanaged spells"), "clicked: - Unmanaged spells")
draw()
local SAMPO = "Sampo (exact match)"
local EXACT_TIP = "The spell with exactly this name is unmanaged: one you pick up stays\nin the SPELLS inventory, in the same slot on every page."
local sampo = find("text", SAMPO)
check(sampo and sampo.color and sampo.color[1] == 0.6 and not find("button", SAMPO) and not find("text", "Sampo") and gui_log[1] == sampo,
  "its first line is Sampo (exact match), written as an entry is, but grey text and no button: it can't be removed")
check(gui_log[2][1] == "tooltip" and gui_log[2][2] == EXACT_TIP and gui_log[2][3] == "Matches 1 spell: Sampo\nSampo can't be removed from this list",
  "its tooltip: an exact match's, with what it matches, and where that says what the clicks do, that it can't be removed (the author's own wording)")
check(find("button", ADD) and #gui_log == 4, "then the line Add a keyword..., and each of the two has a tooltip")
check(find_tip(lines.ui_description, "^Left%-click, type a keyword, then press Enter$"), "the Add line's tooltip: what the list is for, then how to add to it")
check(lines.ui_description:find("^Add a keyword: "), "(it is a keyword that is added: it matches several spells)")
-- (the author's own wording: the spells are unmanaged, not "never stored", as they are still
-- stored in the SPELLS inventory; and what the list is for)
check(lines.ui_description:find("that store extra data to enable special functionality", 1, true) and lines.ui_description:find("unmanaged", 1, true)
  and find_tip(EXACT_TIP, ""), "the tooltips say unmanaged, and what the list is for")
local said_stored = false
for _, w in ipairs(gui_log) do if w[1] == "tooltip" and (w[2] .. w[3]):find("never stor") then said_stored = true end end
check(not said_stored, "none says never stored")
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
-- (its tooltip is then for the spells that what is typed matches: none yet)
check(not find_tip(lines.ui_description, "") and #gui_log == 3, "while it is typed into it doesn't have that tooltip: Sampo and its tooltip, and the line")
type_word("bom", "")
hover_label = typing("bom"); draw()
check(find("button", typing("bom")) and (saved() or "") == "", "b, o, m: Add: bom_, and nothing is on the list yet")
tap("x", "bom"); tap("back", "bomx")
tap(" ", "bom")
tap("enter", "bom ")
hover_label = nil; draw()
check(saved() == "bom" and next_settings[K] == "bom", "x, Backspace, a space, Enter: bom is on the list (without the space at its end), in the menu too")
check(find("button", "bom") and find("button", ADD) and gui_log[3][2] == "bom" and #gui_log == 6,
  "the list: Sampo, bom, Add a keyword..., each with its tooltip")
local PART_HOW = "Left-click to make it an exact match\nRight-click to remove"
local EXACT_HOW = "Left-click to match part of a name again\nRight-click to remove"
check(gui_log[4][1] == "tooltip" and gui_log[4][2]:find("^Spells with this keyword in their name are unmanaged") and gui_log[4][3] == PART_HOW and tips_fit(),
  "an entry's tooltip: what it does, then what a left-click and a right-click do; its lines fit")
check(SB.unmanaged("BOMB") and not SB.unmanaged("LIGHT_BULLET"), "and in the run: Bomb is unmanaged")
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

-- a left-click on an entry switches it between part of a name and an exact match; a
-- right-click removes it
hover_label = "red magic"; click = { match = "red magic" }; draw(); click = nil
draw()
check(saved() == "bom\n=red magic\na-b'c,d.e 0189\n" .. string.rep("z", 24) and next_settings[K] == saved(),
  "a left-click on an entry: it is an exact match now (kept with = before it), in its place in the list, in the menu too")
local exact = find("button", "red magic (exact match)")
check(exact and not find("button", "red magic"), "its line says so: red magic (exact match)")
check(find_tip("The spell with exactly this name is unmanaged: one you pick up stays\nin the SPELLS inventory, in the same slot on every page.", "^" .. EXACT_HOW:gsub("%-", "%%-") .. "$") and tips_fit(),
  "its tooltip: the spell with exactly this name, and a left-click for part of a name again")
check(SB.unmanaged("RED_MAGIC") and SB.unmanaged("BOMB") and SB.unmanaged("GLITTER_BOMB"), "(in the run: Red Magic by an exact match, the bombs by a part)")
click = { match = "bom" }; draw(); click = nil
check(saved():find("^=bom\n") and not SB.unmanaged("BOMB") and not SB.unmanaged("GLITTER_BOMB"), "bom clicked: an exact match, and no spell is named bom: neither bomb is unmanaged")
click = { match = "bom (exact match)" }; draw(); click = nil
click = { match = "red magic (exact match)" }; draw(); click = nil
draw()
check(saved() == "bom\nred magic\na-b'c,d.e 0189\n" .. string.rep("z", 24) and find("button", "red magic") and find("button", "bom"),
  "a left-click on each again: part of a name again")
-- (one that is on the list both ways already stays as it is)
list("bom\n=bom"); draw()
click = { match = "bom" }; draw(); click = nil
click = { match = "bom (exact match)" }; draw(); click = nil
check(saved() == "bom\n=bom", "bom on the list both ways: a left-click on either changes nothing")
list("bom\nred magic\na-b'c,d.e 0189\n" .. string.rep("z", 24)); draw()
click = { match = "red magic", right = true }; draw(); click = nil
check(saved() == "bom\na-b'c,d.e 0189\n" .. string.rep("z", 24) and next_settings[K] == saved(), "a right-click on it: removed, the others in their order, in the menu too")
click = { match = string.rep("z", 24), right = true }; draw(); click = nil
click = { match = "a-b'c,d.e 0189", right = true }; draw(); click = nil
hover_label = nil; draw()
check(saved() == "bom" and not find("button", "red magic") and #gui_log == 6, "two more removed: only bom is left")
check(not find("button", SAMPO) and find("text", SAMPO), "(Sampo is still text: nothing to right-click)")

-- typing is given up by the mouse leaving the line, a right-click on it, or folding the group:
-- nothing is added, and the next click starts with nothing typed
start(); type_word("li", "")
hover_label = nil; draw(); draw()
check(saved() == "bom" and find("button", ADD), "l, i, then the mouse off the line: nothing added, the line is Add a keyword... again")
tap("g", "li")
check(saved() == "bom" and find("button", ADD), "keys after that do nothing")
start(); hover_label = typing(""); draw()
check(find("button", typing("")), "clicked again: nothing typed yet")
type_word("li", "")
hover_label = typing("li"); click = { match = typing("li"), right = true }; draw(); click = nil
hover_label = ADD; draw()
check(saved() == "bom" and find("button", ADD), "l, i, then a right-click on the line: nothing added")
start(); type_word("li", "")
click = { match = "- Unmanaged spells" }; draw_head(); click = nil
hover_label = typing("li"); draw()
check(#gui_log == 0 and saved() == "bom", "l, i, then the group folded: nothing added, nothing drawn")
click = { match = "+ Unmanaged spells" }; draw_head(); click = nil
hover_label = ADD; draw()
check(find("button", ADD), "unfolded: the line is Add a keyword... again")
-- a second click on the line adds what was typed, as Enter does
start(); type_word("light", "")
hover_label = typing("light"); click = { match = typing("light") }; draw(); click = nil
check(saved() == "bom\nlight" and SB.unmanaged("LIGHT_BULLET"), "l, i, g, h, t, then a second click on the line: added")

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

-- Shift types a capital (either Shift), as in the panel's search box. An entry is kept as it
-- was typed; which spells it names doesn't depend on its capitals, and neither does whether
-- it is on the list already
local function tap_shift(key, shown, right)
  keys_down[right and 229 or 225] = true; tap(key, shown); keys_down[225], keys_down[229] = nil, nil
end
start(); tap_shift("r", ""); type_word("ed ", "R"); tap_shift("m", "Red ", true); type_word("agic", "Red M")
hover_label = typing("Red Magic"); draw()
check(find("button", typing("Red Magic")), "r and m typed with Shift held (the left one, then the right): Add: Red Magic_")
tap("enter", "Red Magic")
check(saved() == "bom\nlight\nRed Magic" and SB.unmanaged("RED_MAGIC"), "Enter: Red Magic is on the list as it was typed")
start(); type_word("red magic", ""); tap("enter", "red magic")
start(); tap_shift("b", ""); type_word("om", "B"); tap("enter", "Bom")
check(saved() == "bom\nlight\nRed Magic", "red magic and Bom typed then: neither is added (they are there already, capitals or not)")
-- (one that is there as an exact match only can be added for a part)
list("=bom\nlight\nRed Magic")
start(); type_word("bom", ""); tap("enter", "bom")
check(saved() == "=bom\nlight\nRed Magic\nbom", "bom typed while the list has it as an exact match only: added")
list("bom\nlight\nRed Magic")

-- Which spells an entry matches is in its tooltip, while a game is running: the menu's Lua
-- can't see the run's spells, so it asks for them in a hidden setting (unmanaged_ask: a
-- number, then what it asks about, one on each line), and the mod answers in another on a
-- paused frame (unmanaged_names). The tooltip then begins "Matches 2 spells: a, b", on lines
-- that fit, at most six of them and then "and 52 more"; or "Matches no spells". Only there
-- (chosen in play): on the entry's own line the names pushed the tooltip off the screen, and
-- on a line under it they didn't all fit
local ASK, NAMES = "spellbook.unmanaged_ask", "spellbook.unmanaged_names"
-- (an entry's tooltip, its second part)
local function tip_under(label)
  for i, w in ipairs(gui_log) do
    if w[1] == "button" and w[2] == label then return gui_log[i + 1][1] == "tooltip" and gui_log[i + 1][3] or nil end
  end
end
local function no_names_line()
  for _, w in ipairs(gui_log) do if w[1] == "text" and w[2] ~= SAMPO then return false end end
  return true
end
hover_label = nil; draw()
check(find("button", "bom") and find("button", "light") and find("button", "Red Magic") and #gui_log == 10 and settings[NAMES] == nil,
  "no answer so far (no frame of the run since the menu asked): the entries alone")
check(tip_under("bom") == PART_HOW, "and an entry's tooltip says only what the clicks do")
check(settings[ASK] and settings[ASK]:match("^%d+\nbom\nlight\nRed Magic$"), "the menu has asked about its three entries: " .. tostring(settings[ASK]):gsub("\n", " / "))
step_paused(); draw()
check(tip_under("bom") == "Matches 2 spells: bomb, Glitter Bomb\n" .. PART_HOW and tip_under("light") == "Matches 1 spell: light_bullet\n" .. PART_HOW
  and tip_under("Red Magic") == "Matches 1 spell: Red Magic\n" .. PART_HOW,
  "a paused frame later: each entry's tooltip has the spells it matches, in the game's order, above what the clicks do")
check(#gui_log == 10 and no_names_line() and tips_fit(), "the lines are as they were: the names are in the tooltips only")
click = { match = "light", right = true }; draw(); click = nil
check(saved() == "bom\nRed Magic", "a right-click on an entry removes it all the same")
-- an exact match: the one spell with that name
click = { match = "bom" }; draw(); click = nil
draw(); step_paused(); draw()
check(tip_under("bom (exact match)") == "Matches no spells\n" .. EXACT_HOW, "bom switched to an exact match: no spell is named bom")
list("=bomb\nzzz\nli"); draw(); step_paused(); draw()
check(tip_under("bomb (exact match)") == "Matches 1 spell: bomb\n" .. EXACT_HOW, "=bomb: the spell named Bomb alone")
check(tip_under("zzz") == "Matches no spells\n" .. PART_HOW, "an entry that matches none: Matches no spells")
check(tip_under("li") == "Matches 3 spells: light_bullet, splitter, Glitter Bomb\n" .. PART_HOW, "one that matches three: all three")
-- many names: on lines that fit, at most six lines of them
list("long spell\nfiller"); draw(); step_paused(); draw()
local long_tip, filler_tip = tip_under("long spell"), tip_under("filler")
local function count(text, pattern) local n = 0 for _ in text:gmatch(pattern) do n = n + 1 end return n end
check(long_tip and long_tip:find("^Matches 8 spells: ") and count(long_tip, "Long spell name number %d") == 8 and long_tip:sub(-#PART_HOW - 9) == "number 8\n" .. PART_HOW and tips_fit(),
  "eight long names: all in the tooltip, on lines that fit, above what the clicks do")
local shown = filler_tip and count(filler_tip, "Filler spell number %d+") or 0
check(filler_tip:find("^Matches 70 spells: ") and shown > 6 and shown < 70 and count(filler_tip, "\n") == 8 and filler_tip:find(",\nand " .. (70 - shown) .. " more\nLeft%-click")
  and filler_tip:sub(-#PART_HOW) == PART_HOW, "seventy: six lines of names (" .. shown .. " of them), then how many more")
local answer = settings[NAMES]:match("\nfiller\t([^\n]*)")
check(answer and answer:match("^70\t") and count(answer, "Filler spell number %d+") == 60, "(the mod hands over at most 60 names for an entry, with how many there are)")

-- What is being typed into the Add line is asked about too: while it is typed into, the line's
-- tooltip says which spells that matches (and nothing else). It keeps what it says while the
-- next answer is on its way, so it doesn't flick as each letter is typed
list("bom"); hover_label = nil; draw(); step_paused()
-- (the Add line's tooltip while it is typed into: the last thing drawn)
local function typed_tip()
  local w, line = gui_log[#gui_log], gui_log[#gui_log - 1]
  return w[1] == "tooltip" and line[1] == "button" and line[2]:find("^Add: ") and w[3] == "" and w[2] or nil
end
-- (a key going down, and the next drawing of the line: what is typed is asked about as the
-- line is drawn with it)
local function key(k) just_down[KEY[k]] = true; draw(); just_down = {}; draw() end
start(); hover_pattern = "^Add: "
draw()
check(not typed_tip(), "nothing typed yet: no tooltip")
key("s"); key("p"); key("l")
check(not typed_tip() and settings[ASK]:match("^%d+\nbom\nspl$"), "s, p, l: the menu asks about spl too; no answer yet, so no tooltip")
step_paused(); draw()
check(typed_tip() == "Matches 1 spell: splitter" and no_names_line(), "a paused frame later: its tooltip is Matches 1 spell: splitter, and there is no line under it")
check(tip_under("bom") == "Matches 2 spells: bomb, Glitter Bomb\n" .. PART_HOW, "(the entries keep their names meanwhile)")
key("back"); key("back")
check(typed_tip() == "Matches 1 spell: splitter", "Backspace twice (s is left): the tooltip stays as it was until the answer comes")
step_paused(); draw()
local tip = typed_tip()
check(tip and tip:find("^Matches 79 spells: splitter, Long spell name number 1,") and count(tip, "\n") == 6 and tip:find("\nand %d+ more$") and tips_fit(),
  "then: Matches 79 spells, six lines of names that fit, and how many more")
key("z"); key("q"); step_paused(); draw()
check(typed_tip() == "Matches no spells", "s, z, q: Matches no spells")
key("back"); key("back"); key("back"); step_paused(); draw()
check(not typed_tip(), "everything deleted: no tooltip")
key("b"); step_paused(); draw()
check(typed_tip(), "(b: a tooltip again)")
hover_pattern = nil; draw(); draw()
check(find("button", ADD) and find_tip(lines.ui_description, "^Left%-click, type a keyword, then press Enter$"), "the typing given up: the line and its usual tooltip")
start(); hover_pattern = "^Add: "; draw()
check(not typed_tip(), "clicked again: no tooltip left from before")
hover_pattern = nil; draw(); draw()

-- An answer from before the game was started isn't shown: the mods, and so the spells, may be
-- others now. (The menu's Lua is new then; it asks with the next number, and shows nothing
-- until that one is answered.) So at the main menu, with no run, the entries are alone
settings[ASK], settings[NAMES] = "3\nbom", "3\nbom\t1\tsomething else"
next_settings[ASK], next_settings[NAMES] = nil, nil
load_settings()
for _, st in ipairs(mod_settings) do
  if st.id == "heading_unmanaged" then head = st end
  if st.id == "unmanaged_list" then lines = st end
end
click = { match = "+ Unmanaged spells" }; draw_head(); click = nil
draw(); draw()
check(find("button", "bom") and tip_under("bom") == PART_HOW and #gui_log == 6 and settings[ASK] == "4\nbom",
  "the game started again, an old answer still in the settings: not shown, and the menu asks again")
step_paused(); draw()
check(tip_under("bom") == "Matches 2 spells: bomb, Glitter Bomb\n" .. PART_HOW and settings[NAMES]:match("^4\n"), "answered in a run: shown")

-- "Reset all settings" leaves the list alone (tests/settings_menu.lua)
list("")
print("\nall checks passed")

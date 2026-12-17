-- Helpers shared by the tests. Load after tests/support/stubs.lua and init.lua.
HB = HB_SPRITE   -- the transparent image over each card (tests hover it)
INV2 = EntityGetFirstComponentIncludingDisabled(PLAYER, "Inventory2Component")
-- The panel's box has its size from the first frame it is drawn in: the tests read where the
-- panel is right after the inventory opens. tests/panel_appear.lua puts the game's pace back
-- and checks the box as the panel appears.
APPEAR_STEP_GAME = SB.widgets.APPEAR_STEP
SB.widgets.APPEAR_STEP = 1

-- What the spellbook holds, as SB.save writes it.
local function groups_now()
  local parts = {}
  for _, g in pairs(SB.groups or {}) do parts[#parts + 1] = string.format("%s#%d=%d", g.id, g.uses, g.count) end
  table.sort(parts)
  return table.concat(parts, ";")
end
-- One frame of the game. Every frame of every test is checked for one thing here: a frame that
-- changed what the spellbook holds has saved it (the game can be closed after any frame).
local function frame(callback)
  local before = groups_now()
  frame_num = frame_num + 1; callback(); end_of_frame()
  local after = groups_now()
  if after ~= before and globals["spellbank2_stacks"] ~= after then
    error("FAIL: a frame changed what the spellbook holds without saving it: saved "
      .. tostring(globals["spellbank2_stacks"]) .. ", holds " .. after, 3)
  end
end
function step(n) for _ = 1, (n or 1) do frame(OnWorldPostUpdate) end end
-- (frames while the game is paused: it calls OnPausePreUpdate instead)
function step_paused(n) for _ = 1, (n or 1) do frame(OnPausePreUpdate) end end
function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok  " .. msg) end
function find(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and (key == nil or w[2] == key) then return w end end end
-- A button by its label, or the plain text it is drawn as while one of the panel's controls holds
-- the mouse (a drag of the scroll bar, an edge or the title bar: nothing else reacts then).
function find_label(label) return find("button", label) or find("text", label) end
function find_tip(title, pattern) for _, w in ipairs(gui_log) do if w[1] == "tooltip" and w[2] == title and w[3]:find(pattern) then return w end end end
-- a group count drawn over the spell row (in the game's small numbers font), matching pattern
function find_count(pattern) for _, w in ipairs(gui_log) do if w[1] == "text" and w.font == "data/fonts/font_small_numbers.xml" and w[2]:find(pattern) then return w end end end
function find_text(pattern) for _, w in ipairs(gui_log) do if (w[1] == "text" or w[1] == "button" or w[1] == "tooltip") and type(w[2]) == "string" and w[2]:find(pattern) then return w end end end

function card_info(e)
  local ia = EntityGetFirstComponentIncludingDisabled(e, "ItemActionComponent")
  local ic = EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")
  return comps[ia].f.action_id, ComponentGetValue2(ic, "uses_remaining"), ComponentGetValue2(ic, "inventory_slot")
end
local function cards_of(parent)
  local t = {}
  for _, c in ipairs(EntityGetAllChildren(parent) or {}) do
    -- (not items, such as the Sampo: they have no spell)
    if EntityGetFirstComponentIncludingDisabled(c, "ItemActionComponent") then
      local id, u, x = card_info(c); t[x + 1] = { e = c, id = id, uses = u }
    end
  end
  return t
end
function row() return cards_of(INV_FULL) end           -- row slot (1-based) -> { e, id, uses }
function wand_cards(w) return cards_of(w or WAND) end   -- wand slot (1-based) -> { e, id, uses }
-- (the player, or the game, moving a card: the game's record of where it is moves too)
function set_slot(e, s) comps[EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")].f.inventory_slot = { s - 1, 0 }; game_slots[e] = { s - 1, 0 } end
function set_uses(e, u) comps[EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")].f.uses_remaining = u end
function in_wand(id, uses, x)
  local c = make_card(id, uses); set_parent(c, WAND)
  comps[EntityGetFirstComponentIncludingDisabled(c, "ItemComponent")].f.inventory_slot = { x, 0 }
  return c
end
function clear_wand() for _, c in ipairs(EntityGetAllChildren(WAND) or {}) do EntityKill(c) end end

function hover_slot(slot) hover_label, hover_xy = HB, { 191 + (slot - 1) * 20, 21 } end
function hover_name(label) hover_label, hover_xy = label, nil end
-- the mouse over the page list, but not over any name in it
function hover_list_gap() hover_label, hover_xy = HB, { SB.ui.list_box[1], SB.ui.list_box[2] } end
function hover_none() hover_label, hover_xy = nil, nil end
-- The mouse on the panel's title bar, or on the arrow at its right end: on the transparent area
-- drawn for each, found by its ID wherever the panel puts it (it must be drawn this frame).
function title_bar_xy(id)
  for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == (id or SB.widgets.ID.TITLE_HIT) then return { w[3], w[4] } end end
  error("the title bar isn't drawn", 2)
end
function hover_title_bar() hover_label, hover_xy = HB, title_bar_xy() end
-- (a button of the title bar has the mouse only where the game's report and the mouse's place agree)
function hover_title_button(id)
  local at = title_bar_xy(id)
  hover_label, hover_xy = HB, at; mouse_at_ui(at[1] + 1, at[2] + 1)
end
function hover_title_arrow() hover_title_button(SB.widgets.ID.ARROW_HIT) end
function press_on(slot) hover_slot(slot); step(); mouse_down = true; step() end

-- Copies of a spell wherever they are: in groups (which include the cards the spellbook shows in
-- the row), in the wand, on the ground, and cards in the row the spellbook hasn't taken in yet.
function where(id)
  local t = { book = 0, wand = 0, ground = 0, loose = 0 }
  for _, st in pairs(SB.groups) do if st.id == id then t.book = t.book + st.count end end
  for _, c in pairs(wand_cards()) do if c.id == id then t.wand = t.wand + 1 end end
  for e, en in pairs(ents) do
    if not en.dead and en.name == "card" and not en.parent and card_info(e) == id then t.ground = t.ground + 1 end
  end
  for _, c in pairs(row()) do if c.id == id and not SB.reps[c.e] then t.loose = t.loose + 1 end end
  t.total = t.book + t.wand + t.ground + t.loose
  return t
end
function groups_of(id)
  local list = {}
  for _, st in pairs(SB.groups) do if st.id == id then list[#list + 1] = st end end
  table.sort(list, function(a, b) return a.uses > b.uses end)
  return list
end
function group(id, uses) return SB.groups[id .. "#" .. uses] end
-- The spells on a page, slot by slot: "LIGHT_BULLET#-1 SPLITTER#-1", "-NUKE" for a faded one,
-- "#" for a slot left free for an item.
function page_str(key)
  local o = {}
  for i, e in ipairs(SB.page(key).entries) do o[i] = e.reserved and "#" or e.group and e.group.kind or ("-" .. e.id) end
  return table.concat(o, " ")
end
-- What the row shows, slot by slot ("." for an empty slot).
function row_str()
  local r, o = row(), {}
  local last = 0
  for s = 1, 16 do if r[s] then last = s end end
  for s = 1, last do o[s] = r[s] and (r[s].id .. "#" .. r[s].uses) or "." end
  return table.concat(o, " ")
end

-- Loads settings.lua as the settings menu does for a Workshop subscriber: none of the mod's own
-- files is to be found (it has to stand on its own; tests/version.lua checks the list this
-- gives back is empty). The game's library isn't loaded: the stand-in has what the file uses of
-- it. The settings are then in `mod_settings`.
-- The menu's text in settings.lua (between its two marked lines) is replaced by the tests' own
-- copy of the wording, tests/support/text.lua, as the mod's is (stubs.lua), unless LIVE_TEXT is
-- set: one line that hands the copy over and empty lines for the rest, so that every line after
-- it keeps its number (dev/test_coverage.lua goes by them).
local function settings_chunk(real_dofile)
  if LIVE_TEXT then return function() real_dofile("settings.lua") end end
  local f = assert(io.open("settings.lua", "rb"))
  local src = f:read("*a"):gsub("\r\n", "\n")
  f:close()
  local _, s2 = src:find("-- [menu text: start]", 1, true)
  local e1 = s2 and src:find("-- [menu text: end]", s2, true)
  if not e1 then error("settings.lua doesn't have the two lines that mark the menu's text") end
  local _, lines = src:sub(s2 + 1, e1 - 1):gsub("\n", "")
  src = src:sub(1, s2) .. "\nT = TEST_MENU_TEXT()" .. string.rep("\n", lines - 1) .. src:sub(e1)
  function TEST_MENU_TEXT()
    local mods_text = SPELLBOOK_TEXT
    real_dofile("tests/support/text.lua")
    local copy = SPELLBOOK_TEXT
    SPELLBOOK_TEXT = mods_text
    return copy
  end
  return assert(loadstring(src, "@settings.lua"))
end
function load_settings()
  local real_dofile, asked = dofile, {}
  local chunk = settings_chunk(real_dofile)
  dofile = function(p)
    if p:match("mod_settings") then return end
    if p:match("^mods/spellbook/") then asked[#asked + 1] = p; error("file not found: " .. p) end
    return real_dofile(p)
  end
  mod_setting_group_x_offset = 0
  local ok, err = pcall(chunk)
  dofile = real_dofile
  if not ok then error(err, 0) end
  return asked
end

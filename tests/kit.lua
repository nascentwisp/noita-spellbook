-- The panel kit on its own (files/kit/): the part of the mod that another mod with such a panel
-- would use as it is. Its files name nothing of Spellbook's, and here they are loaded without
-- any of Spellbook's files, for a stand-in mod of another name ("demo") with a list of twelve
-- lines and two boxes: the panel is drawn, its boxes, its search box and its collapsing work,
-- and what it keeps (settings, run values, the log) goes under that mod's name.
dofile("tests/support/stubs.lua")
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok  " .. msg) end
local function read(path)
  local f = assert(io.open(path, "rb"), path .. " can't be read")
  local text = f:read("*a"); f:close()
  return text
end

-- The kit's files, in the order init.lua loads them ------------------------------------------
local kit = {}
for list in read("init.lua"):gmatch("ipairs%(%{(.-)%}%)") do
  for name in list:gsub("%-%-[^\n]*", ""):gmatch('"(kit/[%w_]+)"') do kit[#kit + 1] = name end
end
check(table.concat(kit, " ") == "kit/base kit/player kit/widgets kit/mouse kit/search kit/list_view kit/panel",
  "init.lua loads the kit's files in the order the kit asks for: " .. table.concat(kit, " "))
for _, name in ipairs(kit) do
  local text = read("files/" .. name .. ".lua")
  local lower = text:lower()
  check(not text:find("%f[%w_]SB%f[^%w_]") and not lower:find("spellbook", 1, true) and not lower:find("spellbank", 1, true),
    "files/" .. name .. ".lua names nothing of Spellbook's: not its table, not its name")
  check(text:find("local H = KIT_HOST", 1, true) ~= nil, "it takes the mod's table from KIT_HOST")
end

-- A stand-in mod ---------------------------------------------------------------------------------
Demo = {
  kit = { mod = "demo", name = "Demo", run = "demo_", log_settings = { "panel_pad" } },
  VERSION = "0.1.0",
  text = {
    message = { all = "Demo: {message}", collapsed = "panel collapsed", expanded = "panel expanded",
      options_shown = "options shown", options_hidden = "options hidden" },
    panel = { title = "DEMO", filter_empty = "Find..." },
  },
}
KIT_HOST = Demo
for _, name in ipairs(kit) do dofile("files/" .. name .. ".lua") end
check(SB == nil, "the kit loaded alone makes no table of Spellbook's")
local W, View = Demo.widgets, Demo.list_view
HB_SPRITE = W.HITBOX
-- (the panel's box has its size from its first frame here: tests/panel_appear.lua has its appearing)
W.APPEAR_STEP = 1
check(W.HITBOX == "mods/demo/files/gfx/hit_area.png", "its pictures are the stand-in mod's: " .. W.HITBOX)

-- What the stand-in's panel holds: a list of twelve lines, 14 tall, which the search box's text
-- filters, and two boxes.
local LINE = 14
local filter_text, selected, ticked, began = "", 1, { false, true }, 0
local List = {}
function List.set_padding(pad) List.pad = pad; View.set_padding(pad, LINE, 2 * pad) end
function List.begin() began = began + 1 end
function List.rows(gui, width)
  local rows = {}
  for i = 1, 12 do
    local name = "line " .. i
    if name:find(filter_text, 1, true) then rows[#rows + 1] = { key = i, height = LINE, name = name } end
  end
  return rows
end
function List.min_width(gui) return 40 end
function List.width_for_text(text_w) return 20 + text_w end
function List.height(rows) return #rows * LINE + 2 * List.pad end
function List.least_height(rows) return LINE + 2 * List.pad end
function List.height_of_lines(n) return n * LINE + 2 * List.pad end
function List.gutter() return View.gutter() end
function List.draw(gui, player, rows, area, focus)
  View.set(area)
  local scroll = View.scroll(gui, rows, List.height(rows), focus, selected)
  local y = area.y + List.pad - scroll
  for _, row in ipairs(rows) do
    if View.shown(y, 9) then W.text(gui, area.x + area.inset, y, row.name, W.DIM, area.z) end
    y = y + row.height
  end
end
W.ID.BOX_A, W.ID.BOX_B = 110, 111
local box_b_disabled = false
local function a_box(id, name, i)
  return { id = id, name = name, on = function() return ticked[i] end, set = function(_, on) ticked[i] = on end,
    disabled = i == 2 and function() return box_b_disabled end or nil }
end
local parts = {
  usual = { right = 300, top = 80, text_w = 60, lines = 4 },
  filter = { text = function() return filter_text end, set = function(_, text) filter_text = text end },
  boxes = { a_box(W.ID.BOX_A, "Box A", 1), a_box(W.ID.BOX_B, "Box B", 2) },
  list = List,
}
Demo.set_panel(parts)

-- One frame, as a mod runs the kit: the buttons, the mouse, the panel, the held item, the log.
local gui = GuiCreate()
local function frame(n)
  for _ = 1, n or 1 do
    frame_num = frame_num + 1
    Demo.frame = Demo.frame + 1
    GuiStartFrame(gui)
    Demo.read_buttons()
    Demo.start_ui_frame()
    Demo.read_mouse(gui)
    W.read_panel_z()
    local sw, sh = GuiGetScreenDimensions(gui)
    Demo.draw_panel(gui, PLAYER, sw, sh)
    Demo.keep_held_item(PLAYER, true)
    Demo.flush_log()
  end
end
local function drawn(kind, key) for _, w in ipairs(gui_log) do if w[1] == kind and w[2] == key then return w end end end

-- The panel ----------------------------------------------------------------------------------
frame()
local panel
for _, w in ipairs(gui_log) do if w[1] == "panel" then panel = w end end
-- (its usual width: the list's for text 60 wide, 80, and 3 at each side: 86, so its area starts
-- 2 and 86 left of where its border ends, 300; the list scrolls, so it is 6 wider on the right)
check(panel and panel.sprite == "mods/demo/files/gfx/panel.png" and panel[2] == 212 and panel[3] == 80 and panel[4] == 92,
  "the panel is drawn in the usual place the mod gave it, with the mod's picture: " .. tostring(panel and (panel[2] .. "," .. panel[3] .. " " .. panel[4] .. " wide")))
check(drawn("text", "DEMO"), "its title bar has the mod's title")
check(drawn("text", "Find..."), "its search box, empty, says what the mod's text has for that")
check(drawn("button", "[ ] Box A") and drawn("button", "[x] Box B"), "the mod's two boxes, one ticked")
check(drawn("text", "line 1") and drawn("text", "line 3") and not drawn("text", "line 12"), "the list's first lines, and not its last: it scrolls")
check(began == 1, "the list is told once a frame that it is about to be measured")

click = { match = "[ ] Box A" }
frame()
check(ticked[1] == true and ticked[2] == true, "a click on a box: the mod is told to tick it")
frame()
check(drawn("button", "[x] Box A"), "and it is drawn ticked")
-- a box the mod says can't be changed just now: faint text, as it is ticked, and no click
box_b_disabled = true
frame()
local faint = drawn("text", "[x] Box B")
check(faint and not drawn("button", "[x] Box B") and faint.color[1] < 0.6, "a disabled box is text, still ticked, fainter than an unticked box")
check(faint[3] == drawn("button", "[x] Box A")[3] and faint[4] > drawn("button", "[x] Box A")[4], "in its own place under the box before it")
click = { match = "[x] Box B" }
frame(2)
check(ticked[2] == true, "a click on it changes nothing")
click = nil
box_b_disabled = false
frame()
check(drawn("button", "[x] Box B"), "no longer disabled: a button again, as it was kept")

-- the list brings the line the mod calls selected into view
selected = 12
frame(30)
check(drawn("text", "line 12") and not drawn("text", "line 1"), "the last line selected: the list scrolls to it")
selected = 1
frame(30)
check(drawn("text", "line 1") and not drawn("text", "line 12"), "the first again: back")

-- The search box -----------------------------------------------------------------------------
-- (the keys it reads while it has the keyboard, for a mod's own keys: letters, digits, Backspace,
-- Enter, Escape; not ` or F1)
check(Demo.search_reads(4) and Demo.search_reads(31) and Demo.search_reads(42) and Demo.search_reads(40) and Demo.search_reads(41)
  and not Demo.search_reads(53) and not Demo.search_reads(58), "the keys the search box reads")
Demo.focus_search(PLAYER)
check(comps[CONTROLS].f.enabled == false and globals["demo_controls_off"] == "1", "the search box given the keyboard: the player's controls off, noted in a run value of the mod's")
keys_down[31] = true   -- the key 2
frame()
keys_down[31] = nil
frame()
check(filter_text == "2", "a key typed: the mod is given the text")
check(drawn("text", "line 2") and drawn("text", "line 12") and not drawn("text", "line 3"), "and the list has the lines the mod leaves")
keys_down[41] = true   -- Escape
frame()
keys_down[41] = nil
check(comps[CONTROLS].f.enabled == true and globals["demo_controls_off"] == "", "Escape: the controls back on")
filter_text = ""

-- Collapsing, and the options ----------------------------------------------------------------
printed = {}
Demo.set_panel_collapsed(PLAYER, true)
frame()
check(settings["demo.panel_collapsed"] == true and Demo.panel_collapsed(), "collapsed: kept in the mod's setting")
check(printed[#printed] == "Demo: panel collapsed", "with the mod's message: " .. tostring(printed[#printed]))
check(drawn("text", "DEMO") and not drawn("button", "[x] Box A") and not drawn("text", "line 1"), "only the title bar is drawn")
Demo.set_panel_collapsed(PLAYER, false)
Demo.set_show_options(PLAYER, false)
frame()
check(settings["demo.show_options"] == false and not Demo.show_options(), "the options hidden: kept in the mod's setting")
check(not drawn("button", "[x] Box A") and not drawn("text", "Find...") and drawn("text", "line 1"), "no boxes and no search box, the list still there")
Demo.set_show_options(PLAYER, true)
frame()
check(drawn("button", "[x] Box A") and drawn("text", "Find..."), "shown again")

-- A part of the mod's own under the title bar ----------------------------------------------------
-- Between the title bar and the options: the padding (4) above it, the padding and a line
-- under it, and the options lower by all of that; there also while the options are hidden,
-- the line then the list's divider; not there while it says its height is 0.
local function ys() return { find = drawn("text", "Find...")[4], box = drawn("button", "[x] Box A")[4], line = drawn("text", "line 1")[4] } end
local function panel_now() for _, w in ipairs(gui_log) do if w[1] == "panel" then return w end end end
local before, before_panel = ys(), panel_now()
local top_h, top_at = 12, nil
parts.top = {
  height = function() return top_h end,
  min_width = function() return 150 end,
  draw = function(g, player, x, y, w, plain)
    top_at = { x = x, y = y, w = w, plain = plain(y, y + top_h) }
    W.text(g, x, y, "the mod's part")
  end,
}
Demo.set_panel(parts)
frame()
local after, after_panel = ys(), panel_now()
check(top_at and drawn("text", "the mod's part"), "a mod's own part is drawn")
check(after.find == before.find + 21 and after.box == before.box + 21 and after.line == before.line + 21,
  "the search box, the boxes and the list are lower by the padding, its height, the padding and a line")
local function line_of(id) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == id then return w end end end
local under = line_of(W.ID.OPTIONS_DIVIDER)
check(top_at.x == drawn("button", "[x] Box A")[3] and top_at.y < after.find and under and under[4] == top_at.y + top_h + 4,
  "it starts where the boxes do, and the padding under it is a line")
check(under[3] == line_of(W.ID.DIVIDER)[3] and under.sx == line_of(W.ID.DIVIDER).sx and under.sy == line_of(W.ID.DIVIDER).sy and under[4] < after.find,
  "as long and as thick as the list's divider, above the search box")
-- (150 and 3 at each side; the list scrolls here, so the panel is 6 wider, and the part with it)
check(after_panel[4] == 162 and top_at.w == 156, "the panel is at least as wide as it needs, with the space at its sides: " .. after_panel[4])
check(after_panel[5] == before_panel[5] + 21, "and taller by all of that, so the list has the room it had")
check(top_at.plain == false, "with the mouse off the panel, its buttons are buttons")
mouse_at_ui(after_panel[2] + 10, after.line + 2); mouse_point = { after_panel[2] + 10, after.line + 2 }
frame()
check(top_at.plain == true, "with the mouse on the panel's other rows, they are plain text")
mouse_at_ui(top_at.x + 2, top_at.y + 2); mouse_point = { top_at.x + 2, top_at.y + 2 }
frame()
check(top_at.plain == false, "and buttons with the mouse on their own rows")
mouse_at_ui(5, 5); mouse_point = { 5, 5 }
frame()
Demo.set_show_options(PLAYER, false)
frame(2)
local divider
for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == W.ID.DIVIDER then divider = w end end
check(drawn("text", "the mod's part") and not drawn("text", "Find...") and divider and divider[4] == top_at.y + top_h + 4 and divider[4] < drawn("text", "line 1")[4] + 9,
  "the options hidden: its part is still there, the line under it now the list's divider")
check(not line_of(W.ID.OPTIONS_DIVIDER), "and no second line")
Demo.set_show_options(PLAYER, true)
top_h = 0
top_at = nil
frame(2)
local none = ys()
check(top_at == nil and none.find == before.find and none.box == before.box and none.line == before.line, "a part that says its height is 0 isn't drawn, and the rest is where it was")
check(not line_of(W.ID.OPTIONS_DIVIDER), "nor the line under it")
parts.top = nil
Demo.set_panel(parts)
frame()

-- Boxes that share a line ------------------------------------------------------------------------
-- Boxes one after another with the same group are on one line, twice the padding between
-- two, while the panel's width has room, and go on on the next line when it hasn't. A box
-- with no group has a line of its own (the two boxes above).
local function box_at(name) return drawn("button", "[x] " .. name) or drawn("button", "[ ] " .. name) end
W.ID.BOX_C, W.ID.BOX_D, W.ID.BOX_E = 112, 113, 114
local more = { ticked = { true, false, true } }
for i, name in ipairs({ "Box C", "Box D", "Box E" }) do
  parts.boxes[#parts.boxes + 1] = { id = W.ID.BOX_C + i - 1, name = name, group = i < 3 and "pair" or "other",
    on = function() return more.ticked[i] end, set = function(_, on) more.ticked[i] = on end }
end
settings["demo.panel_width"] = "200"
frame(2)
local a, b, c, d, e = box_at("Box A"), box_at("Box B"), box_at("Box C"), box_at("Box D"), box_at("Box E")
local list_wide = drawn("text", "line 1")[4]
check(b[4] == a[4] + 10 and c[4] == b[4] + 10, "boxes with no group, and the first of a group: each on the next line")
-- (the stand-in's letters are 5 wide: "[x] Box C" is 45; then twice the padding, 8)
check(d[4] == c[4] and d[3] == c[3] + 45 + 8, "the next box of the group: on the same line, twice the padding after it")
check(e[4] == c[4] + 10 and e[3] == a[3], "a box of another group: a new line")
click = { match = "[ ] Box D" }
frame(); click = nil; frame()
check(more.ticked[2] == true and box_at("Box D")[2] == "[x] Box D" and box_at("Box D")[3] == d[3], "a click on a box in a line ticks it, and it stays where it was")
-- (the panel's least width here is the list's, 86: 80 for the boxes, where two of 45 with 8 between them don't fit)
settings["demo.panel_width"] = "1"
frame(2)
c, d, e = box_at("Box C"), box_at("Box D"), box_at("Box E")
check(d[4] == c[4] + 10 and d[3] == c[3] and e[4] == d[4] + 10, "a panel too narrow for the two: the second goes on on the next line")
check(drawn("text", "line 1")[4] == list_wide + 10, "and the list is a line lower")
-- A group's first box can have a label: a text before the group, the padding between it and
-- the first box, and the group's next lines begin under its first box.
parts.boxes[3].label = "Pick:"
settings["demo.panel_width"] = "200"
frame(2)
a, c, d, e = box_at("Box A"), box_at("Box C"), box_at("Box D"), box_at("Box E")
local pick = drawn("text", "Pick:")
-- ("Pick:" is 25 wide here, then the padding, 4)
check(pick and pick[3] == a[3] and pick[4] == c[4] and math.abs(pick.color[1] - W.LABEL[1]) < 0.001, "a group with a label: the label at the line's start, in the grey of the panel's labels")
check(c[3] == a[3] + 25 + 4 and d[4] == c[4] and d[3] == c[3] + 45 + 8, "its boxes after it, the padding after the label")
check(e[3] == a[3] and e[4] == c[4] + 10, "the next group, with no label, at the left as before")
check(drawn("text", "line 1")[4] == list_wide, "(the list where it was)")
settings["demo.panel_width"] = "1"
frame(2)
a, c, d = box_at("Box A"), box_at("Box C"), box_at("Box D")
local narrow_panel
for _, w in ipairs(gui_log) do if w[1] == "panel" then narrow_panel = w end end
check(d[4] == c[4] + 10 and d[3] == c[3] and c[3] == a[3] + 25 + 4, "too narrow for the two: the second on the next line, under the first, not under the label")
-- (the label's 25 and 4, the box's 45, and 3 at each side)
check(narrow_panel[4] >= 25 + 4 + 45 + 6, "the panel's least width has room for the label and a box of its group: " .. tostring(narrow_panel[4]))
parts.boxes[3].label = nil
settings["demo.panel_width"] = nil
for _ = 1, 3 do table.remove(parts.boxes) end
frame(2)

-- A part of the mod's own right above the list ---------------------------------------------------
-- Under the boxes, the padding above and below it, there also while the options are hidden.
local above_h, above_at = 6, nil
local with_none = ys()
parts.above_list = {
  height = function() return above_h end,
  min_width = function() return 20 end,
  draw = function(g, player, x, y, w) above_at = { x = x, y = y, w = w }; W.text(g, x, y, "12 lines:") end,
}
Demo.set_panel(parts)
frame()
local with_it = ys()
check(above_at and drawn("text", "12 lines:"), "a mod's part right above the list is drawn")
check(above_at.x == box_at("Box B")[3] and above_at.y == box_at("Box B")[4] + 2 + 10, "under the last box, where the next line of boxes would be")
check(with_it.find == with_none.find and with_it.box == with_none.box and with_it.line == with_none.line + 10, "the list is its height and the padding lower, the rest where it was")
check(line_of(W.ID.DIVIDER)[4] == above_at.y + above_h + 4, "the list's divider the padding under it")
Demo.set_show_options(PLAYER, false)
frame(2)
check(drawn("text", "12 lines:") and not drawn("text", "Find...") and line_of(W.ID.DIVIDER)[4] == above_at.y + above_h + 4 and above_at.y > drawn("text", "DEMO")[4] and above_at.y < with_it.box,
  "the options hidden: it is still there, under the title bar, the divider under it")
Demo.set_show_options(PLAYER, true)
above_h, above_at = 0, nil
frame(2)
check(above_at == nil and ys().line == with_none.line, "a part that says its height is 0 isn't drawn, and the list is where it was")
parts.above_list = nil
Demo.set_panel(parts)
frame()

-- A part of the mod's own under the list -----------------------------------------------------------
-- At the panel's bottom: a divider where the list's area ends, the part the padding under it and
-- the padding above the border's line, solid behind it; the panel taller by it, so the list
-- shows as many lines as before; there also while the options are hidden.
local bottom_h, bottom_at = 20, nil
local before_panel, before_lines = panel_now(), ys()
parts.bottom = {
  height = function() return bottom_h end,
  min_width = function() return 20 end,
  draw = function(g, player, x, y, w, plain) bottom_at = { x = x, y = y, w = w }; W.text(g, x, y, "under the list") end,
}
Demo.set_panel(parts)
frame()
local pad = List.pad
local panel_with, divider, cover = panel_now(), line_of(W.ID.BOTTOM_DIVIDER), line_of(W.ID.BOTTOM_COVER)
check(bottom_at and drawn("text", "under the list") and divider and cover, "a mod's part under the list is drawn, with a divider and a cover")
check(panel_with[5] == before_panel[5] + 1 + 2 * pad + bottom_h and ys().line == before_lines.line, "the panel taller by it (the divider, the part and the padding at each side of it), the list where it was")
-- (the border's line is 1 past the panel's area: the panel's picture, x, y, w, h)
check(bottom_at.y == divider[4] + 1 + pad and bottom_at.y + bottom_h + pad == panel_with[3] + panel_with[5] + 1,
  "the part the padding under the divider, and the padding above the border's line")
check(bottom_at.x == box_at("Box A")[3] and cover[4] == divider[4] and cover.z > divider.z, "at the left of the panel's other parts; the cover from the divider down, behind it")
local last_line = 0
for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^line %d+$") then last_line = math.max(last_line, w[4]) end end
check(last_line + 9 <= divider[4], "no line of the list drawn past the divider: " .. last_line)
Demo.set_show_options(PLAYER, false)
frame(2)
check(drawn("text", "under the list") and not drawn("text", "Find..."), "the options hidden: it is still there")
Demo.set_show_options(PLAYER, true)
bottom_h, bottom_at = 0, nil
frame(2)
check(bottom_at == nil and not line_of(W.ID.BOTTOM_DIVIDER) and panel_now()[5] == before_panel[5], "a part that says its height is 0 isn't drawn, and the panel is as it was")
parts.bottom = nil
Demo.set_panel(parts)
frame()

-- A usual place and size by the screen's ---------------------------------------------------------
-- The mod gives a margin and a top: the panel's border, 2 outside its area, is the margin from
-- the screen's left, right and bottom edges (the screen here is 640 x 360), and its top where
-- the mod says; on the right the scroll bar's gutter is inside that when the list scrolls.
local function the_panel() local p; for _, w in ipairs(gui_log) do if w[1] == "panel" then p = w end end; return p end
local function lines_drawn() local n = 0; for _, w in ipairs(gui_log) do if w[1] == "text" and w[2]:find("^line %d+$") then n = n + 1 end end; return n end
check(settings["demo.panel_pos"] == nil and settings["demo.panel_width"] == nil and settings["demo.panel_height"] == nil, "(the panel was not moved or resized here)")
parts.usual = { margin = 10, top = 50 }
Demo.set_panel(parts)
frame()
panel = the_panel()
check(panel[2] == 12 and panel[3] == 50 and panel[2] + panel[4] == 640 - 12 and panel[3] + panel[5] == 360 - 12,
  "a usual place by the screen's: the area 12 from the left, the right and the bottom (the margin and the border), its top as given: "
    .. panel[2] .. "," .. panel[3] .. " " .. panel[4] .. " x " .. panel[5])
check(lines_drawn() == 12, "(all twelve lines fit: the list doesn't scroll)")
parts.usual = { margin = 10, top = 250 }
frame()
panel = the_panel()
check(lines_drawn() < 12 and panel[3] == 250 and panel[2] + panel[4] == 640 - 12 and panel[3] + panel[5] == 360 - 12,
  "with a list that scrolls its right end is the same, the gutter inside the margin: " .. panel[4] .. " x " .. panel[5])
-- (the options hidden: the panel is shorter by them and the list as tall, as with any usual size)
local shown_h, shown_lines = panel[5], lines_drawn()
Demo.set_show_options(PLAYER, false)
frame()
check(the_panel()[5] < shown_h and lines_drawn() == shown_lines, "the options hidden: the panel is shorter by them, the list as tall: " .. the_panel()[5] .. " for " .. shown_h)
-- The options inside the panel's height: asked for by a mod, hiding them leaves the panel as
-- tall and gives the list their room.
parts.options_inside = true
frame()
check(the_panel()[5] == shown_h and lines_drawn() > shown_lines, "the options inside the height, hidden: the panel as tall, the list longer by them: " .. lines_drawn() .. " lines for " .. shown_lines)
Demo.set_show_options(PLAYER, true)
frame()
check(the_panel()[5] == shown_h and lines_drawn() == shown_lines, "shown again: the panel as tall, the list shorter")
settings["demo.panel_height"] = "120"
frame()
local set_h = the_panel()[5]
Demo.set_show_options(PLAYER, false)
frame()
check(set_h == 120 and the_panel()[5] == 120, "a height that was set is the panel's with them shown and hidden")
Demo.set_show_options(PLAYER, true)
settings["demo.panel_height"] = nil
settings["demo.panel_width"] = "200"
frame()
check(the_panel()[2] == 12 and the_panel()[4] == 200 + 6, "a width that was set is kept (and the gutter beside it): " .. the_panel()[4])
settings["demo.panel_width"] = nil
parts.options_inside = nil
parts.usual = { right = 300, top = 80, text_w = 60, lines = 4 }
Demo.set_panel(parts)
frame()

-- A fixed panel -----------------------------------------------------------------------------------
-- A mod can ask for a panel that stays as it is put (parts.fixed): its place and size are the
-- mod's alone (usual: kept ones aren't read), its title bar has no arrow and no button for the
-- options and isn't dragged, its edges don't resize it, it doesn't collapse, its search box
-- and boxes are always drawn, and there is no line between a part of the mod's own and them.
local fixed_top_h, fixed_top_at = 12, nil
parts.fixed = true
parts.usual = { margin = 10, top = 50 }
parts.top = {
  height = function() return fixed_top_h end,
  min_width = function() return 20 end,
  draw = function(g, player, x, y, w) fixed_top_at = { x = x, y = y }; W.text(g, x, y, "the mod's part") end,
}
settings["demo.panel_pos"], settings["demo.panel_width"], settings["demo.panel_height"] = "40,80", "200", "120"
settings["demo.panel_collapsed"], settings["demo.show_options"] = true, false
Demo.set_panel(parts)
frame(2)
panel = the_panel()
check(panel[2] == 12 and panel[3] == 50 and panel[2] + panel[4] == 640 - 12 and panel[3] + panel[5] == 360 - 12,
  "fixed: in its usual place, at its usual size, whatever place and size are kept: " .. panel[2] .. "," .. panel[3] .. " " .. panel[4] .. " x " .. panel[5])
check(not Demo.panel_collapsed() and Demo.show_options() and drawn("text", "line 1") and drawn("text", "Find...") and drawn("button", "[x] Box A"),
  "never collapsed, and its search box and boxes always drawn, whatever their settings say")
-- (the title bar from the border's line, 1 above the area, its title the padding in and down)
local title = drawn("text", "DEMO")
check(line_of(W.ID.TITLE_BAR) and line_of(W.ID.TITLE_LINE) and title[3] == panel[2] + 3 and title[4] + W.TEXT_TOP == panel[3] - 1 + 4,
  "its title bar, with its title, as an unfixed panel's: " .. title[3] .. "," .. title[4])
check(not line_of(W.ID.ARROW) and not line_of(W.ID.OPTIONS), "no arrow and no button for the options on it")
-- (the bar's line is 14 under the border's line, 1 tall: the mod's part the padding under it)
check(fixed_top_at and fixed_top_at.y == panel[3] - 1 + 14 + 1 + 4 and fixed_top_at.x == drawn("button", "[x] Box A")[3], "the mod's part the padding under the title bar's line")
local find_fixed = drawn("text", "Find...")[4]
check(not line_of(W.ID.OPTIONS_DIVIDER) and line_of(W.ID.DIVIDER), "no line under the mod's part; the list's divider is still there")
-- (unfixed, the search box is the padding, a line and the padding under the mod's part)
parts.fixed = nil
settings["demo.panel_collapsed"], settings["demo.show_options"] = nil, nil
frame()
local find_unfixed_gap = drawn("text", "Find...")[4] - fixed_top_at.y
parts.fixed = true
settings["demo.panel_collapsed"], settings["demo.show_options"] = true, false
frame()
check(find_fixed - fixed_top_at.y == find_unfixed_gap - 4 - 1, "the search box the padding under the mod's part: " .. (find_fixed - fixed_top_at.y) .. " for " .. find_unfixed_gap)
-- a press on its right edge doesn't resize it, and on its title bar doesn't move it
printed = {}
local right_x, edge_y = panel[2] + panel[4] + 1, panel[3] + 40
mouse_at_ui(right_x, edge_y); mouse_point = { right_x, edge_y }
frame()
local function marked() for _, w in ipairs(gui_log) do if w[1] == "image" and (w[2]:find("resize_", 1, true) or w[2]:find("move.png", 1, true)) then return w end end end
check(not marked(), "the mouse on its right edge: no marker for resizing")
mouse_down = true; frame()
mouse_at_ui(right_x - 50, edge_y + 30); mouse_point = { right_x - 50, edge_y + 30 }; frame()
mouse_down = false; frame()
check(not W.grabbed() and the_panel()[4] == panel[4] and the_panel()[5] == panel[5] and settings["demo.panel_width"] == "200" and settings["demo.panel_pos"] == "40,80",
  "a drag on it: the panel is as it was, and nothing is kept")
local tx, ty = panel[2] + 60, panel[3] + 4
mouse_at_ui(tx, ty); mouse_point = { tx, ty }; frame()
local bar_hovered = line_of(W.ID.TITLE_BAR)
check(not marked(), "the mouse on its title bar: no marker for moving")
mouse_down = true; frame()
mouse_at_ui(tx + 40, ty + 40); mouse_point = { tx + 40, ty + 40 }; frame()
mouse_down = false; frame()
check(not W.grabbed() and the_panel()[2] == panel[2] and the_panel()[3] == panel[3], "a drag on its title bar: the panel stays where it is")
mouse_at_ui(5, 5); mouse_point = { 5, 5 }
frame()
check(math.abs(line_of(W.ID.TITLE_BAR)[5] - bar_hovered[5]) < 0.001, "the bar no stronger under the mouse (nothing to drag): " .. tostring(bar_hovered[5]))
Demo.set_panel_collapsed(PLAYER, true)
Demo.set_show_options(PLAYER, false)
frame()
check(#printed == 0 and settings["demo.panel_collapsed"] == true and settings["demo.show_options"] == false and drawn("text", "Find..."),
  "told to collapse or to hide its options: nothing, no message")

-- A part of the mod's own in the title bar: right of the title, twice the padding after it,
-- to the bar's right end less the padding; the bar taller when it is taller than a line.
local bar_lines, bar_asked, bar_at = 1, nil, nil
parts.bar = {
  height = function(w) bar_asked = w; return bar_lines * 6 + (bar_lines - 1) * 4 end,
  min_width = function() return 100 end,
  draw = function(g, player, x, y, w, plain) bar_at = { x = x, y = y, w = w }; W.text(g, x, y - W.TEXT_TOP, "in the bar") end,
}
frame()
panel = the_panel()
local top_one = fixed_top_at.y
-- ("DEMO" is 20 wide here)
check(bar_at and bar_at.x == drawn("text", "DEMO")[3] + 20 + 8 and bar_at.y == drawn("text", "DEMO")[4] + W.TEXT_TOP and bar_at.x + bar_at.w == panel[2] + panel[4] - 3,
  "a mod's part in the title bar: right of the title, level with it, to the padding before the bar's end: " .. bar_at.x .. "," .. bar_at.y .. " " .. bar_at.w .. " wide")
check(drawn("text", "in the bar") and bar_asked <= bar_at.w and top_one == panel[3] - 1 + 14 + 1 + 4, "asked its height for no more width than it is drawn in; one line: the bar as tall as without it")
bar_lines = 2
frame()
check(fixed_top_at.y == top_one + 10 and the_panel()[5] == panel[5], "two lines: the bar taller by a line, the panel as tall")
bar_lines = 1
parts.fixed = nil
settings["demo.panel_collapsed"], settings["demo.show_options"] = nil, nil
frame()
check(bar_at.x + bar_at.w == the_panel()[2] + the_panel()[4] - 3 - (7 + 4 + 7 + 8), "unfixed: it ends twice the padding before the bar's two buttons")
parts.fixed, parts.bar = true, nil

-- a fixed panel's place and size can be given outright: its area's left and top, its width
-- (the scroll bar's gutter beside it when the list scrolls) and its height
parts.usual = { margin = 10, top = 50, x = 30, y = 60, w = 200, h = 150 }
frame()
panel = the_panel()
check(panel[2] == 30 and panel[3] == 60 and panel[4] == 200 + 6 and panel[5] == 150, "a place and size given outright: " .. panel[2] .. "," .. panel[3] .. " " .. panel[4] .. " x " .. panel[5])
parts.usual.w = nil
frame()
check(the_panel()[2] == 30 and the_panel()[4] == 640 - 2 * 12, "one of them not given: the margin's (the width here, with the gutter it leaves room for)")
-- (a fixed panel is put just so: with a margin of -2 its border is just off the screen's
-- edges, the area the whole screen, its title bar at the screen's top)
parts.usual = { margin = -2, top = 0 }
frame()
panel = the_panel()
check(panel[2] == 0 and panel[3] == 0 and panel[4] == 640 and panel[5] == 360, "a margin of -2: the area the whole screen, its border just off it: " .. panel[2] .. "," .. panel[3] .. " " .. panel[4] .. " x " .. panel[5])
for _, id in ipairs({ "panel_pos", "panel_width", "panel_height", "panel_collapsed", "show_options" }) do settings["demo." .. id] = nil end
parts.fixed, parts.top = nil, nil
parts.usual = { right = 300, top = 80, text_w = 60, lines = 4 }
Demo.set_panel(parts)
frame()

-- The search box under the boxes, or none -------------------------------------------------------
-- A mod can have the search box under its boxes (filter.last): the first box's letters where
-- the search box was, the search box where the next line of boxes would be, the list as
-- before. And it can say there is no search box for now (filter.shown): the boxes and the
-- list higher by it, and the keyboard given back.
local function at() return { find = drawn("text", "Find...")[4], a = drawn("button", "[x] Box A")[4], b = drawn("button", "[x] Box B")[4], line = drawn("text", "line 1")[4] } end
local before = at()
parts.filter.last = true
frame()
local after = at()
local pitch, search_part = before.b - before.a, before.a - after.a
check(after.a < before.a and after.b - after.a == pitch, "filter.last: the boxes higher by the search box's part, as far apart as before")
check(after.find > after.b and after.find - before.find == 2 * pitch, "the search box under the last box, lower by the boxes' two lines")
check(after.line == before.line, "the list where it was")
local shown = true
parts.filter.shown = function() return shown end
Demo.focus_search(PLAYER)
frame()
check(Demo.ui.search_focus == true, "(the search box has the keyboard)")
shown = false
frame()
local none = { a = drawn("button", "[x] Box A")[4], line = drawn("text", "line 1")[4] }
check(not drawn("text", "Find...") and Demo.ui.search_focus == false and comps[CONTROLS].f.enabled == true, "filter.shown false: no search box, the keyboard given back, the controls on")
check(none.a == after.a and before.line - none.line == search_part, "the boxes where they were, the list higher by the search box's part")
parts.filter.last, parts.filter.shown = nil, nil
frame()
check(at().find == before.find and at().line == before.line, "neither: as before")

-- No list for now (list.shown): nothing scrolls under the top part, so it has no solid cover and
-- no divider under it
local function has(id) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == id then return true end end return false end
check(has(W.ID.COVER) and has(W.ID.DIVIDER), "(a list: the cover and the divider)")
parts.list.shown = function() return false end
frame()
check(not has(W.ID.COVER) and not has(W.ID.DIVIDER) and drawn("button", "[x] Box A"), "list.shown false: no cover and no divider, the boxes as they were")
parts.list.shown = nil
frame()
check(has(W.ID.COVER) and has(W.ID.DIVIDER), "shown again: both")

-- What it keeps is under the mod's name ---------------------------------------------------------
local log = globals["demo_debug_log"] or ""
check(log:find("---- game started: Demo 0.1.0", 1, true) and log:find("settings: panel_pad=nil", 1, true),
  "the log begins with the mod's name and version, and the settings the mod named")
check(log:find("demo panel collapsed", 1, true) and log:find("controls off (search box)", 1, true), "and has what the panel did")
local others = {}
for key in pairs(globals) do if key:sub(1, 5) ~= "demo_" then others[#others + 1] = key end end
check(#others == 0, "every run value written begins with the mod's prefix" .. (#others > 0 and (": not " .. table.concat(others, ", ")) or ""))
others = {}
for key in pairs(settings) do
  -- (the stand-in for the game starts with one of Spellbook's settings, for the other tests)
  if key:sub(1, 5) ~= "demo." and key ~= "spellbook.show_unowned" then others[#others + 1] = key end
end
check(#others == 0 and settings["demo.log_view"] == nil, "every setting written is the mod's" .. (#others > 0 and (": not " .. table.concat(others, ", ")) or ""))
Demo.publish_log()
check(tostring(settings["demo.log_view"]):find("^Demo 0%.1%.0: the log's last lines"), "the log handed to the settings menu, in the mod's setting")

-- Sounds -----------------------------------------------------------------------------------------
-- (the game's interface sounds, for a mod that asks for them; none for one that doesn't)
local played = {}
local was_sound = GamePlaySound
GamePlaySound = function(bank, event, x, y) played[#played + 1] = bank .. " " .. event end
W.sound("button_click")
check(#played == 0, "a mod that hasn't asked for sounds: none")
Demo.ui_sounds = true
W.sound("button_click"); W.sound("event_cues/pick_item_generic/create", "data/audio/Desktop/event_cues.bank")
check(table.concat(played, ", ") == "data/audio/Desktop/ui.bank ui/button_click, data/audio/Desktop/event_cues.bank event_cues/pick_item_generic/create",
  "one that has: the interface's event, or another bank's: " .. table.concat(played, ", "))
Demo.ui_sounds = nil
GamePlaySound = was_sound
print("\nall checks passed")

-- A drag that begins on one of the panel's controls (the scroll bar, an edge that resizes it,
-- the title bar) holds the mouse until the button is let go. While it does, nothing else of the
-- spellbook's reacts to the mouse (seen in play while dragging the scroll bar: the lines it
-- passed over lit up, the resize marker showed at the panel's edge, and letting go over a page
-- number selected that page): no page lights up or is shown in the row, no other marker is
-- drawn, and the click the game reports when the button is let go over a button is ignored.
dofile("tests/support/stubs.lua")
dofile("tests/support/game_sizes.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
print = function() end
local function ok(cond, msg) if not cond then error("FAIL: " .. msg, 2) end io.write("ok  ", msg, "\n") end
local W = SB.widgets
settings["spellbook.hide_unowned"] = false
settings["spellbook.panel_height"] = tostring(39 + 6 * 20 + 19)   -- (six of the eight lines fit: the list scrolls)
step(); inventory_open = true; step(20)
local function panel() return find("panel") end
local function image(id) for _, w in ipairs(gui_log) do if w[1] == "image" and w[6] == id then return w end end end
local function thumb() return image(W.ID.SCROLL_THUMB) end
local function marker() return image(W.ID.CURSOR_MARK) end
local function edge() return image(W.ID.RESIZE_EDGE) end
-- what is drawn at a place, a button or (while the mouse is held elsewhere) plain text
local function drawn_at(x, y) for _, w in ipairs(gui_log) do if (w[1] == "button" or w[1] == "text") and w[3] == x and w[4] == y then return w end end end
local function lit(w) return w ~= nil and w.color ~= nil and (w.color[1] == W.VIEW[1] and w.color[2] == W.VIEW[2] and w.color[3] == W.VIEW[3]) end
-- the game's own report of the mouse on one button (not every button with its label)
local function hover_button(w) hover_label, hover_xy = w[2], { w[3], w[4] } end
-- nothing but the control that holds the mouse reacts to it
local function quiet() return SB.hover_target == nil and next(SB.ui.lit_next) == nil and next(SB.ui.hot_next) == nil end

local p = panel()
local x0, y0, w0 = p[2], p[3], p[4] - 6   -- (6: the scroll bar's gutter)
local top = y0 + 39 + 4   -- (the scroll bar's top: 4 under the divider above the list, which is 39 down)
local bar_x = x0 + w0 + 2
ok(thumb() and thumb()[4] == top and SB.selected == "0:1", "the list scrolls, its thumb at the top; Projectiles 0 is selected")
local one = find("button", "1")   -- Projectiles' second page, on the first line
local at_y = one[4] + 3
ok(one[4] >= top and at_y < thumb()[4] + 90, "(its number is level with the thumb)")

-- the mouse on that number, nothing held: it lights up, and its page is shown after a moment
mouse_at_ui(one[3] + 2, at_y); hover_button(one); step(12)
ok(lit(drawn_at(one[3], one[4])) or drawn_at(one[3], one[4]).color[1] == W.WHITE[1], "(the mouse on a page number: it lights up)")
ok(SB.hover_target == "0:2" and SB.shown == "0:2", "(and its page is shown in the row): " .. tostring(SB.hover_target) .. ", " .. tostring(SB.shown))
hover_none(); mouse_at_ui(bar_x, at_y); step(12)
ok(SB.shown == "0:1" and lit(thumb()), "(the mouse on the scroll bar: the selected page again, the thumb lit)")

-- THE SCROLL BAR dragged: the thumb pressed, then the mouse moved onto that number
mouse_down = true; step()
mouse_at_ui(one[3] + 2, at_y); hover_button(one); step(12)
local number = drawn_at(one[3], one[4])
ok(thumb()[4] == top and lit(thumb()), "the thumb held, the mouse moved across onto a page number: the thumb stays lit, where it was")
ok(number and number[2] == "1" and not lit(number) and number.color[1] ~= W.WHITE[1], "the number under the mouse doesn't light up")
ok(quiet() and SB.shown == "0:1", "and its page isn't shown in the row")
ok(SB.hover_ui == true, "(the mouse still counts as on the spellbook's panel)")

-- on to the panel's right edge, which resizes it
mouse_at_ui(x0 + w0 + 6 + 1, at_y); hover_none(); step(2)
ok(not marker() and not edge() and lit(thumb()), "the mouse on the panel's right edge: no resize marker, the edge not lit")
-- and up onto the title bar, which moves it
mouse_at_ui(x0 + 20, y0 + 5); mouse_point = { x0 + 20, y0 + 5 }; step(2)
ok(not marker() and lit(thumb()) and panel()[2] == x0, "the mouse on the title bar: no move marker, and the panel isn't moved")
mouse_point = nil

-- let go over the number: the game reports a click on it, which is ignored
mouse_at_ui(one[3] + 2, at_y); hover_button(one); step(2)
mouse_down = false; click = { match = "1" }; step()
ok(SB.selected == "0:1", "let go over a page number: that page isn't selected")
click = { match = "1" }; step()
ok(SB.selected == "0:1", "nor on the frame after")
click = nil; step(12)
ok(SB.hover_target == "0:2" and SB.shown == "0:2", "the mouse still there, the drag over: its page is shown, as usual")
click = { match = "1" }; step(3)
ok(SB.selected == "0:2", "and a click on it selects it")
SB.switch_page(PLAYER, "0:1"); hover_none(); mouse_at_ui(50, 300); step(12)

-- AN EDGE dragged: the right edge pressed, the mouse moved left over the list and let go there
p = panel()
mouse_at_ui(x0 + w0 + 6 + 1, at_y); step(2)
ok(marker() and edge(), "(the mouse on the right edge: its marker, the edge lit)")
mouse_down = true; step()
mouse_at_ui(one[3] + 2, at_y); hover_button(one); step(12)
ok(marker() and marker()[2]:find("resize_across") and edge(), "the edge held, the mouse moved onto the list: the edge's marker stays")
ok(quiet() and SB.shown == "0:1", "nothing under the mouse lights up or is shown")
mouse_down = false; click = { match = "1" }; step()
ok(SB.selected == "0:1", "let go there: no page is selected by it")
click = nil; hover_none(); mouse_at_ui(50, 300); step(3)
settings["spellbook.panel_width"] = nil; settings["spellbook.panel_pos"] = nil; step(3)

-- THE TITLE BAR dragged: the panel moved so that a page number comes under... the mouse stays on
-- the title bar, so here the mouse is let go and a click reported on a box under it
p = panel()
mouse_at_ui(p[2] + 20, p[3] + 5); mouse_point = { p[2] + 20, p[3] + 5 }; step(2)
ok(marker() and marker()[2]:find("move"), "(the mouse on the title bar: the move marker)")
mouse_down = true; step()
mouse_at_ui(p[2] + 30, p[3] + 60); mouse_point = { p[2] + 30, p[3] + 60 }; step(2)
ok(panel()[2] == p[2] + 10 and panel()[3] == p[3] + 55 and marker() and quiet(), "the title bar held and moved: the panel follows, and nothing else reacts")
local merged = settings["spellbook.merge_categories"]
mouse_down = false; click = { match = "[ ] Merge chapters" }; step()
ok(settings["spellbook.merge_categories"] == merged, "let go: a click reported on a box is ignored")
io.write("\nall checks passed\n")

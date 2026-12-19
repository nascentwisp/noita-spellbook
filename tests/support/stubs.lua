-- Stand-ins for the parts of the Noita API that Spellbook uses, so its logic can be run
-- outside the game with LuaJIT (the Lua Noita uses). Run the tests from the mod folder:
--   sh tests/run_tests.sh
--
-- Entities, components, globals and mod settings are plain tables. GUI calls record what
-- would be drawn into `gui_log`, and tests "click" or "hover" widgets by label or sprite
-- (`click`, `hover_label`, `hover_xy`; `hover_pattern` for a text button whose label changes
-- as it is typed into; `hover_ids` for images the game reports as under the mouse whatever
-- else is set). Mouse buttons: `mouse_down`, `right_down`.
-- What the game itself does (moving a card into a wand, dropping it on the ground, stale
-- positions for a frame) is acted out by each test with `set_parent` and slot changes;
-- see the comments in the tests. The mod's text (files/text.lua) is not what the tests run on:
-- they get tests/support/text.lua, a copy of the wording as it once was, so that a change of
-- wording fails none of them (LIVE_TEXT = true before this file is loaded gives the mod's own:
-- tests/text.lua). These stand-ins are a model of the game, not the game:
-- behaviour confirmed in play is listed in docs/DEVELOPMENT.md ("What the code relies on").
MOD_ROOT = "./"  -- tests are run from the mod folder
globals, settings, printed = {}, {}, {}
-- most tests are about the spells you own: "Show unowned" unticked (tests/merge_categories.lua
-- tests the defaults: categories, and unowned spells shown)
settings["spellbook.show_unowned"] = false
-- What the mod hands the game to save, in every test: the run's values (world_state.xml) and
-- what it writes into entities (player.xml). The game writes them into the save as they are,
-- and a double quote in one loses the rest of the file when it is read back (save_and_reopen,
-- below); <, > and & aren't known to be read back either. So writing one fails the test.
function saveable(what, v)
  if type(v) == "table" then for _, x in pairs(v) do saveable(what, x) end end
  if type(v) == "string" and string.find(v, '["<>&]') then
    error("FAIL: " .. what .. " written with a character the save file can't hold: " .. v, 3)
  end
end
function GlobalsSetValue(k, v) saveable("the run's value " .. k, v); globals[k] = v end
function GlobalsGetValue(k, d) local v = globals[k]; if v == nil then return d end; return v end
-- A save and quit, and the game opened again, as seen in play: the game writes the run's values
-- into the save's world_state.xml in the order of their keys, as they are, and reading it back
-- stops at a value with a double quote in it: that value and every value after it are gone.
function save_and_reopen()
  local keys = {}
  for k in pairs(globals) do keys[#keys + 1] = k end
  table.sort(keys)
  local lost = false
  for _, k in ipairs(keys) do
    if string.find(globals[k], '"', 1, true) then lost = true end
    if lost then globals[k] = nil end
  end
end
function ModSettingGet(k) return settings[k] end
function ModLuaFileAppend() end
-- (the two perk names the wand-editing messages use, as the game has them in English)
local PERK_NAMES = { ["$perk_edit_wands_everywhere"] = "Tinker With Wands Everywhere", ["$perk_no_wand_editing"] = "No Wand Tinkering" }
function GameTextGetTranslatedOrNot(s) if PERK_NAMES[s] then return PERK_NAMES[s] end return (s:gsub("^%$action_", ""):gsub("^%$actiondesc_", "desc of ")) end
persistent_flags = {}
function HasFlagPersistent(f) return persistent_flags[f] == true end
function GamePrint(s) printed[#printed+1] = s end
frame_num = 0
function GameGetFrameNum() return frame_num end
inventory_open = false
function GameIsInventoryOpen() return inventory_open end
keys_down = {}
function InputIsKeyDown(k) return keys_down[k] == true end

local loaded = {}
function dofile_once(p)
  if loaded[p] then return end; loaded[p] = true
  if p == "mods/spellbook/files/text.lua" and not LIVE_TEXT then dofile("tests/support/text.lua")
  elseif p:match("^mods/spellbook/") then dofile(MOD_ROOT .. p:gsub("^mods/spellbook/", ""))
  elseif p:match("gun_enums") then
    ACTION_TYPE_PROJECTILE, ACTION_TYPE_MODIFIER, ACTION_TYPE_UTILITY = 0, 2, 6
  elseif p:match("gun_actions") then
    actions = {
      { id="LIGHT_BULLET", name="$action_light_bullet", description="$actiondesc_light_bullet", sprite="lb.png", type=0 },
      { id="BOMB", name="$action_bomb", description="$actiondesc_bomb", sprite="bomb.png", type=0, max_uses=3 },
      { id="DAMAGE", name="$action_damage", description="$actiondesc_damage", sprite="dmg.png", type=2 },
      { id="NUKE", name="$action_nuke", description="$actiondesc_nuke", sprite="nuke.png", type=0, max_uses=1, spawn_requires_flag="card_unlocked_nuke" },
      { id="SPLITTER", name="$action_splitter", description="", sprite="split.png", type=0 },
      { id="ACID_TRAIL", name="$action_acid_trail", description="", sprite="acid.png", type=0 },
      { id="TELEPORT_PROJECTILE", name="$action_teleport", description="", sprite="tp.png", type=6 },
    }
    -- a test can add spells of its own (set EXTRA_ACTIONS before loading init.lua)
    for _, a in ipairs(EXTRA_ACTIONS or {}) do actions[#actions + 1] = a end
  end
end

-- Entities
ents, comps, next_ent, next_comp = {}, {}, 1, 1
function new_entity(name, parent)
  local e = next_ent; next_ent = next_ent + 1
  ents[e] = { name = name or "", parent = parent, children = {}, comps = {}, x = 0, y = 0 }
  if parent then table.insert(ents[parent].children, e) end
  return e
end
function add_comp(e, type_, fields)
  local c = next_comp; next_comp = next_comp + 1
  comps[c] = { type = type_, f = fields or {} }
  table.insert(ents[e].comps, c); return c
end
function EntityGetIsAlive(e) return ents[e] ~= nil and not ents[e].dead end
function EntityGetParent(e) return ents[e].parent or 0 end
function EntityAddComponent2(e, t, f) saveable("a " .. t, f); return add_comp(e, t, f) end
function EntityRemoveComponent(e, c) for i, x in ipairs(ents[e].comps) do if x == c then table.remove(ents[e].comps, i) break end end end
function EntityGetComponentIncludingDisabled(e, t) local o = {} for _, c in ipairs(ents[e].comps) do if comps[c].type == t then o[#o+1] = c end end if #o == 0 then return nil end return o end
mouse_down = false
right_down = false
function InputIsMouseButtonDown(b) if b == 1 then return mouse_down end if b == 2 then return right_down end return false end
-- the mouse wheel: wheel = 1 for a notch down this frame, -1 for a notch up (buttons 5 and 4)
wheel = 0
function InputIsMouseButtonJustDown(b) return (b == 5 and wheel == 1) or (b == 4 and wheel == -1) end
function set_parent(e, p)
  EntityRemoveFromParent(e)
  if p and p ~= 0 then ents[e].parent = p; table.insert(ents[p].children, e) end
end
function EntityGetAllChildren(e) if not ents[e] or #ents[e].children == 0 then return nil end; local o = {}; for i,c in ipairs(ents[e].children) do o[i]=c end; return o end
function EntityGetName(e) return ents[e].name end
function EntityGetTransform(e) return ents[e].x, ents[e].y end
function EntityGetFirstComponentIncludingDisabled(e, t) for _, c in ipairs(ents[e].comps) do if comps[c].type == t then return c end end end
function ComponentGetValue2(c, k) local v = comps[c].f[k]; if type(v) == "table" then return v[1], v[2] end; return v end
function ComponentSetValue2(c, k, a, b) saveable("a component's " .. k, a); saveable("a component's " .. k, b); if b ~= nil then comps[c].f[k] = { a, b } else comps[c].f[k] = a end end
function EntityRemoveFromParent(e) local p = ents[e].parent; if p then for i,c in ipairs(ents[p].children) do if c == e then table.remove(ents[p].children, i) break end end end; ents[e].parent = nil end
-- as in the game, a killed entity is only removed at the end of the frame: until then
-- EntityGetWithTag still lists it (seen in play: the cards killed while loading were found again)
killed_this_frame = {}
function EntityKill(e) ents[e].dead = true; ents[e].listed = true; killed_this_frame[#killed_this_frame + 1] = e; EntityRemoveFromParent(e) end
-- The game keeps its own record of where each card in the spell row is: a script setting the
-- slot of a card already there is undone (seen in play: a card moved within the row and put back
-- by setting its slot went back to where it was dropped, every two frames). A new card takes the
-- slot it has when it first shows up there; the player moving one (set_slot in the tests) moves
-- the record too.
game_slots = {}
function end_of_frame()
  for _, e in ipairs(killed_this_frame) do ents[e].listed = nil end; killed_this_frame = {}
  for _, e in ipairs(ents[INV_FULL] and ents[INV_FULL].children or {}) do
    local ic = EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")
    local s = ic and comps[ic].f.inventory_slot
    if s then
      local r = game_slots[e]
      if not r then game_slots[e] = { s[1], s[2] }
      elseif r[1] ~= s[1] or r[2] ~= s[2] then comps[ic].f.inventory_slot = { r[1], r[2] } end
    end
  end
end
function make_card(id, uses)
  local e = new_entity("card")
  add_comp(e, "ItemActionComponent", { action_id = id })
  add_comp(e, "ItemComponent", { uses_remaining = uses or -1, inventory_slot = {0,0} })
  add_comp(e, "VelocityComponent", { mVelocity = {0,0} })
  return e
end
-- The uses the game gives a card it makes (read in the game's program): the spell's max uses as
-- the game has them, and with the Unlimited spells perk taken unlimited, unless the spell is
-- never_unlimited. The game has the spell list's numbers, unless a mod changed them on the way:
-- a test sets GAME_MAX_USES (spell id -> uses; a spell not in it has no limit) to stand for one.
function game_max_uses(id)
  if GAME_MAX_USES then return GAME_MAX_USES[id] or -1 end
  for _, a in ipairs(actions or {}) do if a.id == id then return a.max_uses or -1 end end
  return -1
end
local function game_never_unlimited(id)
  for _, a in ipairs(actions or {}) do if a.id == id then return a.never_unlimited == true end end
  return false
end
cards_made = 0   -- how many cards the game was asked to make
function CreateItemActionEntity(id, x, y)
  local uses = game_max_uses(id)
  if comps[WORLD_STATE].f.perk_infinite_spells and not game_never_unlimited(id) then uses = -1 end
  local c = make_card(id, uses); ents[c].x, ents[c].y = x or 0, y or 0
  cards_made = cards_made + 1
  return c
end
function GamePickUpInventoryItem(who, item, fx)
  ents[item].parent = INV_FULL; table.insert(ents[INV_FULL].children, item)
end
-- pick up from the world into the first free slot of the spell row
function world_pickup(id, uses)
  local taken = {}
  for _, e in ipairs(ents[INV_FULL].children) do
    taken[comps[EntityGetFirstComponentIncludingDisabled(e, "ItemComponent")].f.inventory_slot[1]] = true
  end
  local x = 0 while taken[x] do x = x + 1 end
  local c = make_card(id, uses)
  GamePickUpInventoryItem(PLAYER, c)
  comps[EntityGetFirstComponentIncludingDisabled(c, "ItemComponent")].f.inventory_slot = { x, 0 }
  return c
end

PLAYER = new_entity("player")
add_comp(PLAYER, "Inventory2Component", { full_inventory_slots_x = 16, full_inventory_slots_y = 1 })
CONTROLS = add_comp(PLAYER, "ControlsComponent", { enabled = true })
INV_QUICK = new_entity("inventory_quick", PLAYER)
WAND = new_entity("wand", INV_QUICK)
INV_FULL = new_entity("inventory_full", PLAYER)
-- the world state entity; perk_infinite_spells is set when the Unlimited spells perk is taken
WORLD = new_entity("world_state")
WORLD_STATE = add_comp(WORLD, "WorldStateComponent", { perk_infinite_spells = false })
function GameGetWorldStateEntity() return WORLD end

-- GUI: records widgets; scripted clicks target widgets by sprite or label.
gui_log = {}
click = nil -- { match = "bomb.png" or label, right = bool }
-- A GUI gives the screen's size in interface pixels (640 x 360) once its first frame has
-- started, and before that the game's internal size, which the mouse's position on the screen
-- is in units of (seen in play: 1280 x 720). A test may change screen_units.
screen_units = { 1280, 720 }
local guis, gui_started = 0, {}
function GuiCreate() guis = guis + 1; return guis end
function GuiDestroy(g) gui_started[g] = nil end
-- The game's animations for widgets: what is drawn between Begin and End takes part. anim_log
-- has each call of the frame, a Begin and an End with how many widgets were drawn before it
-- (.at). Each Begin needs its End before the frame is over.
anim_log = {}
local anim_open = 0
function GuiAnimateBegin(g) anim_open = anim_open + 1; table.insert(anim_log, { "begin", at = #gui_log }) end
function GuiAnimateEnd(g)
  if anim_open == 0 then error("GuiAnimateEnd without a GuiAnimateBegin", 2) end
  anim_open = anim_open - 1; table.insert(anim_log, { "end", at = #gui_log })
end
function GuiAnimateAlphaFadeIn(g, id, speed, step, reset) table.insert(anim_log, { "fade", id, speed, step, reset }) end
function GuiAnimateScaleIn(g, id, acceleration, reset) table.insert(anim_log, { "scale", id, acceleration, reset }) end
function GuiStartFrame(g)
  if anim_open ~= 0 then error("a GuiAnimateBegin of the frame before was never ended", 2) end
  if g then gui_started[g] = true end; gui_log = {}; anim_log = {}
end
function GuiGetScreenDimensions(g)
  if g and not gui_started[g] then return screen_units[1], screen_units[2] end
  return 640, 360
end
function GuiGetTextDimensions(g, s) return #s * 5, 9 end
-- a colour set for the next widget is recorded on it as .color = { r, g, b }
local next_color = nil
local next_options = {}
local function take_color() local c = next_color; next_color = nil; return c end
-- and a z set for the next widget as .z
local next_z = nil
local function take_z() local z = next_z; next_z = nil; return z end
-- (a text is the widget GuiGetPreviousWidgetInfo then reports on, as in the game)
function GuiText(g, x, y, s, scale, font) next_options = {}; last_widget = { "text", s, x, y, color = take_color(), font = font, z = take_z() }; table.insert(gui_log, last_widget) end
-- click = { match = label }: the game reports a click on the button with that label (or picture).
-- click = { at_mouse = true }: a click where the mouse is (mouse_at_ui). As seen in play, the
-- game reports it on the first text button drawn whose text's area holds the mouse. It reports
-- a line of text as 11 tall, but had the mouse on a button just under those rows too (Hide
-- unowned, from the top of the list 11 under it): here a button's area is taken as 12 tall,
-- which is a guess at how far that reaches.
local function clicked(key, x, y)
  if click and click.match == key then local c = click; click = nil; return not c.right, c.right == true end
  if click and click.at_mouse and x then
    local mx, my = mouse_screen[1] * 640 / screen_units[1], mouse_screen[2] * 360 / screen_units[2]
    if mx >= x and mx < x + GuiGetTextDimensions(nil, key) and my >= y and my < y + 12 then click = nil; return true, false end
  end
  return false, false
end
function GuiButton(g, id, x, y, label) last_widget = { "button", label, x, y, id, color = take_color(), z = take_z(), options = next_options }; next_options = {}; table.insert(gui_log, last_widget); return clicked(label, x, y) end
-- (scale_y 0 means the same as scale, as in the game)
function GuiImage(g, id, x, y, s, a, sx, sy) next_options = {}; local c = take_color(); last_widget = { "image", s, x, y, a, id, color = c, z = take_z(), sx = sx or 1, sy = (sy == nil or sy == 0) and (sx or 1) or sy }; table.insert(gui_log, last_widget) end
function GuiImageButton(g, id, x, y, t, s) last_widget = { "imagebutton", s, x, y, id, z = take_z(), options = next_options }; next_options = {}; table.insert(gui_log, last_widget); return clicked(s) end
function GuiTooltip(g, t, d) table.insert(gui_log, { "tooltip", t, d }) end
function GuiTextInput(g, id, x, y, text, w) last_widget = { "input", id, text, x = x, y = y, w = w, options = next_options, z = take_z() }; next_options = {}; table.insert(gui_log, last_widget); return text end
hover_input = false   -- the mouse over the text input
mouse_point = nil
HB_SPRITE = "mods/spellbook/files/gfx/hit_area.png"
input_reported_h = 11   -- the height the game reports for a text input
input_reported_dy = 0   -- and how far under where it was asked for the game reports its top
hover_label = nil
hover_pattern = nil
hover_ids = nil
last_widget = nil
function GuiGetPreviousWidgetInfo()
  -- (the game reports a text input about 3.5 wider than it draws it)
  if last_widget and last_widget[1] == "input" then return false, false, hover_input, last_widget.x, last_widget.y + input_reported_dy, last_widget.w + 3.5, input_reported_h end
  -- hover_ids = { [id] = true }: the images with these IDs (the game counts both of two images
  -- that touch as under the mouse at their shared edge)
  if hover_ids and last_widget and last_widget[1] == "image" and hover_ids[last_widget[6]] then return false, false, true end
  -- mouse_point = { x, y }: the mouse at a point. As in the game, an image counts as under the
  -- mouse within a square as wide as it is drawn: its height scale is ignored (seen in play: a
  -- transparent image drawn 98 x 11 counted as under the mouse 98 down)
  if mouse_point and last_widget and (last_widget[1] == "image" or last_widget[1] == "imagebutton") then
    local size = 18 * (last_widget.sx or 1)
    local px, py = mouse_point[1], mouse_point[2]
    return false, false, (last_widget[2] == HB_SPRITE and px >= last_widget[3] and px < last_widget[3] + size
      and py >= last_widget[4] and py < last_widget[4] + size)
  end
  -- hover_label with hover_xy: the one widget with that label (or sprite) drawn at that place
  if hover_xy and last_widget and (last_widget[1] == "image" or last_widget[1] == "imagebutton" or last_widget[1] == "button") then
    return false, false, (last_widget[2] == hover_label and last_widget[3] == hover_xy[1] and last_widget[4] == hover_xy[2])
  end
  -- hover_pattern: the text button whose label holds it (a Lua pattern)
  if hover_pattern and last_widget and last_widget[1] == "button" and last_widget[2]:find(hover_pattern) then return false, false, true end
  return false, false, (hover_label ~= nil and last_widget ~= nil and last_widget[2] == hover_label)
end
function GuiGetImageDimensions(g, s, scale) return 20 * (scale or 1), 20 * (scale or 1) end
function GuiZSetForNextWidget(g, z) next_z = z end
-- options set for the next widget (GUI_OPTION.NonInteractive is 2 here) are recorded on a text
-- input as .options
function GuiOptionsAddForNextWidget(g, o) next_options[#next_options + 1] = o end
function GuiColorSetForNextWidget(g, r, gr, b) next_color = { r, gr, b } end
function GuiImageNinePiece(g, id, x, y, w, h, alpha, sprite, sprite_highlight)
	table.insert(gui_log, { "panel", x, y, w, h, z = take_z(), alpha = alpha, sprite = sprite, sprite_highlight = sprite_highlight })
end
function ModSettingSet(k, v) settings[k] = v end
-- the mod settings menu's values (applied when it closes)
next_settings = {}
function ModSettingSetNextValue(k, v) next_settings[k] = v end
function ModSettingGetNextValue(k) local v = next_settings[k]; if v == nil then return settings[k] end; return v end
tags = {}
function EntityHasTag(e, t) return tags[e] and tags[e][t] or false end
function add_tag(e, t) tags[e] = tags[e] or {}; tags[e][t] = true end
effects = {}
function GameGetGameEffectCount(e, name) return effects[name] or 0 end
function EntityGetWithTag(t)
  local o = {}
  if t == "player_unit" then return { PLAYER } end
  if t == "card_action" then
    for e, en in pairs(ents) do if en.name == "card" and (not en.dead or en.listed) then o[#o+1] = e end end
    return o
  end
  for e, ts in pairs(tags) do if ts[t] and not ents[e].dead then o[#o+1] = e end end
  return o
end


-- The mouse: on the screen, in units of the game's internal size (screen_units, 1280 x 720),
-- as the game reports it, and in world coordinates (camera at 0,0; a view 320 x 180 here, so
-- that the scale to the interface's 640 is 2 and nothing is rounded); mouse_at_ui(x, y) places
-- it at UI pixels.
mouse_screen = { -20000, -20000 }
function InputGetMousePosOnScreen() return mouse_screen[1], mouse_screen[2] end
mouse_world = { -10000, -10000 }
function DEBUG_GetMouseWorld() return mouse_world[1], mouse_world[2] end
function GameGetCameraPos() return 0, 0 end
-- (the game's sounds: the panel's clicks, files/kit/widgets.lua's W.sound; tests/panel_sounds.lua
-- hears them)
function GamePlaySound() end
local magic = { VIRTUAL_RESOLUTION_X = 320, VIRTUAL_RESOLUTION_Y = 180, VIRTUAL_RESOLUTION_OFFSET_X = -1, VIRTUAL_RESOLUTION_OFFSET_Y = -1 }
function MagicNumbersGetValue(k) return magic[k] end
function mouse_at_ui(x, y)
  mouse_screen = { x * screen_units[1] / 640, y * screen_units[2] / 360 }
  mouse_world = { x / 2 - 160 - 1, y / 2 - 90 + 1 }
end

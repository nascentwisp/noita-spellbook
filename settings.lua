-- Spellbook's mod settings, in the game's mod_settings format. The mod reads them as
-- "spellbook.<id>" (SB.setting, in files/core.lua).
dofile("data/scripts/lib/mod_settings.lua")

pcall(dofile, "mods/spellbook/files/version.lua")   -- sets SPELLBOOK_VERSION

local mod_id = "spellbook"
local PANEL_POS, PANEL_WIDTH, PANEL_HEIGHT = "spellbook.panel_pos", "spellbook.panel_width", "spellbook.panel_height"

-- Groups ----------------------------------------------------------------------------------------
-- A group of settings under a heading that folds: one button, "+ Name" while folded and "- Name"
-- while not, white like a setting's name and with no tooltip; a click unfolds or folds it. Both
-- groups are folded to begin with. (The game's own groups draw their heading half-transparent and
-- with a tooltip, so these are drawn here: the heading is a line of its own, and each line of the
-- group draws nothing while its group is folded. No arrow picture beside the name: the menu's own
-- yellow arrow for the line under the mouse is drawn there, over it, seen in play.)

local folded = { shortcuts = true, log = true }
local GROUP_INDENT = 6   -- how far a group's lines are in from its heading

local function heading(group, name)
	return { id = "heading_" .. group, ui_name = name, ui_description = "", not_setting = true,
		ui_fn = function(_, gui, _, im_id)
			if GuiButton(gui, im_id, mod_setting_group_x_offset, 0, (folded[group] and "+ " or "- ") .. name) then
				folded[group] = not folded[group]
			end
		end }
end

-- Keyboard shortcuts ---------------------------------------------------------------------------
-- Each is a setting "key_<id>" holding the key's SDL scancode as text ("" for none, as they all are
-- to begin with); files/keys.lua acts on them. A shortcut's line is a button: click it, then press
-- the key (with the mouse still on the line; moving off it, or clicking again, leaves it as it
-- was). Right-click for none. Escape isn't taken (it closes the menu).

local KEY_ESCAPE = 41
local KEY_NAMES = {
	[40] = "Enter", [42] = "Backspace", [43] = "Tab", [44] = "Space", [45] = "-", [46] = "=", [47] = "[", [48] = "]",
	[49] = "\\", [51] = ";", [52] = "'", [53] = "`", [54] = ",", [55] = ".", [56] = "/", [57] = "Caps Lock",
	[70] = "Print Screen", [71] = "Scroll Lock", [72] = "Pause", [73] = "Insert", [74] = "Home", [75] = "Page Up",
	[76] = "Delete", [77] = "End", [78] = "Page Down", [79] = "Right", [80] = "Left", [81] = "Down", [82] = "Up",
	[83] = "Num Lock", [84] = "Keypad /", [85] = "Keypad *", [86] = "Keypad -", [87] = "Keypad +", [88] = "Keypad Enter",
	[98] = "Keypad 0", [99] = "Keypad .",
	[224] = "Left Ctrl", [225] = "Left Shift", [226] = "Left Alt", [228] = "Right Ctrl", [229] = "Right Shift", [230] = "Right Alt",
}
for i = 0, 25 do KEY_NAMES[4 + i] = string.char(65 + i) end
for i = 1, 9 do KEY_NAMES[29 + i] = tostring(i); KEY_NAMES[88 + i] = "Keypad " .. i end
KEY_NAMES[39] = "0"
for i = 1, 12 do KEY_NAMES[57 + i] = "F" .. i end
local function key_name(code) return KEY_NAMES[code] or ("key " .. code) end

local binding = nil   -- the id of the shortcut waiting for a key

local function shortcut_ui(_, gui, _, im_id, setting)
	if folded.shortcuts then
		if binding == setting.id then binding = nil end
		return
	end
	local key = mod_id .. "." .. setting.id
	local code = tonumber(ModSettingGetNextValue(key))
	local waiting = binding == setting.id
	local shown = waiting and "press a key..." or (code and key_name(code) or "none")
	local clicked, right_clicked = GuiButton(gui, im_id, mod_setting_group_x_offset + GROUP_INDENT, 0, setting.ui_name .. ": " .. shown)
	local _, _, hovered = GuiGetPreviousWidgetInfo(gui)
	GuiTooltip(gui, setting.ui_description, "Click, then press a key\nRight-click for none\nThe game's own keys still do what they do")
	local function set(value)
		ModSettingSetNextValue(key, value, false)
		ModSettingSet(key, value)
		binding = nil
	end
	if right_clicked then
		set("")
	elseif clicked then
		binding = (not waiting) and setting.id or nil
	elseif waiting and not hovered then
		binding = nil
	elseif waiting and InputIsKeyJustDown then
		for k = 4, 231 do
			if k ~= KEY_ESCAPE and InputIsKeyJustDown(k) then
				set(tostring(k))
				break
			end
		end
	end
end

-- The log --------------------------------------------------------------------------------------
-- The mod hands over the log's newest lines in the hidden setting "log_view" each time the game is
-- paused (SB.publish_log, files/core.lua); they are listed under the heading "Log" (folded to begin
-- with), so a problem can be reported with a screenshot of them. The first line has the mod's version. Lines too long for the menu
-- carry on on the next line, cut at a space where there is one and never inside a character.
-- (They can only be read, not copied: a mod has no way to put text on the clipboard, and the game
-- doesn't copy text out of a text box, tried in play.)

local LOG_WIDTH = 300   -- the widest a line is drawn

local function wrapped(gui, s, max_w)
	local parts = {}
	while #s > 1 and GuiGetTextDimensions(gui, s) > max_w do
		local n = math.max(1, math.floor(#s * max_w / GuiGetTextDimensions(gui, s)))
		while n > 1 and GuiGetTextDimensions(gui, string.sub(s, 1, n)) > max_w do n = n - 1 end
		local space = string.match(string.sub(s, 1, n), ".*() ")
		if space and space > n / 2 then n = space end
		while n > 1 and string.byte(s, n + 1) and string.byte(s, n + 1) >= 128 and string.byte(s, n + 1) < 192 do n = n - 1 end
		parts[#parts + 1] = string.sub(s, 1, n)
		s = "      " .. string.sub(s, n + 1)
	end
	parts[#parts + 1] = s
	return parts
end

local function log_ui(_, gui)
	if folded.log then return end
	local x = mod_setting_group_x_offset + GROUP_INDENT
	local text = tostring(ModSettingGet(mod_id .. ".log_view") or "")
	local first = true
	for line in string.gmatch(text, "[^\r\n]+") do
		for _, part in ipairs(wrapped(gui, line, LOG_WIDTH)) do
			-- (the first line, with the version, in the menu's yellow)
			if first then GuiColorSetForNextWidget(gui, 1, 1, 0.7, 1) end
			GuiText(gui, x, 0, part)
		end
		first = false
	end
	if first then
		GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
		GuiText(gui, x, 0, "Nothing yet: the lines are filled in when a game is paused")
	end
end

local function shortcut(id, name, description)
	return { id = "key_" .. id, ui_name = name, ui_description = description, value_default = "",
		scope = MOD_SETTING_SCOPE_RUNTIME, ui_fn = shortcut_ui }
end
mod_settings_version = 5
mod_settings =
{
	{
		id = "merge_categories",
		ui_name = "Merge chapters",
		ui_description = "Show all spells in one chapter instead of a chapter for each spell type\nThe same as the 'Merge chapters' box in the spellbook panel",
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "hide_unowned",
		ui_name = "Hide unowned spells",
		ui_description = "Hide the placeholders for spells you own no copies of\nThe same as the 'Hide unowned' box in the spellbook panel",
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_locked",
		ui_name = "Show locked spells",
		ui_description = "With 'Hide unowned' off, also show spells you haven't unlocked yet",
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "uses_order",
		ui_name = "Show limited-uses spells with",
		ui_description = "Which copy of a limited-uses spell its slot shows\nRight-click a limited-uses spell to see all its copies",
		value_default = "most",
		values = { { "most", "Most uses on top" }, { "fewest", "Least uses on top" } },
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "on_store",
		ui_name = "Upon storing a spell",
		-- (short lines: this setting's tooltip starts right of its long button, and the game lets a
		-- tooltip run off the screen's edge, seen in play)
		ui_description = "Whether a stored spell should be made visible\nin the inventory by switching to its page",
		value_default = "switch",
		values = { { "switch", "Switch to that spell's page" }, { "keep", "Keep the currently selected page" } },
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- turned off by the spellbook the first time a card is right-clicked
		id = "show_copies_hint",
		ui_name = "Show right-click hint",
		ui_description = "A hint about right-clicking a limited-uses spell\nTurns off once you've done it",
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: where the spellbook panel was dragged to, "x,y"; empty for its usual place)
		id = "panel_pos",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: how wide the spellbook panel was made by dragging its right edge; empty for its usual width)
		id = "panel_width",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: how tall the spellbook panel was made by dragging its bottom edge; empty for its usual height)
		id = "panel_height",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: whether the spellbook panel is collapsed to its title bar, by the arrow on it)
		id = "panel_collapsed",
		value_default = false,
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "reset_panel_pos",
		ui_name = "Reset panel position and size",
		ui_description = "Move the spellbook panel back to its usual place and size",
		not_setting = true,
		-- a button while the panel has been moved or resized; dark grey text otherwise
		ui_fn = function(_, gui, _, im_id, setting)
			local function set(key) local v = ModSettingGetNextValue(key) return v ~= nil and v ~= "" end
			local how = "Drag the panel by its title bar to move it\nDrag its right or bottom edge, or their corner, to resize it"
			if set(PANEL_POS) or set(PANEL_WIDTH) or set(PANEL_HEIGHT) then
				if GuiButton(gui, im_id, mod_setting_group_x_offset, 0, setting.ui_name) then
					for _, key in ipairs({ PANEL_POS, PANEL_WIDTH, PANEL_HEIGHT }) do
						ModSettingSetNextValue(key, "", false)
						ModSettingSet(key, "")
					end
				end
				GuiTooltip(gui, setting.ui_description, how)
			else
				GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
				GuiText(gui, mod_setting_group_x_offset, 0, setting.ui_name)
				GuiTooltip(gui, setting.ui_description, "Already in its usual place and size\n" .. how)
			end
		end,
	},
	{
		-- the spellbook panel's layer (files/ui/widgets.lua: W.read_panel_z); not a whole number: the usual
		id = "panel_z",
		ui_name = "Panel layer (z-index)",
		-- (short lines, as for "Upon storing a spell": the tooltip starts right of the text box)
		ui_description = "The layer the spellbook panel is drawn at\nLower numbers are further in front\nBelow about -500 it covers tooltips\nNot a whole number: the usual layer, -400",
		value_default = "-400",
		text_max_length = 7,
		allowed_characters = "-0123456789",
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	heading("shortcuts", "Keyboard shortcuts"),
	shortcut("store_held", "Store all: Held wand", "Store every spell in your held wand\nWith the inventory open or closed, where wands can be edited"),
	shortcut("store_all", "Store all: All wands", "Store every spell in all your wands\nWith the inventory open or closed, where wands can be edited"),
	shortcut("page_prev", "Previous page", "Select the page before the selected one\nBefore a chapter's first page: the last page of the chapter above"),
	shortcut("page_next", "Next page", "Select the page after the selected one\nAfter a chapter's last page: the first page of the chapter below"),
	shortcut("line_prev", "Previous chapter", "Select the first page of the chapter above in the page list"),
	shortcut("line_next", "Next chapter", "Select the first page of the chapter below in the page list"),
	shortcut("merge_categories", "Merge chapters", "Tick or untick the 'Merge chapters' box"),
	shortcut("hide_unowned", "Hide unowned", "Tick or untick the 'Hide unowned' box"),
	shortcut("collapse", "Collapse or expand the panel", "The same as the arrow on the spellbook panel's title bar"),
	shortcut("search", "Search", "Start typing in the search box\nEnter or Escape to stop"),
	{
		id = "keep_log",
		ui_name = "Keep a log",
		ui_description = "Records what the spellbook does (its last 400 lines), for reporting a problem\nIts last lines are under 'Log', just below",
		value_default = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- (hidden: the log's newest lines, handed over by the mod each time the game is paused)
		id = "log_view",
		value_default = "",
		hidden = true,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	heading("log", "Log"),
	{ id = "log_lines", ui_name = "The log's last lines", ui_description = "", not_setting = true, ui_fn = log_ui },
	{
		id = "version",
		ui_name = "Version " .. tostring(SPELLBOOK_VERSION or "?"),
		ui_description = "The version of Spellbook Inventory Manager you have\nPlease give it when reporting a problem",
		not_setting = true,
		ui_fn = function(_, gui, _, _, setting)
			GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
			GuiText(gui, mod_setting_group_x_offset, 0, setting.ui_name)
			GuiTooltip(gui, setting.ui_description, "")
		end,
	},
}

function ModSettingsUpdate( init_scope )
	mod_settings_update( mod_id, mod_settings, init_scope )
end

function ModSettingsGuiCount()
	return mod_settings_gui_count( mod_id, mod_settings )
end

function ModSettingsGui( gui, in_main_menu )
	mod_settings_gui( mod_id, mod_settings, gui, in_main_menu )
end

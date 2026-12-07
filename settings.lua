-- Spellbook's mod settings, in the game's mod_settings format. The mod reads them as
-- "spellbook.<id>" (SB.setting, in files/core.lua).
-- This file has to stand on its own: the settings menu can't load the mod's own files for a
-- Workshop subscriber ("mods/spellbook/..." isn't the Workshop copy there, as it is in a run;
-- seen 2026-12-07). Only the game's own files can be loaded here.
dofile("data/scripts/lib/mod_settings.lua")

-- The mod's version, the same as in files/version.lua (tests/version.lua checks they agree).
local VERSION = "1.2.2"

local mod_id = "spellbook"
local PANEL_POS, PANEL_WIDTH, PANEL_HEIGHT = "spellbook.panel_pos", "spellbook.panel_width", "spellbook.panel_height"
local PANEL_Z, PANEL_Z_DEFAULT = "spellbook.panel_z", "-400"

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
	GuiTooltip(gui, setting.ui_description, "Left-click, then press a key. Right-click to unbind")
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
-- The settings' tooltips (ui_description, and a shortcut's first line) are the user's own
-- wording and line breaks (2026-12-04): full sentences. Don't reword them.
mod_settings_version = 5
mod_settings =
{
	{
		id = "merge_categories",
		ui_name = "Merge chapters",
		ui_description = "Merge chapters for each spell type in the SPELLBOOK panel,\ninto a single chapter for all spells",
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "hide_unowned",
		ui_name = "Hide unowned spells",
		ui_description = "Hide the placeholders in the SPELLS inventory for spells you don't own",
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "show_locked",
		ui_name = "Show locked spells",
		ui_description = "Show spells you haven't unlocked yet in the SPELLBOOK panel",
		value_default = false,
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "uses_order",
		ui_name = "Show limited-uses spells with",
		ui_description = "When limited-uses spells are grouped in a single slot of the SPELLS\ninventory, the mod has to decide what order to show them in.\nEither copies with most uses left should be shown on top,\nor copies with least uses left.\n(You can also right click a limited-uses spell to see all its copies,\ngrouped by number of uses left.)",
		value_default = "most",
		values = { { "most", "Most uses on top" }, { "fewest", "Least uses on top" } },
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "on_store",
		ui_name = "Upon storing a spell",
		ui_description = "When a spell is stored, the mod can automatically switch to the\npage it was stored at so it remains visible in the SPELLS inventory.\nOr it can stay on the page you currently have selected.",
		value_default = "switch",
		values = { { "switch", "Switch to that spell's page" }, { "keep", "Keep the currently selected page" } },
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		-- turned off by the spellbook the first time a card is right-clicked
		id = "show_copies_hint",
		ui_name = "Show right-click hint",
		ui_description = "The right-click hint displays a message to prompt users\nto right click a limited-uses spell, that they have multiple\ncopies of, with different numbers of uses.\nOnce you've done it, the hint gets disabled,\nbut you can re-enable or disable it here too.",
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
		ui_description = "The SPELLBOOK panel can be dragged around by its title bar,\nand resized by dragging the bottom right edges and corner.\nThis button resets the size and position to the default.",
		not_setting = true,
		-- a button while the panel has been moved or resized; dark grey text otherwise
		ui_fn = function(_, gui, _, im_id, setting)
			local function set(key) local v = ModSettingGetNextValue(key) return v ~= nil and v ~= "" end
			if set(PANEL_POS) or set(PANEL_WIDTH) or set(PANEL_HEIGHT) then
				if GuiButton(gui, im_id, mod_setting_group_x_offset, 0, setting.ui_name) then
					for _, key in ipairs({ PANEL_POS, PANEL_WIDTH, PANEL_HEIGHT }) do
						ModSettingSetNextValue(key, "", false)
						ModSettingSet(key, "")
					end
				end
				GuiTooltip(gui, setting.ui_description, "")
			else
				GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
				GuiText(gui, mod_setting_group_x_offset, 0, setting.ui_name)
				GuiTooltip(gui, setting.ui_description, "(The panel is already at its default size and position.)")
			end
		end,
	},
	{
		-- the spellbook panel's layer (files/ui/widgets.lua: W.read_panel_z); not a whole number: the usual
		id = "panel_z",
		ui_name = "Panel layer (z-index)",
		ui_description = "Making this number lower causes the SPELLBOOK panel\nto be drawn in front of more things in the UI.\nMaking it higher causes it to be drawn behind more things in the UI.",
		value_default = PANEL_Z_DEFAULT,
		text_max_length = 7,
		allowed_characters = "-0123456789",
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	{
		id = "reset_panel_z",
		ui_name = "Reset panel layer (z-index)",
		ui_description = "This button resets the panel layer (z-index) to the default, " .. PANEL_Z_DEFAULT .. ".",
		not_setting = true,
		-- a button while the layer isn't the default; dark grey text otherwise
		ui_fn = function(_, gui, _, im_id, setting)
			if ModSettingGetNextValue(PANEL_Z) ~= PANEL_Z_DEFAULT then
				if GuiButton(gui, im_id, mod_setting_group_x_offset, 0, setting.ui_name) then
					ModSettingSetNextValue(PANEL_Z, PANEL_Z_DEFAULT, false)
					ModSettingSet(PANEL_Z, PANEL_Z_DEFAULT)
				end
				GuiTooltip(gui, setting.ui_description, "")
			else
				GuiColorSetForNextWidget(gui, 0.6, 0.6, 0.6, 1)
				GuiText(gui, mod_setting_group_x_offset, 0, setting.ui_name)
				GuiTooltip(gui, setting.ui_description, "(The panel layer is already at its default.)")
			end
		end,
	},
	{
		-- the space around and between what the spellbook panel holds (files/ui/panel.lua: PAD). The
		-- slider gives fractions; the panel takes the nearest whole number
		id = "panel_pad",
		ui_name = "Panel padding",
		ui_description = "The space around and between the things in the SPELLBOOK panel.",
		value_default = 4,
		value_min = 2,
		value_max = 8,
		value_display_formatting = " $0",
		scope = MOD_SETTING_SCOPE_RUNTIME,
	},
	heading("shortcuts", "Keyboard shortcuts"),
	shortcut("store_held", "Store all: Held wand", "Stores every spell in your held wand"),
	shortcut("store_all", "Store all: All wands", "Stores every spell in all your wands"),
	shortcut("page_prev", "Previous page", "Switches to the previous page in the current chapter"),
	shortcut("page_next", "Next page", "Switches to the next page in the current chapter"),
	shortcut("line_prev", "Previous chapter", "Switches to the first page of the previous chapter"),
	shortcut("line_next", "Next chapter", "Switches to the first page of the next chapter"),
	shortcut("merge_categories", "Merge chapters", "Triggers 'Merge chapters' setting above"),
	shortcut("hide_unowned", "Hide unowned", "Triggers 'Hide unowned' setting above"),
	shortcut("collapse", "Collapse or expand the panel", "Collapses/expands the panel"),
	shortcut("search", "Search", "Focuses the search bar"),
	{
		id = "keep_log",
		ui_name = "Keep a log",
		ui_description = "Keep a log of the mod's behaviour, for debugging and reporting issues.",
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
		ui_name = "Version " .. VERSION,
		ui_description = "The version of Spellbook Inventory you have\nPlease give it when reporting a problem",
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

-- The mod's version (files/version.lua): three numbers, the same as the newest heading of
-- docs/CHANGELOG.md, shown in the mod settings.
dofile("tests/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/helpers.lua")
check(type(SPELLBOOK_VERSION) == "string" and SPELLBOOK_VERSION:match("^%d+%.%d+%.%d+$"), "the version is three numbers: " .. tostring(SPELLBOOK_VERSION))
check(SB.VERSION == SPELLBOOK_VERSION, "the mod knows it")
local newest
for line in io.lines("docs/CHANGELOG.md") do
  newest = newest or line:match("^## (%d+%.%d+%.%d+)%s*$")
end
check(newest == SPELLBOOK_VERSION, "docs/CHANGELOG.md's newest heading is this version: " .. tostring(newest))

-- in the mod settings: the last line
mod_setting_group_x_offset = 0
local real_dofile = dofile
dofile = function(p) if p:match("mod_settings") then return end return real_dofile(p) end
real_dofile("settings.lua")
dofile = real_dofile
local last = mod_settings[#mod_settings]
check(last.id == "version" and last.not_setting and last.ui_name == "Version " .. SPELLBOOK_VERSION, "the mod settings end with the version")
last.ui_fn(nil, 1, nil, 1, last)
check(find("text", "Version " .. SPELLBOOK_VERSION) and find_tip(last.ui_description, ""), "drawn as text, with a tooltip")
local keep, view, old
for _, st in ipairs(mod_settings) do
  if st.id == "keep_log" then keep = st elseif st.id == "log_view" then view = st elseif st.id == "show_log" then old = st end
end
check(keep and keep.value_default == true and view and view.hidden and not old, "'Keep a log' is on to begin with; the lines for the menu are a hidden setting")
print("\nall checks passed")

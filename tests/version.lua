-- The mod's version (files/version.lua): three numbers, the same as the newest heading of
-- docs/CHANGELOG.md, shown in the mod settings.
-- settings.lua has the version written in it too, and can't take it from files/version.lua:
-- for a Workshop subscriber the settings menu can't load the mod's own files (seen 2026-12-07
-- with the Workshop copy enabled and this folder's version file set aside: the line read
-- "Version ?", as it did for every subscriber of 1.1.0 to 1.2.1). So here settings.lua is
-- loaded as it is for a subscriber: any file of the mod's it asks for isn't found.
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
local asked = {}
dofile = function(p)
  if p:match("mod_settings") then return end
  if p:match("^mods/spellbook/") then asked[#asked + 1] = p; error("file not found: " .. p) end
  return real_dofile(p)
end
local known = SPELLBOOK_VERSION
SPELLBOOK_VERSION = nil
real_dofile("settings.lua")
dofile = real_dofile
SPELLBOOK_VERSION = known
check(#asked == 0, "settings.lua doesn't load any of the mod's own files: " .. table.concat(asked, ", "))
local last = mod_settings[#mod_settings]
check(last.id == "version" and last.not_setting and last.ui_name == "Version " .. SPELLBOOK_VERSION,
  "the mod settings end with the version, the same one as files/version.lua, without loading that file: " .. tostring(last.ui_name))
last.ui_fn(nil, 1, nil, 1, last)
check(find("text", "Version " .. SPELLBOOK_VERSION) and find_tip(last.ui_description, ""), "drawn as text, with a tooltip")
local keep, view, old
for _, st in ipairs(mod_settings) do
  if st.id == "keep_log" then keep = st elseif st.id == "log_view" then view = st elseif st.id == "show_log" then old = st end
end
check(keep and keep.value_default == true and view and view.hidden and not old, "'Keep a log' is on to begin with; the lines for the menu are a hidden setting")
print("\nall checks passed")

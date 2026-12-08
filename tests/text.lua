-- The mod's text: every piece a player reads is in files/text.lua, and this is the one test that
-- reads that file as it is (LIVE_TEXT; the others run on tests/support/text.lua, a copy of the
-- wording as it once was, so that a change of wording fails none of them). After a change of
-- wording this says what the change broke, if anything:
--   * settings.lua has the menu's part of the file, copied in (the settings menu can't load the
--     mod's files for a Workshop subscriber): out of date, `luajit dev/copy_text.lua` copies it;
--   * the file has the same pieces as the tests' copy, each with the same {words} to fill in;
--   * each piece fits where it is shown: a line of a tooltip in the settings menu has up to 74
--     characters (46 on the "Filter by name" line, which gets long); a line of a tooltip in the
--     game is up to 260 wide; and the panel's least width, at every padding, is what it was:
--     a box's label, a chapter's short name and the title are no wider than they were.
-- Widths are the game's: tests/support/font.lua has its font's letters.
LIVE_TEXT = true
dofile("tests/support/stubs.lua")
dofile("tests/support/font.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
local T = SB.text

-- The menu's copy in settings.lua ---------------------------------------------------------------
local C = dofile("dev/copy_text.lua")
local settings = C.read(C.TARGET)
check(C.copied(C.read(C.SOURCE), settings) == settings,
  "settings.lua has the menu's text of files/text.lua (if not: luajit dev/copy_text.lua)")
check(C.menu_text(C.read(C.SOURCE), C.SOURCE):find("T.set.show_options", 1, true) and not C.menu_text(C.read(C.SOURCE), C.SOURCE):find("T.message", 1, true),
  "the menu's part has the settings' text and not the game's")

-- The same pieces as the tests' copy ------------------------------------------------------------
-- (each piece by its name, "set.group_uses.tip"; a list of lines as one text)
local function pieces(t, prefix, out)
  for k, v in pairs(t) do
    local name = prefix .. tostring(k)
    if type(v) == "string" then
      out[name] = v
    elseif type(v) == "table" and type(v[1]) == "string" then
      out[name] = table.concat(v, "\n")
    elseif type(v) == "table" then
      pieces(v, name .. ".", out)
    else
      error("FAIL: files/text.lua: " .. name .. " is neither text nor a list of lines")
    end
  end
  return out
end
local live = pieces(T, "", {})
local mods_text = SPELLBOOK_TEXT
dofile("tests/support/text.lua")
local copy = pieces(SPELLBOOK_TEXT, "", {})
SPELLBOOK_TEXT = mods_text
local function sorted(set) local l = {}; for k in pairs(set) do l[#l + 1] = k end; table.sort(l); return l end
local missing, added = {}, {}
for name in pairs(copy) do if not live[name] then missing[name] = true end end
for name in pairs(live) do if not copy[name] then added[name] = true end end
check(#sorted(copy) >= 100, "the tests' copy of the wording has its pieces: " .. #sorted(copy))
check(not next(missing), "files/text.lua has every piece the code asks for" .. (next(missing) and (": not " .. table.concat(sorted(missing), ", ")) or ""))
check(not next(added), "and no piece the tests' copy doesn't have (a new piece goes in tests/support/text.lua too)"
  .. (next(added) and (": " .. table.concat(sorted(added), ", ")) or ""))
local function words(text) local set = {}; for w in text:gmatch("{(%w+)}") do set[w] = true end; return table.concat(sorted(set), ", ") end
local wrong = {}
for _, name in ipairs(sorted(copy)) do
  if words(live[name]) ~= words(copy[name]) then
    wrong[#wrong + 1] = name .. " (it needs: " .. (words(copy[name]) ~= "" and ("{" .. words(copy[name]):gsub(", ", "}, {") .. "}") or "none") .. ")"
  end
end
check(#wrong == 0, "each piece has the {words} the mod fills in, and no others" .. (#wrong > 0 and (": not " .. table.concat(wrong, "; ")) or ""))
-- (each line of a piece: `fn(line)` gives what is wrong with it, or nil)
local function lines_wrong(names, fn)
  local bad = {}
  for _, name in ipairs(names) do
    for line in (live[name] .. "\n"):gmatch("(.-)\n") do
      local why = fn(line, name)
      if why then bad[#bad + 1] = name .. " (" .. why .. "): " .. line end
    end
  end
  return bad
end
local function report(bad) return #bad > 0 and (":\n      " .. table.concat(bad, "\n      ")) or "" end
local all = sorted(live)
local bad = lines_wrong(all, function(line)
  if line == "" then return "an empty line" end
  if line:find("^%s") or line:find("%s$") then return "a space at its start or end" end
end)
check(#bad == 0, "no piece has an empty line, or a line with a space at its start or end" .. report(bad))

-- The settings menu -----------------------------------------------------------------------------
local menu = {}
for _, name in ipairs(all) do
  if name:find("^set%.") or name:find("^unmanaged%.") or name:find("^shortcuts%.") or name:find("^key%.") or name:find("^log%.") then menu[#menu + 1] = name end
end
check(#menu >= 50, "(the menu's pieces: " .. #menu .. ")")
bad = lines_wrong(menu, function(line, name)
  local most = name:find("^set%.filter_text%.") and 46 or 74
  if #line > most then return #line .. " characters, the most is " .. most end
end)
check(#bad == 0, "in the settings menu a line has up to 74 characters (46 on the Filter by name line): a longer tooltip runs off the screen" .. report(bad))
bad = lines_wrong(menu, function(line) if line:find('"', 1, true) then return "a double quote" end end)
check(#bad == 0, "the menu's pieces use 'single' quotes, as its tooltips do" .. report(bad))
-- settings.lua as it is, with its own copy of the text: it loads, and every line of the menu
-- has its name
local asked = load_settings()
check(#asked == 0, "settings.lua loads with the text copied into it, and none of the mod's files")
local unnamed = {}
for _, st in ipairs(mod_settings) do
  if not st.hidden and (type(st.ui_name) ~= "string" or st.ui_name == "" or type(st.ui_description) ~= "string") then unnamed[#unnamed + 1] = tostring(st.id) end
end
check(#unnamed == 0, "every setting of the menu has a name and a tooltip from the text" .. (#unnamed > 0 and (": not " .. table.concat(unnamed, ", ")) or ""))
check(mod_settings[#mod_settings].ui_name:find(SPELLBOOK_VERSION, 1, true), "the last line has the version filled in: " .. mod_settings[#mod_settings].ui_name)

-- Tooltips in the game --------------------------------------------------------------------------
-- (with what the mod fills in at its longest: another mod's name, a long spell id, three digits)
local FILLED = { mod = "Entangled Worlds", id = "A_MODS_LONG_SPELL_ID", n = 999 }
local tips = {}
for _, name in ipairs(all) do
  if name:find("^slot%.") or name:find("^bookmark%.") then tips[#tips + 1] = name end
end
for _, name in ipairs({ "no_held", "no_wands", "not_here", "other_mod_held", "other_mod_all", "empty_held", "empty_all" }) do tips[#tips + 1] = "store." .. name end
bad = lines_wrong(tips, function(line)
  local w = font_width(SB.fill(line, FILLED))
  if w > 260 then return w .. " wide, the most is 260" end
  if line:find("%.$") then return "a full stop at its end" end
end)
check(#bad == 0, "in the game a tooltip's line is up to 260 wide, with no full stop at its end" .. report(bad))

-- The panel's least width -----------------------------------------------------------------------
-- What it is with the wording the mod was released with, at each padding from 2 to 8 (at the
-- usual padding, 4: 84, which is 88 with its border). A wider box label, chapter name or title
-- makes the panel wider at its narrowest.
local LEAST = { [2] = 78, [3] = 81, [4] = 84, [5] = 87, [6] = 90, [7] = 93, [8] = 96 }
step()
SB.add("LIGHT_BULLET", -1, 1); SB.save()
inventory_open = true; step(3)
SB.set_setting("panel_width", "1")
local widths, wider = {}, {}
for p = 2, 8 do
  SB.set_setting("panel_pad", p); step(3)
  local w = find("panel")[4]
  widths[#widths + 1] = p .. ": " .. w
  if w ~= LEAST[p] then wider[#wider + 1] = "padding " .. p .. ": " .. w .. ", was " .. LEAST[p] end
end
local parts = {}
for _, name in ipairs(sorted(T.box)) do parts[#parts + 1] = "[x] " .. T.box[name] .. " " .. font_width("[x] " .. T.box[name]) end
for _, name in ipairs(sorted(T.chapter)) do
  if name ~= "static" and name ~= "modifiers" then parts[#parts + 1] = T.chapter[name] .. " " .. font_width(T.chapter[name]) end
end
parts[#parts + 1] = T.panel.title .. " " .. font_width(T.panel.title)
check(#wider == 0, "the panel's least width is what it was at every padding (" .. table.concat(widths, ", ") .. ")"
  .. (#wider > 0 and (": " .. table.concat(wider, "; ") .. "\n      the widths of what it has to hold: " .. table.concat(parts, "; ")
    .. "\n      (as it was: a box's label up to 76, a chapter's name or short name up to 56, the title 51)") or ""))
print("\nall checks passed")

-- The mod's text: every piece a player reads is in files/text.lua, and this is the one test that
-- reads that file as it is (LIVE_TEXT; the others run on tests/support/text.lua, a copy of the
-- wording as it once was, so that a change of wording fails none of them). After a change of
-- wording this says what the change broke, if anything:
--   * settings.lua has the menu's part of the file, copied in (the settings menu can't load the
--     mod's files for a Workshop subscriber): out of date, `luajit dev/copy_text.lua` copies it;
--   * the file has the same pieces as the tests' copy, each with the same {words} to fill in;
--     a name used in several places is written once, in the file's list of names, and stands
--     in the other pieces in braces ({merge_chapters}): one that is misspelt is told of;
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
SB.prepare_text(SPELLBOOK_TEXT)   -- (its lists of lines joined and its names put in, as the mod's are)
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
-- (a name in braces has been put in by now: one still there is not in the list of names)
local function words(text) local set = {}; for w in text:gmatch("{([^}]*)}") do set[w] = true end; return set end
local wrong = {}
for _, name in ipairs(sorted(copy)) do
  local has, needs, why = words(live[name]), words(copy[name]), {}
  for _, w in ipairs(sorted(has)) do if not needs[w] then why[#why + 1] = "{" .. w .. "} is neither a name of the list nor a word the mod fills in here" end end
  for _, w in ipairs(sorted(needs)) do if not has[w] then why[#why + 1] = "{" .. w .. "} is missing" end end
  if #why > 0 then wrong[#wrong + 1] = name .. ": " .. table.concat(why, ", ") end
end
check(#wrong == 0, "each piece has the {words} the mod fills in, and no others (a name in braces is one of the file's list of names)"
  .. (#wrong > 0 and (": not " .. table.concat(wrong, "; ")) or ""))
-- the names used in several places: written once, and what the panel's boxes, the settings
-- and the shortcuts are called comes from them
local raw = C.read(C.SOURCE)
local unused = {}
for _, name in ipairs(sorted(T.name)) do
  local _, uses = raw:gsub("{" .. name .. "}", "")
  if uses < 2 then unused[#unused + 1] = name .. " (" .. uses .. ")" end
  check(not T.name[name]:find("[{}]"), "the name " .. name .. " is plain words: " .. T.name[name])
end
check(#sorted(T.name) >= 6 and #unused == 0, "each name of the list is used in two places or more, in braces"
  .. (#unused > 0 and (": not " .. table.concat(unused, ", ")) or ""))
check(C.menu_text(raw, C.SOURCE):find("T.name = {", 1, true), "the list of names is in the menu's part, so settings.lua has it too")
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
local braces = {}
for _, st in ipairs(mod_settings) do
  if not st.hidden and st.id ~= "version" and (st.ui_name .. st.ui_description):find("{", 1, true) then braces[#braces + 1] = st.ui_name end
end
check(#braces == 0, "and the names in braces are put in there too" .. (#braces > 0 and (": not in " .. table.concat(braces, ", ")) or ""))
-- (the menu reads its own copy of the text and puts the names in itself: it comes to what the
-- mod has, for every setting and shortcut)
local by_id, differ = {}, {}
for _, st in ipairs(mod_settings) do if st.id then by_id[st.id] = st end end
for id, piece in pairs(T.set) do
  local st = by_id[id]
  if id ~= "version" and not (st and st.ui_name == piece.name and st.ui_description == piece.tip) then differ[#differ + 1] = id end
end
for id, piece in pairs(T.key) do
  local st = by_id["key_" .. id]
  if not (st and st.ui_name == piece.name and st.ui_description == piece.tip) then differ[#differ + 1] = "key_" .. id end
end
table.sort(differ)
check(#differ == 0, "each setting's and shortcut's name and tooltip in the menu are the ones the mod has" .. (#differ > 0 and (": not " .. table.concat(differ, ", ")) or ""))
-- a name in braces reads as the name wherever it stands (the file read again, as it is written)
SPELLBOOK_TEXT = nil
dofile("files/text.lua")
local written = pieces(SPELLBOOK_TEXT, "", {})
SPELLBOOK_TEXT = mods_text
local stands, unreplaced = 0, {}
for _, name in ipairs(sorted(written)) do
  local want = written[name]:gsub("{([%w_]+)}", function(word)
    if T.name[word] then stands = stands + 1; return T.name[word] end
  end)
  if live[name] ~= want then unreplaced[#unreplaced + 1] = name end
end
check(stands >= 12 and #unreplaced == 0, "a name in braces reads as the name wherever it stands (" .. stands .. " places)"
  .. (#unreplaced > 0 and (": not in " .. table.concat(unreplaced, ", ")) or ""))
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
-- What it is with the wording chosen, at each padding from 2 to 8 (at the usual padding, 4: 84,
-- which is 88 with its border). A wider box label, chapter name or title makes the panel wider
-- at its narrowest. (The boxes' names have a capital on every word since 1.3.4, asked for in
-- play: "[x] Merge Chapters" is 78 wide, 2 more than it was, which the panel has room for
-- from padding 4 up; at padding 2 and 3 its least width is 2 and 1 more than the 78 and 81
-- it was released with.)
local LEAST = { [2] = 80, [3] = 82, [4] = 84, [5] = 87, [6] = 90, [7] = 93, [8] = 96 }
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
    .. "\n      (as it was: a box's label up to 78, a chapter's name or short name up to 56, the title 51)") or ""))
print("\nall checks passed")

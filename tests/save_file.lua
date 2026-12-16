-- The save file. The game writes the run's values into world_state.xml as they are, and reads
-- the file back only up to a value with a double quote in it (the stand-in's save_and_reopen).
-- Seen in play: a spell picked up while "Favorites only" left it off the pages, a save and
-- quit, and the run came back without the spellbook's spells and without the game's own
-- values and flags that are later in the file. The log's line for that spell quoted the box's name.
-- Three guards against it: the stand-in fails any test in which the mod hands the game such a
-- value to save (checked here to work); the mod writes run values in one place only,
-- SB.set_run_value, which takes those characters out; and the case seen in play.
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")

-- the stand-in refuses such a value, in every test
for _, bad in ipairs({ 'a "name"', "a < b", "a > b", "a & b" }) do
  check(not pcall(GlobalsSetValue, "x", bad), "the stand-in refuses the run's value " .. bad)
  check(not pcall(EntityAddComponent2, PLAYER, "VariableStorageComponent", { name = bad }), "and a component made with it")
end
check(pcall(GlobalsSetValue, "x", "it's 1 (one), -1: fine; $biome_x") and globals["x"] ~= nil, "and takes one without them")
globals["x"] = nil

-- the mod's files write run values in one place only (and in the script appended to the game's
-- refresher, which runs in another Lua and writes two numbers)
local function text_of(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function count(s, word) local n = 0; for _ in string.gmatch(s, word) do n = n + 1 end; return n end
local init = text_of("init.lua")
local files = { "init.lua", "settings.lua" }
for name in string.gmatch(string.match(init, "ipairs%(%{(.-)%}%) do"):gsub("%-%-[^\n]*", ""), '"([%w_/]+)"') do files[#files + 1] = "files/" .. name .. ".lua" end
check(#files > 15, "the mod's files are found: " .. #files)
for _, path in ipairs(files) do
  local n = count(text_of(path), "GlobalsSetValue")
  check(n == (path == "files/kit/base.lua" and 1 or 0), path .. " writes run values only through SB.set_run_value")
end
local appended = text_of("files/appends/spell_refresh.lua")
check(count(appended, "GlobalsSetValue") == 1 and string.find(appended, 'tostring( GameGetFrameNum() ) .. "_" .. tostring( entity_item )', 1, true),
  "the appended refresher script writes one value, of two numbers")

globals["spellbank2_stacks"] = "BOMB#3=4;DAMAGE#-1=1"
globals["visited_biomes_count"] = "115"   -- one of the game's own values, after the mod's in the file
step(3)

local function unsafe()
  for k, v in pairs(globals) do
    if string.find(v, '["<>&]') then return k .. ": " .. string.match(v, '[^\n]*["<>&][^\n]*') end
  end
  return nil
end

-- a spell picked up while the filter box's text leaves it out: stored on no page
settings["spellbook.filter_text"] = "bomb"; step(3)
world_pickup("DAMAGE", -1); step(4)
check(group("DAMAGE", -1).count == 2 and not SB.layout().page_of[group("DAMAGE", -1).kind], "Damage picked up with \"bomb\" in the filter box: stored, on no page")
check(string.find(globals["spellbank2_debug_log"], "on no page", 1, true), "and the log says so")
check(not unsafe(), "no value the run saves has a double quote, <, > or & in it: " .. tostring(unsafe()))

-- anything logged is saved without them, a spell's name from another mod for one
SB.log('Divide by "X" <test> & more: picked up'); step()
check(not unsafe(), "nor after a log line that has them: " .. tostring(unsafe()))
check(string.find(globals["spellbank2_debug_log"], "Divide by 'X' (test) + more: picked up", 1, true), "they are written as ' ( ) and +")

-- saved, quit and opened again: the spells are there, and so is what comes after them in the file
save_and_reopen()
SB.groups, SB.selected, SB.log_lines = {}, nil, nil
SB.prepare(PLAYER); step(3)
check(group("BOMB", 3) and group("BOMB", 3).count == 4 and group("DAMAGE", -1) and group("DAMAGE", -1).count == 2,
  "after a save and quit the spellbook's spells are still there")
check(globals["visited_biomes_count"] == "115", "and the game's values after the spellbook's")
check(string.find(globals["spellbank2_debug_log"], "on no page", 1, true), "and the log carries on from the session before")
print("\nall checks passed")

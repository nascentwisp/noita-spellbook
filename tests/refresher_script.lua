-- files/appends/spell_refresh.lua is appended (by init.lua) to the game's spell refresher script,
-- which runs in a Lua state of its own. The game's script has an item_pickup function; the
-- appended file wraps it: the game's own still runs, and when it was the player who picked the
-- refresher up, a global value tells the spellbook, which refills its limited groups on its
-- next frame. Here the file itself is loaded and its function called, as the game would.
dofile("tests/support/stubs.lua")
local appended = {}
function ModLuaFileAppend(to, file) appended[#appended + 1] = { to, file } end
add_tag(PLAYER, "player_unit")
dofile(MOD_ROOT .. "init.lua")
dofile("tests/support/helpers.lua")
check(#appended == 1 and appended[1][1] == "data/scripts/items/spell_refresh.lua"
  and appended[1][2] == "mods/spellbook/files/appends/spell_refresh.lua", "init.lua appends the file to the game's refresher script")
local FILE = appended[1][2]:gsub("^mods/spellbook/", "")
check(io.open(FILE) ~= nil, "and the file is there: " .. FILE)

-- the game's script, as far as it matters here: its own item_pickup
local games = {}
function item_pickup(item, who, name) games[#games + 1] = { item, who, name } end
dofile(FILE)

step()
SB.add("BOMB", 1, 2); SB.add("BOMB", 3, 1); SB.add("LIGHT_BULLET", -1, 1); SB.save()
local refresher, other = new_entity("refresher"), new_entity("another creature")

-- picked up by something that isn't the player
item_pickup(refresher, other, "refresher"); step(2)
check(#games == 1 and games[1][1] == refresher and games[1][2] == other and games[1][3] == "refresher",
  "the game's own function still runs, with what it was given")
check(globals["spellbank_refresh_request"] == nil and group("BOMB", 1).count == 2, "not the player: nothing for the spellbook")

-- picked up by the player
item_pickup(refresher, PLAYER, "refresher")
check(#games == 2 and globals["spellbank_refresh_request"] == frame_num .. "_" .. refresher,
  "the player: the game's own runs, and the request is the frame and the refresher: " .. tostring(globals["spellbank_refresh_request"]))
step()
check(not group("BOMB", 1) and group("BOMB", 3).count == 3 and group("LIGHT_BULLET", -1).count == 1,
  "on the spellbook's next frame every limited group is refilled; unlimited stays as it is")
step(3)
check(group("BOMB", 3).count == 3, "once")

-- a second refresher, later: another request, done too
SB.add("BOMB", 2, 1); SB.save()
local second = new_entity("refresher")
item_pickup(second, PLAYER, "refresher"); step()
check(not group("BOMB", 2) and group("BOMB", 3).count == 4, "a second refresher refills again")

-- a game script with no item_pickup of its own: the appended one still works
item_pickup = nil
dofile(FILE)
SB.add("BOMB", 1, 1); SB.save()
item_pickup(new_entity("refresher"), PLAYER, "refresher"); step()
check(not group("BOMB", 1) and group("BOMB", 3).count == 5, "with no function of the game's to wrap: the same")
print("\nall checks passed")

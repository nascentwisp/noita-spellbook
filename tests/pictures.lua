-- The mod's own pictures are in files/gfx/. The stand-in for the game's API doesn't open
-- pictures, so a wrong path would only show in the game, as a picture missing. This reads the
-- mod's Lua files (the ones init.lua loads, with init.lua and settings.lua) and checks that
-- every picture of the mod's that they name is in that folder, and that the file is there.
-- The panel kit's files (files/kit/) don't know the mod's name: they name a picture as the
-- mod's pictures folder (GFX, or H.kit.gfx) and the file's name.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok  " .. msg) end
local function read(path)
  local f = assert(io.open(path, "rb"), path .. " can't be read")
  local text = f:read("*a"); f:close()
  return text
end

local sources = { "init.lua", "settings.lua", "files/appends/spell_refresh.lua" }
for list in read("init.lua"):gmatch("ipairs%(%{(.-)%}%)") do
  for name in list:gmatch('"([%w_/]+)"') do sources[#sources + 1] = "files/" .. name .. ".lua" end
end
check(#sources > 15, "the files init.lua loads are found: " .. #sources .. " files with init.lua, settings.lua and the appended script")

local PREFIX, FOLDER = "mods/spellbook/", "files/gfx/"
local seen, count, from_kit = {}, 0, 0
for _, source in ipairs(sources) do
  local text, named = read(source), {}
  for path in text:gmatch('"(' .. PREFIX:gsub("%p", "%%%0") .. '[^"]-%.png)"') do named[#named + 1] = path end
  if source:match("^files/kit/") then
    local names_mods = text:find("mods/", 1, true) ~= nil
    check(#named == 0 and names_mods == (source == "files/kit/base.lua"),
      source .. (names_mods and " makes the pictures folder from the mod's name" or " names no mod's folder"))
    for _, pattern in ipairs({ 'GFX %.%. "([^"]-%.png)"', 'H%.kit%.gfx %.%. "([^"]-%.png)"' }) do
      for name in text:gmatch(pattern) do named[#named + 1] = PREFIX .. FOLDER .. name; from_kit = from_kit + 1 end
    end
  end
  for _, path in ipairs(named) do
    if not seen[path] then
      seen[path] = true; count = count + 1
      local file = path:sub(#PREFIX + 1)
      check(file:sub(1, #FOLDER) == FOLDER, source .. " names " .. path .. ": in " .. FOLDER)
      local f = io.open(file, "rb")
      check(f ~= nil, "the file is there: " .. file)
      -- (a PNG file starts with these eight bytes)
      check(f:read(8) == "\137PNG\r\n\26\n", "and is a PNG")
      f:close()
    end
  end
end
check(count >= 7, "the code names the mod's pictures: " .. count)
check(from_kit >= 6, "the panel kit's among them: " .. from_kit)
-- (and the kit makes the folder's name as this test takes it to)
dofile("tests/support/stubs.lua")
dofile(MOD_ROOT .. "init.lua")
check(SB.kit.gfx == PREFIX .. FOLDER, "the kit's pictures folder is the mod's: " .. tostring(SB.kit.gfx))
print("\nall checks passed")

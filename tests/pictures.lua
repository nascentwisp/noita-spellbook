-- The mod's own pictures are in files/gfx/. The stand-in for the game's API doesn't open
-- pictures, so a wrong path would only show in the game, as a picture missing. This reads the
-- mod's Lua files (the ones init.lua loads, with init.lua and settings.lua) and checks that
-- every picture of the mod's that they name is in that folder, and that the file is there.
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
local seen, count = {}, 0
for _, source in ipairs(sources) do
  for path in read(source):gmatch('"(' .. PREFIX:gsub("%p", "%%%0") .. '[^"]-%.png)"') do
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
check(count >= 8, "the code names the mod's pictures: " .. count)
print("\nall checks passed")

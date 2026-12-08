-- Copies the settings menu's text from files/text.lua into settings.lua. Usage (from the mod
-- folder):
--   luajit dev/copy_text.lua           copies it, and says whether anything changed
--   luajit dev/copy_text.lua --check   only says whether the copy is up to date (exit 1 if not)
-- The mod's text is all in files/text.lua, but the settings menu can't load that file for a
-- Workshop subscriber (settings.lua stands on its own), so the menu's part is written in
-- settings.lua too: the lines between "-- [menu text: start]" and "-- [menu text: end]" are
-- the same in both files, and this is what makes them so. dev/restart_game.ps1 runs it before
-- the game starts; tests/text.lua fails while the copy is out of date.

local SOURCE, TARGET = "files/text.lua", "settings.lua"
local START, END = "-- [menu text: start]", "-- [menu text: end]"

local function read(path)
	local f = assert(io.open(path, "rb"))
	local s = f:read("*a")
	f:close()
	return s
end

-- A file's text in three parts: up to and with the start line, the lines between the two
-- marked lines, and from the end line on.
local function parts(text, path)
	local s1, s2 = text:find(START, 1, true)
	local e1 = s2 and text:find(END, s2, true)
	if not (s1 and e1) then error(path .. " doesn't have the two lines " .. START .. " and " .. END) end
	local body_from = text:find("\n", s2, true) + 1
	return text:sub(1, body_from - 1), text:sub(body_from, e1 - 1), text:sub(e1)
end

-- The menu's text as a file has it, with line ends as "\n".
local function menu_text(text, path)
	local _, body = parts(text, path)
	return (body:gsub("\r\n", "\n"))
end

-- settings.lua's text with the menu's part of files/text.lua in it (its own line ends kept).
local function copied(source, target)
	local before, _, after = parts(target, TARGET)
	local body = menu_text(source, SOURCE)
	if target:find("\r\n", 1, true) then body = body:gsub("\n", "\r\n") end
	return before .. body .. after
end

-- Run as a script, it copies or checks; loaded by the test, it only hands back how.
if arg and arg[0] and arg[0]:match("dev[/\\]copy_text%.lua$") then
	local source = io.open(SOURCE, "rb")
	if not source then
		print("Run this from the mod folder: luajit dev/copy_text.lua")
		os.exit(1)
	end
	source:close()
	local target = read(TARGET)
	local new = copied(read(SOURCE), target)
	if new == target then
		print(TARGET .. " already has the menu's text of " .. SOURCE)
	elseif arg[1] == "--check" then
		print(TARGET .. " doesn't have the menu's text of " .. SOURCE .. ": run luajit dev/copy_text.lua")
		os.exit(1)
	else
		local f = assert(io.open(TARGET, "wb"))
		f:write(new)
		f:close()
		print("the menu's text copied from " .. SOURCE .. " into " .. TARGET)
	end
end
return { menu_text = menu_text, copied = copied, read = read, SOURCE = SOURCE, TARGET = TARGET }

-- Makes dev/workshop_description.txt, the Workshop page's description in Steam's BBCode, from
-- WORKSHOP.md and the parts of README.md that the two pages share. Usage (from the mod folder):
--   luajit dev/workshop_description.lua
-- dev/release.ps1 runs this and uploads the file's text with the mod: the game's upload takes
-- the description from workshop.xml when it isn't empty there, so the script puts it in for the
-- upload. Git doesn't keep the file: it is made again at each release.
-- tests/workshop_text.lua checks all of this, and what the two files give as they are.
--
-- The two pages. README.md is GitHub's page and WORKSHOP.md the Workshop's, each written by
-- hand in Markdown, with what only it says. What both say is written once, in README.md,
-- between two lines that GitHub doesn't show:
--   <!-- shared: features -->
--   ...
--   <!-- /shared -->
-- and WORKSHOP.md has the line "<!-- shared: features -->" where that part goes. There can be
-- several parts, each with a name of its own. A part WORKSHOP.md names and the README doesn't
-- have is refused, and so is a part of the README that WORKSHOP.md leaves out.
--
-- What is changed on the way to BBCode: links and pictures inside the repository point at
-- GitHub; lines wrapped in the Markdown are joined, as Steam breaks a line at every line end;
-- "quoted" becomes 'quoted', as the text is uploaded inside double quotes (an attribute in
-- workshop.xml; the game's XML isn't known to have a way to write one inside), and for the
-- same reason the characters <, > and & are refused (so a comment left in WORKSHOP.md is too).
-- The Markdown this knows: "# " and "## " headings, paragraphs, "- " lists (an item's further
-- lines indented), a picture on a line of its own, and **bold**, `code` and [links](url)
-- inside text. Anything else comes out as it is written.

local REPO, BRANCH = "nascentwisp/noita-spellbook", "main"
local README, SOURCE, OUT = "README.md", "WORKSHOP.md", "dev/workshop_description.txt"

local function is_web(path) return path:match("^%a+://") ~= nil end
local function page_url(path)
	return is_web(path) and path or ("https://github.com/" .. REPO .. "/blob/" .. BRANCH .. "/" .. path)
end
local function picture_url(path)
	return is_web(path) and path or ("https://raw.githubusercontent.com/" .. REPO .. "/" .. BRANCH .. "/" .. path)
end

-- Bold, code and links inside a line of text. (Steam has nothing for code in a line: its text
-- is kept, without the backticks.)
local function inline(s)
	s = s:gsub("%[([^%]]+)%]%(([^%)]+)%)", function(text, to) return "[url=" .. page_url(to) .. "]" .. text .. "[/url]" end)
	s = s:gsub("%*%*(.-)%*%*", "[b]%1[/b]")
	s = s:gsub("`([^`]*)`", "%1")
	return s
end

-- A text's lines, whichever line ends it has.
local function lines_of(text)
	text = text:gsub("\r\n", "\n")
	if text:sub(-1) ~= "\n" then text = text .. "\n" end
	return text:gmatch("(.-)\n")
end

-- The README's shared parts, by name: the lines between "<!-- shared: name -->" and the next
-- "<!-- /shared -->".
local SHARED, SHARED_END = "^<!%-%- shared: (.-) %-%->%s*$", "^<!%-%- /shared %-%->%s*$"
local function shared_parts(readme)
	local parts, name, lines = {}, nil, nil
	for line in lines_of(readme) do
		local starts = line:match(SHARED)
		if starts then
			if name then error(README .. ": the shared part \"" .. name .. "\" has no end before \"" .. starts .. "\" starts") end
			if parts[starts] then error(README .. ": two shared parts are named \"" .. starts .. "\"") end
			name, lines = starts, {}
		elseif line:match(SHARED_END) then
			if not name then error(README .. ": a line <!-- /shared --> with no shared part before it") end
			parts[name], name = table.concat(lines, "\n"), nil
		elseif name then
			lines[#lines + 1] = line
		end
	end
	if name then error(README .. ": the shared part \"" .. name .. "\" has no end") end
	return parts
end

-- The Workshop's file (Markdown) with each line "<!-- shared: name -->" replaced by that part
-- of the README.
local function with_shared(source, readme)
	local parts, out, used = shared_parts(readme), {}, {}
	for line in lines_of(source) do
		local name = line:match(SHARED)
		if name then
			if not parts[name] then error(SOURCE .. " names the shared part \"" .. name .. "\", which " .. README .. " doesn't have") end
			out[#out + 1], used[name] = parts[name], true
		else
			out[#out + 1] = line
		end
	end
	local unused = {}
	for name in pairs(parts) do if not used[name] then unused[#unused + 1] = name end end
	table.sort(unused)
	if #unused > 0 then error(README .. "'s shared part \"" .. unused[1] .. "\" is not in " .. SOURCE) end
	return table.concat(out, "\n") .. "\n"
end

local function convert(markdown)
	local out, last = {}, nil          -- the blocks so far, and the kind of the last one
	local para, items = {}, nil
	-- Blocks are a blank line apart, but for the text under a heading and a picture under its
	-- paragraph, which follow directly.
	local function add(kind, text)
		if #out > 0 then
			out[#out + 1] = (last == "heading" or (kind == "picture" and last == "text")) and "\n" or "\n\n"
		end
		out[#out + 1], last = text, kind
	end
	local function finish()
		if #para > 0 then
			add("text", inline(table.concat(para, " ")))
			para = {}
		end
		if items then
			local lines = { "[list]" }
			for _, item in ipairs(items) do lines[#lines + 1] = "[*]" .. inline(item) end
			lines[#lines + 1] = "[/list]"
			add("list", table.concat(lines, "\n"))
			items = nil
		end
	end
	for line in lines_of(markdown) do
		local title = line:match("^# (.+)$")
		local section = line:match("^## (.+)$")
		local picture = line:match("^!%[.-%]%((.-)%)%s*$")
		local item = line:match("^%- (.+)$")
		local further = line:match("^%s%s+(%S.*)$")
		if title or section then
			finish()
			add("heading", title and ("[h1]" .. title .. "[/h1]") or ("[h2]" .. section .. "[/h2]"))
		elseif picture then
			finish()
			add("picture", "[img]" .. picture_url(picture) .. "[/img]")
		elseif item then
			if #para > 0 then finish() end
			items = items or {}
			items[#items + 1] = item
		elseif further and items then
			items[#items] = items[#items] .. " " .. further
		elseif line:match("^%s*$") then
			finish()
		else
			para[#para + 1] = line:match("^%s*(.-)%s*$")
		end
	end
	finish()
	local text = (table.concat(out) .. "\n"):gsub('"', "'")
	local bad = text:match("[<>&]")
	if bad then error("the Workshop text can't have the character " .. bad .. " in it: it is uploaded inside workshop.xml") end
	return text
end

local function read(path)
	local f = assert(io.open(path, "rb"))
	local s = f:read("*a")
	f:close()
	return s
end

-- The Workshop page's text, from the two files as they are.
local function text() return convert(with_shared(read(SOURCE), read(README))) end

-- Run as a script, it writes the file; loaded by the test, it only hands back how.
if arg and arg[0] and arg[0]:match("dev[/\\]workshop_description%.lua$") then
	local source = io.open(SOURCE, "rb")
	if not source then
		print("Run this from the mod folder: luajit dev/workshop_description.lua")
		os.exit(1)
	end
	source:close()
	local f = assert(io.open(OUT, "wb"))
	f:write(text())
	f:close()
	print(OUT .. " written from " .. SOURCE .. " and " .. README)
end
return { convert = convert, with_shared = with_shared, text = text, read = read, README = README, SOURCE = SOURCE, OUT = OUT }

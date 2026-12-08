-- Makes dev/workshop_description.txt, the Workshop page's description in Steam's BBCode, from
-- README.md, so the two can't drift apart. Usage (from the mod folder):
--   luajit dev/workshop_description.lua
-- dev/release.ps1 runs this and uploads the file's text with the mod: the game's upload takes
-- the description from workshop.xml when it isn't empty there, so the script puts it in for the
-- upload. Git doesn't keep the file: it is made again at each release.
-- tests/workshop_text.lua checks what this makes of Markdown, and of the README as it is.
--
-- What is left out of the Workshop page: the title (the page has its own), the preview picture
-- (Steam shows it beside the description), and the sections in SKIP: Install (the reader is
-- already on the Workshop), the AI disclosure (left out on purpose) and the License.
-- What is changed: links and pictures inside the repository point at GitHub; lines wrapped in
-- the README are joined, as Steam breaks a line at every line end; "quoted" becomes 'quoted',
-- as the text is uploaded inside double quotes (an attribute in workshop.xml; the game's XML
-- isn't known to have a way to write one inside), and for the same reason the characters <, >
-- and & are refused.
-- The README's Markdown this knows: "# " and "## " headings, paragraphs, "- " lists (an item's
-- further lines indented), a picture on a line of its own, and **bold**, `code` and [links](url)
-- inside text. Anything else comes out as it is written.

local REPO, BRANCH = "nascentwisp/noita-spellbook", "main"
local SKIP = { ["Install"] = true, ["AI disclosure"] = true, ["License"] = true }
local SKIP_PICTURES = { ["workshop_preview_image.png"] = true }
local README, OUT = "README.md", "dev/workshop_description.txt"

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

local function convert(markdown)
	local out, last = {}, nil          -- the blocks so far, and the kind of the last one
	local para, items, skipping = {}, nil, false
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
	for line in (markdown .. "\n"):gmatch("(.-)\r?\n") do
		local section = line:match("^## (.+)$")
		local picture = line:match("^!%[.-%]%((.-)%)%s*$")
		local item = line:match("^%- (.+)$")
		local further = line:match("^%s%s+(%S.*)$")
		if line:match("^# ") then
			finish()
		elseif section then
			finish()
			skipping = SKIP[section] == true
			if not skipping then add("heading", "[h2]" .. section .. "[/h2]") end
		elseif skipping then
			-- (a section the Workshop page leaves out)
		elseif picture then
			finish()
			if not SKIP_PICTURES[picture] then add("picture", "[img]" .. picture_url(picture) .. "[/img]") end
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

-- Run as a script, it writes the file; loaded by the test, it only hands back how.
if arg and arg[0] and arg[0]:match("dev[/\\]workshop_description%.lua$") then
	local readme = io.open(README, "rb")
	if not readme then
		print("Run this from the mod folder: luajit dev/workshop_description.lua")
		os.exit(1)
	end
	readme:close()
	local f = assert(io.open(OUT, "wb"))
	f:write(convert(read(README)))
	f:close()
	print(OUT .. " written from " .. README)
end
return { convert = convert, read = read, README = README, OUT = OUT }

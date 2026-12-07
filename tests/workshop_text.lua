-- dev/workshop_description.txt (the Workshop page's description, in Steam's BBCode) is made
-- from README.md by dev/workshop_description.lua. This checks how that turns Markdown into
-- BBCode, and that the file is what it makes from the README as it is now: after a change to
-- the README, run `luajit dev/workshop_description.lua`; dev/release.ps1 uploads the text with
-- the mod, inside workshop.xml, so it must not have a double quote, <, > or & in it.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok  " .. msg) end
local M = dofile("dev/workshop_description.lua")

local made = M.convert(table.concat({
  "# The title",
  "",
  "**A tagline.**",
  "",
  "![The preview](workshop_preview_image.png)",
  "",
  "A paragraph wrapped",
  "over two lines, with `code` in it.",
  "",
  "## How it works",
  "",
  "**Pages.** Some text",
  "on two lines.",
  "",
  "![A picture](docs/media/contents.gif)",
  "",
  "**Search.** More text, with \"a name\" in it.",
  "",
  "## Install",
  "",
  "- **By hand:** left out.",
  "",
  "## More",
  "",
  "- [docs/DETAILS.md](docs/DETAILS.md): the details,",
  "  on two lines.",
  "- A [font](https://example.org/a_b) by someone.",
  "",
  "## AI disclosure",
  "",
  "Left out too.",
  "",
  "## License",
  "",
  "[MIT](LICENSE)",
}, "\r\n"))
local want = table.concat({
  "[b]A tagline.[/b]",
  "",
  "A paragraph wrapped over two lines, with code in it.",
  "",
  "[h2]How it works[/h2]",
  "[b]Pages.[/b] Some text on two lines.",
  "[img]https://raw.githubusercontent.com/nascentwisp/noita-spellbook/main/docs/media/contents.gif[/img]",
  "",
  "[b]Search.[/b] More text, with 'a name' in it.",
  "",
  "[h2]More[/h2]",
  "[list]",
  "[*][url=https://github.com/nascentwisp/noita-spellbook/blob/main/docs/DETAILS.md]docs/DETAILS.md[/url]: the details, on two lines.",
  "[*]A [url=https://example.org/a_b]font[/url] by someone.",
  "[/list]",
  "",
}, "\n")
check(made == want, "Markdown to BBCode: the title, the preview picture and the Install, AI disclosure and License sections left out;"
  .. " wrapped lines joined; bold, links, pictures and lists turned; double quotes made single; links and pictures in the repository pointed at GitHub:\n" .. made)

-- the file, and the README it is made from (line ends as git checks them out don't count)
local function unix(s) return (s:gsub("\r\n", "\n")) end
local now = unix(M.convert(M.read(M.README)))
check(unix(M.read(M.OUT)) == now, M.OUT .. " is what dev/workshop_description.lua makes from " .. M.README
  .. " (if not: run `luajit dev/workshop_description.lua`)")
check(not now:find('["<>&]'), "it has no double quote, <, > or &, so it can go inside workshop.xml for the upload")
check(not pcall(M.convert, "Less < more"), "text with one of those characters is refused")
check(not now:find("AI disclosure") and not now:find("%[h2%]Install") and not now:find("workshop_preview_image")
  and now:find("%[h2%]How it works%[/h2%]") and now:find("%[h2%]Credits%[/h2%]"), "the Workshop text has the README's sections, but for those left out")
check(not now:find("%*%*") and not now:find("`") and not now:find("%]%(") and not now:find("\n#"), "no Markdown is left in it")
check(#now < 8000, "it fits Steam's limit of 8000 characters: " .. #now)

-- mod.xml (the game's Mods menu) and workshop.xml (the Workshop upload) say the same about the
-- mod: its name and its short description. (For the upload dev/release.ps1 puts the Workshop
-- page's text in that description's place.)
local function attributes(path)
  local xml = M.read(path)
  return xml:match('%sname="([^"]*)"'), xml:match('%sdescription="([^"]*)"')
end
local mod_name, mod_text = attributes("mod.xml")
local shop_name, shop_text = attributes("workshop.xml")
check(mod_name and mod_name ~= "" and mod_name == shop_name, "mod.xml and workshop.xml have the same name: " .. tostring(shop_name))
check(mod_text and mod_text ~= "" and mod_text == shop_text, "and the same description: " .. tostring(shop_text))
print("\nall checks passed")

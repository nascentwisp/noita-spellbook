-- The Workshop page's description, in Steam's BBCode, is made by dev/workshop_description.lua
-- when the mod is released (dev/release.ps1), from WORKSHOP.md, with the parts it shares with
-- README.md put in: a part is written once, in the README, between the lines
-- "<!-- shared: name -->" and "<!-- /shared -->", and WORKSHOP.md has the first of those lines
-- where it goes. This checks the putting in, how Markdown is turned into BBCode, and what the
-- two files give as they are now: the text is uploaded with the mod, inside workshop.xml, so
-- it must not have a double quote, <, > or & in it.
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok  " .. msg) end
local M = dofile("dev/workshop_description.lua")
local function lines(t) return table.concat(t, "\r\n") end

-- The shared parts ------------------------------------------------------------------------------
local readme = lines({
  "# The title",
  "",
  "Only on GitHub.",
  "",
  "<!-- shared: features -->",
  "**Pages.** Some text",
  "on two lines.",
  "",
  "![A picture](docs/media/contents.gif)",
  "<!-- /shared -->",
  "",
  "## Install",
  "",
  "<!-- shared: credits -->",
  "A font by someone.",
  "<!-- /shared -->",
})
local source = lines({
  "Only on the Workshop.",
  "",
  "<!-- shared: features -->",
  "",
  "## Credits",
  "",
  "<!-- shared: credits -->",
})
local put = M.with_shared(source, readme)
check(put == table.concat({
  "Only on the Workshop.",
  "",
  "**Pages.** Some text",
  "on two lines.",
  "",
  "![A picture](docs/media/contents.gif)",
  "",
  "## Credits",
  "",
  "A font by someone.",
  "",
}, "\n"), "each shared part of the README is put where the Workshop's file names it, and nothing else of the README:\n" .. put)
local function refused(s, r, what)
  local ok, err = pcall(M.with_shared, s, r)
  return not ok and tostring(err):find(what, 1, true) ~= nil
end
check(refused("<!-- shared: other -->", readme, "other"), "a part the README doesn't have is refused, by name")
check(refused("<!-- shared: features -->", readme, "credits"), "so is a part of the README that the Workshop's file leaves out")
check(refused(source, "<!-- shared: features -->\r\ntext\r\n", "features"), "and a part with no end")
check(refused(source, readme .. "\r\n<!-- shared: credits -->\r\ntwice\r\n<!-- /shared -->", "credits"), "and a name used twice")
check(refused(source, "<!-- /shared -->\r\n" .. readme, "/shared"), "and an end with no start")

-- Markdown to BBCode ----------------------------------------------------------------------------
local made = M.convert(lines({
  "# A heading",
  "",
  "**A tagline.**",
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
  "### Search.",
  "",
  "More text, with \"a name\" in it.",
  "",
  "* A list written with stars.",
  "* Its second item,",
  "  on two lines.",
  "",
  "## More",
  "",
  "- [docs/DETAILS.md](docs/DETAILS.md): the details,",
  "  on two lines.",
  "- A [font](https://example.org/a_b) by someone.",
}))
local want = table.concat({
  "[h1]A heading[/h1]",
  "[b]A tagline.[/b]",
  "",
  "A paragraph wrapped over two lines, with code in it.",
  "",
  "[h2]How it works[/h2]",
  "[b]Pages.[/b] Some text on two lines.",
  "[img]https://raw.githubusercontent.com/nascentwisp/noita-spellbook/main/docs/media/contents.gif[/img]",
  "",
  "[h3]Search.[/h3]",
  "More text, with 'a name' in it.",
  "",
  "[list]",
  "[*]A list written with stars.",
  "[*]Its second item, on two lines.",
  "[/list]",
  "",
  "[h2]More[/h2]",
  "[list]",
  "[*][url=https://github.com/nascentwisp/noita-spellbook/blob/main/docs/DETAILS.md]docs/DETAILS.md[/url]: the details, on two lines.",
  "[*]A [url=https://example.org/a_b]font[/url] by someone.",
  "[/list]",
  "",
}, "\n")
check(made == want, "Markdown to BBCode: headings, wrapped lines joined; bold, links, pictures and lists turned; double quotes made single;"
  .. " links and pictures in the repository pointed at GitHub:\n" .. made)
check(not pcall(M.convert, "Less < more"), "text with <, > or & is refused")
check(not pcall(M.convert, "<!-- a note -->"), "so a comment left in the Workshop's file is refused, not uploaded")

-- The two files as they are now -----------------------------------------------------------------
local now = M.text()
check(not now:find('["<>&]'), "it has no double quote, <, > or &, so it can go inside workshop.xml for the upload")
check(not now:find("\r"), "its lines end as Steam's do, however git checked the files out")
check(not now:find("%[h2%]Install") and not now:find("workshop_preview_image"),
  "the Workshop text has no Install section and no preview picture (the page has its own)")
-- the AI disclosure is on both pages, in the same words (asked for)
local function disclosure(text) return (text:gsub("\r", "") .. "\n"):match("\n## AI disclosure\n\n(.-)\n\n") end
local said = disclosure(M.read(M.README))
check(said ~= nil and said ~= "" and disclosure(M.read(M.SOURCE)) == said,
  "WORKSHOP.md has the README's AI disclosure, word for word")
check(now:find("[h2]AI disclosure[/h2]\n" .. said, 1, true) ~= nil, "and the Workshop text has it under its heading")
check(not now:find("%*%*") and not now:find("`") and not now:find("%]%(") and not now:find("\n#") and not now:find("\n[%-%*] "), "no Markdown is left in it")
check(#now < 8000, "it fits Steam's limit of 8000 characters: " .. #now)
-- every picture of the README's shared parts is on the Workshop page
local pictures, missing = 0, nil
local in_part = false
for line in (M.read(M.README) .. "\n"):gmatch("(.-)\r?\n") do
  if line:find("^<!%-%- shared: ") then in_part = true elseif line:find("^<!%-%- /shared") then in_part = false end
  local picture = in_part and line:match("^!%[.-%]%((.-)%)")
  if picture then
    pictures = pictures + 1
    if not now:find(picture .. "[/img]", 1, true) then missing = picture end
  end
end
check(pictures > 0 and not missing, "the README's shared parts have pictures (" .. pictures .. "), and each is on the Workshop page" .. (missing and (": not " .. missing) or ""))
print("\nall checks passed")

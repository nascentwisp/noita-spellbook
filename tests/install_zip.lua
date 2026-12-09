-- Installing by hand: the README's Install section links to spellbook.zip of the newest
-- release on GitHub. dev/make_zip.ps1 makes that zip (the mod in a folder named "spellbook")
-- and dev/release.ps1 attaches it to the release it makes for each version. This checks that
-- the three name the same file, and that the zip leaves out what the Workshop upload leaves
-- out and none of what the game loads. (The zip itself is checked by the script that makes
-- it; the release on GitHub can only be tried by releasing.)
local function check(cond, msg) if not cond then error("FAIL: " .. msg, 2) end print("ok  " .. msg) end
local function read(path)
  local f = assert(io.open(path, "rb"))
  local s = f:read("*a")
  f:close()
  return s
end
local readme, release, make, shop = read("README.md"), read("dev/release.ps1"), read("dev/make_zip.ps1"), read("workshop.xml")

local LINK = "https://github.com/nascentwisp/noita-spellbook/releases/latest/download/spellbook.zip"
local install = readme:match("\n## Install\r?\n(.-)\n## ")
check(install and install:find(LINK, 1, true), "the README's Install section links to the newest release's spellbook.zip")
check(install:find("Open mod folder", 1, true) and install:find("`spellbook`", 1, true), "and says how to find the mods folder, and the folder's name")
check(make:find(LINK, 1, true), "dev/make_zip.ps1 names the same link")
check(make:find('"dev\\spellbook.zip"', 1, true) and make:find("--prefix=spellbook/", 1, true), "it makes dev/spellbook.zip, with everything in a folder named spellbook")
check(release:find('"dev\\spellbook.zip"', 1, true) and release:find('gh release create "v$version" $zip', 1, true),
  "dev/release.ps1 makes the release on GitHub with that zip")
local makes, uploads = release:find('(Join-Path $PSScriptRoot "make_zip.ps1")', 1, true), release:find('"-workshop_upload", "spellbook"', 1, true)
check(makes and uploads and makes < uploads, "and makes the zip before it uploads anything")
check(read(".gitignore"):find("\ndev/spellbook.zip", 1, true), "git ignores the zip")

-- what the zip leaves out
local left = {}
for name in make:match("%$leftOut = @%((.-)%)"):gmatch('"(.-)"') do left[name] = true end
for folder in shop:match('dont_upload_folders="(.-)"'):gmatch("[^|]+") do
  check(left[folder], "the zip leaves out the folder the Workshop upload leaves out: " .. folder)
end
for _, name in ipairs({ "files", "init.lua", "settings.lua", "mod.xml", "LICENSE" }) do
  check(not left[name], "and keeps " .. name)
end
print("\nall checks passed")

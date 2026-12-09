# Makes dev/spellbook.zip: the mod as someone installing it by hand needs it, in a folder named
# "spellbook" (the name the mod's files are asked for by), to be unzipped into Noita's mods
# folder. dev/release.ps1 attaches it to the version's release on GitHub, where the README's
# Install section links to the newest one:
#   https://github.com/nascentwisp/noita-spellbook/releases/latest/download/spellbook.zip
#
# It holds what git has at a commit (HEAD unless -Ref names another), so nothing uncommitted
# and nothing git ignores, without what the mod doesn't need to run: the folders the Workshop
# upload leaves out too (workshop.xml: tests, dev, docs), the Workshop's own files and
# .gitignore. Anything new in the repository is in the zip unless it is added to $leftOut.
# The script checks what it made and says what is in it. Git ignores the zip.
#
# Usage: powershell -ExecutionPolicy Bypass -File dev/make_zip.ps1 [-Ref v1.3.0]
param([string]$Ref = "HEAD")

$mod = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
Set-Location $mod
$leftOut = @("tests", "dev", "docs", ".gitignore", "WORKSHOP.md", "workshop.xml", "workshop_id.txt", "workshop_preview_image.png")
$zip = Join-Path $mod "dev\spellbook.zip"
if (Test-Path $zip) { Remove-Item $zip }
# (a zip that isn't right isn't left behind: git archive leaves an empty file when it fails)
function Fail($why) {
	if (Test-Path $zip) { Remove-Item $zip }
	Write-Output "No zip made: $why"
	exit 1
}
$paths = @(".") + ($leftOut | ForEach-Object { ":(exclude)$_" })
git archive --format=zip --prefix=spellbook/ -o $zip $Ref -- $paths
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $zip)) { Fail "git archive couldn't make it from $Ref" }

# What is in it: everything under spellbook/, the files the game loads, none of what is left out
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::OpenRead($zip)
try { $names = @($archive.Entries | Where-Object { -not $_.FullName.EndsWith("/") } | ForEach-Object { $_.FullName }) } finally { $archive.Dispose() }
$outside = @($names | Where-Object { -not $_.StartsWith("spellbook/") })
if ($outside.Count -gt 0) { Fail ("it has files outside the folder spellbook: " + ($outside -join ", ")) }
foreach ($needed in "init.lua", "settings.lua", "mod.xml", "files/version.lua", "LICENSE") {
	if ($names -notcontains "spellbook/$needed") { Fail "it has no spellbook/$needed" }
}
foreach ($out in $leftOut) {
	$found = @($names | Where-Object { $_ -eq "spellbook/$out" -or $_.StartsWith("spellbook/$out/") })
	if ($found.Count -gt 0) { Fail "it has $($found[0]), which is left out" }
}
$kb = [math]::Round((Get-Item $zip).Length / 1KB)
Write-Output "dev/spellbook.zip made from ${Ref}: $($names.Count) files in the folder spellbook, $kb KB"

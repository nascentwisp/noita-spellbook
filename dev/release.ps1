# Releases the version in files/version.lua to the Steam Workshop: checks first, then the upload
# (noita_dev.exe -workshop_upload, with the change note "<version>: <notes>"), then a git tag.
#
# Before it uploads anything it makes sure that: the version has a heading in docs/CHANGELOG.md;
# there is no tag for it yet (raise the version for every release); the notes are one line of
# plain ASCII (what the upload takes); everything is committed; the tests pass; the game isn't
# running. Files in the mod's folder that aren't part of the mod (CLAUDE.md) are moved into dev,
# a folder the upload leaves out (workshop.xml), while it runs, and put back after.
#
# The Workshop page's description goes up too. The game's upload takes it from workshop.xml
# when the description there isn't empty (tools_modding/READ_ME_FIRST.txt). In the repository
# workshop.xml has the short description mod.xml has (the Mods menu's text), which is not the
# page's: so while the upload runs the text of dev/workshop_description.txt (made from
# README.md) is put in its place, and the file is put back as it was after. Afterwards the
# page's description is read back from Steam and compared, and the script says whether it is
# the same (seen with 1.2.1: the same, line ends and all). -NoDescription leaves the page's
# description as it is: the upload then has an empty description.
# Don't upload by hand (noita_dev.exe -workshop_upload): the page would get the short text.
#
# Usage: powershell -ExecutionPolicy Bypass -File dev/release.ps1 -Notes "What changed"
#        (-CheckOnly: just the checks). Push the commit and the tag afterwards:
#        git push origin main v<version>
param([Parameter(Mandatory = $true)][string]$Notes, [switch]$CheckOnly, [switch]$NoDescription)

$mod = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$gameDir = (Resolve-Path (Join-Path $mod "..\..")).Path
Set-Location $mod
function Fail($why) { Write-Output "Not released: $why"; exit 1 }

$m = [regex]::Match((Get-Content "files/version.lua" -Raw), 'SPELLBOOK_VERSION\s*=\s*"(\d+\.\d+\.\d+)"')
if (-not $m.Success) { Fail "no version found in files/version.lua" }
$version = $m.Groups[1].Value
if (-not (Select-String -Path "docs/CHANGELOG.md" -Pattern ("^## " + [regex]::Escape($version) + "\s*$") -Quiet)) {
	Fail "docs/CHANGELOG.md has no heading for $version"
}
if ($Notes -notmatch '^[\x20-\x7E]+$' -or $Notes.Contains('"')) { Fail "the notes must be one line of plain ASCII, without double quotes" }
if (git tag --list "v$version") { Fail "there is already a tag v$version; raise the version in files/version.lua" }
if (git status --porcelain) { Fail "there are changes that aren't committed" }
# (the tests: tests/run_tests.sh, run with the sh that comes with Git when PowerShell doesn't know one)
if (-not (Get-Command luajit -ErrorAction SilentlyContinue)) { Fail "LuaJIT not found (it runs the tests)" }
$sh = (Get-Command sh -ErrorAction SilentlyContinue).Source
if (-not $sh) { $sh = Join-Path (Split-Path (Split-Path (Get-Command git).Source)) "bin\sh.exe" }
if (-not (Test-Path $sh)) { Fail "sh not found (it runs tests/run_tests.sh)" }
$failed = & $sh tests/run_tests.sh | Where-Object { $_ -notmatch '^pass' }
if ($LASTEXITCODE -ne 0) { Fail ("the tests fail:`n" + ($failed -join "`n")) }

$note = "${version}: $Notes"

# workshop.xml as it is uploaded: the page's description in place of the short one (or an empty
# one, with -NoDescription); line ends as "`n", no byte order mark
$xmlPath = Join-Path $mod "workshop.xml"
$xmlBytes = [IO.File]::ReadAllBytes($xmlPath)
$xml = [Text.Encoding]::UTF8.GetString($xmlBytes)
$short = [regex]::Matches($xml, '\sdescription="[^"]*"')
if ($short.Count -ne 1) { Fail "workshop.xml should have description=`"...`" once (the page's text is put there for the upload)" }
$description = ""
if (-not $NoDescription) {
	$description = ([IO.File]::ReadAllText((Join-Path $mod "dev\workshop_description.txt")) -replace "`r`n", "`n").Trim()
	if (-not $description) { Fail "dev/workshop_description.txt is empty (make it with: luajit dev/workshop_description.lua)" }
	if ($description -match '["<>&]') { Fail "dev/workshop_description.txt has a character that can't go inside workshop.xml (a double quote, <, > or &)" }
}
$from = $short[0].Index + 1   # (after the space before it)
$filled = $xml.Substring(0, $from) + 'description="' + $description + '"' + $xml.Substring($short[0].Index + $short[0].Length)
try { [void][xml]$filled } catch { Fail "workshop.xml with the description in it isn't well-formed XML: $($_.Exception.Message)" }
if ($CheckOnly) {
	Write-Output "Ready to release $version with the note: $note"
	if ($description) { Write-Output "The Workshop page's description would be uploaded too ($($description.Length) characters)." }
	else { Write-Output "The Workshop page's description would be left as it is." }
	exit 0
}
if (Get-Process noita, noita_dev -ErrorAction SilentlyContinue) { Fail "the game is running; close it first" }

$kept = @("CLAUDE.md") | Where-Object { Test-Path $_ }
foreach ($f in $kept) { Move-Item $f "dev/$f" }
try {
	[IO.File]::WriteAllText($xmlPath, $filled, (New-Object Text.UTF8Encoding $false))
	$p = Start-Process -FilePath (Join-Path $gameDir "noita_dev.exe") -WorkingDirectory $gameDir `
		-ArgumentList "-workshop_upload", "spellbook", "-workshop_upload_change_notes", ('"' + $note + '"') -PassThru
	$done = $p.WaitForExit(300000)
} finally {
	[IO.File]::WriteAllBytes($xmlPath, $xmlBytes)
	foreach ($f in $kept) { Move-Item "dev/$f" $f }
}
if (-not $done) { Fail "the upload was still running after 5 minutes" }
if ($p.ExitCode -ne 0) { Fail "the upload ended with exit code $($p.ExitCode)" }
git tag "v$version"
Write-Output "Uploaded $version ($note) and tagged v$version. Push with: git push origin main v$version"

# The page's description, read back from Steam (its public API; the page can be a little behind)
if ($description) {
	function Flat($s) { (($s -replace "\s+", " ")).Trim() }
	try {
		$id = (Get-Content (Join-Path $mod "workshop_id.txt") -Raw).Trim()
		$r = Invoke-RestMethod -Method Post -Uri "https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/" `
			-Body @{ itemcount = 1; "publishedfileids[0]" = $id } -TimeoutSec 30
		$live = ([string]$r.response.publishedfiledetails[0].description -replace "`r`n", "`n").Trim()
		if ($live -eq $description) {
			Write-Output "The Workshop page's description is now the text of dev/workshop_description.txt."
		} elseif ((Flat $live) -eq (Flat $description)) {
			Write-Output "The Workshop page's description has the right words but not the line ends: paste dev/workshop_description.txt into the page by hand, and release with -NoDescription until this is solved."
		} else {
			Write-Output "The Workshop page's description is not (or not yet) the text of dev/workshop_description.txt: look at the page, and paste the file in by hand if it is wrong."
		}
	} catch {
		Write-Output "The Workshop page's description couldn't be read back from Steam ($($_.Exception.Message)): look at the page."
	}
}

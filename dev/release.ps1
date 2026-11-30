# Releases the version in files/version.lua to the Steam Workshop: checks first, then the upload
# (noita_dev.exe -workshop_upload, with the change note "<version>: <notes>"), then a git tag.
#
# Before it uploads anything it makes sure that: the version has a heading in docs/CHANGELOG.md;
# there is no tag for it yet (raise the version for every release); the notes are one line of
# plain ASCII (what the upload takes); everything is committed; the tests pass; the game isn't
# running. Files in the mod's folder that aren't part of the mod (CLAUDE.md) are moved into dev,
# a folder the upload leaves out (workshop.xml), while it runs, and put back after.
#
# Usage: powershell -ExecutionPolicy Bypass -File dev/release.ps1 -Notes "What changed"
#        (-CheckOnly: just the checks). Push the commit and the tag afterwards:
#        git push origin main v<version>
param([Parameter(Mandatory = $true)][string]$Notes, [switch]$CheckOnly)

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
# (the tests, as tests/run.sh runs them: each file with LuaJIT)
$luajit = (Get-Command luajit -ErrorAction SilentlyContinue).Source
if (-not $luajit) { $luajit = "C:/msys64/ucrt64/bin/luajit.exe" }
if (-not (Test-Path $luajit)) { Fail "LuaJIT not found (it runs the tests)" }
foreach ($t in Get-ChildItem "tests/*.lua" -Exclude "stubs.lua", "helpers.lua", "game_sizes.lua") {
	& $luajit "tests/$($t.Name)" *> $null
	if ($LASTEXITCODE -ne 0) { Fail "tests/$($t.Name) fails (sh tests/run.sh shows why)" }
}

$note = "${version}: $Notes"
if ($CheckOnly) { Write-Output "Ready to release $version with the note: $note"; exit 0 }
if (Get-Process noita, noita_dev -ErrorAction SilentlyContinue) { Fail "the game is running; close it first" }

$kept = @("CLAUDE.md") | Where-Object { Test-Path $_ }
foreach ($f in $kept) { Move-Item $f "dev/$f" }
try {
	$p = Start-Process -FilePath (Join-Path $gameDir "noita_dev.exe") -WorkingDirectory $gameDir `
		-ArgumentList "-workshop_upload", "spellbook", "-workshop_upload_change_notes", ('"' + $note + '"') -PassThru
	$done = $p.WaitForExit(300000)
} finally {
	foreach ($f in $kept) { Move-Item "dev/$f" $f }
}
if (-not $done) { Fail "the upload was still running after 5 minutes" }
if ($p.ExitCode -ne 0) { Fail "the upload ended with exit code $($p.ExitCode)" }
git tag "v$version"
Write-Output "Uploaded $version ($note) and tagged v$version. Push with: git push origin main v$version"

# Restarts Noita so it loads the mod's latest files, the way "Restart with enabled mods active"
# in the game's Mods menu does: the game is started again with the options that button uses
# (seen in play: noita.exe -no_logo_splashes -gamemode 4294967295 -save_slot 0), which skip the
# logos and the main menu and continue the run in save00.
#
# A running game is asked to close (as clicking its window's X does) and the script waits for
# it to exit. Nothing is forced: if it hasn't closed within the wait, it is left running. The
# script says whether the run was saved as it closed (dev/close_game.ps1 does this).
# Before that, the settings menu's text is copied from files/text.lua into settings.lua
# (dev/copy_text.lua), so that a change of wording made there is in the menu too.
# Usage: powershell -ExecutionPolicy Bypass -File dev/restart_game.ps1 [-Dev]
#
# -Dev starts the game's dev build, noita_dev.exe, instead. It keeps its own save, key bindings
# and list of enabled mods (in the game's folder), so it starts as a fresh game; nothing Spellbook
# needs is only there. Either build is closed first.
param([int]$WaitSeconds = 30, [switch]$Dev)

$gameDir = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
$exe = Join-Path $gameDir $(if ($Dev) { "noita_dev.exe" } else { "noita.exe" })
. (Join-Path $PSScriptRoot "close_game.ps1")

if (Get-Command luajit -ErrorAction SilentlyContinue) {
	Push-Location (Join-Path $PSScriptRoot "..")
	try { & luajit dev/copy_text.lua } finally { Pop-Location }
} else {
	Write-Output "luajit not found: the settings menu's text was not copied from files/text.lua (dev/copy_text.lua)."
}

if (-not (Close-Noita $WaitSeconds)) { exit 1 }
# The game gets this script's environment, which may be older than the account's (a variable set
# with setx only reaches programs started afterwards). Take the account's current values of the
# variables the game cares about, such as SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS (0: the game doesn't
# minimise when another window is clicked).
foreach ($name in @("SDL_VIDEO_MINIMIZE_ON_FOCUS_LOSS")) {
	$value = [Environment]::GetEnvironmentVariable($name, "User")
	if ($value -ne $null) { Set-Item -Path "Env:$name" -Value $value }
}
Start-Process -FilePath $exe -WorkingDirectory $gameDir -ArgumentList "-no_logo_splashes", "-gamemode", "4294967295", "-save_slot", "0"
Write-Output "Noita started$(if ($Dev) { ' (the dev build)' }), continuing the run in save00."

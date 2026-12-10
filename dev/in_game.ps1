# Runs Lua in the running game, through the "Spellbook dev tools" mod (dev/spellbook_dev, set up
# with dev/setup_dev_tools.ps1 and enabled in the game), and prints what it returns.
#
# Usage: powershell -ExecutionPolicy Bypass -File dev/in_game.ps1 -File some_script.lua
# Put the Lua in a file. (-Code takes it on the command line, where quotes and backslashes
# don't survive.)
# The mod's helpers: player(), wands(), refresh(), always_cast(n, id), add_to_wand(n, id, slot),
# give(id, count), describe_wands(), spellbook(). The game must be running and not minimised to
# the point of not updating; the command is picked up within a few frames.
param([string]$Code, [string]$File, [int]$WaitSeconds = 10)

# (the dev tools' files: in the game's folder, beside mods, not in it. See dev/spellbook_dev/init.lua)
$io = Join-Path (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path "spellbook_dev_io"
if (-not (Test-Path $io)) { Write-Output "Not set up: run dev/setup_dev_tools.ps1 first."; exit 1 }
if ($File) { $Code = Get-Content $File -Raw }
if (-not $Code) { Write-Output "Give -File some_script.lua."; exit 1 }

$id = "cmd" + [DateTime]::Now.ToString("HHmmssfff")
$resultFile = Join-Path $io "result.txt"
# (no byte order mark: Lua would trip over it)
[IO.File]::WriteAllText((Join-Path $io "command.lua"), "-- $id`n$Code`n", (New-Object Text.UTF8Encoding $false))

$until = (Get-Date).AddSeconds($WaitSeconds)
while ((Get-Date) -lt $until) {
	if (Test-Path $resultFile) {
		$lines = @(Get-Content $resultFile)
		if ($lines.Count -gt 0 -and $lines[0] -eq $id) {
			$lines | Select-Object -Skip 1
			if ($lines.Count -gt 1 -and $lines[1] -eq "ok") { exit 0 } else { exit 1 }
		}
	}
	Start-Sleep -Milliseconds 100
}
Write-Output "No answer within $WaitSeconds seconds: is the game running, with 'Spellbook dev tools' enabled?"
exit 1

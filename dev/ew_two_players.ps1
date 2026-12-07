# Starts two copies of the Entangled Worlds proxy on this computer, so that two copies of the
# game can play together here: for trying Spellbook with Entangled Worlds (multiplayer) without
# a second player. Entangled Worlds' contributing.md describes this ("Running several instances
# locally"): each game talks to its own proxy, on its own port (NP_NOITA_ADDR), and the proxies
# find each other by IP address, with Steam off (NP_DISABLE_STEAM).
#
# Both games are noita.exe, so they share one save folder and one list of enabled mods (chosen
# over the dev build as the second game). The run in save00 is
# replaced by the multiplayer run, and both games write there at once, so before anything is
# started the whole save folder is copied to "<save folder>_backup_before_ew_test" (once: an
# existing copy is left as it is). To put it back: close the games, delete the save folder,
# rename the copy.
#
# The second proxy is a copy of the first in "<proxy folder>-player2", with its own settings
# file beside it (the proxy keeps its settings beside the exe when a proxy.ron is there).
#
# Usage: powershell -ExecutionPolicy Bypass -File dev/ew_two_players.ps1
#        [-ProxyDir <folder with noita_proxy.exe>] [-NoBackup] [-Player2Only]
# Without -ProxyDir it is the newest "noita_proxy-win-<version>" folder in Downloads.
# Then, in the proxy windows: host in the first, connect the second to 127.0.0.1, and start the
# game from each.
# Turn Discord's in-game overlay off first (or close Discord): with two games open its overlay
# window lies over the game in front and takes the mouse, which then moves the aim in the other
# game, while the keyboard goes to the one in front (seen 2026-12-04).
# -Player2Only starts only the second player's proxy, leaving what is running alone: for when
# its window was closed. (A proxy started by hand from the same folder is no use as the second
# player: it uses the first one's port for its game, and says so: "Error binding to
# 127.0.0.1:21251". Seen 2026-12-04.)
param(
	[string]$ProxyDir,
	[switch]$NoBackup,
	[switch]$Player2Only
)
. (Join-Path $PSScriptRoot "close_game.ps1")

if (-not $ProxyDir) {
	# the newest proxy in Downloads, by the version in its folder's name ("noita_proxy-win-1.6.8")
	$found = Get-ChildItem (Join-Path $env:USERPROFILE "Downloads") -Directory -Filter "noita_proxy-win-*" -ErrorAction SilentlyContinue |
		Where-Object { $_.Name -match '^noita_proxy-win-\d+(\.\d+)+$' } |
		Sort-Object { [version]($_.Name -replace '^noita_proxy-win-', '') } -Descending | Select-Object -First 1
	if (-not $found) { Write-Output "No noita_proxy-win-<version> folder in Downloads: give the proxy's folder with -ProxyDir."; exit 1 }
	$ProxyDir = $found.FullName
}

$exe = Join-Path $ProxyDir "noita_proxy.exe"
if (-not (Test-Path $exe)) { Write-Output "No noita_proxy.exe in $ProxyDir (give its folder with -ProxyDir)."; exit 1 }

$second = $ProxyDir.TrimEnd('\') + "-player2"
function Start-Player2 {
	$env:NP_DISABLE_STEAM = "1"
	$env:NP_SKIP_MOD_CHECK = "1"
	$env:NP_NOITA_ADDR = "127.0.0.1:21252"
	Start-Process -FilePath (Join-Path $second "noita_proxy.exe") -WorkingDirectory $second
	Remove-Item Env:NP_NOITA_ADDR, Env:NP_DISABLE_STEAM, Env:NP_SKIP_MOD_CHECK
}
if ($Player2Only) {
	if (-not (Test-Path (Join-Path $second "noita_proxy.exe"))) { Write-Output "No second proxy in $second yet; run without -Player2Only first."; exit 1 }
	Start-Player2
	Write-Output "The second player's proxy started from $second (its game on port 21252)."
	exit 0
}

# the game, if it is running: closed as its window's X does, which saves the run
if (-not (Close-Noita)) { Write-Output "Nothing started."; exit 1 }
# a proxy that is already open (with no game running it is at its menu): closed the same way, as
# both are started here with their settings
foreach ($p in @(Get-Process noita_proxy -ErrorAction SilentlyContinue)) {
	if (-not $p.CloseMainWindow() -or -not $p.WaitForExit(15000)) { Write-Output "A proxy is already running and didn't close; close it first. Nothing started."; exit 1 }
	Write-Output "The proxy that was open is closed."
}

$saves = Join-Path $env:USERPROFILE "AppData\LocalLow\Nolla_Games_Noita"
$backup = $saves + "_backup_before_ew_test"
if ($NoBackup) {
	Write-Output "No copy of the save folder made (-NoBackup)."
} elseif (Test-Path $backup) {
	Write-Output "The save folder's copy is already there, left as it is: $backup"
} else {
	Copy-Item -Path $saves -Destination $backup -Recurse
	Write-Output "The save folder copied to: $backup"
}

# the second player's proxy: a copy, with its own settings beside it
if (-not (Test-Path $second)) { New-Item -ItemType Directory -Path $second | Out-Null }
foreach ($f in "noita_proxy.exe", "steam_api64.dll") {
	$from = Join-Path $ProxyDir $f
	if ((Test-Path $from) -and -not (Test-Path (Join-Path $second $f))) { Copy-Item $from (Join-Path $second $f) }
}
$settings2 = Join-Path $second "proxy.ron"
if (-not (Test-Path $settings2)) {
	# (the first proxy's settings, so the second knows where the game is)
	$settings1 = Join-Path $env:APPDATA "quant\entangledworlds\config\proxy.ron"
	if (Test-Path $settings1) { Copy-Item $settings1 $settings2 } else { New-Item -ItemType File -Path $settings2 | Out-Null }
}

# Steam off in both (they connect by IP), and no reinstalling of the mod; the second proxy and
# its game on another port
$env:NP_DISABLE_STEAM = "1"
$env:NP_SKIP_MOD_CHECK = "1"
Start-Process -FilePath $exe -WorkingDirectory $ProxyDir
Remove-Item Env:NP_DISABLE_STEAM, Env:NP_SKIP_MOD_CHECK
Start-Player2
Write-Output "Two proxies started: player 1 from $ProxyDir, player 2 from $second (its game on port 21252)."
Write-Output "Host in the first, connect the second to 127.0.0.1, then start the game from each."

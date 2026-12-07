# Closing the game, for the scripts that need it closed (restart_game.ps1, use_copy.ps1,
# ew_two_players.ps1). Not run by itself: they load it with
#   . (Join-Path $PSScriptRoot "close_game.ps1")
# and call Close-Noita.
#
# Close-Noita asks every copy of the game that is running (noita.exe and noita_dev.exe; two
# after a two-player test) to close, as clicking its window's X does, which saves the run, and
# waits for each to exit. Nothing is forced: a game that doesn't close is left running. It says
# what happened, and whether the run was saved as the game closed: the save file's time changed.
# (The dev build keeps its save in the game's folder, so for it that time doesn't change.)
# It gives $true when no game is running any more, and $false when one was left running.
function Close-Noita([int]$WaitSeconds = 30) {
	$games = @(Get-Process noita, noita_dev -ErrorAction SilentlyContinue)
	if ($games.Count -eq 0) { return $true }
	$saveFile = Join-Path $env:USERPROFILE "AppData\LocalLow\Nolla_Games_Noita\save00\world_state.xml"
	$before = $null
	if (Test-Path $saveFile) { $before = (Get-Item $saveFile).LastWriteTime }
	foreach ($game in $games) {
		if (-not $game.CloseMainWindow()) {
			Write-Host "Couldn't ask Noita to close (no window found); left running."
			return $false
		}
	}
	foreach ($game in $games) {
		if (-not $game.WaitForExit($WaitSeconds * 1000)) {
			Write-Host "Noita didn't close within $WaitSeconds seconds; left running."
			return $false
		}
	}
	$after = $null
	if (Test-Path $saveFile) { $after = (Get-Item $saveFile).LastWriteTime }
	$what = "Noita closed"
	if ($games.Count -gt 1) { $what = "$($games.Count) copies of Noita closed" }
	if ($after -ne $before) { Write-Host "$what; the run was saved ($after)." }
	else { Write-Host "$what; the save file didn't change (last saved $before)." }
	Start-Sleep -Seconds 1
	return $true
}

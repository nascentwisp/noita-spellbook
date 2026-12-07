# Switches which copy of the mod the game runs: this folder (-Local) or the copy Steam downloads
# for a Workshop subscriber (-Workshop), so that what subscribers have can be tried here. Stay
# subscribed to the mod on the Workshop; nothing is moved or renamed.
#
# The two copies are in different places (this folder, and Steam's
# steamapps\workshop\content\881100\<workshop id>), and the game's list of mods
# (save00\mod_config.xml) tells them apart by the Workshop item's number: 0 for a mod in the mods
# folder. The script enables one "spellbook" entry and disables the other (adding the Workshop
# copy's entry if the game hasn't listed it yet), never both.
#
# The game is closed first, as its window's X does (which saves the run), because it writes the
# list itself; then it is started again with dev/restart_game.ps1. The list as it was before the
# first switch is kept beside it as mod_config.xml.before_use_copy.
#
# Usage: powershell -ExecutionPolicy Bypass -File dev/use_copy.ps1 [-Workshop | -Local] [-NoStart]
#        With neither: says which copy is enabled and each copy's version, and changes nothing.
param([switch]$Workshop, [switch]$Local, [switch]$NoStart)

$mod = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$steamapps = (Resolve-Path (Join-Path $mod "..\..\..\..")).Path
$id = (Get-Content (Join-Path $mod "workshop_id.txt") -Raw).Trim()
$copy = Join-Path $steamapps "workshop\content\881100\$id"
$config = Join-Path $env:USERPROFILE "AppData\LocalLow\Nolla_Games_Noita\save00\mod_config.xml"
$encoding = New-Object Text.UTF8Encoding $false

function VersionIn($folder) {
	$f = Join-Path $folder "files\version.lua"
	if (-not (Test-Path $f)) { return "not there" }
	$m = [regex]::Match((Get-Content $f -Raw), 'SPELLBOOK_VERSION\s*=\s*"([^"]+)"')
	if ($m.Success) { $m.Groups[1].Value } else { "?" }
}
# The "spellbook" entries of the list: the Workshop number of each -> whether it is enabled.
function Entries($text) {
	$found = @{}
	foreach ($m in [regex]::Matches($text, '<Mod enabled="(\d)" name="spellbook" [^>]*workshop_item_id="(\d+)"')) {
		$found[$m.Groups[2].Value] = ($m.Groups[1].Value -eq "1")
	}
	$found
}
function Describe($text) {
	$e = Entries $text
	$localOn = $e.ContainsKey("0") -and $e["0"]
	$workshopOn = $e.ContainsKey($id) -and $e[$id]
	"This folder's copy (version $(VersionIn $mod)): " + $(if ($localOn) { "enabled" } elseif ($e.ContainsKey("0")) { "disabled" } else { "not in the game's list" })
	"The Workshop copy (version $(VersionIn $copy)): " + $(if ($workshopOn) { "enabled" } elseif ($e.ContainsKey($id)) { "disabled" } else { "not in the game's list yet" })
}

if (-not (Test-Path $config)) { Write-Output "No list of mods found at $config."; exit 1 }
if ($Workshop -and $Local) { Write-Output "Give -Workshop or -Local, not both."; exit 1 }
if (-not $Workshop -and -not $Local) { Describe ([IO.File]::ReadAllText($config, $encoding)); exit 0 }
if ($Workshop -and -not (Test-Path (Join-Path $copy "init.lua"))) {
	Write-Output "The Workshop copy isn't at $copy. Subscribe to the mod on the Workshop and let Steam download it."
	exit 1
}

# the game, if it is running: closed as its window's X does, which saves the run
$game = Get-Process noita, noita_dev -ErrorAction SilentlyContinue | Select-Object -First 1
if ($game) {
	if (-not $game.CloseMainWindow() -or -not $game.WaitForExit(30000)) { Write-Output "Noita is running and didn't close; nothing changed."; exit 1 }
	Write-Output "Noita closed (the run was saved)."
	Start-Sleep -Seconds 1
}

$backup = $config + ".before_use_copy"
if (-not (Test-Path $backup)) { Copy-Item $config $backup }

$text = [IO.File]::ReadAllText($config, $encoding)
$entries = Entries $text
if (-not $entries.ContainsKey("0")) { Write-Output "The game's list has no entry for this folder's copy; nothing changed."; exit 1 }
if (-not $entries.ContainsKey($id)) {
	# the Workshop copy's entry, as the game writes one (its lines end "`r`r`n"), before this folder's
	$first = [regex]::Match($text, '[ \t]*<Mod enabled="\d" name="spellbook" [^>]*workshop_item_id="0"')
	$new = "  <Mod enabled=`"0`" name=`"spellbook`" settings_fold_open=`"0`" workshop_item_id=`"$id`" >`r`r`n  </Mod>`r`r`n"
	$text = $text.Insert($first.Index, $new)
}
$wantLocal = $(if ($Local) { "1" } else { "0" })
$wantWorkshop = $(if ($Workshop) { "1" } else { "0" })
$text = [regex]::Replace($text, '(<Mod enabled=")\d(" name="spellbook" [^>]*workshop_item_id="0")', "`${1}$wantLocal`${2}")
$text = [regex]::Replace($text, '(<Mod enabled=")\d(" name="spellbook" [^>]*workshop_item_id="' + $id + '")', "`${1}$wantWorkshop`${2}")
[IO.File]::WriteAllText($config, $text, $encoding)
Describe $text

if ($NoStart) { exit 0 }
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "restart_game.ps1")

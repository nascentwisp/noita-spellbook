# Sets up the "Spellbook dev tools" mod (dev/spellbook_dev): links it into the game's mods folder
# as mods/spellbook_dev (a folder junction, so the files stay here in the repository) and makes
# the folder where it writes Spellbook's log and reads commands: spellbook_dev_io in the game's
# folder, beside mods and not in it (the game restarts at New Game after a file in mods changes).
#
# Afterwards, in the game's Mods menu: allow unsafe mods, and enable "Spellbook dev tools".
# Usage: powershell -ExecutionPolicy Bypass -File dev/setup_dev_tools.ps1   (-Remove takes the link away)
param([switch]$Remove)

$source = Join-Path $PSScriptRoot "spellbook_dev"
$link = Join-Path (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path "spellbook_dev"

if ($Remove) {
	if (Test-Path $link) {
		# (removes the junction only, not the folder it points to)
		(Get-Item $link).Delete()
		Write-Output "Removed the link $link"
	} else { Write-Output "No link at $link" }
	exit 0
}

$io = Join-Path (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path "spellbook_dev_io"
New-Item -ItemType Directory -Force $io | Out-Null
if (Test-Path $link) {
	Write-Output "Already there: $link"
} else {
	New-Item -ItemType Junction -Path $link -Target $source | Out-Null
	Write-Output "Linked $link -> $source"
}
Write-Output "Now, in the game's Mods menu: allow unsafe mods and enable 'Spellbook dev tools'."

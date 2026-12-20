-- For recording: the camera stops moving with the mouse, so nothing drifts behind the
-- interface while a clip is made (a GIF's frame costs what changed since the one before).
--
--   powershell -ExecutionPolicy Bypass -File dev/in_game.ps1 -File dev/camera_still.lua
--   powershell -ExecutionPolicy Bypass -File dev/in_game.ps1 -File dev/camera_follow.lua   (back)
--
-- It switches off the player's move_camera_with_aim (PlatformShooterPlayerComponent): the
-- camera is then where the player is, the inventory or the Potion Cellar open or not, and
-- still follows a player who walks. The game saves it with the run, so it lasts until
-- dev/camera_follow.lua is run, and a new run begins without it. Potion Cellar leaves a
-- switch alone that is off already as it opens; run this with the cellar closed, since one
-- it switched off itself it switches on again as it closes.
local p = player()
if not p then return "no player" end
local c = EntityGetFirstComponentIncludingDisabled(p, "PlatformShooterPlayerComponent")
if not c then return "the player has no PlatformShooterPlayerComponent" end
if GlobalsGetValue("potion_cellar_camera_held", "") == "1" then return "close the Potion Cellar first, then run this again" end
ComponentSetValue2(c, "move_camera_with_aim", false)
return "the camera no longer moves with the mouse, in this run, until dev/camera_follow.lua is run"

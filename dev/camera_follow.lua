-- After recording: the camera moves with the mouse again (see dev/camera_still.lua).
--
--   powershell -ExecutionPolicy Bypass -File dev/in_game.ps1 -File dev/camera_follow.lua
local p = player()
if not p then return "no player" end
local c = EntityGetFirstComponentIncludingDisabled(p, "PlatformShooterPlayerComponent")
if not c then return "the player has no PlatformShooterPlayerComponent" end
ComponentSetValue2(c, "move_camera_with_aim", true)
return "the camera moves with the mouse again"

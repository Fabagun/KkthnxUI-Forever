-- Cursor trail (Misc/CursorTrail.lua): Hide While Turning hides it only while
-- the mouse drags the camera, never for keyboard turning, and a missed stop
-- event cannot leave it hidden.

local env = sandbox.env
local down = {}
env.IsMouseButtonDown = function(button)
	return down[button] == true
end
env.UnitAffectingCombat = function()
	return false
end

local K, C = sandbox:loadCore()
sandbox:setupConfig({})
C.Misc.CursorTrail = true
C.Misc.CursorTrailHideTurning = true
sandbox:load("Modules/Misc/CursorTrail.lua")
local Trail = sandbox:module("CursorTrail")
Trail:OnEnable()

check(Trail.Suppressed() == false, "the trail shows by default")

down.RightButton = true
Trail:PLAYER_STARTED_TURNING()
check(Trail.Suppressed() == true, "turning with the right mouse button hides it")
Trail:PLAYER_STOPPED_TURNING()
down.RightButton = nil
check(Trail.Suppressed() == false, "it comes back when the turn stops")

Trail:PLAYER_STARTED_TURNING()
check(Trail.Suppressed() == false, "turning with the keyboard leaves it shown")
Trail:PLAYER_STOPPED_TURNING()

down.LeftButton = true
Trail:PLAYER_STARTED_LOOKING()
check(Trail.Suppressed() == true, "dragging the camera hides it")
-- The button comes up outside the game window, so no stop event arrives.
down.LeftButton = nil
check(Trail.Suppressed() == false, "a missed stop event does not keep it hidden")
down.LeftButton = true
check(Trail.Suppressed() == false, "and the next plain click does not hide it again")
down.LeftButton = nil

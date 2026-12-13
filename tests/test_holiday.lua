-- December decorations on the options window: on every December, gone from
-- January 1st.

local env = sandbox.env
local month = 12
env.date = function(fmt)
	if fmt == "*t" then
		return { year = 2026, month = month, day = 1 }
	end
	return ""
end

local K = sandbox:loadCore()
sandbox:setupConfig({})
K.GUI = K.GUI or {} -- Widgets.lua makes it in game
sandbox:load("Config/GUI/Holiday.lua")
local GUI = K.GUI

month = 12
check(GUI.IsHolidaySeason() == true, "December shows the decorations")
month = 1
check(GUI.IsHolidaySeason() == false, "January 1st takes them away")
month = 11
check(GUI.IsHolidaySeason() == false, "November has none")

-- Out of season nothing is built and the window keeps its normal clamp.
local clamp
local window = { GetFrameLevel = function() return 5 end, SetClampRectInsets = function(_, ...) clamp = { ... } end }
GUI.AddHolidayDecor(window)
check(clamp == nil, "out of season the window is left alone")

-- The core loads headless and builds C from the defaults.
local K, C = sandbox:loadCore()

check(type(K) == "table", "engine table exists")
check(type(K.NewModule) == "function", "module framework is there")

sandbox:setupConfig({})
check(type(C.General) == "table", "C.General built from Defaults")
check(C.Misc and C.Misc.AFKScreen == true, "a known default (Misc.AFKScreen) is true")

local mod = K:NewModule("TestProbe")
check(K:GetModule("TestProbe") == mod, "K:GetModule returns the module made by K:NewModule")

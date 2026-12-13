-- Auto quest rules (Automation/Quest.lua): what gets accepted and handed in,
-- the pause for a whole NPC visit, and quests left to the player.

local env = sandbox.env
local shift = false
local inLog = { [100] = 1, [101] = 2 }
local repeatable = {}
env.IsShiftKeyDown = function() return shift end
local npc = "Creature-0-0-0-0-100-0"
env.UnitGUID = function(unit) if unit == "npc" then return npc end end
env.IsControlKeyDown = function() return false end
env.IsAltKeyDown = function() return false end
env.QuestIsDaily = nil -- not on this client
env.QuestIsWeekly = nil
env.C_QuestLog = {
	IsRepeatableQuest = function(id) return repeatable[id] or false end,
	GetLogIndexForQuestID = function(id) return inLog[id] end,
	IsOnQuest = function(id) return inLog[id] ~= nil end,
	IsWorldQuest = function() return false end,
	IsQuestTrivial = function() return false end,
	GetNumQuestLogEntries = function() return 5, 5 end,
	GetMaxNumQuestsCanAccept = function() return 25 end,
}

for _, name in ipairs({ "ERR_INV_FULL", "ERR_BAG_FULL", "ERR_ITEM_MAX_COUNT", "ERR_QUEST_FAILED_BAG_FULL_S", "ERR_QUEST_FAILED_MAX_COUNT_S", "ERR_QUEST_FAILED_NOT_ENOUGH_MONEY", "ERR_QUEST_FAILED_MISSING_ITEMS", "ERR_QUEST_LOG_FULL", "ERR_QUEST_FAILED_S", "ERR_QUEST_FAILED_LOW_LEVEL", "ERR_QUEST_FAILED_TOO_MANY_DAILY_QUESTS_I" }) do
	env[name] = name .. " %s"
end

local K, C = sandbox:loadCore()
sandbox:setupConfig({})
sandbox:load("Modules/Automation/Core.lua")
sandbox:load("Modules/Automation/Quest.lua")
local Auto = sandbox:module("Automation")
C.AutoQuest.Accept, C.AutoQuest.TurnIn, C.AutoQuest.Repeatable = true, true, false
C.AutoQuest.PauseKey = "SHIFT"

check(Auto:IsRepeatable(300) == false, "no QuestIsDaily on the client does not break the repeatable test")
check(Auto:ShouldAccept(300) == true, "a plain quest is accepted")
repeatable[301] = true
check(Auto:ShouldAccept(301) == false, "a repeatable quest is not, with Repeatable off")
check(Auto:ShouldTurnIn(100) == true, "a quest in your log is handed in")
check(Auto:ShouldTurnIn(999) == false, "a turn-in never in your log (a cloth donation) waits for Repeatable")
C.AutoQuest.Repeatable = true
check(Auto:ShouldTurnIn(999) == true, "and goes in with Repeatable on")
C.AutoQuest.Repeatable = false

Auto:LeaveToPlayer(101)
check(Auto:ShouldTurnIn(101) == false, "a quest left to you is not picked again")
Auto:ForgetQuest(101)
check(Auto:ShouldTurnIn(101) == true, "until it is handed in or accepted")

shift = true
check(Auto:CanAutomate(true) == false, "holding the key at the NPC pauses")
shift = false
check(Auto:CanAutomate(true) == false, "letting go mid-visit stays paused")
check(Auto:IsPaused() == true, "for the whole visit")

-- A pause belongs to the NPC it began at.
npc = "Creature-0-0-0-0-100-0"
shift = true
check(Auto:CanAutomate(true) == false, "paused at the first NPC")
shift = false
check(Auto:CanAutomate(true) == false, "still paused at the same NPC after letting go")
npc = "Creature-0-0-0-0-200-0"
check(Auto:CanAutomate(true) == true, "a different NPC opened without the key is not paused")

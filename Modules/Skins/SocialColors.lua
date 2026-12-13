--[[-----------------------------------------------------------------------------
	Addon: KkthnxUI
	File: Modules/Skins/SocialColors.lua
	Purpose:
		Class-colour player names and difficulty-colour levels across the social
		panels: the Friends list (WoW and Battle.net friends) and the /who results
		window. The guild roster lives in Communities on Forever, which colours
		names by class on its own.

		Colours come from KkthnxUI's own harmonised class palette (K.ClassColors),
		so a name in the Friends list reads the same shade as the same class on the
		unit frames and nameplates, rather than Blizzard's brighter defaults.

		Every hook target is existence-guarded so the module stays quiet on layouts
		where a frame or API is missing.
-----------------------------------------------------------------------------]]

local K, C = KkthnxUI[1], KkthnxUI[2]

local Module = K:NewModule("SocialColors")

local _G = _G
local setmetatable = setmetatable
local format = string.format

local RGBToHex = K.RGBToHex
local Colors = K.Colors

local GetAreaText = GetAreaText
local GetGuildInfo = GetGuildInfo
local UnitRace = UnitRace
local GetQuestDifficultyColor = GetQuestDifficultyColor
local C_FriendList = C_FriendList
local C_BattleNet = C_BattleNet

local WHITE = "|cffffffff"
-- Our success green, used to flag a friend or guildmate sharing your zone/guild.
local JADE = RGBToHex(Colors.jade[1], Colors.jade[2], Colors.jade[3])
local ONLINE_JADE = JADE .. "%s|r"

local function ShouldShow()
	return C.Skins and C.Skins.SocialColors
end

-- ---------------------------------------------------------------------------
-- Colour helpers
-- ---------------------------------------------------------------------------

-- A colour escape ("|cffRRGGBB") for a class token or localised class name.
local function ClassColorStr(class)
	return K.ClassColorHex(K.ClassFileFromName(class))
end

-- Class colour as an r, g, b triplet, for SetTextColor. Falls back to white.
local function ClassColorRGB(class)
	return K.ClassColorRGB(K.ClassFileFromName(class))
end

-- Difficulty colour escape for a level.
local function DiffColor(level)
	local color = GetQuestDifficultyColor(level)
	return RGBToHex(color.r, color.g, color.b)
end

-- Friends level line uses %d, swap to %s so a coloured level string fits.
local levelTemplate
local function GetLevelTemplate()
	if not levelTemplate then
		local raw = _G.FRIENDS_LEVEL_TEMPLATE or "Level %d %s"
		levelTemplate = raw:gsub("%%d", "%%s"):gsub("%$d", "%$s")
	end
	return levelTemplate
end

-- ---------------------------------------------------------------------------
-- Friends list (WoW + Battle.net)
-- ---------------------------------------------------------------------------
-- Run for each row right after Blizzard's FriendsFrame_UpdateFriendButton drew
-- it, through the scroll box's OnInitializedFrame callback. Every redraw of a
-- row passes through there (scrolling, a friend logging on, a zone change), so
-- no row is ever left in Blizzard's colours, and the row's own text is the only
-- thing rewritten.
local function ColorFriendButton(_, button)
	if not ShouldShow() or not (button and button.name) then
		return
	end
	local nameText, infoText
	local playerArea = GetAreaText()

	if button.buttonType == _G.FRIENDS_BUTTON_TYPE_WOW then
		local info = C_FriendList.GetFriendInfoByIndex(button.id)
		if info and info.connected and info.name then
			local level = info.level and info.level > 0 and (DiffColor(info.level) .. info.level .. "|r") or ""
			nameText = ClassColorStr(info.className) .. info.name .. "|r, " .. format(GetLevelTemplate(), level, info.className or "")
			if info.area and info.area == playerArea then
				infoText = format(ONLINE_JADE, info.area)
			end
		end
	elseif button.buttonType == _G.FRIENDS_BUTTON_TYPE_BNET then
		local accountInfo = C_BattleNet.GetFriendAccountInfo(button.id)
		local game = accountInfo and accountInfo.gameAccountInfo
		-- Only a friend in this same game, the ones Blizzard draws in its WoW
		-- colour. Someone on another WoW flavour keeps the game's grey label.
		local sameGame = game and game.isOnline and game.clientProgram == _G.BNET_CLIENT_WOW
			and (not _G.CanCooperateWithGameAccount or _G.CanCooperateWithGameAccount(accountInfo))
		if sameGame and game.characterName and game.characterName ~= "" then
			local account = _G.BNet_GetBNetAccountName and _G.BNet_GetBNetAccountName(accountInfo) or accountInfo.accountName
			if account then
				local wow = _G.FRIENDS_WOW_NAME_COLOR_CODE or WHITE
				nameText = account .. " " .. wow .. "(" .. ClassColorStr(game.className) .. game.characterName .. wow .. ")|r"
				if game.areaName and game.areaName == playerArea then
					infoText = format(ONLINE_JADE, game.areaName)
				end
			end
		end
	end

	if nameText then
		button.name:SetText(nameText)
		-- Blizzard placed the favourite star at the end of its own text.
		local star = button.Favorite
		if star and star:IsShown() then
			star:ClearAllPoints()
			star:SetPoint("TOPLEFT", button.name, "TOPLEFT", button.name:GetStringWidth(), 0)
		end
	end
	if infoText and button.info then
		button.info:SetText(infoText)
	end
end

-- ---------------------------------------------------------------------------
-- /who results
-- ---------------------------------------------------------------------------
-- Forever draws /who results in the group finder's Who tab (LFGWhoListFrame,
-- Blizzard_GroupFinder_VanillaStyle), not the retail WhoFrame, which this
-- client never creates. Each row is drawn by LFGWhoListButtonMixin:InitButton
-- from its elementData.info, and this runs right after it. Name and Class take
-- our class palette, Level its difficulty colour, and the Variable column (zone,
-- guild or race) turns green where it matches your own. Colours are set with
-- SetTextColor, not escapes, so a redraw never stacks codes.
-- The Variable column's own colour, kept per font string outside Blizzard's frames.
local variableColor = setmetatable({}, { __mode = "k" })

local function ColorWhoButton(_, button, elementData)
	if not ShouldShow() or not button then
		return
	end
	local info = elementData and elementData.info
	if not info and button.index then
		info = C_FriendList.GetWhoInfo(button.index)
	end
	if not info then
		return
	end
	local r, g, b = ClassColorRGB(info.filename)
	if button.Name then
		button.Name:SetTextColor(r, g, b)
	end
	if button.Class and info.filename then
		button.Class:SetTextColor(r, g, b)
	end
	if button.Level and info.level then
		local color = GetQuestDifficultyColor(info.level)
		button.Level:SetTextColor(color.r, color.g, color.b)
	end
	local variable = button.Variable
	if variable then
		local base = variableColor[variable]
		if not base then
			base = { variable:GetTextColor() }
			variableColor[variable] = base
		end
		local text = variable:GetText()
		if text and text ~= "" and (text == GetAreaText() or text == GetGuildInfo("player") or text == UnitRace("player")) then
			variable:SetTextColor(Colors.jade[1], Colors.jade[2], Colors.jade[3])
		else
			variable:SetTextColor(base[1], base[2], base[3])
		end
	end
end

-- For the headless tests.
Module.ColorFriendButton = ColorFriendButton
Module.ColorWhoButton = ColorWhoButton

-- ---------------------------------------------------------------------------
-- Hook installation
-- ---------------------------------------------------------------------------
-- Rows already on screen are painted once when the hook goes in. ForEachFrame
-- hands over (frame, elementData) without the owner the callback gets later.
local function OnEachRow(scrollBox, callback)
	if not (_G.ScrollUtil and _G.ScrollUtil.AddInitializedFrameCallback) then
		return
	end
	_G.ScrollUtil.AddInitializedFrameCallback(scrollBox, callback, Module)
	if scrollBox.ForEachFrame then
		scrollBox:ForEachFrame(function(frame, elementData)
			callback(nil, frame, elementData)
		end)
	end
end

local function HookFriends()
	local frame = _G.FriendsListFrame
	if frame and frame.ScrollBox then
		OnEachRow(frame.ScrollBox, ColorFriendButton)
	end
end

local whoHooked = false
local function HookWho()
	local frame = _G.LFGWhoListFrame
	if whoHooked or not (frame and frame.ScrollBox) then
		return
	end
	whoHooked = true
	OnEachRow(frame.ScrollBox, ColorWhoButton)
end

function Module:OnEnable()
	if not ShouldShow() or self.hooksInstalled then
		return
	end
	self.hooksInstalled = true

	HookFriends()
	-- The Who tab is load on demand.
	if _G.EventUtil and _G.EventUtil.ContinueOnAddOnLoaded then
		_G.EventUtil.ContinueOnAddOnLoaded("Blizzard_GroupFinder_VanillaStyle", HookWho)
	else
		HookWho()
	end
end

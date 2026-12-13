--[[-----------------------------------------------------------------------------
	Addon: KkthnxUI
	File: Config/GUI/Holiday.lua
	Purpose:
		December decorations for the options window: a string of lights along
		the top edge that twinkle, and a snowman sitting on the window on his
		snow ledge. Shown every December, gone from January 1st. The art comes
		from Tools/holiday-art.py.
-----------------------------------------------------------------------------]]

local K = KkthnxUI[1]

local GUI = K.GUI

local CreateColor = CreateColor
local CreateFrame = CreateFrame
local date = date
local ipairs = ipairs
local math = math
local pairs = pairs

local MEDIA = "Interface\\AddOns\\KkthnxUI\\Media\\Holiday\\"

-- The light strings are 1024 x 64 px strips drawn at their own size: the
-- main wire repeats across the window, and each bulb is drawn on its own
-- from the bulb strips so one that would cover the title or a button can be
-- left out. The wire's middle is row 12; raised 13, it lies on the window's
-- top border and the bulbs hang inside, under it. It stops just inside the
-- corners, its last few units fading out, so no wire pokes past the border.
local STRIP = 1024
local LIGHTS_HEIGHT = 64
local LIGHTS_RAISE = 13
local LIGHTS_INSET = 2
local WIRE_FADE = 6

-- Left and right column of each bulb's piece of the strip (the cut falls
-- where its loop rises back to the wire) and the middle of its glass. From
-- Tools/holiday-art.py.
local BULBS = {
	{ 0, 54, 25 }, { 54, 75, 66 }, { 75, 127, 105 }, { 127, 158, 145 },
	{ 158, 215, 185 }, { 215, 256, 230 }, { 256, 293, 280 }, { 293, 352, 321 },
	{ 352, 382, 361 }, { 382, 413, 400 }, { 413, 449, 440 }, { 449, 515, 485 },
	{ 515, 565, 536 }, { 565, 609, 577 }, { 609, 638, 616 }, { 638, 669, 656 },
	{ 669, 726, 696 }, { 726, 767, 741 }, { 767, 822, 792 }, { 822, 864, 832 },
	{ 864, 893, 872 }, { 893, 925, 911 }, { 925, 960, 951 }, { 960, 1024, 996 },
}
-- A bulb is left out when its glass, this far either side of its middle plus
-- the gap, would meet a frame the lights must keep clear of.
local GLASS_HALF = 8
local CLEAR_GAP = 6

-- The snowman art is 256 x 128 with the figure on the bottom edge. At 210
-- wide its icicles hang the bottom 5 units, so the ledge sits on the edge.
local SNOWMAN_WIDTH = 210
local SNOWMAN_HEIGHT = SNOWMAN_WIDTH * 128 / 256
local SNOWMAN_LEFT = 40
local SNOWMAN_DROP = 5
-- How far the art reaches above the window, for the clamp to screen.
local DECOR_TOP = SNOWMAN_HEIGHT * 102 / 128 - SNOWMAN_DROP

-- Every third bulb shares a speed and the three speeds differ, so the
-- strand twinkles rather than flashing all at once.
local TWINKLE = {
	{ duration = 1.3, delay = 0 },
	{ duration = 1.7, delay = 0.4 },
	{ duration = 2.1, delay = 0.9 },
}
-- Never quite off: a lit bulb fades down to a soft glow, not to the dim glass.
local DIM_ALPHA = 0.3

-- The game menu's snow scene is 384 x 192, in the top-left corner of a 512 x
-- 256 file, with the art on the bottom edge; the
-- flat underside of its snow ledge is 21.2 px up, the icicles below it. The
-- snow reaches the art's edges and the icicles hang from its outer 3 to 20
-- columns. Drawn SCENE_OVERHANG wider than the menu on each side, the snow
-- ends with the border's outer edge, so it lies on the menu like snow on a
-- roof and the icicles hang over the corners, not out in the air.
local SCENE_WIDTH, SCENE_HEIGHT, SCENE_UNDERSIDE = 384, 192, 21.2
local SCENE_OVERHANG = 5
local SCENE_SINK = 1
-- The menu's title sits 8 under its top edge, tight under the snow; with the
-- scene on (all December) it sits this much lower, still clear of the divider.
local TITLE_DROP = 4

-- December only: on from the 1st, gone on January 1st.
function GUI.IsHolidaySeason()
	local now = date("*t")
	return now and now.month == 12 or false
end

local function Twinkle(texture, spec)
	local group = texture:CreateAnimationGroup()
	group:SetLooping("BOUNCE")
	local fade = group:CreateAnimation("Alpha")
	fade:SetFromAlpha(DIM_ALPHA)
	fade:SetToAlpha(1)
	fade:SetDuration(spec.duration)
	fade:SetStartDelay(spec.delay)
	fade:SetSmoothing("IN_OUT")
	texture:SetAlpha(DIM_ALPHA)
	group:Play()
	return group
end

-- Where a frame sits across the lights, in units from the lights' left edge.
local function Span(frame, lights)
	local left, right, origin = frame:GetLeft(), frame:GetRight(), lights:GetLeft()
	if not (left and right and origin) then
		return
	end
	return left - origin, right - origin
end

local function BuildLights(window, level, avoid)
	local lights = CreateFrame("Frame", nil, window)
	lights:SetPoint("TOPLEFT", window, "TOPLEFT", LIGHTS_INSET, LIGHTS_RAISE)
	lights:SetPoint("TOPRIGHT", window, "TOPRIGHT", -LIGHTS_INSET, LIGHTS_RAISE)
	lights:SetHeight(LIGHTS_HEIGHT)
	lights:SetFrameLevel(level)

	-- The wire in three parts: a middle that repeats, and two short ends that
	-- fade out towards the corners.
	local wire = lights:CreateTexture(nil, "ARTWORK", nil, 0)
	wire:SetPoint("TOPLEFT", WIRE_FADE, 0)
	wire:SetPoint("BOTTOMRIGHT", -WIRE_FADE, 0)
	wire:SetTexture(MEDIA .. "Wire", "REPEAT", "CLAMP")
	local ends = {}
	for i, side in ipairs({ "LEFT", "RIGHT" }) do
		local tip = lights:CreateTexture(nil, "ARTWORK", nil, 0)
		tip:SetTexture(MEDIA .. "Wire", "REPEAT", "CLAMP")
		tip:SetPoint("TOP" .. side)
		tip:SetSize(WIRE_FADE, LIGHTS_HEIGHT)
		local solid, clear = CreateColor(1, 1, 1, 1), CreateColor(1, 1, 1, 0)
		if i == 1 then
			tip:SetGradient("HORIZONTAL", clear, solid)
		else
			tip:SetGradient("HORIZONTAL", solid, clear)
		end
		ends[side] = tip
	end

	-- One dim and one lit texture per bulb, made as the width needs them.
	local bulbs = {}
	local function Bulb(n)
		local bulb = bulbs[n]
		if not bulb then
			local dim = lights:CreateTexture(nil, "ARTWORK", nil, 1)
			dim:SetTexture(MEDIA .. "Bulbs")
			local lit = lights:CreateTexture(nil, "ARTWORK", nil, 2)
			lit:SetTexture(MEDIA .. "BulbsLit")
			Twinkle(lit, TWINKLE[(n - 1) % #TWINKLE + 1])
			bulb = { dim = dim, lit = lit }
			bulbs[n] = bulb
		end
		return bulb
	end

	local function Blocked(middle, spans)
		for _, span in ipairs(spans) do
			if middle + GLASS_HALF + CLEAR_GAP > span[1] and middle - GLASS_HALF - CLEAR_GAP < span[2] then
				return true
			end
		end
		return false
	end

	local function Fit()
		local width = lights:GetWidth()
		if not width or width <= 0 then
			return
		end
		local fade = WIRE_FADE / STRIP
		ends.LEFT:SetTexCoord(0, fade, 0, 1)
		wire:SetTexCoord(fade, (width - WIRE_FADE) / STRIP, 0, 1)
		ends.RIGHT:SetTexCoord((width - WIRE_FADE) / STRIP, width / STRIP, 0, 1)

		local spans = {}
		for _, frame in ipairs(avoid) do
			if frame:IsShown() then
				local left, right = Span(frame, lights)
				if left then
					spans[#spans + 1] = { left, right }
				end
			end
		end

		local n, start = 0, 0
		while start < width do
			for _, piece in ipairs(BULBS) do
				local left = start + piece[1]
				if left >= width then
					break
				end
				local right = math.min(start + piece[2], width)
				n = n + 1
				local bulb = Bulb(n)
				-- A bulb whose glass would be cut by the end of the strand, or
				-- would sit on the faded wire end, is left out with the rest.
				local middle = start + piece[3]
				local show = middle - GLASS_HALF > WIRE_FADE and middle + GLASS_HALF < width - WIRE_FADE
					and not Blocked(middle, spans)
				local u0, u1 = piece[1] / STRIP, (piece[1] + right - left) / STRIP
				for _, tex in pairs(bulb) do
					tex:ClearAllPoints()
					tex:SetPoint("TOPLEFT", lights, "TOPLEFT", left, 0)
					tex:SetSize(right - left, LIGHTS_HEIGHT)
					tex:SetTexCoord(u0, u1, 0, 1)
					tex:SetShown(show)
				end
			end
			start = start + STRIP
		end
		for i = n + 1, #bulbs do
			bulbs[i].dim:Hide()
			bulbs[i].lit:Hide()
		end
	end
	lights:SetScript("OnSizeChanged", Fit)
	-- The title is laid out after the window is sized, so place again on show.
	window:HookScript("OnShow", Fit)
	Fit()
	return lights
end

local function BuildSnowman(window, level)
	local snowman = CreateFrame("Frame", nil, window)
	snowman:SetSize(SNOWMAN_WIDTH, SNOWMAN_HEIGHT)
	snowman:SetPoint("BOTTOMLEFT", window, "TOPLEFT", SNOWMAN_LEFT, -SNOWMAN_DROP)
	snowman:SetFrameLevel(level)
	local art = snowman:CreateTexture(nil, "ARTWORK")
	art:SetAllPoints()
	art:SetTexture(MEDIA .. "Snowman")
	return snowman
end

-- Called once as the game menu is skinned. The menu's width follows its
-- buttons, so the scene is sized again whenever the menu is.
function GUI.AddGameMenuDecor(menu)
	if not GUI.IsHolidaySeason() or menu.KKUI_HolidayScene then
		return
	end
	local scene = CreateFrame("Frame", nil, menu)
	scene:SetFrameLevel(menu:GetFrameLevel() + 10)
	local art = scene:CreateTexture(nil, "ARTWORK")
	art:SetAllPoints()
	art:SetTexture(MEDIA .. "GameMenu")
	art:SetTexCoord(0, SCENE_WIDTH / 512, 0, SCENE_HEIGHT / 256)
	menu.KKUI_HolidayScene = scene

	local function Fit()
		local width = (menu:GetWidth() or 0) + SCENE_OVERHANG * 2
		if width <= SCENE_OVERHANG * 2 then
			return
		end
		local scale = width / SCENE_WIDTH
		scene:SetSize(width, SCENE_HEIGHT * scale)
		scene:ClearAllPoints()
		scene:SetPoint("BOTTOM", menu, "TOP", 0, -(SCENE_UNDERSIDE * scale) - SCENE_SINK)
	end
	menu:HookScript("OnSizeChanged", Fit)
	menu:HookScript("OnShow", Fit)
	Fit()

	local title = menu.Header and menu.Header.Text
	if title and title.AdjustPointsOffset then
		title:AdjustPointsOffset(0, -TITLE_DROP)
	end
end

-- Called once as the window is built, with the frames the bulbs must keep
-- clear of (the title, the info and close buttons). The lights sit over the
-- title banner's wash, and the snowman in front of the lights and the
-- window's border, his icicles hanging over the edge.
function GUI.AddHolidayDecor(window, avoid)
	if not GUI.IsHolidaySeason() then
		return
	end
	local base = window:GetFrameLevel()
	BuildLights(window, base + 4, avoid or {})
	BuildSnowman(window, base + 8)
	-- Keep the snowman on screen when the window is dragged to the top.
	window:SetClampRectInsets(0, 0, DECOR_TOP, 0)
end

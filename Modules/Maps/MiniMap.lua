local _, ns = ...
local Core, Config, L, DB = unpack(ns)

local module = Core:RegisterModule("Maps")

local pairs = pairs
local UIFrameFadeOut, UIFrameFadeIn = UIFrameFadeOut, UIFrameFadeIn
local C_Timer_After = C_Timer.After

function module:CombatPulse()
	if not Config.DB["Minimap"]["Enable"] then return end
	if not Config.DB["Minimap"]["ShowCombatPulse"] then return end

	local bg = Core.CreateShadowedBackdrop(Minimap)
	bg:SetFrameStrata("BACKGROUND")

	local anim = bg:CreateAnimationGroup()
	anim:SetLooping("BOUNCE")
	anim.fader = anim:CreateAnimation("Alpha")
	anim.fader:SetFromAlpha(.8)
	anim.fader:SetToAlpha(.2)
	anim.fader:SetDuration(1)
	anim.fader:SetSmoothing("OUT")

	local function updateMinimapAnim(event)
		if event == "PLAYER_REGEN_DISABLED" then
			bg:SetBackdropBorderColor(1, 0, 0)
			anim:Play()
		elseif not InCombatLockdown() then
			anim:Stop()
			bg:SetBackdropBorderColor(0, 0, 0)
		end
	end

	Core:RegisterEvent("PLAYER_REGEN_ENABLED", updateMinimapAnim)
	Core:RegisterEvent("PLAYER_REGEN_DISABLED", updateMinimapAnim)
end

local recycleButton
local recycleCropSize = 43

local function positionControls()
	-- The coordinates and recycling button inherit different scales.
	local pixel = Config.PixelMultiplexer * UIParent:GetEffectiveScale()
	local coords = MinimapCluster.MinimapContainer.PlayerCoords
	local coordPixel = pixel / coords:GetEffectiveScale()
	coords:ClearAllPoints()
	coords:SetPoint("BOTTOM", Minimap, "BOTTOM", 0, 4 * coordPixel)
	coords.CoordText:SetShadowOffset(coordPixel, -coordPixel)

	if recycleButton then
		-- Include the crop's one-texel margin in the three-pixel visible inset.
		local margin = recycleButton:GetWidth() / recycleCropSize
		local inset = math.max(0, 3 * pixel / recycleButton:GetEffectiveScale() - margin)
		recycleButton:ClearAllPoints()
		recycleButton:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", -inset, inset)
	end
end

function module:ShowCalendar()
	if not Config.DB["Minimap"]["Enable"] then return end
	-- Keep the existing GUI callback without exposing the native button.
	GameTimeFrame:Hide()
end

function module:HandleTracking()
	local nativeMouseUp = Minimap:GetScript("OnMouseUp")
	Minimap:SetScript("OnMouseUp", function(map, button, ...)
		if button == "RightButton" then
			local tracking = MinimapCluster.Tracking.Button
			if tracking:IsVisible() and tracking:IsEnabled() then tracking:SetMenuOpen(not tracking:IsMenuOpen()) end
		elseif button == "MiddleButton" then
			if GameTimeFrame:IsEnabled() and not InCombatLockdown() then ToggleCalendar() end
		else
			nativeMouseUp(map, button, ...)
		end
	end)
end

local volumeCurve = C_CurveUtil.CreateColorCurve()
volumeCurve:SetType(Enum.LuaCurveType.Linear)
volumeCurve:AddPoint(0, CreateColor(1, 1, 1))
volumeCurve:AddPoint(50, CreateColor(1, .8, 0))
volumeCurve:AddPoint(100, CreateColor(1, 0, 0))

local function GetVolumeColor(cur)
	return volumeCurve:Evaluate(Clamp(cur, 0, 100)):GetRGB()
end

local function GetCurrentVolume()
	return Core:Round(GetCVar("Sound_MasterVolume") * 100)
end

function module:OnMouseWheel(zoom)
	if IsControlKeyDown() and module.VolumeText then
		local value = GetCurrentVolume()
		local mult = IsAltKeyDown() and 100 or 5
		value = value + zoom * mult
		if value > 100 then value = 100 end
		if value < 0 then value = 0 end

		SetCVar("Sound_MasterVolume", tostring(value / 100))
		module.VolumeText:SetText(value)
		module.VolumeText:SetTextColor(GetVolumeColor(value))
		module.VolumeAnim:Stop()
		module.VolumeAnim:Play()
	else
		if zoom > 0 then
			Minimap_ZoomIn()
		else
			Minimap_ZoomOut()
		end
	end
end

function module:EasyVolume()
	if not Config.DB["Minimap"]["Enable"] then return end
	if not Config.DB["Minimap"]["EnableEasyVolume"] then return end

	local frame = CreateFrame("Frame", nil, Minimap)
	frame:SetAllPoints()
	local text = Core.CreateFontString(frame, 30)

	local anim = frame:CreateAnimationGroup()
	anim:SetScript("OnPlay", function() frame:SetAlpha(1) end)
	anim:SetScript("OnFinished", function() frame:SetAlpha(0) end)
	anim.fader = anim:CreateAnimation("Alpha")
	anim.fader:SetFromAlpha(1)
	anim.fader:SetToAlpha(0)
	anim.fader:SetDuration(3)
	anim.fader:SetSmoothing("OUT")
	anim.fader:SetStartDelay(1)

	module.VolumeText = text
	module.VolumeAnim = anim

	Minimap:EnableMouseWheel(true)
	Minimap:SetScript("OnMouseWheel", module.OnMouseWheel)
end

local function hideControl(control)
	control:Hide()
end

local function positionIndicators()
	local indicators = MinimapCluster.IndicatorFrame
	indicators:ClearAllPoints()
	indicators:SetPoint("TOPLEFT", Minimap, "TOPLEFT", 3, -3)
end

local function positionMap()
	-- Edit Mode owns the cluster anchor and container scale. Remove only the header offsets.
	local container = MinimapCluster.MinimapContainer
	container:ClearAllPoints()
	container:SetPoint("TOP", MinimapCluster, "TOP", 0, 0)
	positionIndicators()
	AddonCompartmentFrame:ClearAllPoints()
	AddonCompartmentFrame:SetPoint("TOPRIGHT", Minimap, "TOPRIGHT", -3, -3)
	positionControls()
end

local function setupMapControls()
	local cluster = MinimapCluster
	cluster.ZoneTextButton:Hide()
	cluster.ZoneTextButton:HookScript("OnShow", hideControl)
	EventUtil.ContinueOnAddOnLoaded("Blizzard_TimeManager", function()
		TimeManagerClockButton:Hide()
		TimeManagerClockButton:HookScript("OnShow", hideControl)
	end)

	-- Blizzard closes the tracking dropdown if its owner becomes hidden.
	local tracking = cluster.Tracking
	tracking:ClearAllPoints()
	tracking:SetPoint("TOPRIGHT", Minimap, "TOPRIGHT", -3, -3)
	tracking:SetAlpha(0)
	tracking.Button:EnableMouse(false)

	-- Minimap_ZoomOut clicks this button even when zooming with the wheel.
	Minimap.ZoomOut:SetAlpha(0)
	Minimap.ZoomOut:EnableMouse(false)

	local coords = cluster.MinimapContainer.PlayerCoords
	local font, _, flags = coords.CoordText:GetFont()
	coords.CoordText:SetFont(font, 14, flags)
	coords.CoordText:SetShadowColor(0, 0, 0, 1)
	coords:SetHeight(18)
	coords:SetFrameLevel(Minimap:GetFrameLevel() + 1)

	module:ShowCalendar()
	GameTimeFrame:HookScript("OnShow", hideControl)
	cluster.DielFrame:Hide()
	cluster.DielFrame:HookScript("OnShow", hideControl)
	cluster.IndicatorFrame:SetFrameLevel(Minimap:GetFrameLevel() + 1)
	AddonCompartmentFrame:SetFrameLevel(Minimap:GetFrameLevel() + 2)

	cluster:SetWidthPadding(0)
	cluster:MarkIgnoreInLayout(tracking, cluster.GamepadButtons, GameTimeFrame, AddonCompartmentFrame, cluster.IndicatorFrame)
	hooksecurefunc(cluster, "SetHeaderUnderneath", positionMap)
	hooksecurefunc("MiniMapIndicatorFrame_UpdatePosition", positionIndicators)
	Core:RegisterEvent("UI_SCALE_CHANGED", function()
		-- Let Core finish recalculating PixelMultiplexer first.
		C_Timer_After(0, positionControls)
	end)
end

local function applyMapAppearance()
	Minimap:SetMaskTexture("Interface\\Buttons\\WHITE8X8")
	MinimapCompassTexture:Hide()
	MinimapCompassTextureUnderlay:Hide()
	module:UpdateMinimapScale()
end

function module:RecycleBin()
	if not Config.DB["Minimap"]["ShowRecycleBin"] then return end

	local blackList = {
		["GameTimeFrame"] = true,
		["MiniMapLFGFrame"] = true,
		["BattlefieldMinimap"] = true,
		["MinimapBackdrop"] = true,
		["TimeManagerClockButton"] = true,
		["FeedbackUIButton"] = true,
		["HelpOpenTicketButton"] = true,
		["MiniMapBattlefieldFrame"] = true,
		["QueueStatusMinimapButton"] = true,
		["GarrisonLandingPageMinimapButton"] = true,
		["MinimapZoneTextButton"] = true,
		["RecycleBinFrame"] = true,
		["RecycleBinToggleButton"] = true,
	}

	local function updateRecycleTip(bu)
		bu.text = DB.RightButton..L["AutoHide"]..": "..(LauringUIAccountDB["AutoRecycle"] and "|cff55ff55"..VIDEO_OPTIONS_ENABLED or "|cffff5555"..VIDEO_OPTIONS_DISABLED)
	end

	local button = CreateFrame("Button", "RecycleBinToggleButton", Minimap)
	recycleButton = button
	button:SetSize(20, 20)
	positionControls()
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button.Icon = button:CreateTexture(nil, "ARTWORK")
	button.Icon:SetAllPoints()
	button.Icon:SetTexture(DB.RecycleBinTexture)
	button:SetHighlightTexture(DB.RecycleBinTexture)
	-- ReportLagIcon-Loot is 64x64. Its half-opacity bounds are x=11..51, y=13..48.
	-- Crop both layers to the same square, leaving one texel at the right and bottom.
	local left, top = 10 / 64, 7 / 64
	local span = recycleCropSize / 64
	button.Icon:SetTexCoord(left, left + span, top, top + span)
	button:GetHighlightTexture():SetTexCoord(left, left + span, top, top + span)
	button.title = DB.InfoColor..L["Minimap RecycleBin"]
	button:SetFrameLevel(999)
	Core.AddTooltip(button, "ANCHOR_LEFT")
	updateRecycleTip(button)

	local width, height, alpha = 220, 40, .5
	local bin = CreateFrame("Frame", "RecycleBinFrame", UIParent)
	bin:SetPoint("BOTTOMRIGHT", button, "BOTTOMLEFT", -3, 0)
	bin:SetSize(width, height)
	bin:Hide()

	local tex = Core.CreateGradientTexture(bin, "H", 0, 0, 0, 0, alpha, width, height)
	tex:SetPoint("CENTER")
	local topLine = Core.CreateGradientTexture(bin, "H", DB.r, DB.g, DB.b, 0, alpha, width, Config.PixelMultiplexer)
	topLine:SetPoint("BOTTOM", bin, "TOP")
	local bottomLine = Core.CreateGradientTexture(bin, "H", DB.r, DB.g, DB.b, 0, alpha, width, Config.PixelMultiplexer)
	bottomLine:SetPoint("TOP", bin, "BOTTOM")
	local rightLine = Core.CreateGradientTexture(bin, "V", DB.r, DB.g, DB.b, alpha, alpha, Config.PixelMultiplexer, height + Config.PixelMultiplexer * 2)
	rightLine:SetPoint("LEFT", bin, "RIGHT")

	local function hideBinButton()
		bin:Hide()
	end
	local function clickFunc(force)
		if force == 1 or LauringUIAccountDB["AutoRecycle"] then
			UIFrameFadeOut(bin, .5, 1, 0)
			C_Timer_After(.5, hideBinButton)
		end
	end

	local ignoredButtons = {
		["GatherMatePin"] = true,
		["HandyNotes.-Pin"] = true,
		["Guidelime"] = true,
		["QuestieFrame"] = true,
		["TTMinimapButton"] = true,
	}
	Core.SplitList(ignoredButtons, LauringUIAccountDB["IgnoredButtons"])

	local function isButtonIgnored(name)
		for addonName in pairs(ignoredButtons) do
			if strmatch(name, addonName) then
				return true
			end
		end
	end

	local iconsPerRow = 10
	local rowMult = iconsPerRow/2 - 1
	local currentIndex, pendingTime, timeThreshold = 0, 5, 12
	local buttons, collected = {}, {}
	local removedTextures = {
		[136430] = true,
		[136467] = true,
	}

	local function ReskinMinimapButton(child)
		for j = 1, child:GetNumRegions() do
			local region = select(j, child:GetRegions())
			if region:IsObjectType("Texture") then
				local texture = region:GetTexture()
				if not issecretvalue(texture) and (removedTextures[texture] or type(texture) == "string" and
					(strfind(texture, "Interface\\CharacterFrame", 1, true) or strfind(texture, "Interface\\Minimap", 1, true))) then
					region:SetTexture(nil)
					region:Hide() -- hide CircleMask
				end
				if not region.__ignored then
					region:ClearAllPoints()
					region:SetAllPoints()
				end
				region:SetTexCoord(unpack(DB.TexCoord))
			end
		end
		child:SetSize(34, 34)
		child.__shadow = child.__shadow or Core.CreateShadow(child, 3)

		child:SetParent(bin)
		if child:HasScript("OnDragStop") then child:SetScript("OnDragStop", nil) end
		if child:HasScript("OnDragStart") then child:SetScript("OnDragStart", nil) end
		if child:HasScript("OnClick") then child:HookScript("OnClick", clickFunc) end

		local highlight
		if child:IsObjectType("Button") then
			child:SetHighlightTexture(DB.BackgroundTexture)
			highlight = child:GetHighlightTexture()
		else
			highlight = child:CreateTexture(nil, "HIGHLIGHT")
			highlight:SetAllPoints()
		end
		highlight:SetColorTexture(1, 1, 1, .25)
		collected[child] = true
		tinsert(buttons, child)
	end

	local function CollectRubbish()
		if InCombatLockdown() then
			C_Timer_After(pendingTime, CollectRubbish)
			return
		end
		for _, child in ipairs({Minimap:GetChildren()}) do
			if not child:IsForbidden() and not child:IsProtected() and not collected[child] then
				local name = child:GetName()
				if name and not blackList[name] and not isButtonIgnored(name) and
					(child:IsObjectType("Button") or strmatch(strupper(name), "BUTTON")) then
					ReskinMinimapButton(child)
				end
			end
		end

		currentIndex = currentIndex + 1
		if currentIndex < timeThreshold then
			C_Timer_After(pendingTime, CollectRubbish)
		end
	end

	local shownButtons = {}
	local function SortRubbish()
		if InCombatLockdown() or #buttons == 0 then return end

		wipe(shownButtons)
		for _, button in pairs(buttons) do
			if not button:IsForbidden() and not button:IsProtected() and button:IsShown() then
				tinsert(shownButtons, button)
			end
		end

		local numShown = #shownButtons
		local row = numShown == 0 and 1 or Core:Round((numShown + rowMult) / iconsPerRow)
		local newHeight = row*37 + 3
		bin:SetHeight(newHeight)
		tex:SetHeight(newHeight)
		rightLine:SetHeight(newHeight + 2* Config.PixelMultiplexer)

		for index, button in pairs(shownButtons) do
			button:ClearAllPoints()
			if index == 1 then
				button:SetPoint("BOTTOMRIGHT", bin, -3, 3)
			elseif (index - 1) % row == 0 then
				button:SetPoint("RIGHT", shownButtons[index - row], "LEFT", -3, 0)
			else
				button:SetPoint("BOTTOM", shownButtons[index - 1], "TOP", 0, 3)
			end
		end
	end

	button:SetScript("OnClick", function(_, btn)
		if btn == "RightButton" then
			LauringUIAccountDB["AutoRecycle"] = not LauringUIAccountDB["AutoRecycle"]
			updateRecycleTip(button)
			button:GetScript("OnEnter")(button)
		else
			if bin:IsShown() then
				clickFunc(1)
			else
				SortRubbish()
				UIFrameFadeIn(bin, .5, 0, 1)
			end
		end
	end)

	CollectRubbish()
end

local function styleMail()
	local icon = MinimapCluster.IndicatorFrame.MailFrame.MailIcon
	icon:SetTexture(DB.MailTexture)
	icon:SetSize(21, 21)
	icon:SetVertexColor(1, 1, 0)
end

function module:UpdateMinimapScale()
	if not Config.DB["Minimap"]["Enable"] then return end

	local size = Config.DB["Minimap"]["Size"]
	local scale = Config.DB["Minimap"]["Scale"]
	MinimapCluster.MinimapContainer:SetSize(size * scale, size * scale)
	Minimap:SetSize(size, size)
	Minimap:SetScale(scale)
	positionMap()
	MinimapCluster:Layout()
end

function module:OnLogin()
	if not Config.DB["Minimap"]["Enable"] then return end

	if self.minimapInitialized then return end
	self.minimapInitialized = true

	setupMapControls()
	applyMapAppearance()
	hooksecurefunc(MinimapCluster, "UpdateMinimapConfig", applyMapAppearance)
	styleMail()
	self:HandleTracking()
	self:EasyVolume()
	self:CombatPulse()
	self:RecycleBin()

	if LibDBIcon10_TownsfolkTracker then
		LibDBIcon10_TownsfolkTracker:DisableDrawLayer("OVERLAY")
		LibDBIcon10_TownsfolkTracker:DisableDrawLayer("BACKGROUND")
	end
end

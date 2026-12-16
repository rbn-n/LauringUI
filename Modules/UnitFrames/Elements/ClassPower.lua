local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local UF = Core:GetModule("UnitFrames")

local function CreateSegment(element, i)
	-- oUF writes values through the current maximum before calling PostUpdate.
	if type(i) ~= "number" then return end
	local frame = element.__owner
	local parent = frame.ClassPowerBar
	local segment = CreateFrame("StatusBar", nil, parent)
	segment:SetHeight(parent:GetHeight())
	segment:SetMinMaxValues(0, 1)
	segment:SetValue(0)
	segment:SetStatusBarTexture(DB.StatusBarTexture2)
	segment:SetFrameLevel(frame:GetFrameLevel() + 5)
	Core.CreateShadowedBackdrop(segment, 0)
	if i == 1 then
		segment:SetPoint("BOTTOMLEFT")
	else
		segment:SetPoint("LEFT", element[i-1], "RIGHT", Config.Margin, 0)
	end

	local bg = (element.isRune and segment or parent):CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints(segment)
	bg:SetTexture(DB.StatusBarTexture2)
	segment.bg = bg
	if element.isRune then segment.timer = Core.CreateFontString(segment, 13, "") end
	element[i] = segment
	return segment
end

local function LayoutSegments(element, count)
	if element.count == count then return end
	local width = element.__owner.ClassPowerBar:GetWidth()
	local size = (width - (count - 1) * Config.Margin) / count
	for i = 1, count do
		element[i]:SetWidth(size)
		element[i].bg:Show()
	end
	for i = count + 1, #element do element[i].bg:Hide() end
	element.count = count
end

local function UpdateSegmentColors(element, color)
	if not color then return end
	local r, g, b = color:GetRGB()
	for i = 1, #element do
		local segment = element[i]
		segment.bg:SetVertexColor(r * .25, g * .25, b * .25)
		if element.full then
			segment:SetStatusBarColor(1, 0, 0)
		else
			segment:SetStatusBarColor(r, g, b)
		end
	end
end

local function UpdateVisibility(element, visible)
	element.__owner.ClassPowerBar:SetShown(visible and element.active or false)
end

function UF.PostUpdateClassPower(element, cur, max, curChanged, maxChanged, powerType)
	if issecretvalue(cur) or issecretvalue(max) or issecretvalue(powerType) then return end
	element.active = cur ~= nil and cur > 0 and max > 0
	UpdateVisibility(element, true)
	if not element.active then return end

	LayoutSegments(element, max)
	if not curChanged and not maxChanged then return end
	for i = 1, max do
		element[i]:SetShown(i <= cur + .9)
	end
	element.full = cur == max
	UpdateSegmentColors(element, element.__owner.colors.power[powerType])
end

function UF:OnUpdateRunes(elapsed)
	local duration = self.duration + elapsed
	self.duration = duration
	self:SetValue(duration)
	self.timer:SetText("")
	if Config.DB["UFs"]["ShowRuneTimer"] then
		local remain = self.runeDuration - duration
		if remain > 0 then
			self.timer:SetText(Core.FormatTime(remain))
		end
	end
end

function UF.PostUpdateRunes(element, runemap)
	LayoutSegments(element, #runemap)
	for index, runeID in next, runemap do
		local rune = element[index]
		local start, duration, runeReady = GetRuneCooldown(runeID)
		if runeReady then
			rune:SetAlpha(1)
			rune:SetScript("OnUpdate", nil)
			rune.timer:SetText("")
		elseif start then
			rune:SetAlpha(.6)
			rune.runeDuration = duration
			rune:SetScript("OnUpdate", UF.OnUpdateRunes)
		end
	end
end

local function UpdateEclipse(bar, event, direction, token)
	if token and token ~= "BALANCE" then return end
	if event == "ECLIPSE_DIRECTION_CHANGE" then
		bar.direction = direction
	end
	local powerType = Enum.PowerType.Balance
	local max = UnitPowerMax("player", powerType)
	bar:SetShown(Config.DB.UFs.ShowClassPower and (issecretvalue(max) or max > 0))
	if not bar:IsShown() then return end

	bar:SetMinMaxValues(issecretvalue(max) and 0 or -max, max)
	bar:SetValue(UnitPower("player", powerType), bar.smoothing)
	if event == "ECLIPSE_DIRECTION_CHANGE" or not event then bar.Text:UpdateTag() end
end

function UF:CreateEclipseBar(frame)
	if DB.MyClass ~= "DRUID" or not Config.DB.UFs.ShowClassPower then return end

	local barWidth, barHeight = Config.DB["UFs"]["ClassPowerWidth"], Config.DB["UFs"]["ClassPowerHeight"]
	local barPoint = {"TOPLEFT", frame, "TOPLEFT", Config.DB["UFs"]["ClassPowerxOffset"], Config.DB["UFs"]["ClassPoweryOffset"]}

	local bar = CreateFrame("StatusBar", nil, frame.Health)
	bar:SetSize(barWidth, barHeight)
	bar:SetPoint(unpack(barPoint))
	bar:SetFrameLevel(frame:GetFrameLevel() + 5)
	bar:SetStatusBarTexture(DB.StatusBarTexture2)
	bar:SetStatusBarColor(.3, .52, .9)
	Core.ApplyPanelStyle(bar)
	Core:SmoothBar(bar)

	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(DB.StatusBarTexture2)
	bg:SetVertexColor(.8, .82, .6)
	bg.multiplier = .25

	local text = Core.CreateFontString(bar, 14)
	text:SetPoint("CENTER", bar, "TOP")
	bar.Text = text
	frame.EclipseBar = bar
	frame:Tag(text, "[cureclipse]")

	bar.bg = bg
	bar:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
	bar:RegisterUnitEvent("UNIT_MAXPOWER", "player")
	bar:RegisterEvent("ECLIPSE_DIRECTION_CHANGE")
	bar:SetScript("OnEvent", UpdateEclipse)
	UpdateEclipse(bar)
end

function UF:CreateClassPower(frame)
	local barWidth, barHeight = Config.DB["UFs"]["ClassPowerWidth"], Config.DB["UFs"]["ClassPowerHeight"]
	local barPoint = {"TOPLEFT", frame, "TOPLEFT", Config.DB["UFs"]["ClassPowerxOffset"], Config.DB["UFs"]["ClassPoweryOffset"]}

	local isDK = DB.MyClass == "DEATHKNIGHT"
	local bar = CreateFrame("Frame", "$parentClassPowerBar", frame.Health)
	bar:SetSize(barWidth, barHeight)
	bar:SetPoint(unpack(barPoint))

	-- show bg while size changed
	if not isDK then
		bar.bg = Core.CreateShadowedBackdrop(bar)
		bar.bg:SetFrameLevel(5)
		bar.bg:SetBackdropBorderColor(1, .8, 0)
		bar.bg:Hide()
	end

	frame.ClassPowerBar = bar
	local bars = setmetatable({isRune = isDK, PostUpdateColor = UpdateSegmentColors}, {__index = CreateSegment})
	if isDK then
		bars.PostUpdate = UF.PostUpdateRunes
		frame.Runes = bars
	else
		bar:Hide()
		bars.PostUpdate = UF.PostUpdateClassPower
		bars.PostVisibility = UpdateVisibility
		frame.ClassPower = bars
	end
end

function UF:ToggleUFClassPower()
	local playerFrame = _G.oUF_Player
	if not playerFrame then return end

	if playerFrame.EclipseBar then UpdateEclipse(playerFrame.EclipseBar) end
	local classPowers = { "ClassPower", "Runes" }

	for _, elementName in ipairs(classPowers) do
		local element = playerFrame[elementName]
		if element then
			local isEnabled = playerFrame:IsElementEnabled(elementName)
			if Config.DB["UFs"]["ShowClassPower"] then
				if not isEnabled then
					playerFrame:EnableElement(elementName)
					if playerFrame:IsElementEnabled(elementName) then element:ForceUpdate() end
				end
			else
				if isEnabled then
					playerFrame:DisableElement(elementName)
					if elementName == "ClassPower" then UpdateVisibility(element, false) end
				end
			end
		end
	end
end

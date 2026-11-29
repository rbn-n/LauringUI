local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local UF = Core:GetModule("UnitFrames")

function UF.PostUpdateClassPower(element, cur, max, curChanged, maxChanged, powerType)
	-- oUF sends nil values when it disables the resource.
	if issecretvalue(cur) or issecretvalue(max) or issecretvalue(powerType) then return end
	local color = element.__owner.colors.power[powerType]
	for i = 1, #element do
		local bar = element[i]
		if curChanged or maxChanged or cur == nil then
			bar.bg:SetShown(cur ~= nil and cur > 0 and i <= max)
		end
		if maxChanged and i <= max then
			bar:SetWidth((element.__owner.ClassPowerBar:GetWidth() - (max - 1) * Config.Margin) / max)
		end
		if cur ~= nil and cur == max then
			bar:SetStatusBarColor(1, 0, 0)
		elseif color and (curChanged or maxChanged) then
			bar:SetStatusBarColor(color:GetRGB())
		end
	end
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
	Core:StyleFrame(bar)
	Core:SmoothBar(bar)

	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(DB.StatusBarTexture2)
	bg:SetVertexColor(.8, .82, .6)
	bg.multiplier = .25

	local text = Core.CreateFS(bar, 14)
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
		bar.bg = Core.SetBD(bar)
		bar.bg:SetFrameLevel(5)
		bar.bg:SetBackdropBorderColor(1, .8, 0)
		bar.bg:Hide()
	end

	local bars = {}
	for i = 1, 6 do
		bars[i] = CreateFrame("StatusBar", nil, bar)
		bars[i]:SetHeight(barHeight)
		bars[i]:SetWidth((barWidth - 5 * Config.Margin) / 6)
		bars[i]:SetStatusBarTexture(DB.StatusBarTexture2)
		bars[i]:SetFrameLevel(frame:GetFrameLevel() + 5)
		Core.SetBD(bars[i], 0)
		if i == 1 then
			bars[i]:SetPoint("BOTTOMLEFT")
		else
			bars[i]:SetPoint("LEFT", bars[i-1], "RIGHT", Config.Margin, 0)
		end

		bars[i].bg = (isDK and bars[i] or bar):CreateTexture(nil, "BACKGROUND")
		bars[i].bg:SetAllPoints(bars[i])
		bars[i].bg:SetTexture(DB.StatusBarTexture2)
		bars[i].bg.multiplier = .25

		if isDK then
			bars[i].timer = Core.CreateFS(bars[i], 13, "")
		end
	end

	if isDK then
		bars.PostUpdate = UF.PostUpdateRunes
		bars.__max = 6
		frame.Runes = bars
	else
		bars.PostUpdate = UF.PostUpdateClassPower
		frame.ClassPower = bars
	end

	frame.ClassPowerBar = bar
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
				end
			end
		end
	end
end

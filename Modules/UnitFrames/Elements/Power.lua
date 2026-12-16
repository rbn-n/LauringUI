local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local oUF = ns.oUF
local UF = Core:GetModule("UnitFrames")

-- Custom colors
oUF.colors.health:SetCurve({
	[0] = CreateColor(1, 0, 0),
	[.5] = CreateColor(.85, .8, .45),
	[1] = CreateColor(.1, .1, .1),
})
oUF.colors.dispel.none = oUF:CreateColor(0, 0, 0)
oUF.colors.runes[1]:SetRGB(1, 0, 0)
oUF.colors.runes[2]:SetRGB(0, 1, 1)
oUF.colors.runes[3]:SetRGB(0, .5, 0)
oUF.colors.runes[4] = oUF:CreateColor(.9, .1, 1)

local function ReplacePowerColor(name, index, r, g, b)
	local color = oUF.colors.power[name]
	if color then
		color:SetRGB(r, g, b)
	else
		color = oUF:CreateColor(r, g, b)
		oUF.colors.power[name] = color
	end
	oUF.colors.power[index] = color
end
ReplacePowerColor("MANA", 0, 0, .4, 1)
ReplacePowerColor("SOUL_SHARDS", 7, .58, .51, .79)
ReplacePowerColor("HOLY_POWER", 9, .88, .88, .06)
ReplacePowerColor("CHI", 12, 0, 1, .59)
ReplacePowerColor("ARCANE_CHARGES", 16, .41, .8, .94)
ReplacePowerColor("SHADOW_ORBS", 28, .61, .38, 1)

local function PostUpdatePowerColor(element, unit, color, r, g, b)
	if unit == "pet" and DB.MyClass == "HUNTER" and UnitIsConnected(unit) then
		color = element.__owner.colors.happiness[C_PetInfo.GetPetHappiness()] or color
	end
	if color then r, g, b = color:GetRGB() end
	if not issecretvalue(r) and r == nil then return end
	element:SetStatusBarColor(r, g, b, .8)
	element.bg:SetVertexColor(r, g, b, .15)
end

function UF:UpdatePowerBarColor(frame)
	local power = frame.Power
	if power and power.ForceUpdate then power:ForceUpdate() end
end

function UF:CreatePowerBar(frame)
    if UF.HidePower(frame) then return end

    local power = CreateFrame("StatusBar", nil, frame)

    if UF.IsPlayerOrTarget(frame) or UF.IsPartyOrRaid(frame) then
        power:SetPoint("LEFT")
        power:SetPoint("RIGHT")
		local powerOffset = frame.mystyle == "Target" and "PlayerPowerOffset" or frame.mystyle.."PowerOffset"
        power:SetPoint("TOP", frame.Health, "BOTTOM" , 0, -Config.DB.UFs[powerOffset])
    else
        power:SetPoint("BOTTOMLEFT", frame)
	    power:SetPoint("BOTTOMRIGHT", frame)
    end

    local powerHeight = Config.DB["UFs"][frame.mystyle.."PowerHeight"]
	if frame.mystyle == "Target" then
		powerHeight = Config.DB["UFs"]["PlayerPowerHeight"]
	end

    power:SetHeight(powerHeight)
    power:SetStatusBarTexture(DB.StatusBarTexture2)
	power:SetFrameLevel(frame.Health:GetFrameLevel())

    local background = power:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Buttons\\WHITE8x8")
    background:SetAllPoints(power)

    Core:SmoothBar(power)
    power.frequentUpdates = true

    Core.CreateBorder(power, 1, 0)
    Core.ApplyPanelShadow(power)

    frame.Power = power
    frame.Power.bg = background

	power.colorClass = true
	power.colorReaction = true
	power.colorDisconnected = true
	power.colorTapping = true
	power.PostUpdateColor = PostUpdatePowerColor
end

function UF:UpdateFramePowerTag(frame)
    if UF.HidePower(frame) then return end

	local valueType = UF.VariousTagIndex[Config.DB["UFs"][frame.mystyle.."MPTag"]]

	frame:Tag(frame.powerText, "[color][VariousMP("..valueType..")]")
	frame.powerText:UpdateTag()
end

function UF:CreatePowerText(frame)
    if UF.HidePower(frame) then return end

    local textFrame = CreateFrame("Frame", nil, frame)
	textFrame:SetAllPoints(frame.Power)

    local fontSize = Config.DB["UFs"][frame.mystyle.."FontSize"]
    local powerText = Core.CreateFontString(textFrame, fontSize - 2, "", false, "RIGHT", -3, 2)
    powerText:SetPoint("RIGHT", -3, 0)

    frame.powerText = powerText
    UF:UpdateFramePowerTag(frame)
end

local altColors = C_CurveUtil.CreateColorCurve()
altColors:SetType(Enum.LuaCurveType.Step)
altColors:AddPoint(0, CreateColor(0, 1, 0))
altColors:AddPoint(.35, CreateColor(1, 1, 0))
altColors:AddPoint(.7, CreateColor(1, 0, 0))

function UF.PostUpdateAltPower(element, unit)
	local color = UnitPowerPercent(unit, Enum.PowerType.Alternate, false, altColors)
	element:SetStatusBarColor(color:GetRGB())
end

function UF:CreateAltPower(frame)
	local bar = CreateFrame("StatusBar", nil, frame)
	bar:SetStatusBarTexture(DB.StatusBarTexture)
	bar:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -3)
	bar:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, -3)
	bar:SetHeight(2)

    Core.CreateBorder(bar, 1)
    Core.CreatePanelBackgroundTexture(bar)

	local text = Core.CreateFontString(bar, 14, "")
	text:SetJustifyH("CENTER")
	frame:Tag(text, "[altpower]")

	frame.AlternativePower = bar
	frame.AlternativePower.PostUpdate = UF.PostUpdateAltPower
end

local additionalAlpha = C_CurveUtil.CreateCurve()
additionalAlpha:SetType(Enum.LuaCurveType.Step)
additionalAlpha:AddPoint(0, 1)
additionalAlpha:AddPoint(1, 0)

function UF.PostUpdateAddPower(element, cur, max)
	local unit = "player"
	local powerType = Enum.PowerType.Mana
	element:SetAlpha(UnitPowerPercent(unit, powerType, false, additionalAlpha))
	element.Text:SetFormattedText("%d%%", UnitPowerPercent(unit, powerType, false, CurveConstants.ScaleTo100))
end

function UF:CreateAdditionalPower(frame)
	if not Config.DB["UFs"]["ShowAdditionalPower"] then return end
	if DB.MyClass ~= "DRUID" then return end

	local bar = CreateFrame("StatusBar", nil, frame)
	bar:SetOrientation("VERTICAL")
	bar:SetPoint("TOPLEFT", frame, "TOPRIGHT", 3, 0)
	bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 3, 0)
	bar:SetWidth(4)
	bar:SetStatusBarTexture(DB.StatusBarTexture2)
	Core.ApplyPanelStyle(bar)
	bar.colorPower = true
	Core:SmoothBar(bar)

	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(DB.StatusBarTexture2)
	bg.multiplier = .25

	local text = Core.CreateFontString(bar, 12, "", false, "CENTER", 0, 0)

	frame.AdditionalPower = bar
	frame.AdditionalPower.bg = bg
	frame.AdditionalPower.Text = text
	frame.AdditionalPower.Text:Hide()
	frame.AdditionalPower.PostUpdate = UF.PostUpdateAddPower
	frame.AdditionalPower.frequentUpdates = true
end

function UF:CheckPowerBars()
	for _, frame in pairs(oUF.objects) do
		if frame.Power and frame.Power.wasHidden then
			frame:DisableElement("Power")
			if frame.powerText then frame.powerText:Hide() end
		end
	end
end

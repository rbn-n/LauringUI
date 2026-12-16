local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local UF = Core:GetModule("UnitFrames")

function UF:CalculateHealthHeight(frame)
    local mystyle = frame.mystyle

    if UF.HidePower(frame) then
        return Config.DB["UFs"][mystyle.."Height"]
    end

    if (UF.IsPlayerOrTarget(frame)) then
        return Config.DB["UFs"]["PlayerHeight"] - Config.DB["UFs"]["PlayerPowerOffset"] - Config.DB["UFs"]["PlayerPowerHeight"]
    elseif frame.raidLayout then
        return Config.DB["UFs"][frame.raidLayout.."Height"] - Config.DB["UFs"][frame.raidLayout.."PowerHeight"]
    elseif Config.DB["UFs"][mystyle.."PowerHeight"] then
        return Config.DB["UFs"][mystyle.."Height"] - Config.DB["UFs"][mystyle.."PowerHeight"]
    end

    return Config.DB["UFs"][mystyle.."Height"]
end

function UF:CreateHealthBar(frame)
    -- Reserve two levels below the unit frame for the bars and their overlays.
    if frame:GetFrameLevel() < 2 then
        frame:SetFrameLevel(2)
    end

    local health = CreateFrame("StatusBar", nil, frame)
    health:SetPoint("TOPLEFT", frame)
	health:SetPoint("TOPRIGHT", frame)

    local healthHeight = UF:CalculateHealthHeight(frame)
    health:SetHeight(healthHeight)
    health:SetStatusBarTexture(DB.StatusBarTexture)
    health:SetStatusBarColor(.1, .1, .1, 0.7)
    health:SetFrameLevel(frame:GetFrameLevel() - 2)

    local background = health:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Buttons\\WHITE8x8")
    background:SetAllPoints(health)

    Core:SmoothBar(health)

    Core.CreateHealthBorder(health, 1)
    Core.CreateShadow(health, 5)

    if frame.mystyle == "Pet" and DB.MyClass == "HUNTER" then
        frame:RegisterEvent("UNIT_HAPPINESS", function(self)
            self.Health:ForceUpdate()
            if self.Power then self.Power:ForceUpdate() end
        end)
    end
    frame.Health = health
    frame.Health.bg = background
    frame.Health.PostUpdate = UF.HealthPostUpdate
end

function UF:UpdateFrameNameTag(frame)
    if not frame then return end
	local name = frame.nameText
	if not name then return end

	local mystyle = frame.mystyle

	local colorNameTag = "[color][abbrevname]"

	if mystyle == "Player" then
		frame:Tag(name, colorNameTag.."[afkdnd]")
	elseif mystyle == "Target" then
		frame:Tag(name, "[fulllevel] "..colorNameTag.."[afkdnd]")
    elseif UF.IsPartyOrRaid(frame) then
		frame:Tag(name, colorNameTag)
	elseif mystyle == "Arena" then
		frame:Tag(name, colorNameTag)
    elseif mystyle == "Focus"  or mystyle == "ToT" or mystyle == "FocusTarget" then
        frame:Tag(name, "[color][abbrevname:short]")
	else
		frame:Tag(name, "[nplevel]"..colorNameTag)
	end

	name:UpdateTag()
    UF:UpdateFrameNameVisibility(frame)
end

function UF:UpdatePartyAndRaidNameAnchor(frame)
    local name = frame.Name
	if not name then return end

	name:ClearAllPoints()

	local roleIcon = frame.GroupRoleIndicator
	if roleIcon and not roleIcon.hideDamageRole then
		name:SetPoint("LEFT", roleIcon, "RIGHT", 0, 0)
	else
		name:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -2)
	end
end

function UF:SetPartyAndRaidName(name, frame)
    frame.Name = name

    local fontSize = Config.DB["UFs"][frame.mystyle.."FontSize"]
    local font, _, flags = name:GetFont()
    name:SetFont(font, fontSize, flags)
	name:SetJustifyH("LEFT")

	UF:UpdatePartyAndRaidNameAnchor(frame)
end

local function CreateNameText(frame, textFrame)
    local fontSize = Config.DB["UFs"][frame.mystyle.."FontSize"]
    local name = Core.CreateFontString(textFrame, fontSize)
    frame.nameText = name
	name:SetJustifyH("LEFT")

    if UF.IsPlayerOrTarget(frame) then
        name:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", Config.DB.UFs.PlayerNameOffset, 0)
    elseif UF.IsPartyOrRaid(frame)  then
        UF:SetPartyAndRaidName(name, frame)
    else
        local yOffset = Config.DB.UFs[frame.mystyle.."NameOffset"] or 0
        name:SetPoint("LEFT", frame, "LEFT", 2, yOffset)
    end

    UF:UpdateFrameNameTag(frame)
end

function UF:UpdateFrameNameVisibility(frame)
    local hideFrameName = Config.DB["UFs"]["Hide"..frame.mystyle.."Name"]
    if hideFrameName == nil then return end

    if hideFrameName then
        frame.nameText:Hide()
    else
        frame.nameText:Show()
    end
end

function UF:UpdateFrameHealthTag(frame)
    if UF.IsPartyOrRaid(frame) then return end

    local valueType = UF.VariousTagIndex[Config.DB["UFs"][frame.mystyle.."HPTag"]]

	frame:Tag(frame.healthValue, "[VariousHP("..valueType..")]")
    frame.healthValue:UpdateTag()
end

local function CreateHealthText(frame, textFrame)
    local fontSize = Config.DB["UFs"][frame.mystyle.."FontSize"]
    local healthText = Core.CreateFontString(textFrame, fontSize)

    if UF.IsPlayerOrTarget(frame) then
        healthText:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 0)
    elseif UF.IsPartyOrRaid(frame) then
        frame:Tag(healthText, "[raidhp]")
        healthText:ClearAllPoints()
        healthText:SetPoint("BOTTOM", 0, 5)
        healthText:SetJustifyH("CENTER")
        healthText:SetScale(Config.DB["UFs"]["RaidTextScale"])
    else
        healthText:SetPoint("RIGHT", frame, "RIGHT", 0, 0)
    end

    frame.healthValue = healthText

    if UF.IsPlayerOrTarget(frame) then
        local percentHPText = Core.CreateFontString(textFrame, fontSize - 2)
        frame.percentHealthValue = percentHPText

        percentHPText:SetPoint("RIGHT", frame.Health:GetStatusBarTexture())
        frame:Tag(percentHPText, "[VariousHP(cleanpercent)]")
    end

    UF:UpdateFrameHealthTag(frame)
end

function UF:CreateHealthAndNameText(frame)
	local textFrame = CreateFrame("Frame", nil, frame)
	textFrame:SetAllPoints(frame.Health)

    CreateNameText(frame, textFrame)
    CreateHealthText(frame, textFrame)
end

-- Let the native calculator control visibility before the tag rounds the text.
local percentAlpha = C_CurveUtil.CreateCurve()
percentAlpha:SetType(Enum.LuaCurveType.Step)
percentAlpha:AddPoint(0, 1)
percentAlpha:AddPoint(1, 0)

function UF.HealthPostUpdate(element, unit, cur, max)
    local percentText = element.__owner.percentHealthValue
    if percentText then
        percentText:SetAlpha(element.values:EvaluateCurrentHealthPercent(percentAlpha))
    end
    if element.predictionOverlay then UF.UpdatePredictionVisibility(element, unit) end
    if Config.DB["General"]["ClassColoredUFs"] then
        UF.HealthPostUpdateClassColored(element, unit, cur, max)
    else
        UF.HealthPostUpdateDarkMode(element, unit, cur, max)
    end
end

function UF.HealthPostUpdateClassColored(element, unit, cur, max)
    local self = element.__owner

    local disconnected = not UnitIsConnected(unit)
    local dead = UnitIsDead(unit)
    local ghost = UnitIsGhost(unit)

    if disconnected or dead or ghost then
        element:SetValue(max, element.smoothing)
        if disconnected then
            element:SetStatusBarColor(0, 0, 0, 0.6)
        elseif ghost then
            element:SetStatusBarColor(1, 1, 1, 0.6)
        elseif dead then
            element:SetStatusBarColor(1, 0, 0, 0.7)
        end
        element.bg:SetVertexColor(0.5, 0.5, 0.5, 0.3)
        return
    end

    local color = Core.GetUnitFrameColor(unit, self.colors)
    if unit == "pet" and DB.MyClass == "HUNTER" then
        color = self.colors.happiness[C_PetInfo.GetPetHappiness()] or color
    end
    local r, g, b = color:GetRGB()

    element:SetStatusBarColor(.1, .1, .1, 0.7)
    element.bg:SetVertexColor(r, g, b, 0.35)
end

function UF.HealthPostUpdateDarkMode(element, unit, cur, max)
    local disconnected = not UnitIsConnected(unit)
    local dead = UnitIsDead(unit)
    local ghost = UnitIsGhost(unit)

    if disconnected or dead or ghost then
        element:SetValue(max, element.smoothing)
        if disconnected then
            element:SetStatusBarColor(0.35, 0.45, 0.7, 0.6)
        elseif ghost then
            element:SetStatusBarColor(1, 1, 1, 0.6)
        elseif dead then
            element:SetStatusBarColor(1, 0, 0, 0.7)
        end
        element.bg:SetVertexColor(0.5, 0.5, 0.5, 0.3)
        return
    end

    element:SetStatusBarColor(0, 0, 0, 0.85)
    element.bg:SetVertexColor(1, 1, 1, 0.25)
end

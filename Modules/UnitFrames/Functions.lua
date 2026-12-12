local _, ns = ...
local Core, Config, L, DB = unpack(ns)

local oUF = ns.oUF
local UF = Core:RegisterModule("UnitFrames")

UF.VariousTagIndex = {
	[1] = "",
	[2] = "currentpercent",
	[3] = "currentmax",
	[4] = "current",
	[5] = "percent",
	[6] = "loss",
	[7] = "losspercent",
}

function UF:SetUnitFrameSize(frame)
    local unit = frame.mystyle

    local width
    local height
    if UF.IsPlayerOrTarget(frame) then
        width = Config.DB["UFs"]["PlayerWidth"]
        height = Config.DB["UFs"]["PlayerHeight"]
	elseif frame.raidLayout then
		width = Config.DB["UFs"][frame.raidLayout.."Width"]
		height = Config.DB["UFs"][frame.raidLayout.."Height"]
	else
        width = Config.DB["UFs"][unit.."Width"]
		height = Config.DB["UFs"][unit.."Height"]
    end

    frame:SetSize(width, height)
end

function UF.HidePower(frame)
    local mystyle = frame.mystyle
	return Config.DB["UFs"]["Hide"..mystyle.."Power"]
end

function UF.IsPlayerOrTarget(frame)
    return frame.mystyle == "Player" or frame.mystyle == "Target"
end

function UF.IsPartyOrRaid(frame)
    return frame.mystyle == "Party" or frame.mystyle == "Raid"
end

local function UpdateUnitTooltip(frame)
	local unit = frame.__unit
	if frame.disableTooltip or issecretvalue(unit) or type(unit) ~= "string" or not UnitExists(unit) or C_Secrets.ShouldUnitIdentityBeSecret(unit) then
		frame.UpdateTooltip = nil
		if GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
		return
	end

	GameTooltip_SetDefaultAnchor(GameTooltip, frame)
	if GameTooltip:SetUnit(unit, frame.hideStatusOnTooltip) then
		GameTooltip_AddBlankLineToTooltip(GameTooltip)
		GameTooltip_AddInstructionLine(GameTooltip, UNIT_POPUP_RIGHT_CLICK)
		frame.UpdateTooltip = UpdateUnitTooltip
	else
		frame.UpdateTooltip = nil
	end
end

local function UF_OnEnter(frame)
	UpdateUnitTooltip(frame)
	frame.Highlight:Show()
end

local function UF_OnLeave(frame)
	frame.UpdateTooltip = nil
	if GameTooltip:IsOwned(frame) then GameTooltip:FadeOut() end
	frame.Highlight:Hide()
end

function UF:CreateHeader(frame, onKeyDown)
	local highlight = frame:CreateTexture(nil, "OVERLAY")
	highlight:SetAllPoints()
	highlight:SetTexture("Interface\\PETBATTLES\\PetBattle-SelectedPetGlow")
	highlight:SetTexCoord(0, 1, .5, 1)
	highlight:SetVertexColor(.5, .5, .5, .1)
	highlight:SetBlendMode("ADD")
	highlight:Hide()
	frame.Highlight = highlight

	frame:RegisterForClicks(onKeyDown and "AnyDown" or "AnyUp")
	frame:HookScript("OnEnter", UF_OnEnter)
	frame:HookScript("OnLeave", UF_OnLeave)
end

local textScaleFrames = {
	["Player"] = true,
	["Target"] = true,
	["Focus"] = true,
	["Pet"] = true,
	["ToT"] = true,
	["FocusTarget"] = true,
	["Boss"] = true,
	["Arena"] = true,
}

function UF:UpdateTextScale()
	local scale = Config.DB["UFs"]["UFTextScale"]
	for _, frame in pairs(oUF.objects) do
		local style = frame.mystyle
		if style and textScaleFrames[style] then
			frame.nameText:SetScale(scale)
			frame.healthValue:SetScale(scale)
			if frame.powerText then frame.powerText:SetScale(scale) end
			local castbar = frame.Castbar
			if castbar then
				if castbar.Text then castbar.Text:SetScale(scale) end
				if castbar.Time then castbar.Time:SetScale(scale) end
				if castbar.Lag then castbar.Lag:SetScale(scale) end
			end
			--UF:UpdateHealthBarColor(frame, true)
			UF:UpdatePowerBarColor(frame, true)
			UF.UpdateFrameNameTag(frame)
		end
	end
end

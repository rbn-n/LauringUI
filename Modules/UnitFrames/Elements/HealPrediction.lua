local _, ns = ...
local Core, _, _, DB = unpack(ns)
local UF = Core:GetModule("UnitFrames")

local function CreatePredictionBar(overlay, previousTexture, blue)
	local bar = CreateFrame("StatusBar", nil, overlay)
	bar:SetPoint("TOPLEFT", previousTexture, "TOPRIGHT")
	bar:SetPoint("BOTTOMLEFT", previousTexture, "BOTTOMRIGHT")
	bar:SetWidth(1) -- oUF updates the width to match Health.
	bar:SetStatusBarTexture(DB.StatusBarTexture)
	bar:SetStatusBarColor(0, 1, blue, .5)
	bar:SetValue(0)
	return bar
end

function UF.UpdatePredictionVisibility(health, unit)
	health.predictionOverlay:SetShown(not UnitIsDeadOrGhost(unit))
end

function UF:CreateHealPrediction(frame)
	local health = frame.Health
	local overlay = CreateFrame("Frame", nil, health)
	overlay:SetAllPoints(health)
	overlay:SetClipsChildren(true)
	overlay:SetFrameLevel(health:GetFrameLevel())

	health.predictionOverlay = overlay
	health.HealingPlayer = CreatePredictionBar(overlay, health:GetStatusBarTexture(), 0)
	health.HealingOther = CreatePredictionBar(overlay, health.HealingPlayer:GetStatusBarTexture(), 1)
	health.incomingHealClampMode = Enum.UnitIncomingHealClampMode.MissingHealth
	health.incomingHealOverflow = 1
	health.healAbsorbMode = Enum.UnitHealAbsorbMode.Total
end

local _, ns = ...
local Core, Config, _, DB = unpack(ns)
local UF = Core:GetModule("UnitFrames")

local colors = {}
for name, color in pairs(DB.DebuffHighlightColors) do
	colors[name] = CreateColor(color.r, color.g, color.b, .5)
end

local function CreateHighlight(element, _, button)
	button:SetAllPoints(element.__owner.Health)
	button:EnableMouse(false)
	local overlay = button:CreateTexture(nil, "OVERLAY")
	overlay:SetAllPoints()
	overlay:SetTexture("Interface\\Buttons\\WHITE8x8")
	overlay:SetBlendMode("ADD")
	button:AddDispelTypeTexture(overlay, {
		style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
		showWhenHarmful = true, customDispelColorMap = colors,
	})
end

function UF:CreateDebuffHighlight(frame)
	local element = frame:CreateAurasElement()
	element:SetPoint("TOPLEFT", frame.Health)
	element:SetSize(1, 1)
	element:SetFrameLevel(frame.Health:GetFrameLevel() + 1)
	element.slot = element:AddSlot("HARMFUL|RAID", {CreateButton = CreateHighlight,
		sortMethod = AuraContainerSortMethod.AuraInstanceIDOnly})
	element:SetAuraSlotEnabled(element.slot, Config.DB.UFs.EnableDebuffHighlight)
	frame.DebuffHighlight = element
end

function UF:ToggleDebuffHighlight()
	for _, frame in ipairs(ns.oUF.objects) do
		local element = frame.DebuffHighlight
		if element then element:SetAuraSlotEnabled(element.slot, Config.DB.UFs.EnableDebuffHighlight) end
	end
end

local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local Tooltip = Core:GetModule("Tooltips")

local gsub, unpack, strfind = gsub, unpack, strfind
local GetSpellTexture = C_Spell.GetSpellTexture
local newString = "0:0:64:64:5:59:5:59"

function Tooltip:SetupTooltipIcon(icon)
	local title = icon and _G[self:GetName().."TextLeft1"]
	local titleText = title and title:GetText()
	if not issecretvalue(titleText) and titleText then
		local prefix = ("|T%s:20:20:"..newString..":20|t "):format(icon)
		if titleText:sub(1, #prefix) ~= prefix then title:SetText(prefix..titleText) end
	end

	for i = 2, self:NumLines() do
		local line = _G[self:GetName().."TextLeft"..i]
		if not line then break end
		local text = line:GetText()
		if not issecretvalue(text) and text and text ~= " " and not strfind(text, "UI%-CharacterCreate%-Classes") then
			local newText, count = gsub(text, "|T([^:]-):[%d+:]+|t", "|T%1:14:14:"..newString.."|t")
			if count > 0 then line:SetText(newText) end
		end
	end
end

function Tooltip:HookTooltipSetItem(data)
	if data.id then Tooltip.SetupTooltipIcon(self, C_Item.GetItemIconByID(data.id)) end
end

function Tooltip:HookTooltipSetSpell(data)
	if data.id then Tooltip.SetupTooltipIcon(self, GetSpellTexture(data.id)) end
end

function Tooltip:HookTooltipMethod()
	Tooltip:RegisterDataCallback(self, Enum.TooltipDataType.Item, Tooltip.HookTooltipSetItem)
	Tooltip:RegisterDataCallback(self, Enum.TooltipDataType.Spell, Tooltip.HookTooltipSetSpell)
end

local function updateBackdropColor(self, r, g, b)
	self:GetParent().bg:SetBackdropBorderColor(r, g, b)
end

local function resetBackdropColor(self)
	self:GetParent().bg:SetBackdropBorderColor(0, 0, 0)
end

function Tooltip:ReskinRewardIcon()
	self.Icon:SetTexCoord(unpack(DB.TexCoord))
	self.bg = Core.CreateBackdropFrame(self, 0)
	Core.AnchorOutside(self.bg, self.Icon)

	local iconBorder = self.IconBorder
	iconBorder:SetAlpha(0)
	hooksecurefunc(iconBorder, "SetVertexColor", updateBackdropColor)
	hooksecurefunc(iconBorder, "Hide", resetBackdropColor)
end

function Tooltip:ReskinTooltipIcons()
	Tooltip.HookTooltipMethod(GameTooltip)
	Tooltip.HookTooltipMethod(ItemRefTooltip)

	Tooltip:RegisterDataCallback(GameTooltip, Enum.TooltipDataType.UnitAura, function(self)
		Tooltip.SetupTooltipIcon(self)
	end)

	-- Tooltip rewards icon
	Tooltip.ReskinRewardIcon(EmbeddedItemTooltip.ItemTooltip)
end
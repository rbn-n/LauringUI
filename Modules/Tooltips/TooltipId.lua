local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local Tooltip = Core:GetModule("Tooltips")


local strmatch, format, tonumber, select, strfind = string.match, string.format, tonumber, select, string.find
local BAGSLOT, BANK = BAGSLOT, BANK
local SELL_PRICE_TEXT = format("|cffffffff%s%s%%s|r", SELL_PRICE, HEADER_COLON)
local ITEM_LEVEL_STR = gsub(ITEM_LEVEL_PLUS, "%+", "")
ITEM_LEVEL_STR = format("|cffffd100%s|r|n%%s", ITEM_LEVEL_STR)

local types = {
	spell = SPELLS.."ID:",
	item = ITEMS.."ID:",
	quest = QUESTS_LABEL.."ID:",
	talent = TALENT.."ID:",
	achievement = ACHIEVEMENTS.."ID:",
	currency = CURRENCY.."ID:",
	azerite = L["Trait"].."ID:",
}

local function CreateIcon(index)
	return format("|TInterface\\MoneyFrame\\UI-%sIcon:14:14:0:0|t", index)
end

local function SetupMoneyString(money)
	local g, s, c = floor(money/1e4), floor(money/100) % 100, money % 100
	local str = ""
	if g > 0 then str = str.." "..g..CreateIcon("Gold") end
	if s > 0 then str = str.." "..s..CreateIcon("Silver") end
	if c > 0 then str = str.." "..c..CreateIcon("Copper") end

	return str
end

function Tooltip:UpdateItemSellPrice(data)
	local lines = data.lines
	if issecretvalue(lines) or not lines or not canaccesstable(lines) then return end
	for _, line in ipairs(lines) do
		if issecretvalue(line) or not canaccesstable(line) or issecretvalue(line.type) or line.type == Enum.TooltipDataLineType.SellPrice then return end
	end
	local frame = Tooltip:GetMouseFocus()
	if not frame then return end
	if frame:IsForbidden() then return end -- Forbidden on blizz store

	local name = frame:GetName()
	if frame.showSellPrice or frame.objectType or name and (strfind(name, "TradeSkill") or strfind(name, "Character")) then
		local link = select(2, self:GetItem())
		if not issecretvalue(link) and link then
			local price = select(11, C_Item.GetItemInfo(link))
			if price and price > 0 then
				local cost = (tonumber(scrubsecretvalues(frame.count)) or 1) * price
				self:AddLine(format(SELL_PRICE_TEXT, SetupMoneyString(cost)))
			end
		end
		frame.showSellPrice = true
	end
end

function Tooltip:AddLineForID(id, linkType, noadd, data)
	for i = 1, self:NumLines() do
		local line = _G[self:GetName().."TextLeft"..i]
		if not line then break end
		local text = line:GetText()
		if not issecretvalue(text) and text == linkType then return end
	end

	if linkType == types.item then
		Tooltip.UpdateItemSellPrice(self, data)
	end

	if not noadd then self:AddLine(" ") end

	if linkType == types.item then
		local bagCount = C_Item.GetItemCount(id)
		local bankCount = C_Item.GetItemCount(id, true) - bagCount
		local itemStackCount = select(8, C_Item.GetItemInfo(id))
		if bankCount > 0 then
			self:AddDoubleLine(BAGSLOT.."/"..BANK..":", DB.InfoColor..bagCount.."/"..bankCount)
		elseif bagCount > 0 then
			self:AddDoubleLine(BAGSLOT..":", DB.InfoColor..bagCount)
		end
		if itemStackCount and itemStackCount > 1 then
			self:AddDoubleLine(L["Stack Cap"]..":", DB.InfoColor..itemStackCount)
		end
	end

	self:AddDoubleLine(linkType, format(DB.InfoColor.."%s|r", id))
	self:Show()
end

function Tooltip:SetHyperLinkID(link)
	if self:IsForbidden() or issecretvalue(link) then return end
	local linkType, id = strmatch(link, "^(%a+):(%d+)")
	if not linkType or not id then return end

	if linkType == "enchant" or linkType == "trade" then
		Tooltip.AddLineForID(self, id, types.spell)
	elseif linkType == "talent" then
		Tooltip.AddLineForID(self, id, types.talent, true)
	elseif linkType == "quest" then
		Tooltip.AddLineForID(self, id, types.quest)
	elseif linkType == "achievement" then
		Tooltip.AddLineForID(self, id, types.achievement)
	end
end

function Tooltip:SetupTooltipID()
	hooksecurefunc(GameTooltip, "SetHyperlink", Tooltip.SetHyperLinkID)
	hooksecurefunc(ItemRefTooltip, "SetHyperlink", Tooltip.SetHyperLinkID)

	local function showID(tip, data)
		if data.id then
			local kind = data.type
			local label = kind == Enum.TooltipDataType.Item and types.item
				or kind == Enum.TooltipDataType.Currency and types.currency or types.spell
			Tooltip.AddLineForID(tip, data.id, label, nil, data)
		end
	end
	for _, tip in ipairs({GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2, ItemRefShoppingTooltip1, ItemRefShoppingTooltip2}) do
		Tooltip:RegisterDataCallback(tip, Enum.TooltipDataType.Item, showID)
	end
	for _, tip in ipairs({GameTooltip, ItemRefTooltip}) do
		Tooltip:RegisterDataCallback(tip, Enum.TooltipDataType.Spell, showID)
		Tooltip:RegisterDataCallback(tip, Enum.TooltipDataType.Currency, showID)
	end
	hooksecurefunc(GameTooltip, "SetUnitAura", function(tip, unit, index, filter)
		if tip:IsForbidden() or hasanysecretvalues(unit, index, filter) or C_Secrets.ShouldAurasBeSecret() then return end
		local aura = C_UnitAuras.GetAuraDataByIndex(unit, index, filter)
		if issecretvalue(aura) or not aura or not canaccesstable(aura) then return end
		local caster = scrubsecretvalues(aura.sourceUnit)
		if caster and not C_Secrets.ShouldUnitIdentityBeSecret(caster) then
			local name = GetUnitName(caster, true)
			if name then tip:AddDoubleLine(L["From"]..":", Core.HexRGB(Core.UnitColor(caster))..name) end
		end
	end)
end

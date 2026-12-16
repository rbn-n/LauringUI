local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local QoL = Core:GetModule("QoL")

local pairs, select, next, wipe = pairs, select, next, wipe
local UnitGUID, GetItemInfo = UnitGUID, C_Item.GetItemInfo
local GetContainerItemLink = C_Container.GetContainerItemLink
local GetInventoryItemLink = GetInventoryItemLink
local GetTradePlayerItemLink, GetTradeTargetItemLink = GetTradePlayerItemLink, GetTradeTargetItemLink
local showLevels, showQuality

local inspectSlots = {
	"Head",
	"Neck",
	"Shoulder",
	"Shirt",
	"Chest",
	"Waist",
	"Legs",
	"Feet",
	"Wrist",
	"Hands",
	"Finger0",
	"Finger1",
	"Trinket0",
	"Trinket1",
	"Back",
	"MainHand",
	"SecondaryHand",
	"Ranged",
}

function QoL:GetSlotAnchor(index)
	if not index then return end

	if index <= 5 or index == 9 or index == 15 then
		return "BOTTOMLEFT", 40, 20
	elseif index == 16 then
		return "BOTTOMRIGHT", -40, 2
	elseif index == 17 then
		return "BOTTOMLEFT", 40, 2
	else
		return "BOTTOMRIGHT", -40, 20
	end
end

function QoL:CreateItemTexture(slot, relF, x, y)
	local icon = slot:CreateTexture()
	icon:SetPoint(relF, x, y)
	icon:SetSize(14, 14)
	icon.bg = Core.ApplyItemIconStyle(icon)
	icon.bg:SetFrameLevel(3)
	icon.bg:Hide()

	return icon
end

function QoL:CreateColorBorder()
	local frame = CreateFrame("Frame", nil, self)
	frame:SetAllPoints()
	self.colorBG = Core.CreatePixelShadow(frame, 2)
	self.colorBG:SetFrameLevel(5)
end

function QoL:CreateItemString(frame, strType)
	if frame.fontCreated then return end

	for index, slot in pairs(inspectSlots) do
        local slotFrame = _G[strType..slot.."Slot"]
        slotFrame.iLvlText = Core.CreateFontString(slotFrame, DB.Font[2] -2)
        slotFrame.iLvlText:ClearAllPoints()
        slotFrame.iLvlText:SetPoint("BOTTOMLEFT", slotFrame, 1, 1)

        local relF, x, _ = QoL:GetSlotAnchor(index)
        slotFrame.enchantText = Core.CreateFontString(slotFrame, DB.Font[2] -2)
        slotFrame.enchantText:ClearAllPoints()
        slotFrame.enchantText:SetPoint("TOPRIGHT", slotFrame, 1, 1)
        slotFrame.enchantText:SetTextColor(0, 1, 0)

        for i = 1, 5 do
            local offset = (i-1)*18 + 5
            local iconX = x > 0 and x+offset or x-offset
            local iconY = index > 15 and 20 or 2
            slotFrame["textureIcon"..i] = QoL:CreateItemTexture(slotFrame, relF, iconX, iconY)
        end
	end

	frame.fontCreated = true
end

function QoL:ItemBorderSetColor(slotFrame, r, g, b)
	if slotFrame.colorBG then
		slotFrame.colorBG:SetBackdropBorderColor(r, g, b)
	end
	if slotFrame.bg then
		slotFrame.bg:SetBackdropBorderColor(r, g, b)
	end
end

function QoL:ItemLevel_SetupLevel(frame, strType, unit)
	if not UnitExists(unit) then return end

	if showLevels then QoL:CreateItemString(frame, strType) end

	for index, slot in pairs(inspectSlots) do
		local slotFrame = _G[strType..slot.."Slot"]
		local quality = GetInventoryItemQuality(unit, index)
		local color = not issecretvalue(quality) and DB.QualityColors[quality]
		if showQuality then
			if not slotFrame.colorBG then QoL.CreateColorBorder(slotFrame) end
			if color then
				QoL:ItemBorderSetColor(slotFrame, color.r, color.g, color.b)
			else
				QoL:ItemBorderSetColor(slotFrame, 0, 0, 0)
			end
		end
		if showLevels then
			slotFrame.iLvlText:SetText("")
			slotFrame.enchantText:SetText("")
			for i = 1, 5 do
				local texture = slotFrame["textureIcon"..i]
				texture:SetTexture(nil)
				texture.bg:Hide()
			end
			if color and quality > 1 then
				local link = GetInventoryItemLink(unit, index)
				local level = not issecretvalue(link) and link and C_Item.GetDetailedItemLevelInfo(link)
				if not issecretvalue(level) and level and level > 1 then
					slotFrame.iLvlText:SetText(level)
					slotFrame.iLvlText:SetTextColor(color.r, color.g, color.b)
				end
			end
		end
	end
end

function QoL:ItemLevel_UpdatePlayer()
	QoL:ItemLevel_SetupLevel(CharacterFrame, "Character", "player")
end

local function GetItemSlotLevel(unit, index)
	local link = GetInventoryItemLink(unit, index)
	if issecretvalue(link) then return end
	if link then return C_Item.GetDetailedItemLevelInfo(link) end
	if not GetInventoryItemTexture(unit, index) then return 0 end
end

-- P1 174,187,200,213
-- P2 200,213,226,239
-- P3 200,226,239,252
-- P4 200,246,259,272
local function GetILvlTextColor(level)
	if level >= 510 then
		return 1, .5, 0
	elseif level >= 489 then
		return .63, .2, .93
	elseif level >= 346 then
		return 0, .43, .87
	elseif level >= 463 then
		return .12, 1, 0
	else
		return 1, 1, 1
	end
end

function QoL:UpdateUnitILvl(unit, text)
	if not text then return end

	local total = 0
	for index = 1, 15 do
		if index ~= 4 then
			local level = GetItemSlotLevel(unit, index)
			if not level then text:SetText("") return end
			if level > 0 then
				total = total + level
			end
		end
	end

	local mainhand = GetItemSlotLevel(unit, 16)
	local offhand = GetItemSlotLevel(unit, 17)
	local ranged = GetItemSlotLevel(unit, 18)

	--[[
 		Note: We have to unify iLvl with others who use MerInspect,
		 although it seems incorrect for Hunter with two melee weapons.
	]]
	if not mainhand or not offhand or not ranged then text:SetText("") return end
	if mainhand > 0 and offhand > 0 then
		total = total + mainhand + offhand
	elseif offhand > 0 and ranged > 0 then
		total = total + offhand + ranged
	else
		total = total + max(mainhand, offhand, ranged) * 2
	end

	local average = Core:Round(total/16, 1)
	text:SetFormattedText("iLvl %s", average)
	text:SetTextColor(GetILvlTextColor(average))
end

function QoL:UpdateInspectILvl()
	if not QoL.InspectILvl then return end

	QoL:UpdateUnitILvl(InspectFrame.unit, QoL.InspectILvl)
end

local function UpdateInspect()
	local unit = InspectFrame.unit
	if issecretvalue(unit) or not InspectFrame:IsShown() or not unit then return end
	QoL:ItemLevel_SetupLevel(InspectFrame, "Inspect", unit)
	QoL:UpdateInspectILvl()
end

local function GetItemQualityAndLevel(link)
	local _, _, quality, level, _, _, _, _, _, _, _, classID = GetItemInfo(link)
	level = C_Item.GetDetailedItemLevelInfo(link) or level
	if quality and quality > 1 and level and level > 1 and DB.iLvlClassIDs[classID] then
		return quality, level
	end
end

function QoL:ItemLevel_UpdateMerchant(link)
	if not self.iLvl then
		self.iLvl = Core.CreateFontString(self.ItemButton or _G[self:GetName().."ItemButton"], DB.Font[2]+1, "", false, "BOTTOMLEFT", 1, 1)
	end
	self.iLvl:SetText("")
	self.itemLevelLink = link
	if not link then return end
	local function update()
		if self.itemLevelLink ~= link then return end
		local quality, level = GetItemQualityAndLevel(link)
		if quality then
			local color = DB.QualityColors[quality]
			self.iLvl:SetText(level)
			self.iLvl:SetTextColor(color.r, color.g, color.b)
		end
	end
	local item = Item:CreateFromItemLink(link)
	if item:IsItemDataCached() then update() else item:ContinueOnItemLoad(update) end
end

function QoL.ItemLevel_UpdateTradePlayer(index)
	local button = _G["TradePlayerItem"..index]
	local link = GetTradePlayerItemLink(index)
	QoL.ItemLevel_UpdateMerchant(button, link)
end

function QoL.ItemLevel_UpdateTradeTarget(index)
	local button = _G["TradeRecipientItem"..index]
	local link = GetTradeTargetItemLink(index)
	QoL.ItemLevel_UpdateMerchant(button, link)
end

local itemCache = {}
local CHAT = Core:GetModule("Chat")

function QoL.ItemLevel_ReplaceItemLink(link, name)
	if not link then return end

	local modLink = itemCache[link]
	if not modLink then
		local itemLevel = C_Item.GetDetailedItemLevelInfo(link)
		if itemLevel then
			modLink = gsub(link, "|h%[(.-)%]|h", "|h("..itemLevel..CHAT.IsItemWithGem(link)..")"..name.."|h")
			itemCache[link] = modLink
		end
	end
	return modLink
end

function QoL:GuildNewsButtonOnClick(btn)
	if self.isEvent or not self.playerName then return end
	if btn == "LeftButton" and IsShiftKeyDown() then
		if MailFrame:IsShown() then
			MailFrameTab_OnClick(nil, 2)
			SendMailNameEditBox:SetText(self.playerName)
			SendMailNameEditBox:HighlightText()
		else
			local editBox = ChatEdit_ChooseBoxForSend()
			local hasText = (editBox:GetText() ~= "")
			ChatEdit_ActivateChat(editBox)
			editBox:Insert(self.playerName)
			if not hasText then editBox:HighlightText() end
		end
	end
end

function QoL:ItemLevel_ReplaceGuildNews(_, _, playerName)
	self.playerName = playerName

	local newText = gsub(self.text:GetText(), "(|Hitem:%d+:.-|h%[(.-)%]|h)", QoL.ItemLevel_ReplaceItemLink)
	if newText then
		self.text:SetText(newText)
	end

	if not self.hooked then
		self.text:SetFontObject(Game13Font)
		self:HookScript("OnClick", QoL.GuildNewsButtonOnClick) -- copy name by key shift
		self.hooked = true
	end
end

function QoL:ItemLevel_FlyoutUpdate(bag, slot, quality)
	if not self.iLvl then
		self.iLvl = Core.CreateFontString(self, DB.Font[2]+1, "", false, "BOTTOMLEFT", 1, 1)
	end

	if quality and quality <= 1 then return end

	local link, level
	if bag then
		link = GetContainerItemLink(bag, slot)
		level = Core.GetItemLevel(link, bag, slot)
	else
		link = GetInventoryItemLink("player", slot)
		level = Core.GetItemLevel(link, "player", slot)
	end

	if not quality then
		quality = select(3, GetItemInfo(link))
	end

	local color = DB.QualityColors[quality or 0]
	self.iLvl:SetText(level)
	self.iLvl:SetTextColor(color.r, color.g, color.b)
	QoL:ItemBorderSetColor(self, color.r, color.g, color.b)
end

function QoL:ItemLevel_FlyoutSetup()
	if self.iLvl then self.iLvl:SetText("") end

	local location = self.location
	if not location then return end

	if tonumber(location) then
		if location >= EQUIPMENTFLYOUT_FIRST_SPECIAL_LOCATION then return end

		local _, _, bags, slot, bag = EquipmentManager_UnpackLocation(location)
		local itemLocation = self:GetItemLocation()

		local quality = itemLocation and C_Item.GetItemQuality(itemLocation)
		if bags then
			QoL.ItemLevel_FlyoutUpdate(self, bag, slot, quality)
		else
			QoL.ItemLevel_FlyoutUpdate(self, nil, slot, quality)
		end
	else
		local itemLocation = self:GetItemLocation()
		local quality = itemLocation and C_Item.GetItemQuality(itemLocation)
		if itemLocation:IsBagAndSlot() then
			local bag, slot = itemLocation:GetBagAndSlot()
			QoL.ItemLevel_FlyoutUpdate(self, bag, slot, quality)
		elseif itemLocation:IsEquipmentSlot() then
			local slot = itemLocation:GetEquipmentSlot()
			QoL.ItemLevel_FlyoutUpdate(self, nil, slot, quality)
		end
	end
end

function QoL:ShowItemLevel()
	if QoL.itemLevelInitialized then return end
	showLevels, showQuality = Config.DB.QoL.ShowItemLevel, Config.DB.QoL.ShowItemQuality
	if not showLevels and not showQuality then return end
	QoL.itemLevelInitialized = true

	EventUtil.ContinueOnAddOnLoaded("Blizzard_UIPanels_Game", function()
		CharacterFrame:HookScript("OnShow", QoL.ItemLevel_UpdatePlayer)
		local function refreshPlayer()
			if CharacterFrame:IsShown() then QoL:ItemLevel_UpdatePlayer() end
		end
		Core:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", refreshPlayer)
		Core:RegisterEvent("ITEM_DATA_LOAD_RESULT", refreshPlayer)
		refreshPlayer()
		if not showLevels then return end
		hooksecurefunc("MerchantFrameItem_UpdateQuality", QoL.ItemLevel_UpdateMerchant)
		hooksecurefunc("TradeFrame_UpdatePlayerItem", QoL.ItemLevel_UpdateTradePlayer)
		hooksecurefunc("TradeFrame_UpdateTargetItem", QoL.ItemLevel_UpdateTradeTarget)
	end)

	EventUtil.ContinueOnAddOnLoaded("Blizzard_InspectUI", function()
		if showLevels then
			QoL.InspectILvl = Core.CreateFontString(InspectPaperDollFrame, 15)
			QoL.InspectILvl:ClearAllPoints()
			QoL.InspectILvl:SetPoint("TOP", InspectLevelText, "BOTTOM", 0, -4)
		end
		InspectFrame:HookScript("OnShow", UpdateInspect)
		Core:RegisterEvent("INSPECT_READY", function(_, guid)
			local unit = InspectFrame.unit
			if not hasanysecretvalues(guid, unit) and unit and scrubsecretvalues(UnitGUID(unit)) == guid then UpdateInspect() end
		end)
		Core:RegisterEvent("UNIT_INVENTORY_CHANGED", function(_, unit)
			if not hasanysecretvalues(unit, InspectFrame.unit) and unit == InspectFrame.unit then UpdateInspect() end
		end)
		Core:RegisterEvent("ITEM_DATA_LOAD_RESULT", UpdateInspect)
		UpdateInspect()
	end)

end

QoL:RegisterQoL("GearInfo", QoL.ShowItemLevel)
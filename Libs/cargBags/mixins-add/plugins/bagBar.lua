--[[
	cargBags: An inventory framework addon for World of Warcraft

	Copyright (C) 2010  Constantin "Cargor" Schomburg <xconstruct@gmail.com>

	cargBags is free software; you can redistribute it and/or
	modify it under the terms of the GNU General Public License
	as published by the Free Software Foundation; either version 2
	of the License, or (at your option) any later version.

	cargBags is distributed in the hope that it will be useful,
	but WITHOUT ANY WARRANTY; without even the implied warranty of
	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
	GNU General Public License for more details.

	You should have received a copy of the GNU General Public License
	along with cargBags; if not, write to the Free Software
	Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.

DESCRIPTION
	A collection of buttons for the bags.

	The buttons are not positioned automatically, use the standard-
	function :LayoutButtons() for this

DEPENDENCIES
	mixins/api-common
	mixins/parseBags (optional)
	base-add/filters.sieve.lua (optional)

CALLBACKS
	BagButton:OnCreate(bagID)
]]

local addon, ns = ...
local cargBags = ns.cargBags
local Implementation = cargBags.classes.Implementation

local ContainerIDToInventoryID = C_Container.ContainerIDToInventoryID

function Implementation:GetBagButtonClass()
	return self:GetClass("BagButton", true, "BagButton")
end

local BagButton = cargBags:NewClass("BagButton", nil, "Button")

-- Default attributes
BagButton.bgTex = [[Interface\Paperdoll\UI-PaperDoll-Slot-Bag]]
BagButton.itemFadeAlpha = 0.1

local buttonNum = 0
function BagButton:Create(bagID, bar)
	buttonNum = buttonNum + 1
	local button = CreateFrame("ItemButton", addon.."BagButton"..buttonNum, bar, "BackdropTemplate")
	button.bar = bar
	button.implementation = self.implementation
	button.bagId = bagID
	button.isBankBag = cargBags.Storage.BankTab(bagID) ~= nil
	if button.isBankBag then
		button.tabIndex = bagID - Enum.BagIndex.CharacterBankTab_1 + 1
	else
		button.invID = ContainerIDToInventoryID(bagID)
	end
	button:SetID(button.invID or button.tabIndex)
	button:RegisterForDrag("LeftButton", "RightButton")
	button:RegisterForClicks("AnyUp")
	button.Icon = button.icon
	button:SetScript("OnEnter", self.OnEnter)
	button:SetScript("OnLeave", self.OnLeave)
	button:SetScript("OnClick", self.OnClick)
	button:SetScript("OnReceiveDrag", self.OnClick)
	button:SetScript("OnDragStart", self.OnDragStart)
	self.OnCreate(button)
	return button
end

local function highlight(button, func, bagID)
	func(button, not bagID or button.bagId == bagID)
end

function BagButton:OnEnter()
	local hlFunction = self.bar.highlightFunction

	if(hlFunction) then
		if(self.bar.isGlobal) then
			for _, container in pairs(self.implementation.contByID) do
				container:ApplyToButtons(highlight, hlFunction, self.bagId)
			end
		else
			self.bar.container:ApplyToButtons(highlight, hlFunction, self.bagId)
		end
	end

	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	local tab = cargBags.Storage.BankTab(self.bagId)
	if tab then
		GameTooltip:SetText(tab.name)
	elseif self.invID then
		GameTooltip:SetInventoryItem("player", self.invID)
	end
end

function BagButton:OnLeave()
	local hlFunction = self.bar.highlightFunction

	if(hlFunction) then
		if(self.bar.isGlobal) then
			for _, container in pairs(self.implementation.contByID) do
				container:ApplyToButtons(highlight, hlFunction)
			end
		else
			self.bar.container:ApplyToButtons(highlight, hlFunction)
		end
	end

	GameTooltip:Hide()
end

function BagButton:OnClick(btn)
	if InCombatLockdown() then UIErrorsFrame:AddMessage("|cff99ccff"..ERR_NOT_IN_COMBAT) return end -- PutItemInBag is secure in combat

	if not cargBags.Storage.CanMove(self.bagId) then return end
	if GetCursorInfo() then
		if self.isBankBag then
			local location = C_Cursor.GetCursorItem()
			if not location or not location:IsValid() or not C_Bank.IsItemAllowedInBankType(Enum.BankType.Character, location) then return end
			local kind, itemID = GetCursorInfo()
			if kind ~= "item" or not cargBags.Storage.Accepts(self.bagId, itemID) then return end
			local slots = C_Container.GetContainerFreeSlots(self.bagId)
			if slots and slots[1] then C_Container.PickupContainerItem(self.bagId, slots[1]) end
		else
			PutItemInBag(self.invID)
		end
		return
	end

	if btn ~= "RightButton" then return end
	-- Somehow we need to disconnect this from the filter-sieve
	local container = self.bar.container
	if(container and container.SetFilter) then
		if(not self.filter) then
			local bagID = self.bagId
			self.filter = function(i) return i.bagId ~= bagID end
		end
		self.hidden = not self.hidden

		if(self.bar.isGlobal) then
			for _, container in pairs(container.implementation.contByID) do
				container:SetFilter(self.filter, self.hidden)
			end
			container.implementation:OnEvent("BAG_UPDATE", self.bagId)
		else
			container:SetFilter(self.filter, self.hidden)
			container.implementation:OnEvent("BAG_UPDATE", self.bagId)
		end
	end
end

function BagButton:OnDragStart()
	if not InCombatLockdown() and cargBags.Storage.CanMove(self.bagId) then
		if self.isBankBag then
			if self.tabIndex == 1 then return end
			C_Container.PickupContainerItem(Enum.BagIndex.Characterbanktab, self.tabIndex)
		else
			PickupBagFromSlot(self.invID)
		end
	end
end

cargBags:RegisterPlugin("BagBar", function(self, bags)
	local ids = cargBags:ParseBags(bags)
	local bar = CreateFrame("Frame", nil, self)
	bar.container = self
	bar.layouts = cargBags.classes.Container.layouts
	bar.LayoutButtons = cargBags.classes.Container.LayoutButtons
	local class = self.implementation:GetBagButtonClass()
	bar.buttons = {}
	local byID = {}
	local function update()
		local changed = #bar.buttons ~= #ids
		for i, id in ipairs(ids) do
			local button = byID[id]
			if not button then
				button = class:Create(id, bar)
				byID[id] = button
			end
			changed = changed or bar.buttons[i] ~= button
			bar.buttons[i] = button
			button:Show()
			local tab = cargBags.Storage.BankTab(id)
			local texture, locked, itemID
			if tab then
				local info = button.tabIndex > 1 and C_Container.GetContainerItemInfo(Enum.BagIndex.Characterbanktab, button.tabIndex)
				texture = info and info.iconFileID or tab.icon
				locked = info and info.isLocked
				itemID = info and info.itemID
			else
				texture = GetInventoryItemTexture("player", button.invID)
				locked = IsInventoryItemLocked(button.invID)
				itemID = GetInventoryItemID("player", button.invID)
			end
			button.Icon:SetTexture(texture or class.bgTex)
			button.Icon:SetDesaturated(not not locked)
			class.OnUpdate(button, itemID)
		end
		for id, button in pairs(byID) do
			if button.isBankBag and not cargBags.Storage.BankTab(id) then button:Hide() end
		end
		for i = #bar.buttons, #ids + 1, -1 do bar.buttons[i] = nil end
		if changed and bar.UpdateAnchor then bar:UpdateAnchor() end
	end
	update()
	self.implementation:RegisterEvent("bagBarUpdate", bar, update)
	self.implementation:RegisterEvent("ITEM_LOCK_CHANGED", bar, update)
	self.implementation:RegisterEvent("ITEM_DATA_LOAD_RESULT", bar, update)

	return bar
end)
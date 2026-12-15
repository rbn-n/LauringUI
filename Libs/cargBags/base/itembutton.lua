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
]]
local _, ns = ...
local cargBags = ns.cargBags

--[[!
	@class ItemButton
		This class serves as the basis for all itemSlots in a container
]]
local ItemButton = cargBags:NewClass("ItemButton", nil, "Button")

function ItemButton:New(bagID, slotID)
	self.recycled = self.recycled or {}
	local button = table.remove(self.recycled) or self:Create()
	button.bagId, button.slotId = bagID, slotID
	button:Initialize(ContainerFrame1, bagID, slotID)
	return button
end

--[[!
	Creates a new ItemButton
	@return button <ItemButton>
	@callback button:OnCreate()
]]
function ItemButton:Create()
	local impl = self.implementation
	impl.numSlots = (impl.numSlots or 0) + 1
	local name = ("%sSlot%d"):format(impl.name, impl.numSlots)

	local button = CreateFrame("ItemButton", name, impl, "ContainerFrameItemButtonTemplate,BackdropTemplate")
	button.implementation = impl
	button.recycled = self.recycled
	button.Free = self.Free
	button.OnRelease = self.OnRelease
	button.GetBagSlotInfo = self.GetItemInfo
	button.UpdateSlotAppearance = self.Update
	button.UpdateSlotCooldown = self.UpdateCooldown
	button.UpdateLock = self.UpdateLock
	button.UpdateQuest = self.UpdateQuest
	button.OnUpdateButton = self.OnUpdateButton
	button.OnUpdateQuest = self.OnUpdateQuest
	self.Scaffold(button)
	self.OnCreate(button)
	button:HookScript("OnEnter", self.ItemOnEnter)
	button.NewItemTexture:Hide()
	button.BattlepayItemTexture:Hide()

	return button
end

--[[!
	Frees an ItemButton, storing it for later use
]]
function ItemButton:Free()
	if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
	self:Hide()
	self:SetHasItem(false)
	self:SetReadable(false)
	self.searchOverlay:Hide()
	self.Icon:SetTexture(nil)
	self.Count:Hide()
	self.Cooldown:Hide()
	self.count = nil
	if self.OnRelease then self:OnRelease() end
	self:SetBagID(nil)
	self:SetID(0)
	self:SetParent(self.implementation)
	self.bagId, self.slotId = nil, nil
	table.insert(self.recycled, self)
end

--[[!
	Fetches the item-info of the button, just a small wrapper for comfort
	@param item <table> [optional]
	@return item <table>
]]
function ItemButton:GetItemInfo(item)
	return self.implementation:GetItemInfo(self.bagId, self.slotId, item)
end
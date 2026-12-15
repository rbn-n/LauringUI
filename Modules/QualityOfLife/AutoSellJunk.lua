local _, ns = ...
local Core, Config, L = unpack(ns)
local QoL = Core:GetModule("QoL")
local storage = ns.cargBags.Storage
local merchantOpen, session

local function CanSell()
	return LauringUIAccountDB.AutoSell == true and not InCombatLockdown() and not GetCursorInfo()
		and MerchantFrame:IsShown() and MerchantFrame.selectedTab == 1 and not InRepairMode()
		and C_PlayerInteractionManager.IsInteractingWithNpcOfType(Enum.PlayerInteractionType.Merchant)
end

local function IncludesBag(bag)
	if not storage.IsCarried(bag) then return false end
	if bag == Enum.BagIndex.Backpack then
		return C_Container.GetBackpackSellJunkDisabled() == false
	end
	return C_Container.GetBagSlotFlag(bag, Enum.BagSlotFlags.ExcludeJunkSell) == false
end

local function GetSaleItem(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not info or info.isLocked ~= false or info.hasNoValue ~= false or info.hasLoot ~= false then return end
	local id, quality, count = info.itemID, info.quality, info.stackCount
	if not id or id <= 0 or not count or count < 1 or not info.hyperlink then return end
	if not quality or quality < Enum.ItemQuality.Poor then return end
	if quality ~= Enum.ItemQuality.Poor and LauringUIAccountDB.CustomJunkList[id] ~= true then return end
	if Config.DB.Bags.CustomItems[id] or C_Container.GetContainerItemEquipmentSetInfo(bag, slot) ~= false then return end

	local quest = C_Container.GetContainerItemQuestInfo(bag, slot)
	if not quest or quest.isQuestItem ~= false or quest.questID or quest.isActive ~= false then return end
	local location = ItemLocation:CreateFromBagAndSlot(bag, slot)
	if not location:IsValid() or C_Item.GetItemID(location) ~= id or C_Item.CanBeRefunded(location) ~= false then return end
	local _, _, rarity, _, _, _, _, _, _, _, price, class = C_Item.GetItemInfo(info.hyperlink)
	if rarity ~= quality or not price or price <= 0 or not class or class == Enum.ItemClass.Questitem then return end
	local guid = C_Item.GetItemGUID(location)
	if issecretvalue(guid) or not guid or guid == "" then return end
	return guid, id, quality, count, price
end

local function CancelTimer()
	if session.timer then
		session.timer:Cancel()
		session.timer = nil
	end
end

function QoL:StopSelling()
	if not session then return end
	CancelTimer()
	local total = session.total
	session = nil
	if total > 0 then
		print(format("|cff99CCFF%s|r%s", L["Selljunk Calculate"], Core:FormatGold(total, true)))
	end
end

local function StillEligible(item)
	local bag, slot = item.bag, item.slot
	if not IncludesBag(bag) or slot > C_Container.GetContainerNumSlots(bag) then return false end
	local guid, id, quality, count, price = GetSaleItem(bag, slot)
	return guid == item.guid and id == item.id and quality == item.quality and count == item.count and price == item.price
end

local function ScheduleSale()
	local current = session
	if current.index > #current.queue then return end
	current.timer = C_Timer.NewTimer(.15, function()
		if session ~= current then return end
		current.timer = nil
		while current.index <= #current.queue do
			local item = current.queue[current.index]
			current.index = current.index + 1
			if StillEligible(item) then
				if not CanSell() then return QoL:StopSelling() end
				current.pending = item
				current.money = GetMoney()
				-- Ambiguous or rejected sales must not resume on a later, unrelated money change.
				current.timer = C_Timer.NewTimer(3, function()
					if session == current and current.pending == item then QoL:StopSelling() end
				end)
				C_Container.UseContainerItem(item.bag, item.slot)
				return
			end
		end
	end)
end

-- UseContainerItem has no success return. Never retry a pending request or
-- count a moved item as sold on the strength of a bag update alone.
local function CheckSale()
	local item = session and session.pending
	if not item then return end
	if not CanSell() then return QoL:StopSelling() end
	local amount = item.price * item.count
	if GetMoney() - session.money ~= amount or C_Item.IsItemGUIDInInventory(item.guid) ~= false then return end
	CancelTimer()
	session.pending = nil
	session.total = session.total + amount
	ScheduleSale()
end

local function StartSelling()
	-- A second show notification must not undo a bypass, cancellation or timeout.
	if merchantOpen then return end
	merchantOpen = true
	if LauringUIAccountDB.AutoSell ~= true or IsShiftKeyDown() or InCombatLockdown() then return end
	-- Only consider stacks present when this merchant opened.
	local queue = {}
	for _, bag in ipairs(storage.Bag) do
		if IncludesBag(bag) then
			for slot = 1, C_Container.GetContainerNumSlots(bag) do
				local guid, id, quality, count, price = GetSaleItem(bag, slot)
				if guid then
					queue[#queue + 1] = {bag = bag, slot = slot, guid = guid, id = id, quality = quality, count = count, price = price}
				end
			end
		end
	end
	session = {queue = queue, index = 1, total = 0}
	ScheduleSale()
end

local function MerchantClosed()
	merchantOpen = false
	QoL:StopSelling()
end

local function OnVendorError(_, _, message)
	if session and not issecretvalue(message) and message == ERR_VENDOR_DOESNT_BUY then QoL:StopSelling() end
end

Core:RegisterEvent("MERCHANT_SHOW", StartSelling)
Core:RegisterEvent("MERCHANT_CLOSED", MerchantClosed)
Core:RegisterEvent("PLAYER_REGEN_DISABLED", QoL.StopSelling)
Core:RegisterEvent("MERCHANT_CONFIRM_TRADE_TIMER_REMOVAL", QoL.StopSelling)
Core:RegisterEvent("UI_ERROR_MESSAGE", OnVendorError)
Core:RegisterEvent("PLAYER_MONEY", CheckSale)
Core:RegisterEvent("BAG_UPDATE_DELAYED", CheckSale)

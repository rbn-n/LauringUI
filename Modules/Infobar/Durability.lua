local _, ns = ...
local Core, Config, L, DB = unpack(ns)

local module = Core:GetModule("Infobar")
local info = module:RegisterInfobar("Dura", Config.Infobar.DurabilityPosition)

local format, sort, floor = string.format, table.sort, math.floor
local GetInventoryItemDurability, GetInventoryItemTexture = GetInventoryItemDurability, GetInventoryItemTexture
local GetMoney, GetRepairAllCost, RepairAllItems, CanMerchantRepair = GetMoney, GetRepairAllCost, RepairAllItems, CanMerchantRepair
local IsInGuild, CanGuildBankRepair, GetGuildBankWithdrawMoney = IsInGuild, CanGuildBankRepair, GetGuildBankWithdrawMoney
local IsShiftKeyDown = IsShiftKeyDown

local repairCostString = gsub(REPAIR_COST, HEADER_COLON, ":")

local localSlots = {
	[1] = {1, INVTYPE_HEAD, 1000},
	[2] = {3, INVTYPE_SHOULDER, 1000},
	[3] = {5, INVTYPE_CHEST, 1000},
	[4] = {6, INVTYPE_WAIST, 1000},
	[5] = {9, INVTYPE_WRIST, 1000},
	[6] = {10, L["Hands"], 1000},
	[7] = {7, INVTYPE_LEGS, 1000},
	[8] = {8, L["Feet"], 1000},
	[9] = {16, INVTYPE_WEAPONMAINHAND, 1000},
	[10] = {17, INVTYPE_WEAPONOFFHAND, 1000},
	[11] = {18, INVTYPE_RANGED, 1000}
}

local function sortSlots(a, b)
	if a and b then
		return (a[3] == b[3] and a[1] < b[1]) or (a[3] < b[3])
	end
end

local function UpdateAllSlots()
	local numSlots = 0
	for i = 1, #localSlots do
		localSlots[i][3] = 1000
		local index = localSlots[i][1]
		local current, max = GetInventoryItemDurability(index)
		if not hasanysecretvalues(current, max) and current and max and max > 0 then
			localSlots[i][3] = current/max
			numSlots = numSlots + 1
			local iconTexture = GetInventoryItemTexture("player", index)
			if issecretvalue(iconTexture) or not iconTexture then iconTexture = 134400 end
			localSlots[i][4] = "|T"..iconTexture..":13:15:0:0:50:50:4:46:4:46|t "
		end
	end
	sort(localSlots, sortSlots)

	return numSlots
end

local function getDurabilityColor(percent)
	return Core.RedYellowGreenCurve:Evaluate(percent / 100):GetRGB()
end

info.eventList = {
	"UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD"
}

info.onEvent = function(self, event)
	if event == "PLAYER_ENTERING_WORLD" then
		self:UnregisterEvent(event)
	end

	if UpdateAllSlots() > 0 then
		local r, g, b = getDurabilityColor(floor(localSlots[1][3]*100))
		self.text:SetFormattedText("%s%%|r"..L["D"], Core.HexRGB(r, g, b)..floor(localSlots[1][3]*100))
	else
		self.text:SetText(L["D"]..": "..DB.MyColor..NONE)
	end

	if GameTooltip:IsShown() and GameTooltip:IsOwned(self) then self:onEnter() end
end

info.onMouseUp = function(self, btn)
	if btn == "MiddleButton" then
		LauringUIAccountDB["RepairType"] = mod(LauringUIAccountDB["RepairType"] + 1, 3)
		self:onEnter()
	else
		--if InCombatLockdown() then UIErrorsFrame:AddMessage(DB.InfoColor..ERR_NOT_IN_COMBAT) return end -- fix by LibShowUIPanel
		ToggleCharacter("PaperDollFrame")
	end
end

local repairlist = {
	[0] = "|cffff5555"..VIDEO_OPTIONS_DISABLED,
	[1] = "|cff55ff55"..VIDEO_OPTIONS_ENABLED,
	[2] = "|cffffff55"..L["NFG"]
}

local function GetSlotRepairCost(slot)
	local data = C_TooltipInfo.GetInventoryItem("player", slot)
	if issecretvalue(data) or not data or not canaccesstable(data) then return end
	local cost = data.repairCost
	if not issecretvalue(cost) and type(cost) == "number" and cost >= 0 then return cost end
end

info.onEnter = function(self)
	local _, anchor, offset = module:GetTooltipAnchor(info)
	GameTooltip:SetOwner(self, "ANCHOR_"..anchor, 0, offset)
	GameTooltip:ClearLines()
	GameTooltip:AddDoubleLine(DURABILITY, " ", 0,.6,1, 0,.6,1)
	GameTooltip:AddLine(" ")

	local totalCost = 0
	for i = 1, #localSlots do
		if localSlots[i][3] ~= 1000 then
			local slot = localSlots[i][1]
			local cur = floor(localSlots[i][3]*100)
			local slotIcon = localSlots[i][4]
			GameTooltip:AddDoubleLine(slotIcon..localSlots[i][2], cur.."%", 1,1,1, getDurabilityColor(cur))

			-- A partial sum would understate the cost of the equipped gear.
			if totalCost and localSlots[i][3] < 1 then
				local cost = GetSlotRepairCost(slot)
				totalCost = cost and totalCost + cost
			end
		end
	end

	if not totalCost or totalCost > 0 then
		GameTooltip:AddLine(" ")
		GameTooltip:AddDoubleLine(repairCostString, totalCost and module:GetMoneyString(totalCost) or UNKNOWN, .6,.8,1, 1,1,1)
	end

	GameTooltip:AddDoubleLine(" ", DB.LineString)
	GameTooltip:AddDoubleLine(" ", DB.LeftButton..L["Player Panel"].." ", 1,1,1, .6,.8,1)
	GameTooltip:AddDoubleLine(" ", DB.ScrollButton..L["Auto Repair"]..": "..repairlist[LauringUIAccountDB["RepairType"]].." ", 1,1,1, .6,.8,1)
	GameTooltip:Show()
end

info.onLeave = Core.HideTooltip

-- Auto repair
local isShown, isBankEmpty, autoRepair, repairAllCost, repairTimer

local function delayFunc()
	repairTimer = nil
	if isBankEmpty then
		if LauringUIAccountDB.RepairType == 1 and CanMerchantRepair() then autoRepair(true) end
	else
		print(format(DB.InfoColor.."%s|r%s", L["Guild repair"], module:GetMoneyString(repairAllCost, true)))
	end
end

function autoRepair(override)
	if isShown and not override then return end
	isShown = true
	isBankEmpty = false

	local myMoney = GetMoney()
	local canRepair
	repairAllCost, canRepair = GetRepairAllCost()

	if canRepair and repairAllCost and repairAllCost > 0 then
		local useGuild = not override and LauringUIAccountDB.RepairType == 1 and IsInGuild() and CanGuildBankRepair()
		local limit = useGuild and GetGuildBankWithdrawMoney()
		if useGuild and not limit then return end
		if limit and limit >= repairAllCost then
			RepairAllItems(true)
		else
			if myMoney > repairAllCost then
				RepairAllItems()
				print(format(DB.InfoColor.."%s|r%s", L["Repair cost"], module:GetMoneyString(repairAllCost, true)))
				return
			else
				print(DB.InfoColor..L["Repair error"])
				return
			end
		end

		repairTimer = C_Timer.NewTimer(.5, delayFunc)
	end
end

local function checkBankFund(_, msgType)
	if msgType == LE_GAME_ERR_GUILD_NOT_ENOUGH_MONEY then
		isBankEmpty = true
	end
end

local function MerchantClose()
	isShown = false
	if repairTimer then
		repairTimer:Cancel()
		repairTimer = nil
	end
	Core:UnregisterEvent("UI_ERROR_MESSAGE", checkBankFund)
	Core:UnregisterEvent("MERCHANT_CLOSED", MerchantClose)
end

local function MerchantShow()
	if IsShiftKeyDown() or LauringUIAccountDB["RepairType"] == 0 or not CanMerchantRepair() then return end
	autoRepair()
	Core:RegisterEvent("UI_ERROR_MESSAGE", checkBankFund)
	Core:RegisterEvent("MERCHANT_CLOSED", MerchantClose)
end
Core:RegisterEvent("MERCHANT_SHOW", MerchantShow)

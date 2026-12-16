local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local module = Core:GetModule("Infobar")

local INFO = module:RegisterInfobar("Gold", Config.Infobar.GoldPosition)

local format, pairs, wipe, unpack = string.format, pairs, table.wipe, unpack
local CLASS_ICON_TCOORDS = CLASS_ICON_TCOORDS
local GetMoney = GetMoney
local IsControlKeyDown = IsControlKeyDown
local slotString = L["Bags"]..": %s%d"

local profit, spent, oldMoney = 0, 0, 0
local myName, myRealm = DB.MyName, DB.MyRealm

local crossRealms = C_AutoComplete.GetAutoCompleteRealms()
if not crossRealms or #crossRealms == 0 then
	crossRealms = {[1]=myRealm}
end

StaticPopupDialogs["RESETGOLD"] = {
	text = L["Are you sure to reset the gold count?"],
	button1 = YES,
	button2 = NO,
	OnAccept = function()
		for _, realm in pairs(crossRealms) do
			if LauringUIAccountDB["TotalGold"][realm] then
				wipe(LauringUIAccountDB["TotalGold"][realm])
			end
		end
		LauringUIAccountDB["TotalGold"][myRealm][myName] = {GetMoney(), DB.MyClass}
	end,
	whileDead = 1,
}

local menuList = {
	{text = Core.HexRGB(1, .8, 0)..REMOVE_WORLD_MARKERS.."!!!", notCheckable = true, func = function() StaticPopup_Show("RESETGOLD") end},
}

local function getClassIcon(class)
	if not CLASS_ICON_TCOORDS[class] then return "" end
	local c1, c2, c3, c4 = unpack(CLASS_ICON_TCOORDS[class])
	c1, c2, c3, c4 = (c1+.03)*50, (c2-.03)*50, (c3+.03)*50, (c4-.03)*50
	local classStr = "|TInterface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes:13:15:0:-1:50:50:"..c1..":"..c2..":"..c3..":"..c4.."|t "
	return classStr or ""
end

local function FreeBagSlots()
	if C_Container.CalculateTotalNumberOfFreeBagSlots then
		return C_Container.CalculateTotalNumberOfFreeBagSlots()
	end

	-- Only general-purpose carried slots can accept arbitrary loot.
	local total = 0
	for _, bag in ipairs(ns.cargBags.Storage.Bag) do
		local size = C_Container.GetContainerNumSlots(bag)
		if issecretvalue(size) or not size or (bag == Enum.BagIndex.Backpack and size == 0) then return end
		if size > 0 then
			local free, family = C_Container.GetContainerNumFreeSlots(bag)
			if hasanysecretvalues(free, family) or not free or not family then return end
			if family == 0 then total = total + free end
		end
	end
	return total
end

local function getSlotString()
	local num = FreeBagSlots()
	if issecretvalue(num) or not num then return L["Bags"]..": "..UNKNOWN end
	if num < 10 then
		return format(slotString, "|cffff0000", num)
	else
		return format(slotString, "|cff00ff00", num)
	end
end

INFO.eventList = {
	"PLAYER_MONEY",
	"CURRENCY_DISPLAY_UPDATE",
	"SEND_MAIL_MONEY_CHANGED",
	"SEND_MAIL_COD_CHANGED",
	"PLAYER_TRADE_MONEY",
	"TRADE_MONEY_CHANGED",
	"PLAYER_ENTERING_WORLD",
}

INFO.onEvent = function(self, event)
	if event == "CURRENCY_DISPLAY_UPDATE" then
		if GameTooltip:IsShown() and GameTooltip:IsOwned(self) then self:onEnter() end
		return
	elseif event == "PLAYER_ENTERING_WORLD" then
		oldMoney = GetMoney()
		self:UnregisterEvent(event)

		if LauringUIAccountDB["ShowSlots"] then
			self:RegisterEvent("BAG_UPDATE_DELAYED")
		end
	elseif event == "BAG_UPDATE_DELAYED" then
		self.text:SetText(getSlotString())
		return
	end

	local newMoney = GetMoney()
	local change = newMoney - oldMoney	-- Positive if we gain money
	if oldMoney > newMoney then			-- Lost Money
		spent = spent - change
	else								-- Gained Moeny
		profit = profit + change
	end
	if LauringUIAccountDB["ShowSlots"] then
		self.text:SetText(getSlotString())
	else
		self.text:SetText(module:GetMoneyString(newMoney))
	end

	if not LauringUIAccountDB["TotalGold"][myRealm] then LauringUIAccountDB["TotalGold"][myRealm] = {} end
	if not LauringUIAccountDB["TotalGold"][myRealm][myName] then LauringUIAccountDB["TotalGold"][myRealm][myName] = {} end
	LauringUIAccountDB["TotalGold"][myRealm][myName][1] = newMoney
	LauringUIAccountDB["TotalGold"][myRealm][myName][2] = DB.MyClass

	oldMoney = newMoney
end

local function clearCharGold(_, realm, name)
	LauringUIAccountDB["TotalGold"][realm][name] = nil
	DropDownList1:Hide()
end

local function RebuildCharList()
	for i = #menuList, 2, -1 do menuList[i] = nil end

	local charList = {}
	for _, realm in pairs(crossRealms) do
		if LauringUIAccountDB["TotalGold"][realm] then
			for name, value in pairs(LauringUIAccountDB["TotalGold"][realm]) do
				if not (realm == myRealm and name == myName) then
					table.insert(charList, {
						realm = realm,
						name = name,
						gold = value[1],
						class = value[2],
					})
				end
			end
		end
	end

	table.sort(charList, function(a, b)
		return a.gold > b.gold
	end)

	local index = 1
	for _, entry in ipairs(charList) do
		index = index + 1
		if not menuList[index] then menuList[index] = {} end
		menuList[index].text = Core.HexRGB(Core:ClassColor(entry.class))..Ambiguate(entry.name.."-"..entry.realm, "none")
		menuList[index].notCheckable = true
		menuList[index].arg1 = entry.realm
		menuList[index].arg2 = entry.name
		menuList[index].func = clearCharGold
	end
end

INFO.onMouseUp = function(self, btn)
	if btn == "RightButton" then
		if IsControlKeyDown() then
			RebuildCharList()
			EasyMenu(menuList, Core.EasyMenu, self, -80, 100, "MENU", 1)
		else
			LauringUIAccountDB["ShowSlots"] = not LauringUIAccountDB["ShowSlots"]
			if LauringUIAccountDB["ShowSlots"] then
				self:RegisterEvent("BAG_UPDATE_DELAYED")
			else
				self:UnregisterEvent("BAG_UPDATE_DELAYED")
			end
			self:onEvent()
		end
	elseif btn == "MiddleButton" then
		LauringUIAccountDB["AutoSell"] = not LauringUIAccountDB["AutoSell"]
		if not LauringUIAccountDB.AutoSell then Core:GetModule("QoL"):StopSelling() end
		self:onEnter()
	else
		if LauringUIAccountDB["ShowSlots"] then
			ToggleAllBags()
		else
			--if InCombatLockdown() then UIErrorsFrame:AddMessage(DB.InfoColor..ERR_NOT_IN_COMBAT) return end -- fix by LibShowUIPanel
			ToggleCharacter("TokenFrame")
		end
	end
end

local replacedTextures = {
	[136998] = "Interface\\PVPFrame\\PVP-Currency-Alliance",
	[137000] = "Interface\\PVPFrame\\PVP-Currency-Horde",
}

INFO.onEnter = function(self)
	local _, anchor, offset = module:GetTooltipAnchor(INFO)
	GameTooltip:SetOwner(self, "ANCHOR_"..anchor, 0, offset)
	GameTooltip:ClearLines()
	GameTooltip:AddLine(CURRENCY, 0,.6,1)
	GameTooltip:AddLine(" ")

	GameTooltip:AddLine(L["Session"], .6,.8,1)
	GameTooltip:AddDoubleLine(L["Earned"], module:GetMoneyString(profit, true), 1,1,1, 1,1,1)
	GameTooltip:AddDoubleLine(L["Spent"], module:GetMoneyString(spent, true), 1,1,1, 1,1,1)
	if profit < spent then
		GameTooltip:AddDoubleLine(L["Deficit"], module:GetMoneyString(spent-profit, true), 1,0,0, 1,1,1)
	elseif profit > spent then
		GameTooltip:AddDoubleLine(L["Profit"], module:GetMoneyString(profit-spent, true), 0,1,0, 1,1,1)
	end
	GameTooltip:AddLine(" ")

	local charList, totalGold = {}, 0
	for _, realm in pairs(crossRealms) do
		local thisRealmList = LauringUIAccountDB["TotalGold"][realm]
		if thisRealmList then
			for name, v in pairs(thisRealmList) do
				local gold, class = unpack(v)
				table.insert(charList, {
					fullName = Ambiguate(name.."-"..realm, "none"),
					gold = gold,
					class = class,
				})
				totalGold = totalGold + gold
			end
		end
	end

	table.sort(charList, function(a, b)
		return a.gold > b.gold -- highest first
	end)

	GameTooltip:AddLine(L["RealmCharacter"], .6,.8,1)
	for _, entry in ipairs(charList) do
		local r, g, b = Core:ClassColor(entry.class)
		GameTooltip:AddDoubleLine(
			getClassIcon(entry.class)..entry.fullName,
			module:GetMoneyString(entry.gold),
			r,g,b, 1,1,1
		)
	end

	GameTooltip:AddLine(" ")
	GameTooltip:AddDoubleLine(TOTAL..":", module:GetMoneyString(totalGold), .6,.8,1, 1,1,1)

	local hasCurrency
	for i = 1, BackpackTokenFrame:GetMaxTokensWatched() do
		local currency = C_CurrencyInfo.GetBackpackCurrencyInfo(i)
		if not issecretvalue(currency) and currency and canaccesstable(currency)
			and not hasanysecretvalues(currency.name, currency.quantity, currency.iconFileID, currency.currencyTypesID)
			and currency.name and currency.quantity then
			if not hasCurrency then
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(CURRENCY..":", .6,.8,1)
				hasCurrency = true
			end
			local name, count, icon = currency.name, currency.quantity, currency.iconFileID
			local detail = currency.currencyTypesID and C_CurrencyInfo.GetCurrencyInfo(currency.currencyTypesID)
			local total = not issecretvalue(detail) and detail and canaccesstable(detail) and detail.maxQuantity
			icon = replacedTextures[icon] or icon
			local iconTexture = icon and " |T"..icon..":13:15:0:0:50:50:4:46:4:46|t" or ""
			if not issecretvalue(total) and total and total > 0 then
				GameTooltip:AddDoubleLine(name, count.."/"..total..iconTexture, 1,1,1, 1,1,1)
			else
				GameTooltip:AddDoubleLine(name, count..iconTexture, 1,1,1, 1,1,1)
			end
		end
	end

	GameTooltip:AddDoubleLine(" ", DB.LineString)
	GameTooltip:AddDoubleLine(" ", DB.RightButton..L["Switch Mode"].." ", 1,1,1, .6,.8,1)
	GameTooltip:AddDoubleLine(" ", DB.ScrollButton..L["AutoSell Junk"]..": "..(LauringUIAccountDB["AutoSell"] and "|cff55ff55"..VIDEO_OPTIONS_ENABLED or "|cffff5555"..VIDEO_OPTIONS_DISABLED).." ", 1,1,1, .6,.8,1)
	GameTooltip:AddDoubleLine(" ", "CTRL +"..DB.RightButton..L["Reset Gold"].." ", 1,1,1, .6,.8,1)
	GameTooltip:Show()
end

INFO.onLeave = Core.HideTooltip

local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local module = Core:GetModule("Infobar")

local INFO = module:RegisterInfobar("Friend", Config.Infobar.FriendsPosition)

local format, sort, wipe = string.format, table.sort, table.wipe
local infoFrame
local friendTable, bnetTable = {}, {}
local activeZone, inactiveZone = "|cff4cff4c", DB.GreyColor
local noteString = "|T"..DB.CopyTexture..":12|t %s"
local broadcastString = "|TInterface\\FriendsFrame\\BroadcastIcon:12|t %s (%s)"

local function public(value)
	if not issecretvalue(value) then return value end
end

local function readable(data)
	return public(data) and canaccesstable(data)
end

local function label(value)
	if public(value) and value ~= "" then return value end
	return UNKNOWN
end

local function status(afk, dnd)
	if afk then return FRIENDS_TEXTURE_AFK end
	if dnd then return FRIENDS_TEXTURE_DND end
	return FRIENDS_TEXTURE_ONLINE
end

local function SortFriends(a, b)
	return a.name < b.name
end

local function BuildFriendTable(num)
	wipe(friendTable)
	for i = 1, num do
		local info = C_FriendList.GetFriendInfoByIndex(i)
		if readable(info) and public(info.connected) then
			friendTable[#friendTable+1] = {
				name = label(info.name), target = public(info.name), level = public(info.level),
				class = DB.ClassList[public(info.className)], area = label(info.area),
				status = status(public(info.afk), public(info.dnd)), note = public(info.notes),
			}
		end
	end
	sort(friendTable, SortFriends)
end

local function SortBNFriends(a, b)
	if a.group ~= b.group then return a.group > b.group end
	if a.faction ~= b.faction then
		if DB.MyFaction == "Alliance" then return a.faction < b.faction end
		return a.faction > b.faction
	end
	return a.name < b.name
end

local function BuildBNetTable(num)
	wipe(bnetTable)
	for i = 1, num do
		local account = C_BattleNet.GetFriendAccountInfo(i)
		local game = readable(account) and account.gameAccountInfo
		if readable(game) and public(game.isOnline) then
			local client, project = public(game.clientProgram), public(game.wowProjectID)
			local wow = client == BNET_CLIENT_WOW
			local same = wow and project == WOW_PROJECT_ID
			local tag = public(account.battleTag)
			local name = public(account.accountName)
			local character = BNet_GetValidatedCharacterName(public(game.characterName), tag, client)
			local area = public(game.richPresence)
			if same then
				area = public(game.areaName)
			elseif wow and project == WOW_PROJECT_MAINLINE then
				area = CHARACTER_FRIEND
			elseif wow and project == WOW_PROJECT_CLASSIC then
				area = EXPANSION_NAME0
			end
			bnetTable[#bnetTable+1] = {
				index = i, id = public(account.bnetAccountID),
				name = label(name ~= "" and name or BNet_GetTruncatedBattleTag(tag)),
				character = label(character), faction = public(game.factionName) or "",
				client = client, subIcon = public(game.subIcon), same = same,
				group = wow and not same and "WoV" or client or "",
				status = status(public(account.isAFK) or public(game.isGameAFK), public(account.isDND) or public(game.isGameBusy)),
				class = public(game.classFilename) or DB.ClassList[public(game.className)],
				area = label(area), note = public(account.note),
				broadcast = public(account.customMessage), time = public(account.customMessageTime),
			}
		end
	end
	sort(bnetTable, SortBNFriends)
end

-- List indices can change when a friend signs out or changes games.
local function currentAccount(row)
	local account = C_BattleNet.GetFriendAccountInfo(row.index)
	if row.id and readable(account) and public(account.bnetAccountID) == row.id
		and readable(account.gameAccountInfo) and public(account.gameAccountInfo.isOnline) then
		return account
	end
end

local function delayLeave()
	if infoFrame:IsMouseOver() or INFO:IsMouseOver() then return end
	infoFrame:Hide()
end

local function UpdateInfoFrameAnchor(frame)
	local relFrom, relTo, offset = module:GetTooltipAnchor(INFO)
	frame:ClearAllPoints()
	frame:SetPoint(relFrom, INFO, relTo, 0, offset)
end

function INFO:FriendsPanel_Init()
	if infoFrame then
		infoFrame:Show()
		UpdateInfoFrameAnchor(infoFrame)
		return
	end

	infoFrame = CreateFrame("Frame", "LauringUIFriendsFrame", INFO)
	infoFrame:SetSize(400, 495)
	UpdateInfoFrameAnchor(infoFrame)
	infoFrame:SetClampedToScreen(true)
	infoFrame:SetFrameStrata("DIALOG")
	local bg = Core.CreateShadowedBackdrop(infoFrame)
	bg:SetBackdropColor(0, 0, 0, .7)

	infoFrame:SetScript("OnLeave", function()
		C_Timer.After(.1, delayLeave)
	end)

	Core.CreateFontString(infoFrame, 16, "|cff0099ff"..FRIENDS_LIST, nil, "TOPLEFT", 15, -10)
	infoFrame.friendCountText = Core.CreateFontString(infoFrame, 14, "-/-", nil, "TOPRIGHT", -15, -12)
	infoFrame.friendCountText:SetTextColor(0, .6, 1)

	local scrollFrame = CreateFrame("ScrollFrame", "LauringUIFriendsInfobarScrollFrame", infoFrame, "HybridScrollFrameTemplate")
	scrollFrame:SetSize(370, 400)
	scrollFrame:SetPoint("TOPLEFT", 10, -35)
	infoFrame.scrollFrame = scrollFrame

	local scrollBar = CreateFrame("Slider", "$parentScrollBar", scrollFrame, "HybridScrollBarTemplate")
	scrollBar.doNotHide = true
	Core.ReskinScroll(scrollBar)
	scrollFrame.scrollBar = scrollBar

	local scrollChild = scrollFrame.scrollChild
	local numButtons = 20 + 1
	local buttonHeight = 20
	local buttons = {}
	for i = 1, numButtons do
		buttons[i] = INFO:FriendsPanel_CreateButton(scrollChild, i)
	end

	scrollFrame.buttons = buttons
	scrollFrame.buttonHeight = buttonHeight
	scrollFrame.update = INFO.FriendsPanel_Update
	scrollFrame:SetScript("OnMouseWheel", INFO.FriendsPanel_OnMouseWheel)
	scrollChild:SetSize(scrollFrame:GetWidth(), numButtons * buttonHeight)
	scrollFrame:SetVerticalScroll(0)
	scrollFrame:UpdateScrollChildRect()
	scrollBar:SetMinMaxValues(0, numButtons * buttonHeight)
	scrollBar:SetValue(0)

	Core.CreateFontString(infoFrame, 13, DB.LineString, false, "BOTTOMRIGHT", -12, 42)
	local whspInfo = DB.InfoColor..DB.RightButton..L["Whisper"]
	Core.CreateFontString(infoFrame, 13, whspInfo, false, "BOTTOMRIGHT", -15, 26)
	local invtInfo = DB.InfoColor.."ALT +"..DB.LeftButton..L["Invite"]
	Core.CreateFontString(infoFrame, 13, invtInfo, false, "BOTTOMRIGHT", -15, 10)
end

local function buttonOnClick(self, btn)
	local row = self.data
	if not row then return end
	if self.isBNet then
		local account = currentAccount(row)
		if not account then return end
		if btn == "LeftButton" and IsAltKeyDown() then
			-- Let FriendsFrame choose the eligible account or show its travel-pass menu.
			local count = C_BattleNet.GetFriendNumGameAccounts(row.index)
			for i = 1, count do
				local game = C_BattleNet.GetFriendGameAccountInfo(row.index, i)
				if not readable(game) or hasanysecretvalues(game.playerGuid, game.gameAccountID, game.factionName,
					game.classID, game.hasRealmInfo, game.clientProgram, game.wowProjectID, game.isInCurrentRegion,
					game.realmID, game.characterName, game.realmName, game.characterLevel, game.className,
					game.raceName, game.subIcon) then return end
				if not game.clientProgram or (game.clientProgram == BNET_CLIENT_WOW and
					(not game.characterName or not game.characterLevel or not game.gameAccountID)) then return end
			end
			if count == 1 and hasanysecretvalues(account.gameAccountInfo.playerGuid, account.gameAccountInfo.gameAccountID) then return end
			if count > 0 and CanGroupWithAccount(row.id) then FriendsFrame_BattlenetInviteByIndex(row.index) end
		elseif btn == "RightButton" and public(account.accountName) and account.accountName ~= "" then
			ChatFrameUtil.SendBNetTell(account.accountName)
		end
	elseif row.target and row.target ~= "" then
		if btn == "LeftButton" and IsAltKeyDown() then
			C_PartyInfo.InviteUnit(row.target)
		elseif btn == "RightButton" then
			ChatFrameUtil.SendTell(row.target, SELECTED_DOCK_FRAME)
		end
	end
end

local function addGame(game, name)
	local client = public(game.clientProgram)
	local icon = BNet_GetClientEmbeddedAtlas(client, 16)
	local area = public(game.richPresence)
	if client == BNET_CLIENT_WOW then
		local faction = public(game.factionName)
		if faction == "Alliance" or faction == "Horde" then
			icon = "|TInterface\\FriendsFrame\\PlusManz-"..faction..":16:|t"
		end
		local realm = public(game.realmName)
		local suffix = realm and realm ~= "" and realm ~= DB.MyRealm and "-"..realm or ""
		local class = public(game.classFilename) or DB.ClassList[public(game.className)]
		GameTooltip:AddLine(format("%s%s %s%s%s", icon, public(game.characterLevel) or "",
			Core.HexRGB(Core:ClassColor(class)), label(game.characterName), suffix))
		if public(game.wowProjectID) == WOW_PROJECT_ID then
			area = label(game.areaName)
		else
			area = "*"..label(area)
		end
	else
		GameTooltip:AddLine("|cffffffff"..icon..name)
	end
	if area and area ~= "" then GameTooltip:AddLine(inactiveZone..area) end
end

local function buttonOnEnter(self)
	local row = self.data
	if not row then return end
	GameTooltip:SetOwner(self, "ANCHOR_NONE")
	GameTooltip:SetPoint("TOPLEFT", infoFrame, "TOPRIGHT", 5, 0)
	GameTooltip:ClearLines()
	if self.isBNet then
		GameTooltip:AddLine(L["BN"], 0,.6,1)
		GameTooltip:AddLine(" ")
		local account = currentAccount(row)
		if account then
			local shown = false
			for i = 1, C_BattleNet.GetFriendNumGameAccounts(row.index) do
				local game = C_BattleNet.GetFriendGameAccountInfo(row.index, i)
				if readable(game) and public(game.isOnline) then
					addGame(game, row.name)
					shown = true
				end
			end
			if not shown then addGame(account.gameAccountInfo, row.name) end
		end
	else
		GameTooltip:AddLine(L["WoW"], 1,.8,0)
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(format("%s %s%s", row.level or "", Core.HexRGB(Core:ClassColor(row.class)), row.name))
		GameTooltip:AddLine(inactiveZone..row.area)
	end
	if row.note and row.note ~= "" then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(format(noteString, row.note), 1,.8,0)
	end
	if row.broadcast and row.broadcast ~= "" then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(format(broadcastString, row.broadcast, row.time and FriendsFrame_GetLastOnline(row.time) or UNKNOWN), .3,.6,.8, 1)
	end
	GameTooltip:Show()
end

function INFO:FriendsPanel_CreateButton(parent, index)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(370, 20)
	button:SetPoint("TOPLEFT", 0, - (index-1) *20)
	button.HL = button:CreateTexture(nil, "HIGHLIGHT")
	button.HL:SetAllPoints()
	button.HL:SetColorTexture(DB.r, DB.g, DB.b, .2)

	button.status = button:CreateTexture(nil, "ARTWORK")
	button.status:SetPoint("LEFT", button, 5, 0)
	button.status:SetSize(16, 16)

	button.name = Core.CreateFontString(button, 13, "Tag (name)", false, "LEFT", 25, 0)
	button.name:SetPoint("RIGHT", button, "LEFT", 230, 0)
	button.name:SetJustifyH("LEFT")
	button.name:SetTextColor(.5, .7, 1)

	button.zone = Core.CreateFontString(button, 13, "Zone", false, "RIGHT", -28, 0)
	button.zone:SetPoint("LEFT", button, "RIGHT", -130, 0)
	button.zone:SetJustifyH("RIGHT")

	button.gameIcon = button:CreateTexture(nil, "ARTWORK")
	button.gameIcon:SetPoint("RIGHT", button, -8, 0)
	button.gameIcon:SetSize(16, 16)
	--button.gameIcon:SetTexCoord(.17, .83, .17, .83)
	--B.CreateBDFrame(button.gameIcon)

	button:RegisterForClicks("AnyUp")
	button:SetScript("OnClick", buttonOnClick)
	button:SetScript("OnEnter", buttonOnEnter)
	button:SetScript("OnLeave", Core.HideTooltip)

	return button
end

function INFO:FriendsPanel_UpdateButton(button)
	local index = button.index
	local isBNet = index > #friendTable
	local row = isBNet and bnetTable[index-#friendTable] or friendTable[index]
	button.data, button.isBNet = row, isBNet
	button.status:SetTexture(row.status)
	local zoneColor = (not isBNet or row.same) and GetRealZoneText() == row.area and activeZone or inactiveZone
	button.zone:SetText(zoneColor..row.area)
	local classColor = Core.HexRGB(Core:ClassColor(row.class))
	if isBNet then
		local name = (row.same and classColor or inactiveZone)..row.character
		button.name:SetText(format("%s%s|r (%s|r)", DB.InfoColor, row.name, name))
		if row.same and (row.faction == "Alliance" or row.faction == "Horde") then
			button.gameIcon:SetTexture("Interface\\FriendsFrame\\PlusManz-"..row.faction)
		elseif row.client and row.client ~= "" then
			C_Texture.SetTitleIconTexture(button.gameIcon, row.client, Enum.TitleIconVersion.Medium, row.subIcon)
		else
			button.gameIcon:SetAtlas(BNet_GetBattlenetClientAtlas())
		end
	else
		local levelColor = row.level and Core.HexRGB(GetQuestDifficultyColor(row.level)) or ""
		button.name:SetText(format("%s%s|r %s%s", levelColor, row.level or "", classColor, row.name))
		C_Texture.SetTitleIconTexture(button.gameIcon, BNET_CLIENT_WOW, Enum.TitleIconVersion.Medium)
	end
end

function INFO:FriendsPanel_Update()
	local scrollFrame = LauringUIFriendsInfobarScrollFrame
	local usedHeight = 0
	local buttons = scrollFrame.buttons
	local height = scrollFrame.buttonHeight
	local numFriendButtons = #friendTable + #bnetTable
	local offset = HybridScrollFrame_GetOffset(scrollFrame)

	for i = 1, #buttons do
		local button = buttons[i]
		if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
		local index = offset + i
		if index <= numFriendButtons then
			button.index = index
			INFO:FriendsPanel_UpdateButton(button)
			usedHeight = usedHeight + height
			button:Show()
		else
			button.index, button.data, button.isBNet = nil, nil, nil
			button:Hide()
		end
	end

	HybridScrollFrame_Update(scrollFrame, numFriendButtons*height, usedHeight)
end

function INFO:FriendsPanel_OnMouseWheel(delta)
	local scrollBar = self.scrollBar
	local step = delta*self.buttonHeight
	if IsShiftKeyDown() then
		step = step*19
	end
	scrollBar:SetValue(scrollBar:GetValue() - step)
	INFO:FriendsPanel_Update()
end

function INFO:FriendsPanel_Refresh()
	local numBNet, onlineBNet = BNGetNumFriends()
	local legacy = C_FriendList.IsLegacyFriendSystemEnabled()
	INFO.numFriends = legacy and C_FriendList.GetNumFriends() or 0
	INFO.numBNet = numBNet
	INFO.totalOnline = (legacy and C_FriendList.GetNumOnlineFriends() or 0) + onlineBNet
	INFO.totalFriends = INFO.numFriends + numBNet
	INFO.text:SetText(format("%s: "..DB.MyColor.."%d", FRIENDS, INFO.totalOnline))
end

INFO.eventList = {
	"BN_CONNECTED", "BN_DISCONNECTED", "BN_FRIEND_LIST_SIZE_CHANGED",
	"BN_FRIEND_INFO_CHANGED", "FRIENDLIST_UPDATE", "PLAYER_ENTERING_WORLD",
}

INFO.onEvent = function(self)
	if (infoFrame and infoFrame:IsShown()) or (GameTooltip:IsShown() and GameTooltip:IsOwned(self)) then
		self:onEnter()
	else
		self:FriendsPanel_Refresh()
	end
end

INFO.onEnter = function(self)
	self:FriendsPanel_Refresh()
	local totalOnline, totalFriends = INFO.totalOnline, INFO.totalFriends
	BuildFriendTable(INFO.numFriends)
	BuildBNetTable(INFO.numBNet)
	if #friendTable + #bnetTable == 0 then
		if infoFrame then infoFrame:Hide() end
		GameTooltip:SetOwner(self, "ANCHOR_NONE")
		GameTooltip:SetPoint("TOPLEFT", UIParent, 15, -30)
		GameTooltip:ClearLines()
		GameTooltip:AddDoubleLine(FRIENDS_LIST, format("%s: %s/%s", GUILD_ONLINE_LABEL, totalOnline, totalFriends), 0,.6,1, 0,.6,1)
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(totalOnline == 0 and L["No Online"] or UNKNOWN, 1,1,1)
		GameTooltip:Show()
		return
	end

	if GameTooltip:IsOwned(self) then GameTooltip:Hide() end

	if LauringUIGuildInfobar and LauringUIGuildInfobar:IsShown() then
		LauringUIGuildInfobar:Hide()
	end

	INFO:FriendsPanel_Init()
	INFO:FriendsPanel_Update()
	infoFrame.friendCountText:SetText(format("%s: %s/%s", GUILD_ONLINE_LABEL, totalOnline, totalFriends))
end

INFO.onLeave = function()
	GameTooltip:Hide()
	if not infoFrame then return end
	C_Timer.After(.1, delayLeave)
end

INFO.onMouseUp = function(_, btn)
	--if InCombatLockdown() then UIErrorsFrame:AddMessage(DB.InfoColor..ERR_NOT_IN_COMBAT) return end -- fix by LibShowUIPanel

	if btn ~= "LeftButton" then return end
	if infoFrame then infoFrame:Hide() end
	ToggleFriendsPanel()
end

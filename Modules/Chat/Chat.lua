local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local module = Core:RegisterModule("Chat")

local initialized
local maxLines = 2048
local chatEditboxes = {}

local function GetSocketTexture(socket, count)
	return strrep("|TInterface\\ItemSocketingFrame\\UI-EmptySocket-"..socket..":0|t", count)
end

local sockets = {
	["BLUE"] = true,
	["RED"] = true,
	["YELLOW"] = true,
	["COGWHEEL"] = true,
	["HYDRAULIC"] = true,
	["META"] = true,
	["PRISMATIC"] = true,
}

function module.IsItemWithGem(link)
	local text = ""
	if issecretvalue(link) or not link then return text end
	local stats = C_Item.GetItemStats(link)
	if not stats then return text end
	for stat, count in pairs(stats) do
		local socket = strmatch(stat, "EMPTY_SOCKET_(%S+)")
		if socket and sockets[socket] then
			text = text..GetSocketTexture(socket, count)
		end
	end
	return text
end

local function StyleChatPanel(name, chatFrame)
	local panel = CreateFrame("Frame", name, UIParent)
	panel:SetFrameStrata(chatFrame:GetFrameStrata())
	panel:SetFrameLevel(chatFrame:GetFrameLevel() - 1)
	Core.ApplyPanelStyle(panel)
	return panel
end

local function PositionChatFrame(frame, anchorTo, offsetX, offsetY)
	frame:ClearAllPoints()
	frame:SetPoint("BOTTOMLEFT", anchorTo, "TOPLEFT", offsetX, offsetY)
	frame:SetWidth(Config.DB.Chat.Width)
	frame:SetHeight(Config.DB.Chat.Height)
end

local function WatchFrame(frame, frameToWatch)
	local function update()
		frame:SetSize(frameToWatch:GetWidth(), frameToWatch:GetHeight())
		frame:ClearAllPoints()

		local point, relativeTo, relativePoint, x, y = frameToWatch:GetPoint()
		if point then
			frame:SetPoint(point, relativeTo, relativePoint, x, y)
		end
	end

	update()

	frameToWatch:HookScript("OnSizeChanged", update)
	frameToWatch:HookScript("OnUpdate", update)
end

function module:UpdateChatSize()
	if not initialized then return end
	for i = 1, NUM_CHAT_WINDOWS do
		local frame = _G["ChatFrame"..i]
		if frame then frame:SetSize(Config.DB.Chat.Width, Config.DB.Chat.Height) end
	end
end

local function UpdateEditBoxAnchor(editBox)
	editBox:SetSize(ChatFrame1:GetWidth(), 20)
	editBox:ClearAllPoints()
	editBox:SetPoint("BOTTOMLEFT", ChatFrame1, "TOPLEFT", 0, 25)
	editBox:SetPoint("BOTTOMRIGHT", ChatFrame1, "TOPRIGHT", 0, 25)
end

local function UpdateEditboxFont(editbox)
	editbox:SetFont(DB.Font[1], Config.DB["Chat"]["EditBoxFontSize"], "")
	editbox.header:SetFont(DB.Font[1], Config.DB["Chat"]["EditBoxFontSize"], "")
end

function module:ToggleEditBoxAnchor()
	if not initialized then return end
	for _, editBox in pairs(chatEditboxes) do
		UpdateEditboxFont(editBox)
	end
end

function module:TabSetAlpha(alpha)
	if self.glow:IsShown() and alpha ~= 1 then
		self:SetAlpha(1)
	elseif alpha < .4 then
		self:SetAlpha(.4)
	end
end

function module:ToggleChatFrameTextures(frame)
	frame:DisableDrawLayer("BORDER")
	frame:DisableDrawLayer("BACKGROUND")
end

local function GradientBackground(self)
    local frame = CreateFrame("Frame", nil, self)
    frame:SetPoint("TOPLEFT", self.Background)
    frame:SetPoint("BOTTOMRIGHT", 26, -7)
    frame:SetFrameLevel(0)

    local windowName = FCF_GetChatWindowInfo(self:GetID())
    if windowName == "LootFTW" then
        local tex = Core.CreateGradientTexture(frame, "H", 0, 0, 0, 0, .7)
        Core.AnchorOutside(tex)

        local line = Core.CreateGradientTexture(frame, "H", DB.r, DB.g, DB.b, 0, .5, nil, Config.PixelMultiplexer + 1)
        line:SetPoint("BOTTOMLEFT", frame, "TOPLEFT")
        line:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT")
    else
        local tex = Core.CreateGradientTexture(frame, "H", 0, 0, 0, .7, 0)
        Core.AnchorOutside(tex)

        local line = Core.CreateGradientTexture(frame, "H", DB.r, DB.g, DB.b, .5, 0, nil, Config.PixelMultiplexer + 1)
        line:SetPoint("BOTTOMLEFT", frame, "TOPLEFT")
        line:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT")
    end

    return frame
end

function module:SkinChatFrame()
	if not self or self.styled then return end

	local name = self:GetName()
	local _, fontSize = self:GetFont()
	self:SetFont(DB.Font[1], fontSize, DB.Font[3])
	self:SetShadowColor(0, 0, 0, 0)

	self:SetClampRectInsets(0, 0, 0, 0)
	self:SetClampedToScreen(false)
	if self:GetMaxLines() < maxLines then
		self:SetMaxLines(maxLines)
	end

	self.__gradient = GradientBackground(self)

	local editBox = _G[name.."EditBox"]
	editBox:SetAltArrowKeyMode(false)
	editBox:SetClampedToScreen(true)
	editBox.__owner = self
	UpdateEditBoxAnchor(editBox)
	Core.RemoveBlizzTextures(editBox, 2)
	local bg = Core.CreateShadowedBackdrop(editBox)
	bg.__bgTex:SetAlpha(0)
	UpdateEditboxFont(editBox)
	tinsert(chatEditboxes, editBox)

	local lang = _G[name.."EditBoxLanguage"]
	lang:GetRegions():SetAlpha(0)
	lang:SetPoint("TOPLEFT", editBox, "TOPRIGHT", 5, 0)
	lang:SetPoint("BOTTOMRIGHT", editBox, "BOTTOMRIGHT", 29, 0)
	Core.CreateShadowedBackdrop(lang)

	local tab = _G[name.."Tab"]
	tab:SetAlpha(1)
	tab.Text:SetFont(DB.Font[1], DB.Font[2]+2, DB.Font[3])
	tab.Text:SetShadowColor(0, 0, 0, 0)
	-- FCF_SetWindowName cached the old font's width for undocking. Blizzard
	-- uses fixed widths for whisper tabs because their names can be secret.
	if self.chatType ~= "WHISPER" and self.chatType ~= "BN_WHISPER" and not issecretvalue(tab:GetText()) then
		PanelTemplates_TabResize(tab, tab.sizePadding or 0)
		tab.textWidth = tab.Text:GetWidth()
		if self.isTemporary and self.isDocked then FCF_DockUpdate() end
	end
	Core.RemoveBlizzTextures(tab, 7)
	hooksecurefunc(tab, "SetAlpha", module.TabSetAlpha)

	local minimize = _G[name.."MinimizeButton"]
	if minimize then
		minimize:Hide()
		minimize.Show = function() end
	end

	self.buttonFrame:SetAlpha(0)
	self.buttonFrame:SetScale(.0001)
	Core.HideObject(self.ScrollToBottomButton)
	module:ToggleChatFrameTextures(self)

	self.oldAlpha = self.oldAlpha or 0 -- fix blizz error, need reviewed

	if self == GeneralDockManager.primary then
		local messageFrame = CommunitiesFrame and CommunitiesFrame.Chat and CommunitiesFrame.Chat.MessageFrame
		if messageFrame then
			messageFrame:SetFont(DB.Font[1], fontSize, DB.Font[3])
		end
	end

	self.styled = true
end

function module:ReskinChat()
	for i = 1, NUM_CHAT_WINDOWS do
		local chatframe = _G["ChatFrame"..i]
		module.SkinChatFrame(chatframe)
	end
	FCF_DockUpdate()

	hooksecurefunc("FCF_OpenTemporaryWindow", function()
		for _, chatFrameName in ipairs(CHAT_FRAMES) do
			local frame = _G[chatFrameName]
			if frame.isTemporary then
				module.SkinChatFrame(frame)
				module:InstallMessageHandler(frame)
			end
		end
	end)
end

local whisperList = {}
function module:UpdateWhisperKeywords()
	if not initialized then return end
	Core.SplitList(whisperList, Config.DB["Chat"]["WhisperInviteKeywords"], true)
end

function module.OnChatWhisper(event, ...)
	local msg, author, _, _, _, _, _, _, _, _, _, guid, presenceID = ...
	if issecretvalue(msg) or issecretvalue(author) or issecretvalue(guid) or issecretvalue(presenceID) or not msg then return end
	if IsInGroup() and not UnitIsGroupLeader("player") and not UnitIsGroupAssistant("player") then return end

	local keyword = strlower(msg)
	for word in pairs(whisperList) do
		if keyword == strlower(word) then
			local guildOnly = Config.DB.Chat.WhisperInviteGuildOnly
			if event == "CHAT_MSG_BN_WHISPER" then
				local account = presenceID and C_BattleNet.GetAccountInfoByID(presenceID)
				if not account or not CanCooperateWithGameAccount(account) then return end
				local game = account.gameAccountInfo
				if not guildOnly or (not issecretvalue(game.playerGuid) and game.playerGuid and IsGuildMember(game.playerGuid)) then
					C_BattleNet.InviteFriend(game.gameAccountID)
				end
			elseif author and (not guildOnly or (guid and IsGuildMember(guid))) then
				C_PartyInfo.InviteUnit(author)
			end
			return
		end
	end
end

function module:WhisperInvite()
	if not Config.DB["Chat"]["WhisperInvite"] then return end
	module:UpdateWhisperKeywords()
	Core:RegisterEvent("CHAT_MSG_WHISPER", module.OnChatWhisper)
	Core:RegisterEvent("CHAT_MSG_BN_WHISPER", module.OnChatWhisper)
end

local function SetFontForExtraElementsInChatTabMenu()
	do
		local function IsSelected(height)
			local _, fontHeight = FCF_GetCurrentChatFrame():GetFont()
			return height == floor(fontHeight + .5)
		end

		local function SetSelected(height)
			FCF_SetChatWindowFontSize(nil, FCF_GetCurrentChatFrame(), height)
		end

		Menu.ModifyMenu("MENU_FCF_TAB", function(self, rootDescription, data)
			local fontSizeSubmenu = rootDescription:CreateButton(DB.InfoColor..L["MoreFontSize"])
			for i = 10, 30 do
				fontSizeSubmenu:CreateRadio((format(FONT_SIZE_TEMPLATE, i)), IsSelected, SetSelected, i)
			end
		end)
	end
end

local function ConfigureChatWindows()
	local function GetChatFrameByName(name)
		for i = 1, NUM_CHAT_WINDOWS do
			if FCF_GetChatWindowInfo(i) == name then
				return _G["ChatFrame" .. i]
			end
		end
	end

	local general = ChatFrame1
	local removeGroups = {
		"TRADE",
		"COMBAT_XP_GAIN",
		"COMBAT_HONOR_GAIN",
		"COMBAT_FACTION_CHANGE",
		"SKILL",
		"LOOT",
		"MONEY",
		"TRADESKILLS",
		"OPENING",
		"PET_INFO",
		"MISC_INFO"
	}
	for _, group in pairs(removeGroups) do
		ChatFrame_RemoveMessageGroup(general, group)
	end

	if not GetChatFrameByName("Trade") then
		local tradeFrame, _ = FCF_OpenNewWindow("Trade")
		FCF_SetWindowName(tradeFrame, "Trade")
		FCF_DockFrame(tradeFrame)

		ChatFrame_RemoveAllMessageGroups(tradeFrame)
		ChatFrame_RemoveAllChannels(tradeFrame)

		ChatFrame_AddChannel(tradeFrame, "Trade")
	end

	if not GetChatFrameByName("LFG") then
		local lfgFrame, _ = FCF_OpenNewWindow("LFG")
		FCF_SetWindowName(lfgFrame, "LFG")
		FCF_DockFrame(lfgFrame)

		ChatFrame_RemoveAllMessageGroups(lfgFrame)
		ChatFrame_RemoveAllChannels(lfgFrame)

		ChatFrame_AddChannel(lfgFrame, "LookingForGroup")
	end

	if not GetChatFrameByName("LootFTW") then
		local lootFrame, _ = FCF_OpenNewWindow("LootFTW")
		FCF_SetWindowName(lootFrame, "LootFTW")
		FCF_UnDockFrame(lootFrame)

		ChatFrame_RemoveAllMessageGroups(lootFrame)
		ChatFrame_RemoveAllChannels(lootFrame)

		local lootGroups = {
			"COMBAT_FACTION_CHANGE",
			"SKILL",
			"LOOT",
			"MONEY"
		}
		for _, group in ipairs(lootGroups) do
			ChatFrame_AddMessageGroup(lootFrame, group)
		end
	end

	local lootChatFrame = GetChatFrameByName("LootFTW")
	C_Timer.After(0.2, function()
		if lootChatFrame then
			local rightPanel = Core:GetModule("Infobars").RightBottomPanel
			PositionChatFrame(lootChatFrame, rightPanel, 0, 6)

			local rightChatPanel = StyleChatPanel("LauringUIChatPanelRight", lootChatFrame)
			WatchFrame(rightChatPanel, lootChatFrame)


			local minimizeButton = lootChatFrame.minimizeButton
			if minimizeButton then
				minimizeButton:Hide()
				minimizeButton.Show = function() end
			end
		end
	end)

	local function EnsureChannelAssignment()
		C_Timer.After(1, function()
			local tradeFrame = GetChatFrameByName("Trade")
			local lfgFrame = GetChatFrameByName("LFG")

			if tradeFrame then
				ChatFrame_RemoveAllChannels(tradeFrame)
				ChatFrame_AddChannel(tradeFrame, "Trade")
			end

			if lfgFrame then
				ChatFrame_RemoveAllChannels(lfgFrame)
				ChatFrame_AddChannel(lfgFrame, "LookingForGroup")
			end
		end)
	end

	Core:RegisterEvent("PLAYER_ENTERING_WORLD", EnsureChannelAssignment)
end

function module:OnLogin()
	if initialized or not Config.DB.Chat.Enable then return end
	initialized = true
	--ConfigureChatWindows()
	self:ReskinChat()

	SetCVar("chatStyle", "classic")
	SetCVar("chatMouseScroll", 1)
	CombatLogQuickButtonFrame_CustomTexture:SetTexture(nil)

	module:ChannelRename()
	module:ChatCopy()
	module:UrlCopy()
	module:WhisperInvite()

	self:UpdateChatSize()

	SetFontForExtraElementsInChatTabMenu()

	--local cf1 = ChatFrame1
	--local leftPanel = Core:GetModule("Infobars").LeftBottomPanel
	--local leftChatPanel = StyleChatPanel("LauringUIChatPanelLeft", cf1)
	--PositionChatFrame(cf1, leftPanel, 0, 6)
	--WatchFrame(leftChatPanel, cf1)
end

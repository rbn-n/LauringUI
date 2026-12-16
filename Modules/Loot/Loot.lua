local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local Loot = Core:RegisterModule("Loot")

-- Improved Loot Frame, by Cybeloras
-- RayUI Loot, by fgprodigal
local channels = {
	{"SAY", SAY_MESSAGE, 1, 1, 1},
	{"GUILD", GUILD_MESSAGE, .25, 1, .25},
	{"PARTY", PARTY_MESSAGE, 2/3, 2/3, 1},
	{"RAID", RAID_MESSAGE, 1, .5, 0},
}

local function CanAnnounce(channel)
	if C_ChatInfo.InChatMessagingLockdown() or not C_SocialRestrictions.CanSendChat() then return false end
	if channel == "GUILD" then return IsInGuild() and C_GuildInfo.CanSpeakInGuildChat() end
	if channel == "PARTY" then return IsInGroup(LE_PARTY_CATEGORY_HOME) end
	if channel == "RAID" then return IsInRaid(LE_PARTY_CATEGORY_HOME) end
	return channel == "SAY"
end

local function TargetName()
	if not C_Secrets.ShouldUnitIdentityBeSecret("target") then
		return scrubsecretvalues(UnitName("target"))
	end
end

local function AnnouncementTitle()
	local exists, player = UnitExists("target"), UnitIsPlayer("target")
	if hasanysecretvalues(exists, player) then return end
	if not exists or player then return L["Loots in chest"] end
	local name = TargetName()
	if name then return name.." "..L["Loots"] end
end

local function GetAnnouncementLink(slot, minimum)
	local kind = GetLootSlotType(slot)
	if issecretvalue(kind) or kind ~= Enum.LootSlotType.Item then return end
	-- A lock affects taking the item, not the original link/quality filter.
	local _, _, _, _, quality = GetLootSlotInfo(slot)
	if issecretvalue(quality) or not quality or quality < minimum then return end
	local link = GetLootSlotLink(slot)
	if not issecretvalue(link) and link and link ~= "" then return link end
end

-- Read the live slots on each click. Never queue chat outside the input event.
local function Announce(button)
	local channel, sent = button.channel, button.sent
	local settings = Config.DB.Loot
	if not settings.Enable or not settings.Announce or not LootFrame.isOpen or LootFrame.isInEditMode then return end
	if not LootFrame:IsVisible() or not CanAnnounce(channel) then return end

	local count = GetNumLootItems()
	if issecretvalue(count) then return end
	for slot = 1, count do
		local link = GetAnnouncementLink(slot, settings.AnnounceRarity)
		if link and sent[slot] ~= link then
			if not next(sent) and settings.AnnounceTitle then
				local title = AnnouncementTitle()
				if title then C_ChatInfo.SendChatMessage("*** "..title.." ***", channel) end
			end
			sent[slot] = link
			C_ChatInfo.SendChatMessage("- "..link, channel)
		end
	end
end

local function CreateAnnouncementButtons(frame)
	local previous = frame.ClosePanelButton
	local buttons = {}
	for _, data in ipairs(channels) do
		local button = CreateFrame("Button", nil, frame.TitleContainer)
		button:SetSize(17, 17)
		button:SetPoint("RIGHT", previous, "LEFT", -3, 0)
		Core.CreateIcon(button, DB.StatusBarTexture, true)
		button.__shadow = Core.CreateShadow(button)
		button.Icon:SetVertexColor(data[3], data[4], data[5])
		button.channel = data[1]
		button.sent = {}
		button:SetScript("OnClick", Announce)
		Core.AddTooltip(button, "ANCHOR_TOP", L["Announce Loots to"]..data[2])
		buttons[#buttons + 1] = button
		previous = button
	end
	-- A new loot session can interrupt the native closing animation before OnHide.
	Core:RegisterEvent("LOOT_CLOSED", function()
		for _, button in ipairs(buttons) do wipe(button.sent) end
	end)
end

local function UpdateTitle(frame)
	local dead = UnitIsDead("target")
	local name = not issecretvalue(dead) and dead and TargetName()
	frame:SetTitle(name or ITEMS)
end

local function InitializeWindow()
	if InCombatLockdown() then
		Core:RegisterEvent("PLAYER_REGEN_ENABLED", InitializeWindow)
		return
	end
	Core:UnregisterEvent("PLAYER_REGEN_ENABLED", InitializeWindow)

	-- The native ScrollBox owns row sizing, recycling, selection and auto-loot.
	local frame = LootFrame
	local title = frame:GetTitleText()
	title:SetFont(DB.Font[1], DB.Font[2] + 2, DB.Font[3])
	title:SetJustifyH("LEFT")
	frame:SetTitleOffsets(3, Config.DB.Loot.Announce and -105 or -24)
	if Config.DB.Loot.Announce then CreateAnnouncementButtons(frame) end
	hooksecurefunc(frame, "Open", UpdateTitle)
	frame:HookScript("OnHide", function(self) self:SetTitle(ITEMS) end)
	if frame.isOpen then UpdateTitle(frame) end
end

function Loot:OnLogin()
	if self.initialized or not Config.DB.Loot.Enable then return end
	self.initialized = true
	EventUtil.ContinueOnAddOnLoaded("Blizzard_UIPanels_Game", function()
		Loot:InitializeRolls()
		InitializeWindow()
	end)
end
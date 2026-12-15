local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local module = Core:GetModule("Chat")

local initialized
local linkType = "lauringurl"
local endings = {H = "|h", T = "|t", A = "|a"}
local patterns = {
	"%a+://[%w_/%.%?%%=~&'%-:#%+]+",
	"www%.[%w_/%.%?%%=~&'%-:#%+]+",
	"[_%w%.~%-]+@[_%w%-]+%.[_%w%.%-]+",
	"%d%d?%d?%.%d%d?%d?%.%d%d?%d?%.%d%d?%d?:%d%d?%d?%d?%d?",
	"%d%d?%d?%.%d%d?%d?%.%d%d?%d?%.%d%d?%d?",
	"[%w_%-]+%.[%w_%-]+%.[%w_%-]+:%d%d%d?%d?%d?",
	"[%w_%-]+%.[%w_%-]+:%d%d%d?%d?%d?",
}

local function HighlightWord(word)
	if not word:find(".", 1, true) and not word:find("://", 1, true) then return end
	for _, pattern in ipairs(patterns) do
		local first, last = word:find(pattern)
		if first then
			local url = word:sub(first, last)
			return word:sub(1, first - 1).."|H"..linkType..":"..url.."|h"..DB.InfoColor.."["..url.."]|r|h"..word:sub(last + 1)
		end
	end
end

local function FormatText(text)
	if not text:find(".", 1, true) and not text:find("://", 1, true) then return text end
	return (text:gsub("[^%s|]+", HighlightWord))
end

-- Keep hyperlink payloads, labels, textures and atlases out of URL detection.
function module.SearchForURL(text)
	if not text:find(".", 1, true) and not text:find("://", 1, true) then return text end
	local result, pos = "", 1
	while true do
		local first, _, kind = text:find("|([HTAc])", pos)
		if not first then break end
		local marker = endings[kind]
		local finish = kind == "c" and first + 8 or text:find(marker, first + 2, true)
		if finish and kind == "H" then finish = text:find(marker, finish + 2, true) end
		if not finish then return result..text:sub(pos) end
		local markup = text:sub(first, finish + 1)
		if markup:sub(1, 10) == "|Hchannel:" then
			markup = markup:gsub("|h%[(%d+)%..-%]|h$", "|h[%1]|h")
		end
		result = result..FormatText(text:sub(pos, first - 1))..markup
		pos = finish + 2
	end
	return result..FormatText(text:sub(pos))
end

local function CopyURL(_, _, data, context)
	local value = data.options
	if issecretvalue(value) or value == "" then return end
	local editBox = ChatFrameUtil.ChooseBoxForSend(context.frame)
	ChatFrameUtil.ActivateChat(editBox)
	editBox:SetText(value)
	editBox:HighlightText()
end

local function HandleInvite(link)
	local kind, value = LinkUtil.SplitLinkData(link)
	if kind ~= "player" and kind ~= "BNplayer" then return end

	local name, id = strsplit(":", value)
	if kind == "BNplayer" then
		local accountID = tonumber(id)
		local account = accountID and C_BattleNet.GetAccountInfoByID(accountID)
		if not account or not CanCooperateWithGameAccount(account) then return end
		local game = account.gameAccountInfo
		if IsAltKeyDown() then
			C_BattleNet.InviteFriend(game.gameAccountID)
		elseif game.characterName and game.realmName then
			C_GuildInfo.Invite(game.characterName.."-"..game.realmName)
		end
	elseif IsAltKeyDown() then
		C_PartyInfo.InviteUnit(name)
	else
		C_GuildInfo.Invite(name)
	end
	local editBox = ChatFrameUtil.GetActiveWindow()
	local draft = editBox and editBox:GetText()
	if not issecretvalue(draft) and draft == "" then editBox:ClearChat() end
end

function module.SetItemRefHook(link, _, button)
	if issecretvalue(link) or issecretvalue(button) or not link or button ~= "LeftButton" then return end
	if IsAltKeyDown() or IsControlKeyDown() then
		HandleInvite(link)
		return
	end
	if not MailFrame or not MailFrame:IsShown() or not IsModifiedClick("CHATLINK") or ChatFrameUtil.GetActiveWindow() then return end
	if StaticPopup_Visible("ADD_IGNORE") or StaticPopup_Visible("ADD_FRIEND") or StaticPopup_Visible("ADD_GUILDMEMBER")
		or StaticPopup_Visible("ADD_RAIDMEMBER") or StaticPopup_Visible("CHANNEL_INVITE") then return end

	local kind, value = LinkUtil.SplitLinkData(link)
	if kind ~= "player" and kind ~= "playerGM" and kind ~= "playerCommunity" then return end
	local fullname = strsplit(":", value)
	if not fullname or fullname == "" then return end
	local name, server = strsplit("-", fullname)
	MailFrameTab_OnClick(nil, 2)
	SendMailNameEditBox:SetText(server and server ~= DB.MyRealm and fullname or name)
	SendMailNameEditBox:HighlightText()
end

function module:UrlCopy()
	if initialized then return end
	initialized = true
	LinkUtil.RegisterLinkHandler(linkType, CopyURL)
	hooksecurefunc("SetItemRef", self.SetItemRefHook)
end

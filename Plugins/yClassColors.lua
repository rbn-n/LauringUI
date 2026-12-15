local _, ns = ...
local Core, _, _, DB = unpack(ns)
-- yClassColors, by yleaf, NDui MOD

local function ClassColor(class)
	if not issecretvalue(class) and class then
		return DB.ClassColors[DB.ClassList[class] or class]
	end
end

local function WatchRows(scrollBox, style)
	scrollBox:ForEachFrame(style)
	ScrollUtil.AddInitializedFrameCallback(scrollBox, function(_, row, data)
		style(row, data)
	end, {})
end

local function ColorLevel(text, level)
	if not issecretvalue(level) and level then
		local color = GetQuestDifficultyColor(level)
		text:SetTextColor(color.r, color.g, color.b)
	end
end

-- Blizzard colors names in UpdatePresence. Guild updates can refresh columns alone.
local function ColorGuildRow(row)
	local member = row:GetMemberInfo()
	if not member or issecretvalue(member.presence) then return end
	if issecretvalue(member.guildRankOrder) or not member.guildRankOrder then return end

	if member.presence == Enum.ClubMemberPresence.Offline then
		row.Level:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
		row.Zone:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
		row.Rank:SetTextColor(DISABLED_FONT_COLOR:GetRGB())
		return
	end
	row.Level:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
	ColorLevel(row.Level, member.level)
	if member.presence ~= Enum.ClubMemberPresence.OnlineMobile and not issecretvalue(member.zone) and member.zone and member.zone == GetRealZoneText() then
		row.Zone:SetTextColor(0, 1, 0)
	else
		row.Zone:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
	end
	local color = Core.RedYellowGreenCurve:Evaluate(Clamp((member.guildRankOrder - 1) / 10, 0, 1))
	row.Rank:SetTextColor(color:GetRGB())
end

EventUtil.ContinueOnAddOnLoaded("Blizzard_Communities", function()
	local hooked = {}
	WatchRows(CommunitiesFrame.MemberList.ScrollBox, function(row)
		if hooked[row] then return end
		hooked[row] = true
		hooksecurefunc(row, "RefreshExpandedColumns", ColorGuildRow)
		ColorGuildRow(row)
	end)
end)

local function ColorFriend(row, data)
	local name, class, area, level
	if data.buttonType == FRIENDS_BUTTON_TYPE_WOW then
		local info = C_FriendList.GetFriendInfoByIndex(data.id)
		if not info or issecretvalue(info.connected) or not info.connected then return end
		name, class, area, level = info.name, info.className, info.area, info.level
	elseif data.buttonType == FRIENDS_BUTTON_TYPE_BNET then
		local account = C_BattleNet.GetFriendAccountInfo(data.id)
		local game = account and account.gameAccountInfo
		if not game or issecretvalue(game.isOnline) or not game.isOnline or game.clientProgram ~= BNET_CLIENT_WOW then return end
		name, class, area = game.characterName, game.classFilename or game.className, game.areaName
	else
		return
	end

	-- Retain Blizzard's account name, localized level template and presence text.
	local text = row.name:GetText()
	local color = ClassColor(class)
	if color and not issecretvalue(text) and text and not issecretvalue(name) and name and name ~= "" then
		local pos = 1
		if data.buttonType == FRIENDS_BUTTON_TYPE_BNET then
			pos = text:find("(", 1, true)
			if not pos then return end
		end
		local start, finish = text:find(name, pos, true)
		if start then
			local tail = text:sub(finish + 1)
			if not issecretvalue(level) and level then
				tail = tail:gsub(tostring(level), Core.HexRGB(GetQuestDifficultyColor(level))..level.."|r", 1)
			end
			row.name:SetText(text:sub(1, start - 1)..Core.HexRGB(color)..name.."|r"..tail)
		end
	end
	local infoText = row.info:GetText()
	if not issecretvalue(area) and area and not issecretvalue(infoText) and infoText == area and area == GetRealZoneText() then
		row.info:SetText("|cff00ff00"..area.."|r")
	end
end

EventUtil.ContinueOnAddOnLoaded("Blizzard_FriendsFrame", function()
	WatchRows(FriendsListFrame.ScrollBox, ColorFriend)
end)

local function ColorWho(row, data)
	local info = data.info
	local color = ClassColor(info.filename) or HIGHLIGHT_FONT_COLOR
	row.Name:SetTextColor(color.r, color.g, color.b)
	row.Level:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
	ColorLevel(row.Level, info.level)
	local text = row.Variable:GetText()
	if not issecretvalue(text) and text and text ~= "" and
		(text == GetRealZoneText() or text == GetGuildInfo("player") or text == UnitRace("player")) then
		row.Variable:SetTextColor(0, 1, 0)
	else
		row.Variable:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
	end
end

EventUtil.ContinueOnAddOnLoaded("Blizzard_GroupFinder_VanillaStyle", function()
	WatchRows(LFGWhoListFrame.ScrollBox, ColorWho)
end)

-- The scoreboard table builder repopulates and recolors pooled cells on AddRow.
local function ColorScore(row)
	local data = row.rowData
	if issecretvalue(data) or not data or not canaccesstable(data) then return end
	local color = ClassColor(data.classToken)
	if not color or not row.cells then return end
	for _, cell in ipairs(row.cells) do
		if cell.Populate == PVPCellNameMixin.Populate then
			cell.text:SetVertexColor(color.r, color.g, color.b)
			if not issecretvalue(data.name) and data.name then
				if data.name == DB.MyName then
					cell.text:SetText("> "..data.name.." <")
				elseif not issecretvalue(data.faction) then
					local name, realm = data.name:match("^(.-) %- (.+)$")
					if realm then
						local realmColor = data.faction == 1 and "|cff00adf0" or "|cffff1919"
						cell.text:SetText(name.." - "..realmColor..realm.."|r")
					end
				end
			end
			return
		end
	end
end

EventUtil.ContinueOnAddOnLoaded("Blizzard_PVPMatch", function()
	hooksecurefunc(PVPMatchScoreboard.tableBuilder, "AddRow", function(_, row)
		ColorScore(row)
	end)
	PVPMatchScoreboard.ScrollBox:ForEachFrame(ColorScore)
end)

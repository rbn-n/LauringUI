local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local module = Core:GetModule("Chat")

local gsub = string.gsub
local BetterDate = TimeUtil.BetterDate
local originalAddMessage = {}
local timestampPrefix = "^"..DB.GreyColor.."%[%d%d?:%d%d[^%]]*%] |r"
local initialized
local lastTime, lastFormat, lastLocal, lastNative, stamp, nativeStamp

local timestampFormat = {
	[2] = "[%I:%M %p] ",
	[3] = "[%I:%M:%S %p] ",
	[4] = "[%H:%M] ",
	[5] = "[%H:%M:%S] ",
}

local function AddTimestamp(text, format)
	local now = time()
	local useLocal = GetCVarBool("timeMgrUseLocalTime")
	local native = ChatFrameUtil.GetTimestampFormat()
	if now ~= lastTime or format ~= lastFormat or useLocal ~= lastLocal or native ~= lastNative then
		local displayTime = now
		if not useLocal then
			local calendar = C_DateAndTime.GetCurrentCalendarTime()
			displayTime = time({
				year = calendar.year, month = calendar.month, day = calendar.monthDay,
				hour = calendar.hour, min = calendar.minute, sec = tonumber(date("%S", now)),
			})
		end
		stamp = DB.GreyColor..BetterDate(format, displayTime).."|r"
		nativeStamp = native and BetterDate(native, now)
		lastTime, lastFormat, lastLocal, lastNative = now, format, useLocal, native
	end

	if nativeStamp and text:sub(1, #nativeStamp) == nativeStamp then
		text = text:sub(#nativeStamp + 1)
	end
	return stamp..text
end

function module:UpdateChannelNames(text, ...)
	local send = originalAddMessage[self]
	if issecretvalue(text) or type(text) ~= "string" or text == "" or text:find("|K", 1, true) then
		return send(self, text, ...)
	end

	local format = timestampFormat[LauringUIAccountDB.TimestampFormat]
	if format and text:find(timestampPrefix) then
		return send(self, text, ...)
	end
	if format then text = AddTimestamp(text, format) end
	text = module.SearchForURL(text)

	local r, g, b = ...
	if Config.DB.Chat.WhisperColor and not issecretvalue(r) and not issecretvalue(g) and not issecretvalue(b)
		and r and g and b and text:find(L["Tell"].." |H[BN]*player.+%]") then
		return send(self, text, r*.7, g*.7, b*.7, select(4, ...))
	end
	return send(self, text, ...)
end

function module:InstallMessageHandler(frame)
	if frame ~= ChatFrame2 and not originalAddMessage[frame] then
		originalAddMessage[frame] = frame.AddMessage
		frame.AddMessage = module.UpdateChannelNames
	end
end

function module:ChannelRename()
	if initialized then return end
	initialized = true
	for i = 1, NUM_CHAT_WINDOWS do
		self:InstallMessageHandler(_G["ChatFrame"..i])
	end

	--online/offline info
	ERR_FRIEND_ONLINE_SS = gsub(ERR_FRIEND_ONLINE_SS, "%]%|h", "]|h|cff00c957")
	ERR_FRIEND_OFFLINE_S = gsub(ERR_FRIEND_OFFLINE_S, "%%s", "%%s|cffff7f50")

	--whisper
	CHAT_WHISPER_INFORM_GET = L["Tell"].." %s "
	CHAT_WHISPER_GET = L["From"].." %s "
	CHAT_BN_WHISPER_INFORM_GET = L["Tell"].." %s "
	CHAT_BN_WHISPER_GET = L["From"].." %s "

	--say / yell
	CHAT_SAY_GET = "%s "
	CHAT_YELL_GET = "%s "


	--guild
	CHAT_GUILD_GET = "|Hchannel:GUILD|h[G]|h %s "
	CHAT_OFFICER_GET = "|Hchannel:OFFICER|h[O]|h %s "

	--raid
	CHAT_RAID_GET = "|Hchannel:RAID|h[R]|h %s "
	CHAT_RAID_WARNING_GET = "[RW] %s "
	CHAT_RAID_LEADER_GET = "|Hchannel:RAID|h[RL]|h %s "

	--party
	CHAT_PARTY_GET = "|Hchannel:PARTY|h[P]|h %s "
	CHAT_PARTY_LEADER_GET =  "|Hchannel:PARTY|h[PL]|h %s "
	CHAT_PARTY_GUIDE_GET =  "|Hchannel:PARTY|h[PG]|h %s "

	--instance
	CHAT_INSTANCE_CHAT_GET = "|Hchannel:INSTANCE|h[I]|h %s "
	CHAT_INSTANCE_CHAT_LEADER_GET = "|Hchannel:INSTANCE|h[IL]|h %s "

	--flags
	CHAT_FLAG_AFK = "[AFK] "
	CHAT_FLAG_DND = "[DND] "
	CHAT_FLAG_GM = "[GM] "
end

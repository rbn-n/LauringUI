local _, ns = ...
local Core, Config, L, DB = unpack(ns)

local oUF = ns.oUF
local format = string.format
local AFK, DND, DEAD, PLAYER_OFFLINE, LEVEL = AFK, DND, DEAD, PLAYER_OFFLINE, LEVEL
local ALTERNATE_POWER_INDEX = Enum.PowerType.Alternate
local UnitIsDeadOrGhost, UnitIsConnected, UnitIsTapDenied, UnitIsPlayer = UnitIsDeadOrGhost, UnitIsConnected, UnitIsTapDenied, UnitIsPlayer
local UnitHealth, UnitHealthMax, UnitPower, UnitPowerType = UnitHealth, UnitHealthMax, UnitPower, UnitPowerType
local UnitLevel, UnitClassification = UnitLevel, UnitClassification
local UnitIsAFK, UnitIsDND, UnitIsDead, UnitIsGhost = UnitIsAFK, UnitIsDND, UnitIsDead, UnitIsGhost
local GetCreatureDifficultyColor = GetCreatureDifficultyColor
local UnitIsFeignDeath = UnitIsFeignDeath

local FEIGN_DEATH
local function GetFeignDeathTag()
	if not FEIGN_DEATH then
		FEIGN_DEATH = C_Spell.GetSpellName(5384)
	end
	return FEIGN_DEATH
end

local function FormatAmount(value)
	if not issecretvalue(value) then return Core.Numb(value) end
	if LauringUIAccountDB.NumberFormat == 1 or LauringUIAccountDB.NumberFormat == 2 then
		return AbbreviateNumbers(value)
	end
	return format("%.0f", value)
end

local percentColors = C_CurveUtil.CreateColorCurve()
percentColors:SetType(Enum.LuaCurveType.Step)
percentColors:AddPoint(0, CreateColor(1, .1, .1))
percentColors:AddPoint(.2, CreateColor(1, .5, 0))
percentColors:AddPoint(.35, CreateColor(1, .9, .3))
percentColors:AddPoint(.8, CreateColor(1, 1, 1))

local function PowerPercent(unit, curve)
	return UnitPowerPercent(unit, nil, false, curve)
end

local function HealthPercent(unit, curve)
	return UnitHealthPercent(unit, true, curve)
end

local function FormatResource(unit, mode, current, maximum, missing, percent, decimals)
	if mode == "current" then
		return FormatAmount(current(unit))
	elseif mode == "currentmax" then
		local cur, max = current(unit), maximum(unit)
		if not issecretvalue(cur) and not issecretvalue(max) and cur == max then
			return FormatAmount(max)
		end
		return format("%s | %s", FormatAmount(cur), FormatAmount(max))
	elseif mode == "loss" then
		local loss = missing(unit)
		if issecretvalue(loss) then return C_StringUtil.TruncateWhenZero(loss) end
		if loss ~= 0 then return FormatAmount(loss) end
	elseif mode == "losspercent" then
		local amount = missing(unit)
		if not issecretvalue(amount) and amount == 0 then return end
		local loss = percent(unit, CurveConstants.ReverseTo100)
		if issecretvalue(loss) then return format("%.1f", loss) end
		return Core:Round(loss, 1)
	elseif mode == "percent" or mode == "cleanpercent" or mode == "currentpercent" then
		local per = percent(unit, CurveConstants.ScaleTo100)
		local text
		if issecretvalue(per) then
			text = format(mode == "cleanpercent" and "%.0f" or decimals == 1 and "%.1f" or "%.0f", per)
		else
			per = Core:Round(per, decimals)
			if mode ~= "cleanpercent" and per == 100 then
				if mode == "currentpercent" then return FormatAmount(current(unit)) end
				return
			end
			text = mode == "cleanpercent" and Core:Round(per) or per
		end
		if mode == "cleanpercent" then return text end
		local color = percent(unit, percentColors)
		text = format("%s%s", color:GenerateHexColorMarkup(), text)
		if mode == "currentpercent" then return format("%s | %s", FormatAmount(current(unit)), text) end
		return text
	end
end

oUF.Tags.Methods["VariousHP"] = function(unit, _, mode)
	if UnitIsDeadOrGhost(unit) or not UnitIsConnected(unit) or UnitIsFeignDeath(unit) then
		if mode == "cleanpercent" then return "" end
		return oUF.Tags.Methods["DDG"](unit)
	end
	return FormatResource(unit, mode, UnitHealth, UnitHealthMax, UnitHealthMissing, HealthPercent, 1)
end
oUF.Tags.Events["VariousHP"] = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_CONNECTION PLAYER_FLAGS_CHANGED PARTY_MEMBER_ENABLE PARTY_MEMBER_DISABLE"

oUF.Tags.Methods["VariousMP"] = function(unit, _, mode)
	return FormatResource(unit, mode, UnitPower, UnitPowerMax, UnitPowerMissing, PowerPercent, 0)
end
oUF.Tags.Events["VariousMP"] = "UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER"

oUF.Tags.Methods["color"] = function(unit)
	if UnitIsTapDenied(unit) then
		return oUF.colors.tapped:GenerateHexColorMarkup()
	end
	return Core.GetUnitFrameColor(unit, oUF.colors):GenerateHexColorMarkup()
end
oUF.Tags.Events["color"] = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_NAME_UPDATE UNIT_FACTION UNIT_CONNECTION PLAYER_FLAGS_CHANGED"

local function IsAfkOrDnd(unit)
	if scrubsecretvalues(UnitIsAFK(unit)) then
		return "|cffCFCFCF <"..AFK..">|r"
	elseif scrubsecretvalues(UnitIsDND(unit)) then
		return "|cffCFCFCF <"..DND..">|r"
	else
		return ""
	end
end

oUF.Tags.Methods["afkdnd"] = function(unit)
	return IsAfkOrDnd(unit)
end
oUF.Tags.Events["afkdnd"] = "PLAYER_FLAGS_CHANGED"

local function IsDdg(unit)
	if UnitIsFeignDeath(unit) then
		return "|cff99ccff"..GetFeignDeathTag().."|r"
	elseif UnitIsDead(unit) then
		return "|cffCFCFCF"..DEAD.."|r"
	elseif UnitIsGhost(unit) then
		return "|cffCFCFCF"..L["Ghost"].."|r"
	elseif not UnitIsConnected(unit) then
		return "|cffCFCFCF"..PLAYER_OFFLINE.."|r"
	end
end

oUF.Tags.Methods["DDG"] = function(unit)
	return IsDdg(unit)
end
oUF.Tags.Events["DDG"] = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_NAME_UPDATE UNIT_CONNECTION PLAYER_FLAGS_CHANGED"

-- Level tags
oUF.Tags.Methods["fulllevel"] = function(unit)
	local level = UnitLevel(unit)
	local color = Core.HexRGB(GetCreatureDifficultyColor(level))
	if level > 0 then
		level = color..level.."|r"
	else
		level = "|cffff0000??|r"
	end
	local str = level

	local class = UnitClassification(unit)
	if not UnitIsConnected(unit) then
		str = "??"
	elseif class == "worldboss" then
		str = "|cffff0000Boss|r"
	elseif class == "rareelite" then
		str = level.."|cff0080ffR|r+"
	elseif class == "elite" then
		str = level.."+"
	elseif class == "rare" then
		str = level.."|cff0080ffR|r"
	end

	return str
end
oUF.Tags.Events["fulllevel"] = "UNIT_LEVEL PLAYER_LEVEL_UP UNIT_CLASSIFICATION_CHANGED"

-- RaidFrame tags
local healthModeType = {
	[2] = "percent",
	[3] = "current",
	[4] = "loss",
	[5] = "losspercent",
}
oUF.Tags.Methods["raidhp"] = function(unit)
	local healthType = healthModeType[Config.DB["UFs"]["RaidHPMode"]]
	return oUF.Tags.Methods["VariousHP"](unit, _, healthType)
end
oUF.Tags.Events["raidhp"] = oUF.Tags.Events["VariousHP"]

-- Nameplate tags
local platePowerColors = C_CurveUtil.CreateColorCurve()
platePowerColors:SetType(Enum.LuaCurveType.Step)
platePowerColors:AddPoint(0, CreateColor(.8, .8, 1))
platePowerColors:AddPoint(.51, CreateColor(1, 1, .1))
platePowerColors:AddPoint(.86, CreateColor(1, .1, .1))

oUF.Tags.Methods["nppp"] = function(unit)
	local color = PowerPercent(unit, platePowerColors)
	return format("%s%d|r", color:GenerateHexColorMarkup(), PowerPercent(unit, CurveConstants.ScaleTo100))
end
oUF.Tags.Events["nppp"] = "UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER"

oUF.Tags.Methods["nplevel"] = function(unit)
	local level = UnitLevel(unit)
	if level and level ~= UnitLevel("player") then
		if level > 0 then
			return Core.HexRGB(GetCreatureDifficultyColor(level))..level.."|r "
		else
			return "|cffff0000??|r "
		end
	else
		return ""
	end
end
oUF.Tags.Events["nplevel"] = "UNIT_LEVEL PLAYER_LEVEL_UP"

local NPClassifies = {
	rare = "  ",
	elite = "  ",
	rareelite = "  ",
	worldboss = "  ",
}
oUF.Tags.Methods["nprare"] = function(unit)
	local class = UnitClassification(unit)
	return class and NPClassifies[class]
end
oUF.Tags.Events["nprare"] = "UNIT_CLASSIFICATION_CHANGED"

oUF.Tags.Methods["pppower"] = function(unit)
	if UnitPowerType(unit) == Enum.PowerType.Mana then
		return format("%d", PowerPercent(unit, CurveConstants.ScaleTo100))
	end
	return format("%d", UnitPower(unit))
end
oUF.Tags.Events["pppower"] = "UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER"

oUF.Tags.Methods["npctitle"] = function(unit)
	local isPlayer = UnitIsPlayer(unit)
	if isPlayer and Config.DB["Nameplates"]["NameOnlyGuild"] then
		local guildName = GetGuildInfo(unit)
		if guildName then
			return "<"..guildName..">"
		end
	elseif not isPlayer and Config.DB["Nameplates"]["NameOnlyTitle"] then
		Core.ScanTip:SetOwner(UIParent, "ANCHOR_NONE")
		Core.ScanTip:SetUnit(unit)

		local title = _G[format("LauringUI_ScanTooltipTextLeft%d", GetCVarBool("colorblindmode") and 3 or 2)]:GetText()
		if title and not strfind(title, "^"..LEVEL) then
			return title
		end
	end
end
oUF.Tags.Events["npctitle"] = "UNIT_NAME_UPDATE"

oUF.Tags.Methods["tarname"] = function(unit)
	local tarUnit = unit.."target"
	if UnitExists(tarUnit) then
		return format("%s%s", oUF.Tags.Methods["color"](tarUnit), UnitName(tarUnit))
	end
end
oUF.Tags.Events["tarname"] = "UNIT_NAME_UPDATE UNIT_THREAT_SITUATION_UPDATE UNIT_HEALTH"

-- AltPower value tag
oUF.Tags.Methods["altpower"] = function(unit)
	local max = UnitPowerMax(unit, ALTERNATE_POWER_INDEX)
	if not UnitIsDeadOrGhost(unit) and (issecretvalue(max) or max > 0) then
		return format("%.0f%%", UnitPowerPercent(unit, ALTERNATE_POWER_INDEX, false, CurveConstants.ScaleTo100))
	end
end
oUF.Tags.Events["altpower"] = "UNIT_POWER_UPDATE"

-- Eclipse power for Druid
oUF.Tags.Methods["cureclipse"] = function()
	local bar = _G.oUF_Player and _G.oUF_Player.EclipseBar
	local value = UnitPower("player", Enum.PowerType.Balance)
	if not issecretvalue(value) then value = math.abs(value) end
	if bar and bar.direction == "sun" then return format("|cff4d85e6%d>", value) end
	if bar and bar.direction == "moon" then return format("|cffccd199<%d", value) end
	return format("%d", value)
end
oUF.Tags.Events["cureclipse"] = "UNIT_POWER_FREQUENT ECLIPSE_DIRECTION_CHANGE"

oUF.Tags.Methods["abbrevname"] = function(unit)
	local name = UnitName(unit)
	if issecretvalue(name) then return name end
	if not name then return "" end

	if #name <= 20 then
		return name
	end

	local parts = {}
	for word in name:gmatch("%S+") do
		tinsert(parts, word)
	end

	local last = tremove(parts) -- Remove and save last word
	for i, word in ipairs(parts) do
		parts[i] = strsub(word, 1, 1) .. "."
	end

	tinsert(parts, last)
	return table.concat(parts, " ")
end

oUF.Tags.Events["abbrevname"] = "UNIT_NAME_UPDATE"

oUF.Tags.Methods["abbrevname:short"] = function(unit)
	local name = UnitName(unit)
	if issecretvalue(name) then return name end
	if not name then return "" end

	if #name <= 10 then
		return name
	end

	local parts = {}
	for word in name:gmatch("%S+") do
		tinsert(parts, word)
	end

	local last = tremove(parts) -- Remove and save last word
	for i, word in ipairs(parts) do
		parts[i] = strsub(word, 1, 1) .. "."
	end

	tinsert(parts, last)
	return table.concat(parts, " ")
end

oUF.Tags.Events["abbrevname:short"] = "UNIT_NAME_UPDATE"

oUF.Tags.Methods["nameOrCondition"] = function(unit)
	local isDdg = IsDdg(unit)
	if isDdg then
		return isDdg
	end

	if scrubsecretvalues(UnitIsAFK(unit)) then
		return "|cffCFCFCF <"..AFK..">|r"
	end

	local color = oUF.Tags.Methods["color"](unit) or ""
	local abbrev = oUF.Tags.Methods["abbrevname"](unit)
	return format("%s%s", color, abbrev)
end

oUF.Tags.Events["nameOrCondition"] = table.concat({
	"PLAYER_FLAGS_CHANGED",
	"UNIT_HEALTH",
	"UNIT_MAXHEALTH",
	"UNIT_NAME_UPDATE",
	"UNIT_CONNECTION",
	"UNIT_FACTION",
}, " ")

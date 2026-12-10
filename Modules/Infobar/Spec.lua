local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local module = Core:GetModule("Infobar")

local INFO = module:RegisterInfobar("Spec", Config.Infobar.SpecPosition)

local function AddIcon(texture)
	if not texture then return "" end
	return "|T"..texture..":12:12:0:0:64:64:4:60:4:60|t "
end

local points, names, icons = {}, {}, {}

local function GetTalentString()
	-- White talent string: 0/21/40
	return string.format("|cffffffff%d/%d/%d|r", points[1] or 0, points[2] or 0, points[3] or 0)
end

INFO.eventList = {
	"PLAYER_ENTERING_WORLD",
	"PLAYER_TALENT_UPDATE",
	"CHARACTER_POINTS_CHANGED",
	"ACTIVE_TALENT_GROUP_CHANGED",
}

INFO.onEvent = function(self)
	wipe(points)
	Core:GetTalentDistribution(points)
	self.text:SetText(GetTalentString())
end

INFO.onEnter = function(self)
	local count = Core:GetTalentDistribution(points, names, icons)
	local _, anchor, offset = module:GetTooltipAnchor(INFO)

	GameTooltip:SetOwner(self, "ANCHOR_"..anchor, 0, offset)
	GameTooltip:ClearLines()
	GameTooltip:AddLine(TALENTS_BUTTON, 0, .6, 1)
	GameTooltip:AddLine(" ")
	for index = 1, count do
		GameTooltip:AddDoubleLine(AddIcon(icons[index])..(names[index] or NONE), tostring(points[index]), .6, .8, 1, 1, 1, 1)
	end
	GameTooltip:AddDoubleLine(" ", DB.LineString)
	GameTooltip:AddDoubleLine(" ", DB.LeftButton..L["SpecPanel"].." ", 1, 1, 1, .6, .8, 1)
	GameTooltip:Show()
end

INFO.onLeave = Core.HideTooltip

INFO.onMouseUp = function(self, btn)
	if btn == "LeftButton" then
		if InCombatLockdown() then
			UIErrorsFrame:AddMessage(DB.InfoColor..ERR_NOT_IN_COMBAT)
			return
		end
		PlayerSpellsUtil.ToggleClassTalentOrSpecFrame()
	end
end
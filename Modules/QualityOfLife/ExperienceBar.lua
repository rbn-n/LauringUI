local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local QoL = Core:GetModule("QoL")

local min, floor = math.min, math.floor
local FACTION_BAR_COLORS = FACTION_BAR_COLORS
local experienceBar

local function GetExperience()
	local xp, maximum = UnitXP("player"), UnitXPMax("player")
	if not xp or not maximum or maximum <= 0 then return end

	local rested = GetXPExhaustion()
	return xp, maximum, rested and rested > 0 and rested or nil
end

local function GetWatchedProgress()
	local faction = C_Reputation.GetWatchedFactionData()
	if not faction or not faction.factionID or faction.factionID == 0 or not faction.name or faction.name == "" then return end

	local id, reaction = faction.factionID, faction.reaction
	local color = FACTION_BAR_COLORS[reaction] or FACTION_BAR_COLORS[5]
	local label = reaction and GetText("FACTION_STANDING_LABEL"..reaction, UnitSex("player"))
	local low, high, value = faction.currentReactionThreshold, faction.nextReactionThreshold, faction.currentStanding
	local capped = reaction == MAX_REPUTATION_REACTION

	-- Paragon progress replaces the underlying faction's capped track.
	if C_Reputation.IsFactionParagonForCurrentPlayer(id) then
		local earned, threshold, _, pending = C_Reputation.GetFactionParagonInfo(id)
		if not earned or not threshold or threshold <= 0 then return end
		low, high, value = 0, threshold, earned % threshold
		if pending then value = value + threshold end
		capped = false
		if C_Reputation.IsMajorFaction(id) then
			color, label = BLUE_FONT_COLOR, MAJOR_FACTION_MAX_RENOWN_REACHED
		end
	elseif C_Reputation.IsMajorFaction(id) then
		local data = C_MajorFactions.GetMajorFactionData(id)
		if not data or not data.renownLevel then return end
		color, label = BLUE_FONT_COLOR, RENOWN_LEVEL_LABEL:format(data.renownLevel)
		low, high, value = 0, data.renownLevelThreshold, data.renownReputationEarned
		capped = C_MajorFactions.HasMaximumRenown(id)
	else
		local friendship = C_GossipInfo.GetFriendshipReputation(id)
		if friendship and friendship.friendshipFactionID > 0 then
			color, label = FACTION_BAR_COLORS[5], friendship.reaction
			low, high, value = friendship.reactionThreshold, friendship.nextThreshold, friendship.standing
			capped = high == nil
		end
	end

	-- Match the native full bar at final rank without inventing tooltip progress.
	if capped then return faction.name, label, color, 1, 1, true end
	if not low or not high or not value or high <= low then return end
	return faction.name, label, color, value - low, high - low
end

local function AddProgress(label, value, maximum)
	GameTooltip:AddDoubleLine(label, value.." / "..maximum.." ("..floor(value/maximum*100).."%)", .6,.8,1, 1,1,1)
end

function QoL:ExperienceBar_UpdateTooltip()
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:ClearLines()
	GameTooltip:AddLine(LEVEL.." "..UnitLevel("player"), 0,.6,1)

	if not GameRulesUtil.IsPlayerAtEffectiveMaxLevel() then
		local xp, maximum, rested = GetExperience()
		if xp then
			GameTooltip:AddLine(" ")
			AddProgress(XP..":", xp, maximum)
			if rested then
				local _, stateName = GetRestState()
				GameTooltip:AddDoubleLine((TUTORIAL_TITLE26 or stateName or XP)..":", "+"..rested.." ("..floor(rested/maximum*100).."%)", .6,.8,1, 1,1,1)
			end
		end
	end

	if DB.MyClass == "HUNTER" and UnitExists("pet") then
		local currXP, nextXP = GetPetExperience()
		if currXP and nextXP and nextXP > 0 then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(PET.." Lv"..UnitLevel("pet"), 0,.6,1)
			AddProgress(XP..":", currXP, nextXP)
		end
	end

	local name, label, _, value, maximum, capped = GetWatchedProgress()
	if name then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(name, 0,.6,1)
		if capped then
			GameTooltip:AddLine(label or UNKNOWN, .6,.8,1)
		else
			AddProgress(label or UNKNOWN, value, maximum)
		end
	end
	GameTooltip:Show()
end

function QoL:ExperienceBar_Update()
	local rest = self.restBar
	local value, maximum, rested
	if GameRulesUtil.IsPlayerAtEffectiveMaxLevel() then
		local _, _, color, current, total = GetWatchedProgress()
		value, maximum = current, total
		if color then self:SetStatusBarColor(color.r, color.g, color.b, .85) end
	else
		value, maximum, rested = GetExperience()
		self:SetStatusBarColor(0, .7, 1)
	end

	if rested then
		rest:SetMinMaxValues(0, maximum)
		rest:SetValue(min(value + rested, maximum))
	end
	rest:SetShown(rested ~= nil)

	if not value then
		self:Hide()
		return
	end
	self:SetMinMaxValues(0, maximum)
	self:SetValue(value)
	self:Show()
	if GameTooltip:IsOwned(self) then QoL.ExperienceBar_UpdateTooltip(self) end
end

local function HideBarTooltip(bar)
	if GameTooltip:IsOwned(bar) then Core.HideTooltip() end
end

function QoL:SetupScript(bar)
	bar.eventList = {
		"PLAYER_XP_UPDATE",
		"PLAYER_LEVEL_UP",
		"PLAYER_MAX_LEVEL_UPDATE",
		"UPDATE_EXHAUSTION",
		"PLAYER_UPDATE_RESTING",
		"PLAYER_ENTERING_WORLD",
		"UPDATE_FACTION",
		"MAJOR_FACTION_RENOWN_LEVEL_CHANGED",
		"ENABLE_XP_GAIN",
		"DISABLE_XP_GAIN",
	}
	for _, event in ipairs(bar.eventList) do
		bar:RegisterEvent(event)
	end
	bar:RegisterUnitEvent("UNIT_LEVEL", "player")
	if DB.MyClass == "HUNTER" then
		bar:RegisterUnitEvent("UNIT_PET", "player")
		bar:RegisterEvent("UNIT_PET_EXPERIENCE")
	end
	bar:SetScript("OnEvent", QoL.ExperienceBar_Update)
	bar:SetScript("OnEnter", QoL.ExperienceBar_UpdateTooltip)
	bar:SetScript("OnLeave", HideBarTooltip)
	bar:SetScript("OnHide", HideBarTooltip)
end

function QoL:ExperienceBar()
	if experienceBar or not Config.DB["Minimap"]["Enable"] then return end

	local bar = CreateFrame("StatusBar", "LauringUIExpRepBar", MinimapCluster)
	experienceBar = bar
	bar:SetFrameLevel(MinimapCluster:GetFrameLevel() + 1)
	bar:SetPoint("TOPLEFT", Minimap, "BOTTOMLEFT", 5, -5)
	bar:SetPoint("TOPRIGHT", Minimap, "BOTTOMRIGHT", -5, -5)
	bar:SetHeight(5)
	bar:SetHitRectInsets(0, 0, 0, -10)
	Core.ApplyStatusBarStyle(bar)

	local rest = CreateFrame("StatusBar", nil, bar)
	rest:SetAllPoints()
	rest:SetStatusBarTexture(DB.StatusBarTexture)
	rest:SetStatusBarColor(0, .4, 1, .6)
	rest:SetFrameLevel(MinimapCluster:GetFrameLevel())
	bar.restBar = rest

	QoL:SetupScript(bar)
	QoL.ExperienceBar_Update(bar)
end

QoL:RegisterQoL("ExperienceBar", QoL.ExperienceBar)

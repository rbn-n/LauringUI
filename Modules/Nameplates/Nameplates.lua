local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local oUF = ns.oUF
local Nameplates = Core:RegisterModule("Nameplates")
local UF = Core:GetModule("UnitFrames")

local _G = getfenv(0)
local strmatch, tonumber, pairs, unpack, rad = string.match, tonumber, pairs, unpack, math.rad
local UnitThreatSituation, UnitIsTapDenied, UnitPlayerControlled = UnitThreatSituation, UnitIsTapDenied, UnitPlayerControlled
local UnitReaction, UnitIsConnected, UnitIsPlayer, UnitSelectionColor = UnitReaction, UnitIsConnected, UnitIsPlayer, UnitSelectionColor
local UnitClassification, UnitExists, InCombatLockdown, UnitCanAttack = UnitClassification, UnitExists, InCombatLockdown, UnitCanAttack
local UnitGUID, UnitName, UnitHealth, UnitHealthMax = UnitGUID, UnitName, UnitHealth, UnitHealthMax
local SetCVar, UIFrameFadeIn, UIFrameFadeOut = SetCVar, UIFrameFadeIn, UIFrameFadeOut
local _QuestieTooltips, _QuestiePlayer

local DBM, QuestieLoader = DBM, QuestieLoader
local Codex, CodexDB, CodexMap = Codex, CodexDB, CodexMap
local GetNumQuestLogEntries, GetQuestLogTitle = GetNumQuestLogEntries, GetQuestLogTitle
local GetSpellName = C_Spell.GetSpellName

local platesList = {}

local function UnitIsUnit(unit, compareUnit)
	if not C_Secrets.CanCompareUnitTokens(unit, compareUnit) then return false end
	return scrubsecretvalues(_G.UnitIsUnit(unit, compareUnit))
end

-- Init
function Nameplates:UpdateCVars()
	if not Nameplates.initialized then return end
	SetCVar("ClampTargetNameplateToScreen", Config.DB["Nameplates"]["ClampTarget"] and 1 or 0)
	SetCVar("nameplateMaxDistance", Config.DB["Nameplates"]["PlateRange"])
	SetCVar("namePlateMinScale", Config.DB["Nameplates"]["MinScale"])
	SetCVar("namePlateMaxScale", Config.DB["Nameplates"]["MinScale"])
	SetCVar("nameplateMinAlpha", Config.DB["Nameplates"]["MinAlpha"])
	SetCVar("nameplateMaxAlpha", Config.DB["Nameplates"]["MinAlpha"])
	SetCVar("nameplateNotSelectedAlpha", Config.DB["Nameplates"]["MinAlpha"])
	SetCVar("nameplateOverlapV", Config.DB["Nameplates"]["VerticalSpacing"])
end

local function SetupCVars()
	Nameplates:UpdateCVars()
	SetCVar("nameplateOverlapH", .8)
	SetCVar("nameplateSelectedAlpha", 1)

	SetCVar("nameplateSelectedScale", 1)
	SetCVar("nameplateLargerScale", 1)
	SetCVar("nameplateGlobalScale", 1)

	if C_AddOns.IsAddOnLoaded("Questie") and QuestieLoader then
		_QuestiePlayer = QuestieLoader:ImportModule("QuestiePlayer")
		_QuestieTooltips = QuestieLoader:ImportModule("QuestieTooltips")

		local _QuestieEventHandler = QuestieLoader:ImportModule("QuestEventHandler")
		if _QuestieEventHandler and _QuestieEventHandler.private then
			hooksecurefunc(_QuestieEventHandler.private, "UpdateAllQuests", function()
				for _, plate in pairs(C_NamePlate.GetNamePlates()) do
					if platesList[plate.unitFrame] then
						Nameplates.UpdateQuestIndicator(plate.unitFrame)
					end
				end
			end)
		end
	end
end

local function BlockAddons()
	if not Config.DB["Nameplates"]["BlockDBM"] then return end
	if not DBM or not DBM.Nameplate then return end

	if DBM.Options then
		DBM.Options.DontShowNameplateIcons = true
		DBM.Options.DontShowNameplateIconsCD = true
		DBM.Options.DontShowNameplateIconsCast = true
	end

	local function showAurasForDBM(_, _, _, spellID)
		if issecretvalue(spellID) then return end
		spellID = tonumber(spellID)
		if not spellID then return end
		if not Config.Nameplates.WhiteList[spellID] then
			Config.Nameplates.WhiteList[spellID] = true
			Nameplates:RefreshFilters()
		end
	end

	hooksecurefunc(DBM.Nameplate, "Show", showAurasForDBM)
end

local function RefreshUnits(VALUE)
	wipe(Nameplates[VALUE])
	if not Config.DB["Nameplates"]["Show"..VALUE] then return end

	for npcID in pairs(Config.Nameplates[VALUE]) do
		if Config.DB["Nameplates"][VALUE][npcID] == nil then
			Nameplates[VALUE][npcID] = true
		end
	end
	for npcID, value in pairs(Config.DB["Nameplates"][VALUE]) do
		if value then
			Nameplates[VALUE][npcID] = true
		end
	end
end

Nameplates.CustomUnits = {}
function Nameplates:CreateUnitTable()
	RefreshUnits("CustomUnits")
end

-- Off-tank threat color
local groupRoles, isInGroup, myRole = {}, nil, nil
local function RefreshGroupRoles()
	local isInRaid = IsInRaid()
	isInGroup = isInRaid or IsInGroup()
	wipe(groupRoles)
	myRole = scrubsecretvalues(UnitGroupRolesAssigned("player"))

	if isInGroup then
		local numPlayers = (isInRaid and GetNumGroupMembers()) or GetNumSubgroupMembers()
		local unit = (isInRaid and "raid") or "party"
		for i = 1, numPlayers do
			local index = unit..i
			if UnitExists(index) then
				local name = scrubsecretvalues(UnitName(index))
				if name then groupRoles[name] = scrubsecretvalues(UnitGroupRolesAssigned(index)) end
			end
		end
	end
end

local function ResetGroupRoles()
	isInGroup = IsInRaid() or IsInGroup()
	wipe(groupRoles)
end

function Nameplates:UpdateGroupRoles()
	RefreshGroupRoles()
	Core:RegisterEvent("GROUP_ROSTER_UPDATE", RefreshGroupRoles)
	Core:RegisterEvent("GROUP_LEFT", ResetGroupRoles)
end

function Nameplates:CheckThreatStatus(unit)
	if not UnitExists(unit) then return end

	local unitTarget = unit.."target"
	local name = isInGroup and UnitExists(unitTarget) and scrubsecretvalues(UnitName(unitTarget))
	if myRole == "TANK" and groupRoles[name] == "TANK" and not UnitIsUnit(unitTarget, "player") then
		return true, UnitThreatSituation(unitTarget, unit)
	else
		return false, UnitThreatSituation("player", unit)
	end
end

function Nameplates:UpdateColor(_, unit)
	if not unit or self.__unit ~= unit then return end

	local element = self.Health
	local name = self.unitName
	local npcID = self.npcID
	local isCustomUnit = (not issecretvalue(name) and Nameplates.CustomUnits[name]) or Nameplates.CustomUnits[npcID]
	local isPlayer = self.isPlayer
	local isFriendly = self.isFriendly
	local isOffTank, status
	if Config.DB["Nameplates"]["OffTankThreat"] then
		isOffTank, status = Nameplates:CheckThreatStatus(unit)
	else
		status = UnitThreatSituation("player", unit)
	end
	status = scrubsecretvalues(status)
	local customColor = Config.DB["Nameplates"]["CustomColor"]
	local secureColor = Config.DB["Nameplates"]["SecureColor"]
	local transColor = Config.DB["Nameplates"]["TransColor"]
	local insecureColor = Config.DB["Nameplates"]["InsecureColor"]
    local revertThreat = Config.DB["Nameplates"]["DPSRevertThreat"]
	local offTankColor = Config.DB["Nameplates"]["OffTankColor"]
	local targetColor = Config.DB["Nameplates"]["TargetColor"]
	local focusColor = Config.DB["Nameplates"]["FocusColor"]
	local dotColor = Config.DB["Nameplates"]["DotColor"]
	local r, g, b

	local isSolo = ( (not IsInGroup()) or (GetNumGroupMembers() == 1) )

    if not UnitIsConnected(unit) then
        r, g, b = .7, .7, .7
    else
        if Config.DB["Nameplates"]["ColoredTarget"] and UnitIsUnit(unit, "target") then
            r, g, b = targetColor.r, targetColor.g, targetColor.b
        elseif Config.DB["Nameplates"]["ColoredFocus"] and UnitIsUnit(unit, "focus") then
            r, g, b = focusColor.r, focusColor.g, focusColor.b
        elseif isCustomUnit then
            r, g, b = customColor.r, customColor.g, customColor.b
        elseif self.hasTheDot then
            r, g, b = dotColor.r, dotColor.g, dotColor.b
        elseif isPlayer and isFriendly then
            if Config.DB["Nameplates"]["FriendlyCC"] then
                r, g, b = Core.GetUnitFrameColor(unit, self.colors):GetRGB()
            else
                r, g, b = .3, .3, 1
            end
        elseif isPlayer and (not isFriendly) and Config.DB["Nameplates"]["HostileCC"] then
            r, g, b = Core.GetUnitFrameColor(unit, self.colors):GetRGB()
        elseif UnitIsTapDenied(unit) and not UnitPlayerControlled(unit) then
            r, g, b = .6, .6, .6
        else
            r, g, b = UnitSelectionColor(unit, true)
             if status and (Config.DB["Nameplates"]["TankMode"] or DB.IsTank or isSolo) then
                if status == 3 then
                    if not DB.IsTank and revertThreat and not isSolo then
                        r, g, b = insecureColor.r, insecureColor.g, insecureColor.b
                    else
                        if isOffTank then
                            r, g, b = offTankColor.r, offTankColor.g, offTankColor.b
                        else
                            r, g, b = secureColor.r, secureColor.g, secureColor.b
                        end
                    end
                elseif status == 2 or status == 1 then
                    r, g, b = transColor.r, transColor.g, transColor.b
                elseif status == 0 then
                    if not DB.IsTank and revertThreat and not isSolo then
                        r, g, b = secureColor.r, secureColor.g, secureColor.b
                    else
                        r, g, b = insecureColor.r, insecureColor.g, insecureColor.b
                    end
                end
            end
        end
		-- else
        --     r, g, b = UnitSelectionColor(unit, true)
        --     if status and isSolo then
        --         if status == 3 then
        --             if revertThreat and not isSolo then
        --                 r, g, b = insecureColor.r, insecureColor.g, insecureColor.b
        --             else
        --                 if isOffTank then
        --                     r, g, b = offTankColor.r, offTankColor.g, offTankColor.b
        --                 else
        --                     r, g, b = secureColor.r, secureColor.g, secureColor.b
        --                 end
        --             end
        --         elseif status == 2 or status == 1 then
        --             r, g, b = transColor.r, transColor.g, transColor.b
        --         elseif status == 0 then
        --             if revertThreat and not isSolo then
        --                 r, g, b = secureColor.r, secureColor.g, secureColor.b
        --             else
        --                 r, g, b = insecureColor.r, insecureColor.g, insecureColor.b
        --             end
        --         end
        --     end
        -- end
    end

	if issecretvalue(r) or r ~= nil then element:SetStatusBarColor(r, g, b) end

	self.ThreatIndicator:Hide()
	if status and (isCustomUnit or not Config.DB["Nameplates"]["TankMode"]) then
		if status == 3 then
			self.ThreatIndicator:SetBackdropBorderColor(1, 0, 0)
			self.ThreatIndicator:Show()
		elseif status == 2 or status == 1 then
			self.ThreatIndicator:SetBackdropBorderColor(1, 1, 0)
			self.ThreatIndicator:Show()
		end
	end

	self.nameText:SetTextColor(1, 1, 1)
end

function Nameplates:UpdateThreatColor(_, unit)
	Nameplates.UpdateColor(self, _, unit)
end

local function CreateThreatColor(frame)
	local threatIndicator = Core.CreatePixelShadow(frame.backdrop, nil, true)
	threatIndicator:Hide()
	frame.backdrop.__shadow = nil

	frame.ThreatIndicator = threatIndicator
	frame.ThreatIndicator.Override = Nameplates.UpdateThreatColor
end

function Nameplates:UpdateFocusColor()
	if Config.DB["Nameplates"]["ColoredFocus"] then
		Nameplates.UpdateThreatColor(self, _, self.__unit)
	end
end

-- Target indicator
function Nameplates:UpdateTargetChange(unit)
	local element = self.TargetIndicator
	unit = unit or self.__unit

	if UnitIsUnit(unit, "target") and not UnitIsUnit(unit, "player") then
		element:Show()
	else
		element:Hide()
	end

	if Config.DB["Nameplates"]["ColoredTarget"] then
		-- The target callback supplies "target"; color updates match the plate token.
		Nameplates.UpdateThreatColor(self, _, self.__unit)
	end
end

local function UpdateTargetGlow(frame)
	local element = frame.TargetIndicator
	local isNameOnly = frame.plateType == "NameOnly"

	if isNameOnly then
		element.Glow:Hide()
		element.nameGlow:Show()
	else
		element.Glow:Show()
		element.nameGlow:Hide()
	end
end

local function AddTargetIndicator(frame)
	local targetIndicator = CreateFrame("Frame", nil, frame)
	targetIndicator:SetAllPoints()
	targetIndicator:SetFrameLevel(0)
	targetIndicator:Hide()

	targetIndicator.Glow = Core.CreatePixelShadow(targetIndicator, 8, true)
	Core.AnchorOutside(targetIndicator.Glow, frame.backdrop, 8, 8)
	targetIndicator.Glow:SetBackdropBorderColor(1, 1, 1)
	targetIndicator.Glow:SetFrameLevel(0)

	targetIndicator.nameGlow = targetIndicator:CreateTexture(nil, "BACKGROUND", nil, -5)
	targetIndicator.nameGlow:SetSize(150, 80)
	targetIndicator.nameGlow:SetTexture("Interface\\GLUES\\Models\\UI_Draenei\\GenericGlow64")
	targetIndicator.nameGlow:SetVertexColor(0, .6, 1)
	targetIndicator.nameGlow:SetBlendMode("ADD")
	targetIndicator.nameGlow:SetPoint("CENTER", frame, "BOTTOM")

	frame.TargetIndicator = targetIndicator
end

-- Quest progress
local isInInstance
local function CheckInstanceStatus()
	isInInstance = IsInInstance()
end

function Nameplates:QuestIconCheck()
	CheckInstanceStatus()
	Core:RegisterEvent("PLAYER_ENTERING_WORLD", CheckInstanceStatus)
end

function Nameplates:UpdateQuestUnit(_, unit)
	if not Config.DB["Nameplates"]["QuestIndicator"] then return end
	if isInInstance then
		self.questIcon:Hide()
		self.questCount:SetText("")
		return
	end

	unit = unit or self.__unit

	local isLootQuest, questProgress
	Core.ScanTip:SetOwner(UIParent, "ANCHOR_NONE")
	Core.ScanTip:SetUnit(unit)

	for i = 2, Core.ScanTip:NumLines() do
		local textLine = _G["LauringUI_ScanTooltipTextLeft"..i]
		local text = textLine:GetText()
		if textLine and text then
			local r, g, b = textLine:GetTextColor()
			local unitName, progressText = strmatch(text, "^ ([^ ]-) ?%- (.+)$")
			if r > .99 and g > .82 and b == 0 then
				isLootQuest = true
			elseif unitName and progressText then
				isLootQuest = false
				if unitName == "" or unitName == DB.MyName then
					local current, goal = strmatch(progressText, "(%d+)/(%d+)")
					local progress = strmatch(progressText, "([%d%.]+)%%")
					if current and goal then
						if tonumber(current) < tonumber(goal) then
							questProgress = goal - current
							break
						end
					elseif progress then
						progress = tonumber(progress)
						if progress and progress < 100 then
							questProgress = progress.."%"
							break
						end
					else
						isLootQuest = true
						break
					end
				end
			end
		end
	end

	if questProgress then
		self.questCount:SetText(questProgress)
		self.questIcon:SetAtlas(DB.ObjectTexture)
		self.questIcon:Show()
	else
		self.questCount:SetText("")
		if isLootQuest then
			self.questIcon:SetAtlas(DB.QuestTexture)
			self.questIcon:Show()
		else
			self.questIcon:Hide()
		end
	end
end

function Nameplates:UpdateForQuestie(npcID)
	local data = _QuestieTooltips.lookupByKey and _QuestieTooltips.lookupByKey["m_"..npcID]
	if data then
		local foundObjective, progressText
		for _, tooltip in pairs(data) do
			if not tooltip.npc then
				local questID = tooltip.questId
				if questID then
					if _QuestiePlayer.currentQuestlog[questID] then
						foundObjective = true

						if tooltip.objective and tooltip.objective.Needed then
							progressText = tooltip.objective.Needed - tooltip.objective.Collected
							if progressText == 0 then
								foundObjective = nil
							end
							break
						end
					end
				end
			end
		end

		if foundObjective then
			self.questIcon:Show()
			self.questCount:SetText(progressText)
		end
	end
end

function Nameplates:UpdateCodexQuestUnit(name)
	if name and CodexMap.tooltips[name] then
		for _, meta in pairs(CodexMap.tooltips[name]) do
			local questData = meta["quest"]
			local quests = CodexDB.quests.loc

			if questData then
				for questIndex = 1, GetNumQuestLogEntries() do
					local _, _, _, header, _, _, _, questId = GetQuestLogTitle(questIndex)
					if not header and quests[questId] and questData == quests[questId].T then
						local objectives = GetNumQuestLeaderBoards(questIndex)
						local foundObjective, progressText = nil, nil
						if objectives then
							for i = 1, objectives do
								local text, type = GetQuestLogLeaderBoard(i, questIndex)
								if type == "monster" then
									local _, _, monsterName, objNum, objNeeded = strfind(text, Codex:SanitizePattern(QUEST_MONSTERS_KILLED))
									if meta["spawn"] == monsterName then
										progressText = objNeeded - objNum
										foundObjective = true
										break
									end
								elseif #meta["item"] > 0 and type == "item" and meta["dropRate"] then
									local _, _, itemName, objNum, objNeeded = strfind(text, Codex:SanitizePattern(QUEST_OBJECTS_FOUND))
									for _, item in pairs(meta["item"]) do
										if item == itemName then
											progressText = objNeeded - objNum
											foundObjective = true
											break
										end
									end
								end
							end
						end

						if foundObjective and progressText > 0 then
							self.questIcon:Show()
							self.questCount:SetText(progressText)
						elseif not foundObjective then
							self.questIcon:Show()
						end
					end
				end
			end
		end
	end
end

function Nameplates:UpdateQuestIndicator()
	if not Config.DB["Nameplates"]["QuestIndicator"] then return end

	self.questIcon:Hide()
	self.questCount:SetText("")
	if isInInstance then return end

	if CodexMap then
		Nameplates.UpdateCodexQuestUnit(self, self.unitName)
	elseif _QuestieTooltips and _QuestiePlayer then
		Nameplates.UpdateForQuestie(self, self.npcID)
	end
end

local function AddQuestIcon(frame)
	if not Config.DB["Nameplates"]["QuestIndicator"] then return end

	local qicon = frame:CreateTexture(nil, "OVERLAY", nil, 2)
	qicon:SetPoint("LEFT", frame, "RIGHT", 4, 0)
	qicon:SetSize(30, 30)
	qicon:SetAtlas(DB.QuestTexture)
	qicon:Hide()
	local count = Core.CreateFontString(frame, 20, "", nil, "LEFT", 0, 0)
	count:SetPoint("LEFT", qicon, "RIGHT", -4, 0)
	count:SetTextColor(.6, .8, 1)

	frame.questIcon = qicon
	frame.questCount = count
	--self:RegisterEvent("QUEST_LOG_UPDATE", UF.UpdateQuestUnit, true)
	frame:RegisterEvent("QUEST_LOG_UPDATE", Nameplates.UpdateQuestIndicator, true)
end

-- Unit classification
local NPClassifies = {
	rare = {1, 1, 1, true},
	elite = {1, 1, 1},
	rareelite = {1, .1, .1},
	worldboss = {0, 1, 0},
}

local function AddCreatureIcon(frame)
	local icon = frame:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(DB.StarTexture)
	icon:SetPoint("RIGHT", frame.nameText, "LEFT", 10, 0)
	icon:SetSize(18, 18)
	icon:Hide()

	frame.ClassifyIndicator = icon
end

function Nameplates:UpdateUnitClassify(unit)
	if not self.ClassifyIndicator then return end
	unit = unit or self.__unit

	self.ClassifyIndicator:Hide()

	if self.__tagIndex > 3 then
		local class = UnitClassification(unit)
		local classify = class and NPClassifies[class]
		if classify then
			local r, g, b, desature = unpack(classify)
			self.ClassifyIndicator:SetVertexColor(r, g, b)
			self.ClassifyIndicator:SetDesaturated(desature)
			self.ClassifyIndicator:Show()
		end
	end
end

-- Mouseover indicator
function Nameplates:IsMouseoverUnit()
	if not self or not self.__unit then return end

	if self:IsVisible() and UnitExists("mouseover") then
		return UnitIsUnit("mouseover", self.__unit)
	end
	return false
end

function Nameplates:UpdateMouseoverShown()
	if not self or not self.__unit then return end

	if self:IsShown() and UnitIsUnit("mouseover", self.__unit) then
		self.HighlightIndicator:Show()
		self.HighlightUpdater:Show()
	else
		self.HighlightUpdater:Hide()
	end
end

function Nameplates:HighlightOnUpdate(elapsed)
	self.elapsed = (self.elapsed or 0) + elapsed
	if self.elapsed > .1 then
		if not Nameplates.IsMouseoverUnit(self.__owner) then
			self:Hide()
		end
		self.elapsed = 0
	end
end

function Nameplates:HighlightOnHide()
	self.__owner.HighlightIndicator:Hide()
end

local function MouseoverIndicator(frame)
	local highlight = CreateFrame("Frame", nil, frame.Health)
	highlight:SetAllPoints(frame)
	highlight:Hide()
	local texture = highlight:CreateTexture(nil, "ARTWORK")
	texture:SetAllPoints()
	texture:SetColorTexture(1, 1, 1, .25)

	frame:RegisterEvent("UPDATE_MOUSEOVER_UNIT", Nameplates.UpdateMouseoverShown, true)

	local updater = CreateFrame("Frame", nil, frame)
	updater.__owner = frame
	updater:SetScript("OnUpdate", Nameplates.HighlightOnUpdate)
	updater:HookScript("OnHide", Nameplates.HighlightOnHide)

	frame.HighlightIndicator = highlight
	frame.HighlightUpdater = updater
end

local function ShowUnitTargeted(frame)
	local tex = frame:CreateTexture()
	tex:SetSize(20, 20)
	tex:SetPoint("LEFT", frame, "RIGHT", 5, 0)
	tex:SetAtlas("target")
	tex:Hide()
	local count = Core.CreateFontString(frame, 22)
	count:SetPoint("LEFT", tex, "RIGHT", 1, 0)
	count:SetTextColor(1, .8, 0)

	frame.tarByTex = tex
	frame.tarBy = count
end

local function CreateFrameText(frame)
	local textFrame = CreateFrame("Frame", nil, frame)
	textFrame:SetAllPoints(frame.Health)
	textFrame:SetFrameLevel(frame.Health:GetFrameLevel() + 2)

    local nameFontSize = Config.DB["Nameplates"].NameTextSize
	local name = Core.CreateFontString(textFrame, nameFontSize, "", false, "LEFT", 3, 0)
    frame.nameText = name
	name:SetJustifyH("LEFT")
    name:ClearAllPoints()
    name:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 5)
    name:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 5)
    frame:Tag(name, "[nplevel][abbrevname]")

    local healthFontSize = Config.DB["Nameplates"].HealthTextSize
    local healthText = Core.CreateFontString(textFrame, healthFontSize, "", false, "RIGHT", -3, 0)
    healthText:SetPoint("RIGHT", frame, 0, 5)
    frame:Tag(healthText, "[VariousHP(currentpercent)]")
	frame.healthValue = healthText
end

local function SetPlateSize(frame, width, height)
	-- Aura layout needs the logical width even when frame dimensions are secret.
	frame.configuredPlateWidth = width
	frame:SetSize(width, height)
end

function Nameplates:Create()
	self.mystyle = "Nameplate"
	-- Replace oUF's corner anchors but inherit the native plate's effective scale.
	self:ClearAllPoints()
	SetPlateSize(self, Config.DB["Nameplates"]["PlateWidth"], Config.DB["Nameplates"]["PlateHeight"])
	self:SetPoint("CENTER")

	local health = CreateFrame("StatusBar", nil, self)
	health:SetAllPoints()
	health:SetStatusBarTexture(DB.StatusBarTexture2)
	self.backdrop = Core.CreateShadowedBackdrop(health)
	self.backdrop.__shadow = nil
	Core:SmoothBar(health)

	self.Health = health
	self.Health.UpdateColor = Nameplates.UpdateColor
	self.Health.PostUpdate = UF.UpdatePredictionVisibility

	local tarName = Core.CreateFontString(self, Config.DB["Nameplates"]["NameTextSize"]+4)
	tarName:ClearAllPoints()
	tarName:SetPoint("TOP", self, "BOTTOM", 0, -10)
	tarName:Hide()
	self:Tag(tarName, "[tarname]")
	self.tarName = tarName

	CreateFrameText(self)
	UF:CreateCastbar(self)
	UF:CreateRaidMark(self)
	UF:CreateHealPrediction(self)
	UF:CreateAuras(self)
	CreateThreatColor(self)

	local title = Core.CreateFontString(self, Config.DB["Nameplates"]["NameTextSize"]-1)
	title:ClearAllPoints()
	title:SetPoint("TOP", self.nameText, "BOTTOM", 0, -3)
	title:Hide()
	self:Tag(title, "[npctitle]")
	self.npcTitle = title

	MouseoverIndicator(self)
	AddTargetIndicator(self)
	AddCreatureIcon(self)
	AddQuestIcon(self)
	ShowUnitTargeted(self)

	self:RegisterEvent("PLAYER_FOCUS_CHANGED", Nameplates.UpdateFocusColor, true)
	-- oUF rebinds unit events when the plate is recycled.
	self:RegisterEvent("UNIT_FACTION", Nameplates.OnUnitFactionChanged)

	platesList[self] = false
end

local function HasConfiguredDot(unit)
	local db = Config.DB.Nameplates
	if not db.PlateAuras or not db.ColorByDot or not next(db.DotSpells) or C_Secrets.ShouldAurasBeSecret() then return false end
	local index = 1
	while true do
		local aura = C_UnitAuras.GetAuraDataByIndex(unit, index, "HARMFUL|PLAYER")
		if issecretvalue(aura) then return false end
		if not aura then return false end
		if canaccesstable(aura) then
			local id = aura.spellId
			if not issecretvalue(id) and db.DotSpells[id] then return true end
		end
		index = index + 1
	end
end

local function UpdateDotColor(frame, _, unit)
	local hasDot = HasConfiguredDot(unit)
	if frame.hasTheDot ~= hasDot then
		frame.hasTheDot = hasDot
		Nameplates.UpdateColor(frame, nil, unit)
	end
end

local function RefreshDotColors()
	if not Config.DB.Nameplates.ColorByDot then return end
	for frame, active in pairs(platesList) do
		if active then UpdateDotColor(frame, nil, frame.__unit) end
	end
end

function Nameplates:UpdateAuras()
	UF:RefreshPlateAuras(self)
	if Config.DB.Nameplates.ColorByDot and Config.DB.Nameplates.PlateAuras and next(Config.DB.Nameplates.DotSpells) then
		self:RegisterEvent("UNIT_AURA", UpdateDotColor)
	else
		self:UnregisterEvent("UNIT_AURA", UpdateDotColor)
	end
	if self.__unit then UpdateDotColor(self, nil, self.__unit) end
end

local nameTags = {
	[1] = "",
	[2] = "[name]",
	[3] = "[nplevel][abbrevname]",
	[4] = "[nprare][abbrevname]",
	[5] = "[nprare][nplevel][abbrevname]",
}

local function UpdateSize(frame)
	local plateWidth, plateHeight = Config.DB["Nameplates"]["PlateWidth"], Config.DB["Nameplates"]["PlateHeight"]
	local plateCBHeight, plateCBOffset = Config.DB["Nameplates"]["PlateCBHeight"], Config.DB["Nameplates"]["PlateCBOffset"]
	local nameTextSize, CBTextSize = Config.DB["Nameplates"]["NameTextSize"], Config.DB["Nameplates"]["CBTextSize"]
	local healthTextSize = Config.DB["Nameplates"]["HealthTextSize"]
	local healthTextOffset = Config.DB["Nameplates"]["HealthTextOffset"]
	if Config.DB["Nameplates"]["FriendPlate"] and frame.isFriendly and not Config.DB["Nameplates"]["NameOnlyMode"] then -- cannot use plateType here
		plateWidth, plateHeight = Config.DB["Nameplates"]["FriendPlateWidth"], Config.DB["Nameplates"]["FriendPlateHeight"]
		plateCBHeight, plateCBOffset = Config.DB["Nameplates"]["FriendPlateCBHeight"], Config.DB["Nameplates"]["FriendPlateCBOffset"]
		nameTextSize, CBTextSize = Config.DB["Nameplates"]["FriendNameSize"], Config.DB["Nameplates"]["FriendCBTextSize"]
		healthTextSize = Config.DB["Nameplates"]["FriendHealthSize"]
		healthTextOffset = Config.DB["Nameplates"]["FriendHealthOffset"]
	end
	local iconSize = plateHeight + plateCBHeight + 5
	local nameType = Config.DB["Nameplates"]["NameType"]
	local nameOnlyTextSize, nameOnlyTitleSize = Config.DB["Nameplates"]["NameOnlyTextSize"], Config.DB["Nameplates"]["NameOnlyTitleSize"]

	if frame.plateType == "NameOnly" then
		Core.SetFont(frame.nameText, nameOnlyTextSize)
		frame:Tag(frame.nameText, "[nprare][nplevel][color][name]")
		frame.__tagIndex = 6
		Core.SetFont(frame.npcTitle, nameOnlyTitleSize)
		frame.npcTitle:UpdateTag()
	else
		Core.SetFont(frame.nameText, nameTextSize)
		frame:Tag(frame.nameText, nameTags[nameType])
		frame.__tagIndex = nameType

		SetPlateSize(frame, plateWidth, plateHeight)
		Core.SetFont(frame.tarName, nameTextSize+4)
		frame.Castbar.Icon:SetSize(iconSize, iconSize)
		frame.Castbar.glowFrame:SetSize(iconSize+8, iconSize+8)
		frame.Castbar:SetHeight(plateCBHeight)
		Core.SetFont(frame.Castbar.Time, CBTextSize)
		frame.Castbar.Time:SetPoint("TOPRIGHT", frame.Castbar, "RIGHT", 0, plateCBOffset)
		Core.SetFont(frame.Castbar.Text, CBTextSize)
		frame.Castbar.Text:SetPoint("TOPLEFT", frame.Castbar, "LEFT", 0, plateCBOffset)
		frame.Castbar.Shield:SetPoint("TOP", frame.Castbar, "CENTER", 0, plateCBOffset)
		frame.Castbar.Shield:SetSize(CBTextSize + 4, CBTextSize + 4)
		Core.SetFont(frame.Castbar.spellTarget, CBTextSize+3)
		Core.SetFont(frame.healthValue, healthTextSize)
		frame.healthValue:SetPoint("RIGHT", frame, 0, healthTextOffset)
		frame:Tag(frame.healthValue, "[VariousHP("..UF.VariousTagIndex[Config.DB["Nameplates"]["HealthType"]]..")]")
		frame.healthValue:UpdateTag()
	end
	frame.nameText:UpdateTag()
	frame.tarName:SetShown(frame.plateType ~= "NameOnly" and Config.DB.Nameplates.TargetName)
end

local function RefreshPlate(frame)
	UpdateSize(frame)
	Nameplates.UpdateUnitClassify(frame)
	Nameplates.UpdateAuras(frame)
	UpdateTargetGlow(frame)
	Nameplates.UpdateTargetChange(frame)
end

function Nameplates:RefreshAll()
	for frame, active in pairs(platesList) do
		if active then
			RefreshPlate(frame)
		else
			frame.refreshOnAdd = true
		end
	end
end

local DisabledElements = {
	"Health", "Castbar", "ThreatIndicator"
}
local function UpdateByType(frame)
	local name = frame.nameText
	local hpval = frame.healthValue
	local title = frame.npcTitle
	local raidtarget = frame.RaidTargetIndicator
	local questIcon = frame.questIcon

	name:ClearAllPoints()
	raidtarget:ClearAllPoints()

	if frame.plateType == "NameOnly" then
		for _, element in pairs(DisabledElements) do
			if frame:IsElementEnabled(element) then
				frame:DisableElement(element)
			end
		end

		name:SetJustifyH("CENTER")
		name:SetPoint("CENTER", frame, "BOTTOM")
		hpval:Hide()
		title:Show()

		raidtarget:SetPoint("TOP", title, "BOTTOM", 0, -5)
		if questIcon then questIcon:SetPoint("LEFT", name, "RIGHT", -1, 0) end
	else
		for _, element in pairs(DisabledElements) do
			if not frame:IsElementEnabled(element) then
				frame:EnableElement(element)
			end
		end

		name:SetJustifyH("LEFT")
		name:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 5)
		name:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 5)
		hpval:Show()
		title:Hide()

		raidtarget:SetPoint("BOTTOMRIGHT", frame, "TOPLEFT", 0, 3)
		if questIcon then questIcon:SetPoint("LEFT", frame, "RIGHT", -1, 0) end
	end

	UpdateSize(frame)
	UpdateTargetGlow(frame)
	Nameplates.UpdateAuras(frame)
end

function Nameplates:RefreshPlateType(unit)
	self.reaction = UnitReaction(unit, "player")
	self.isFriendly = self.reaction and self.reaction >= 4 and not UnitCanAttack("player", unit)
	if Config.DB["Nameplates"]["NameOnlyMode"] and self.isFriendly then
		self.plateType = "NameOnly"
	elseif Config.DB["Nameplates"]["FriendPlate"] and self.isFriendly then
		self.plateType = "FriendPlate"
	else
		self.plateType = "None"
	end

	if self.previousType == nil or self.previousType ~= self.plateType then
		UpdateByType(self)
		self.previousType = self.plateType
	end
end

function Nameplates:OnUnitFactionChanged(event, unit)
	if not platesList[self] or issecretvalue(unit) or unit ~= self.__unit then return end
	Nameplates.RefreshPlateType(self, unit)
	Nameplates.UpdateColor(self, event, unit)
end

local targetedList = {}

local function GetGroupUnit(index, maxGroups, isInRaid)
	if isInRaid then
		return "raid"..index
	elseif index == maxGroups then
		return "player"
	else
		return "party"..index
	end
end

local function UpdateTargetCount(frame)
	local count = targetedList[frame.unitGUID]
	frame.tarBy:SetText(count or "")
	frame.tarByTex:SetShown(count ~= nil)
end

local function OnUnitTargetChanged()
	wipe(targetedList)

	local maxGroups = GetNumGroupMembers()
	if Config.DB.Nameplates.UnitTargeted and IsInInstance() and maxGroups > 1 then
		local isInRaid = IsInRaid()
		for i = 1, maxGroups do
			local member = GetGroupUnit(i, maxGroups, isInRaid)
			local memberTarget = member.."target"
			local dead, exists = UnitIsDeadOrGhost(member), UnitExists(memberTarget)
			if not hasanysecretvalues(dead, exists) and not dead and exists then
				local unitGUID = scrubsecretvalues(UnitGUID(memberTarget))
				if unitGUID then
					targetedList[unitGUID] = (targetedList[unitGUID] or 0) + 1
				end
			end
		end
	end

	for nameplate, active in pairs(platesList) do
		if active then UpdateTargetCount(nameplate) end
	end
end

function Nameplates:RefreshByEvents()
	if not self.initialized then return end
	local update = Config.DB.Nameplates.UnitTargeted and Core.RegisterEvent or Core.UnregisterEvent
	update(Core, "UNIT_TARGET", OnUnitTargetChanged)
	update(Core, "PLAYER_TARGET_CHANGED", OnUnitTargetChanged)
	update(Core, "GROUP_ROSTER_UPDATE", OnUnitTargetChanged)
	update(Core, "PLAYER_ENTERING_WORLD", OnUnitTargetChanged)
	update(Core, "ADDON_RESTRICTION_STATE_CHANGED", OnUnitTargetChanged)
	OnUnitTargetChanged()
end

local function UpdateTargetClassPower(frame)
	local plate = _G.oUF_TargetPlate
	if not plate then return end

	local bar = plate.ClassPowerBar
	if frame then
		bar:SetParent(frame)
		bar:ClearAllPoints()
		bar:SetPoint("BOTTOM", frame.nameText, "TOP", 0, 5)
		bar:Show()
	else
		bar:Hide()
	end
end

local targetFrame, playerPlate

-- The driver skips its target callback when the new target has no eligible plate.
local function ClearPreviousTarget()
	if targetFrame and not UnitIsUnit(targetFrame.__unit, "target") then
		Nameplates.UpdateTargetChange(targetFrame)
		targetFrame = nil
		UpdateTargetClassPower(nil)
	end
end

local function UpdatePlate(frame, unit)
	Nameplates.UpdateTargetChange(frame, unit)
	Nameplates.UpdateQuestIndicator(frame)
	Nameplates.UpdateUnitClassify(frame, unit)
	frame.tarName:SetShown(frame.plateType ~= "NameOnly" and Config.DB.Nameplates.TargetName)
end

local function OnPlateTargeted(frame, _, unit)
	ClearPreviousTarget()
	if not platesList[frame] then return end
	targetFrame = frame
	UpdateTargetClassPower(frame)
	UpdatePlate(frame, unit)
end

local function OnPlateAdded(frame, event, unit)
	platesList[frame] = true
	if UnitIsUnit(unit, "player") then
		playerPlate = frame
		Nameplates:ToggleVisibility()
	end
	frame.unitName = UnitName(unit)
	frame.unitGUID = scrubsecretvalues(UnitGUID(unit))
	UpdateTargetCount(frame)
	frame.npcID = Core.GetNPCID(frame.unitGUID)
	frame.isPlayer = UnitIsPlayer(unit)
	Nameplates.UpdateMouseoverShown(frame)
	local previousType = frame.previousType
	Nameplates.RefreshPlateType(frame, unit)
	if previousType == frame.plateType and not frame.refreshOnAdd then Nameplates.UpdateAuras(frame) end
	if frame.refreshOnAdd then
		RefreshPlate(frame)
		frame.refreshOnAdd = nil
	end

	if UnitIsUnit(unit, "target") then
		OnPlateTargeted(frame, event, unit)
	else
		UpdatePlate(frame, unit)
	end
end

local function OnPlateRemoved(frame)
	-- Widget-only plates can be removed without a matching add callback.
	if not platesList[frame] then return end
	platesList[frame] = false
	frame.Castbar:Hide()
	if frame == playerPlate then
		playerPlate = nil
		Nameplates.StopPlayerPlateFade(frame)
	end
	if targetFrame == frame then
		targetFrame = nil
		UpdateTargetClassPower(nil)
	end
	frame.hasTheDot = nil
	frame:UnregisterEvent("UNIT_AURA", UpdateDotColor)
	frame.unitName = nil
	frame.unitGUID = nil
	frame.npcID = nil
	frame.isPlayer = nil
	frame.TargetIndicator:Hide()
	frame.ThreatIndicator:Hide()
	frame.HighlightIndicator:Hide()
	frame.HighlightUpdater:Hide()
	frame.tarName:Hide()
	if frame.questIcon then
		frame.questIcon:Hide()
		frame.questCount:SetText("")
	end
	if frame.ClassifyIndicator then frame.ClassifyIndicator:Hide() end
	frame.tarBy:SetText("")
	frame.tarByTex:Hide()
end

-- Prediction and backdrop inherit the health bar's alpha.
function Nameplates:Visibility(event)
	local health = self.Health
	if (event == "PLAYER_REGEN_DISABLED" or InCombatLockdown()) and UnitIsUnit("player", self.__unit) then
		UIFrameFadeIn(health, .3, health:GetAlpha(), 1)
	else
		UIFrameFadeOut(health, 2, health:GetAlpha(), Config.DB.Nameplates.FadeoutAlpha)
	end
end

function Nameplates.StopPlayerPlateFade(plate)
	plate:UnregisterEvent("UNIT_EXITED_VEHICLE", Nameplates.Visibility)
	plate:UnregisterEvent("UNIT_ENTERED_VEHICLE", Nameplates.Visibility)
	plate:UnregisterEvent("PLAYER_ENTERING_WORLD", Nameplates.Visibility)
	plate:UnregisterEvent("PLAYER_REGEN_ENABLED", Nameplates.Visibility)
	plate:UnregisterEvent("PLAYER_REGEN_DISABLED", Nameplates.Visibility)
	UIFrameFadeRemoveFrame(plate.Health)
	plate.Health:SetAlpha(1)
end

function Nameplates:ToggleVisibility()
	if not playerPlate then return end
	if Config.DB.Nameplates.Fadeout then
		playerPlate:RegisterEvent("UNIT_EXITED_VEHICLE", Nameplates.Visibility)
		playerPlate:RegisterEvent("UNIT_ENTERED_VEHICLE", Nameplates.Visibility)
		playerPlate:RegisterEvent("PLAYER_ENTERING_WORLD", Nameplates.Visibility, true)
		playerPlate:RegisterEvent("PLAYER_REGEN_ENABLED", Nameplates.Visibility, true)
		playerPlate:RegisterEvent("PLAYER_REGEN_DISABLED", Nameplates.Visibility, true)
		Nameplates.Visibility(playerPlate)
	else
		Nameplates.StopPlayerPlateFade(playerPlate)
	end
end

Nameplates.MajorSpells = {}
function Nameplates:RefreshMajorSpells()
	wipe(Nameplates.MajorSpells)

	for spellID in pairs(Config.Nameplates.MajorSpells) do
		local name = GetSpellName(spellID)
		if name then
			local modValue = LauringUIAccountDB["MajorSpells"][spellID]
			if modValue == nil then
				Nameplates.MajorSpells[spellID] = true
			end
		end
	end

	for spellID, value in pairs(LauringUIAccountDB["MajorSpells"]) do
		if value then
			Nameplates.MajorSpells[spellID] = true
		end
	end
end

Nameplates.NameplateWhite = {}
Nameplates.NameplateBlack = {}
Nameplates.auraListExclusions = {}
Nameplates.auraListRevision = 0

local function RefreshNameplateFilter(list, key)
	wipe(Nameplates[key])

	for spellID in pairs(list) do
		local name = GetSpellName(spellID)
		if name then
			if LauringUIAccountDB[key][spellID] == nil then
				Nameplates[key][spellID] = true
			end
		end
	end

	for spellID, value in pairs(LauringUIAccountDB[key]) do
		if value then
			Nameplates[key][spellID] = true
		end
	end
end

function Nameplates:RefreshFilters()
	RefreshNameplateFilter(Config.Nameplates.WhiteList, "NameplateWhite")
	RefreshNameplateFilter(Config.Nameplates.BlackList, "NameplateBlack")
	local excluded = Nameplates.auraListExclusions
	wipe(excluded)
	for id in pairs(Nameplates.NameplateWhite) do excluded[id] = true end
	for id in pairs(Nameplates.NameplateBlack) do excluded[id] = true end
	Nameplates.auraListRevision = Nameplates.auraListRevision + 1
	for frame, active in pairs(platesList) do
		if active then Nameplates.UpdateAuras(frame) end
	end
end

function Nameplates:OnLogin()
    if self.initialized or not Config.DB["Nameplates"]["Enable"] then return end
    self.initialized = true

    SetupCVars()
    BlockAddons()
    Nameplates:CreateUnitTable()
    Nameplates:UpdateGroupRoles()
    Nameplates:QuestIconCheck()
    Nameplates:RefreshByEvents()
    Nameplates:RefreshMajorSpells()
    Nameplates:RefreshFilters()
    Core:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", function()
        if Config.DB.Nameplates.ColorByDot then C_Timer.After(0, RefreshDotColors) end
    end)

    oUF:RegisterStyle("Nameplates", Nameplates.Create)
    oUF:SetActiveStyle("Nameplates")
    local driver = oUF:SpawnNamePlates("oUF_NPs")
    driver:SetAddedCallback(OnPlateAdded)
    driver:SetRemovedCallback(OnPlateRemoved)
    driver:SetTargetCallback(OnPlateTargeted)
    Core:RegisterEvent("PLAYER_TARGET_CHANGED", ClearPreviousTarget)
end
local _, ns = ...
local Core, Config, L, DB = unpack(ns)

local oUF = ns.oUF
local UF = Core:GetModule("UnitFrames")

local function CreatePlayer(frame)
    frame.mystyle = "Player"
	UF:SetUnitFrameSize(frame)

    UF:CreateHeader(frame)
    UF:CreateHealthBar(frame)
	UF:CreateHealthAndNameText(frame)
	UF:CreatePowerBar(frame)
	UF:CreatePowerText(frame)
	UF:CreateCastbar(frame)
	UF:CreateRaidMark(frame)
	UF:CreateIcons(frame)
	UF:CreateHealPrediction(frame)
	UF:CreateAdditionalPower(frame)
	UF:CreateClassPower(frame)
	UF:CreateAuras(frame)
	UF:CreateDebuffHighlight(frame)
	UF:CreateEclipseBar(frame)
end

local function CreateTarget(frame)
    frame.mystyle = "Target"
	UF:SetUnitFrameSize(frame)

    UF:CreateHeader(frame)
	UF:CreateHealthBar(frame)
	UF:CreateHealthAndNameText(frame)
	UF:CreatePowerBar(frame)
	UF:CreatePowerText(frame)
	UF:CreateCastbar(frame)
	UF:CreateRaidMark(frame)
	UF:CreateIcons(frame)
	UF:CreateHealPrediction(frame)
	UF:CreateAuras(frame)
end

local function CreateToT(frame)
    frame.mystyle = "ToT"
	UF:SetUnitFrameSize(frame)

    UF:CreateHeader(frame)
	UF:CreateHealthBar(frame)
	UF:CreateHealthAndNameText(frame)
    UF:CreatePowerBar(frame)
	UF:CreateRaidMark(frame)
	UF:CreateAuras(frame)
end

local function CreateFocus(frame)
    frame.mystyle = "Focus"
	UF:SetUnitFrameSize(frame)

    UF:CreateHeader(frame)
	UF:CreateHealthBar(frame)
	UF:CreateHealthAndNameText(frame)
    UF:CreatePowerBar(frame)
    UF:CreatePowerText(frame)
	UF:CreateCastbar(frame)
	UF:CreateRaidMark(frame)
	UF:CreateIcons(frame)
	UF:CreateHealPrediction(frame)
	UF:CreateAuras(frame)
end

local function CreateFocusTarget(frame)
    frame.mystyle = "FocusTarget"
	UF:SetUnitFrameSize(frame)

    UF:CreateHeader(frame)
	UF:CreateHealthBar(frame)
	UF:CreateHealthAndNameText(frame)
    UF:CreatePowerBar(frame)
	UF:CreateRaidMark(frame)
end

local function CreatePet(frame)
    frame.mystyle = "Pet"
	UF:SetUnitFrameSize(frame)

    UF:CreateHeader(frame)
	UF:CreateHealthBar(frame)
	UF:CreateHealthAndNameText(frame)
    UF:CreatePowerBar(frame)
    UF:CreateCastbar(frame)
	UF:CreateRaidMark(frame)
	UF:CreateAuras(frame)
end

local function CreateBoss(frame)
    frame.mystyle = "Boss"
	UF:SetUnitFrameSize(frame)

    UF:CreateHeader(frame)
	UF:CreateHealthBar(frame)
	UF:CreateHealthAndNameText(frame)
	UF:CreatePowerBar(frame)
	UF:CreatePowerText(frame)
	UF:CreateCastbar(frame)
	UF:CreateRaidMark(frame)
    UF:CreateAltPower(frame)
	UF:CreateBuffs(frame)
	UF:CreateDebuffs(frame)
end

local function CreateArena(frame)
    frame.mystyle = "Arena"
	UF:SetUnitFrameSize(frame)

    UF:CreateHeader(frame)
	UF:CreateHealthBar(frame)
	UF:CreateHealthAndNameText(frame)
	UF:CreatePowerBar(frame)
	UF:CreatePowerText(frame)
	UF:CreateCastbar(frame)
	UF:CreateRaidMark(frame)
	UF:CreateBuffs(frame)
	UF:CreateDebuffs(frame)
end

local UFRangeAlpha = {insideAlpha = 1, outsideAlpha = .3}
local function CreateGroup(frame)
    frame.Range = UFRangeAlpha
	frame.disableTooltip = Config.DB["UFs"]["Hide"..frame.mystyle.."Tooltip"]

    UF:CreateHeader(frame, true)
	UF:CreateHealthBar(frame)
	UF:CreateHealthAndNameText(frame)
	UF:CreatePowerBar(frame)
	UF:CreateRaidMark(frame)
	UF:CreateIcons(frame)
	UF:CreateTargetBorder(frame)
	UF:CreateRaidIcons(frame)
    UF:CreateDebuffHighlight(frame)
	UF:CreateHealPrediction(frame)
	UF:CreateThreatBorder(frame)
    UF:CreateRaidIndicators(frame)
end

local function CreateParty(frame)
    frame.mystyle = "Party"

    CreateGroup(frame)
end

local function CreateRaid10(frame)
    frame.mystyle = "Raid10"
end

local function CreateRaid(frame)
    frame.mystyle = "Raid"

    CreateGroup(frame)
end

local function CreatePartyPet(frame)
	frame.mystyle = "PartyPet"
	frame.Range = UFRangeAlpha
	frame.disableTooltip = Config.DB["UFs"]["HidePartyPetTooltip"]

	UF:CreateHeader(frame, true)
	UF:CreateHealthBar(frame)
	UF:CreateHealthAndNameText(frame)
    UF:CreatePowerBar(frame)
	UF:CreateRaidMark(frame)
    UF:CreateDebuffHighlight(frame)
	UF:CreateTargetBorder(frame)
	UF:CreateHealPrediction(frame)
	UF:CreateThreatBorder(frame)
end

local function GetPartyVisibility()
	local visibility = "[group:party,nogroup:raid] show;hide"
	if Config.DB["UFs"]["SmartRaid"] then
		visibility = "[@raid6,noexists,group] show;hide"
	end
	if Config.DB["UFs"]["ShowGroupSolo"] then
		visibility = "[nogroup] show;"..visibility
	end
	return visibility
end

local function GetRaidVisibility()
	local visibility
	-- Use the actual header until the next reload, even if its checkbox changed.
	if UF.CreateAndUpdatePartyHeader then
		if Config.DB["UFs"]["SmartRaid"] then
			visibility = "[@raid6,exists] show;hide"
		else
			visibility = "[group:raid] show;hide"
		end
	else
		if Config.DB["UFs"]["ShowGroupSolo"] then
			visibility = "show"
		else
			visibility = "[group] show;hide"
		end
	end
	return visibility
end

local function GetPartyPetVisibility()
	local visibility
	if Config.DB["UFs"]["PartyPetVisability"] == 1 then
		if Config.DB["UFs"]["SmartRaid"] then
			visibility = "[@raid6,noexists,group] show;hide"
		else
			visibility = "[group:party,nogroup:raid] show;hide"
		end
	elseif Config.DB["UFs"]["PartyPetVisability"] == 2 then
		if Config.DB["UFs"]["SmartRaid"] then
			visibility = "[@raid6,exists] show;hide"
		else
			visibility = "[group:raid] show;hide"
		end
	elseif Config.DB["UFs"]["PartyPetVisability"] == 3 then
		visibility = "[group] show;hide"
	end
	if Config.DB["UFs"]["ShowGroupSolo"] then
		visibility = "[nogroup] show;"..visibility
	end
	return visibility
end

local function ResetHeaderPoints(header)
	for i = 1, header:GetNumChildren() do
		select(i, header:GetChildren()):ClearAllPoints()
	end
end

function UF:UpdateAllHeaders()
	if not UF.headers or InCombatLockdown() then return end

	for _, header in pairs(UF.headers) do
		if header.groupType == "party" then
			RegisterStateDriver(header, "visibility", GetPartyVisibility())
		elseif header.groupType == "pet" then
			RegisterStateDriver(header, "visibility", GetPartyPetVisibility())
		elseif header.groupType == "raid" then
			if header.__disabled then
				RegisterStateDriver(header, "visibility", "hide")
			else
				RegisterStateDriver(header, "visibility", GetRaidVisibility())
			end
		end
	end
end

function UF:SetupParty()
    if not Config.DB.UFs.EnablePartyFrame or not Config.DB.UFs.ShowParty then return end

    local partyMover
    local party

    oUF:RegisterStyle("Party", CreateParty)
    oUF:SetActiveStyle("Party")

    local function CreatePartyHeader(name, width, height)
        local group = oUF:SpawnHeader(name, nil,
            "showPlayer", true,
            "showSolo", true,
            "showParty", true,
            "showRaid", true,
            "sortMethod", "INDEX",
            "columnAnchorPoint", "LEFT",
            "oUF-initialConfigFunction", ([[
                self:SetWidth(%d)
                self:SetHeight(%d)
            ]]):format(width, height))
        return group
    end

    function UF:CreateAndUpdatePartyHeader()
        local index = Config.DB["UFs"]["PartyDirection"]
        local sortData = UF.PartyDirections[index]
        local partyWidth, partyHeight = Config.DB["UFs"]["PartyWidth"], Config.DB["UFs"]["PartyHeight"]
        local partyFrameHeight = partyHeight + Config.DB["UFs"]["PartyPowerHeight"]
        local spacing = Config.DB["UFs"]["PartySpacing"]
        local sortByRole = Config.DB["UFs"]["PartySortByRole"]
        local sortAscending = Config.DB["UFs"]["PartySortAscending"]

        if not party then
            party = CreatePartyHeader("oUF_Party", partyWidth, partyFrameHeight)
            party.groupType = "party"
            tinsert(UF.headers, party)
            RegisterStateDriver(party, "visibility", GetPartyVisibility())
            partyMover = Core.Mover(party, L["PartyFrame"], "PartyFrame", Config.UFs.PartyPosition)
        end

        local moverWidth = index < 3 and partyWidth or (partyWidth + spacing) * 5 - spacing
        local moverHeight = index < 3 and (partyFrameHeight + spacing) * 5 - spacing or partyFrameHeight
        partyMover:SetSize(moverWidth, moverHeight)
        party:ClearAllPoints()
        party:SetPoint(sortData.initAnchor, partyMover)

        ResetHeaderPoints(party)
        party:SetAttribute("point", sortData.point)
        party:SetAttribute("xOffset", sortData.xOffset / 5 * spacing)
        party:SetAttribute("yOffset", sortData.yOffset / 5 * spacing)
        party:SetAttribute("groupingOrder", "TANK,HEALER,DAMAGER,NONE")
        party:SetAttribute("groupBy", sortByRole and "ASSIGNEDROLE")
        party:SetAttribute("sortDir", sortAscending and "ASC" or "DESC")
    end

    UF:CreateAndUpdatePartyHeader()

    if not Config.DB["UFs"]["EnablePartyPetFrame"] then return end

    local partyPet, petMover
    oUF:RegisterStyle("PartyPet", CreatePartyPet)
    oUF:SetActiveStyle("PartyPet")

    local function CreatePetGroup(name, width, height)
        local group = oUF:SpawnHeader(name, "SecureGroupPetHeaderTemplate",
            "showPlayer", true,
            "showSolo", true,
            "showParty", true,
            "showRaid", true,
            "columnSpacing", 5,
            "oUF-initialConfigFunction", ([[
                self:SetWidth(%d)
                self:SetHeight(%d)
            ]]):format(width, height))
        return group
    end

    function UF:UpdatePartyPetHeader()
        local petWidth, petHeight = Config.DB["UFs"]["PartyPetWidth"], Config.DB["UFs"]["PartyPetHeight"]
        local petFrameHeight = petHeight
        local petsPerColumn = Config.DB["UFs"]["PartyPetPerColumn"]
        local maxColumns = Config.DB["UFs"]["PartyPetMaxColumn"]
        local index = Config.DB["UFs"]["PartyPetDirection"]
        local sortData = UF.RaidDirections[index]

        if not partyPet then
            partyPet = CreatePetGroup("oUF_PartyPet", petWidth, petFrameHeight)
            partyPet.groupType = "pet"
            tinsert(UF.headers, partyPet)
            RegisterStateDriver(partyPet, "visibility", GetPartyPetVisibility())
            petMover = Core.Mover(partyPet, L["PartyPetFrame"], "PartyPet", { "TOPLEFT", partyMover, "BOTTOMLEFT", 0, -5 })
        end
        ResetHeaderPoints(partyPet)

        partyPet:SetAttribute("point", sortData.point)
        partyPet:SetAttribute("xOffset", sortData.xOffset)
        partyPet:SetAttribute("yOffset", sortData.yOffset)
        partyPet:SetAttribute("columnAnchorPoint", sortData.columnAnchorPoint)
        partyPet:SetAttribute("unitsPerColumn", petsPerColumn)
        partyPet:SetAttribute("maxColumns", maxColumns)

        local moverWidth = (petWidth + 5) * maxColumns - 5
        local moverHeight = (petFrameHeight + 5) * petsPerColumn - 5
        if index > 4 then
            moverWidth = (petWidth + 5) * petsPerColumn - 5
            moverHeight = (petFrameHeight + 5) * maxColumns - 5
        end
        petMover:SetSize(moverWidth, moverHeight)
        partyPet:ClearAllPoints()
        partyPet:SetPoint(sortData.initAnchor, petMover)
    end

    UF:UpdatePartyPetHeader()
end

function UF:SetupRaid()
    local raidMover

    oUF:RegisterStyle("Raid", CreateRaid)
    oUF:SetActiveStyle("Raid")

    local function CreateRaidGroup(name, i, width, height)
        local sortByRole = Config.DB["UFs"]["RaidSortByRole"]
        local sortAscending = Config.DB["UFs"]["RaidSortAscending"]

        local group = oUF:SpawnHeader(name, nil,
            "showPlayer", true,
            "showSolo", true,
            "showParty", true,
            "showRaid", true,
            "groupFilter", tostring(i),
            "groupBy", sortByRole and "ASSIGNEDROLE" or nil,
            "groupingOrder", sortByRole and "TANK,HEALER,DAMAGER,NONE" or "",
            "sortMethod", sortByRole and "NAME" or "INDEX",
            "sortDir", sortAscending and "ASC" or "DESC",
            "maxColumns", 1,
            "unitsPerColumn", 5,
            "columnSpacing", 5,
            "columnAnchorPoint", "LEFT",

            "oUF-initialConfigFunction", ([[
            self:SetWidth(%d)
            self:SetHeight(%d)
        ]]):format(width, height)
        )

        return group
    end

    local teamIndexes = {}
    local teamIndexAnchor = {
        [1] = { "BOTTOM", "TOP", 0, 5 },
        [2] = { "BOTTOM", "TOP", 0, 5 },
        [3] = { "TOP", "BOTTOM", 0, -5 },
        [4] = { "TOP", "BOTTOM", 0, -5 },
        [5] = { "RIGHT", "LEFT", -5, 0 },
        [6] = { "RIGHT", "LEFT", -5, 0 },
        [7] = { "LEFT", "RIGHT", 5, 0 },
        [8] = { "LEFT", "RIGHT", 5, 0 },
    }

    local function UpdateTeamIndex(teamIndex, showIndex, direc)
        if not showIndex then
            teamIndex:Hide()
        else
            teamIndex:Show()
            teamIndex:ClearAllPoints()
            local anchor = teamIndexAnchor[direc]
            teamIndex:SetPoint(anchor[1], teamIndex.__owner, anchor[2], anchor[3], anchor[4])
        end
    end

    local function CreateTeamIndex(header)
        local showIndex = Config.DB["UFs"]["TeamIndex"]
        local direc = Config.DB["UFs"]["RaidDirection"]
        local parent = _G[header:GetName() .. "UnitButton1"]
        if parent and not parent.teamIndex then
            local teamIndex = Core.CreateFontString(parent, 14, header.index)
            teamIndex:SetTextColor(.6, .8, 1)
            teamIndex.__owner = parent
            UpdateTeamIndex(teamIndex, showIndex, direc)
            teamIndexes[header.index] = teamIndex

            parent.teamIndex = teamIndex
        end
    end

    function UF:UpdateRaidTeamIndex()
        local showIndex = Config.DB["UFs"]["TeamIndex"]
        local direc = Config.DB["UFs"]["RaidDirection"]
        for _, teamIndex in pairs(teamIndexes) do
            UpdateTeamIndex(teamIndex, showIndex, direc)
        end
    end

    local groups = {}

    function UF:CreateAndUpdateRaidHeader()
        local index = Config.DB["UFs"]["RaidDirection"]
        local rows = Config.DB["UFs"]["RaidRows"]
        local numGroups = Config.DB["UFs"]["RaidGroups"]
        local raidWidth, raidHeight = Config.DB["UFs"]["RaidWidth"], Config.DB["UFs"]["RaidHeight"]
        local raidFrameHeight = raidHeight + Config.DB["UFs"]["RaidPowerHeight"]
        local indexSpacing = Config.DB["UFs"]["TeamIndex"] and 20 or 0
        local spacing = Config.DB["UFs"]["RaidSpacing"]

        local sortData = UF.RaidDirections[index]
        for i = 1, numGroups do
            local group = groups[i]
            if not group then
                group = CreateRaidGroup("oUF_Raid" .. i, i, raidWidth, raidFrameHeight)
                group.index = i
                group.groupType = "raid"
                tinsert(UF.headers, group)
                RegisterStateDriver(group, "visibility", GetRaidVisibility())
                CreateTeamIndex(group)

                groups[i] = group
            end

            if not raidMover and i == 1 then
                raidMover = Core.Mover(groups[i], L["RaidFrame"], "RaidFrame", Config.UFs.RaidPosition)
            end

            local groupWidth = index < 5 and raidWidth + spacing or (raidWidth + spacing) * 5
            local groupHeight = index < 5 and (raidFrameHeight + spacing) * 5 or raidFrameHeight + spacing
            local numX = ceil(numGroups / rows)
            local numY = min(rows, numGroups)
            local indexSpacings = indexSpacing * (numY - 1)
            if index < 5 then
                raidMover:SetSize(groupWidth * numX - spacing, groupHeight * numY - spacing + indexSpacings)
            else
                raidMover:SetSize(groupWidth * numY - spacing + indexSpacings, groupHeight * numX - spacing)
            end

            ResetHeaderPoints(group)
            group:SetAttribute("point", sortData.point)
            group:SetAttribute("xOffset", sortData.xOffset / 5 * spacing)
            group:SetAttribute("yOffset", sortData.yOffset / 5 * spacing)

            group:ClearAllPoints()
            if i == 1 then
                group:SetPoint(sortData.initAnchor, raidMover)
            elseif (i - 1) % rows == 0 then
                group:SetPoint(sortData.initAnchor, groups[i - rows], sortData.relAnchor, sortData.x / 5 * spacing,
                    sortData.y / 5 * spacing)
            else
                local x = floor((i - 1) / rows)
                local y = (i - 1) % rows
                if index < 5 then
                    group:SetPoint(sortData.initAnchor, raidMover, sortData.initAnchor, sortData.multX * groupWidth * x,
                        sortData.multY * (groupHeight + indexSpacing) * y)
                else
                    group:SetPoint(sortData.initAnchor, raidMover, sortData.initAnchor,
                        sortData.multX * (groupWidth + indexSpacing) * y, sortData.multY * groupHeight * x)
                end
            end
        end

        for i = 1, 8 do
            local group = groups[i]
            if group then
                group.__disabled = i > Config.DB["UFs"]["RaidGroups"]
            end
        end
    end

    UF:CreateAndUpdateRaidHeader()
    UF:UpdateRaidTeamIndex()
end

local function ResumeLogin()
    Core:UnregisterEvent("PLAYER_REGEN_ENABLED", ResumeLogin)
    UF:OnLogin()
end

function UF:OnLogin()
    if self.initialized or not Config.DB.UFs.Enable then return end
    if InCombatLockdown() then
        Core:RegisterEvent("PLAYER_REGEN_ENABLED", ResumeLogin)
        return
    end
    UF.initialized = true
    EventUtil.ContinueOnAddOnLoaded("Blizzard_MirrorTimer", UF.ReskinMirrorBars)

    oUF:RegisterStyle("Player", CreatePlayer)
    oUF:RegisterStyle("Target", CreateTarget)
    oUF:RegisterStyle("ToT", CreateToT)
    oUF:RegisterStyle("Focus", CreateFocus)
    oUF:RegisterStyle("FocusTarget", CreateFocusTarget)
    oUF:RegisterStyle("Pet", CreatePet)

    oUF:SetActiveStyle("Player")
    local player = oUF:Spawn("player", "oUF_Player")
    Core.Mover(player, L["PlayerUF"], "PlayerUF", Config.UFs.PlayerPosition)
    UF.ToggleCastBar(player, "Player")

    oUF:SetActiveStyle("Target")
    local target = oUF:Spawn("target", "oUF_Target")
    Core.Mover(target, L["TargetUF"], "TargetUF", Config.UFs.TargetPosition)
    UF.ToggleCastBar(target, "Target")

    oUF:SetActiveStyle("ToT")
    local tot = oUF:Spawn("targettarget", "oUF_ToT")
    Core.Mover(tot, L["TotUF"], "TotUF", Config.UFs.ToTPosition)

    oUF:SetActiveStyle("Pet")
    local pet = oUF:Spawn("pet", "oUF_Pet")
    Core.Mover(pet, L["PetUF"], "PetUF", Config.UFs.PetPosition)

    oUF:SetActiveStyle("Focus")
    local focus = oUF:Spawn("focus", "oUF_Focus")
    Core.Mover(focus, L["FocusUF"], "FocusUF", Config.UFs.FocusPosition)
    UF.ToggleCastBar(focus, "Focus")

    oUF:SetActiveStyle("FocusTarget")
    local focustarget = oUF:Spawn("focustarget", "oUF_FocusTarget")
    Core.Mover(focustarget, L["FotUF"], "FotUF", Config.UFs.FocusTargetPosition)

    oUF:RegisterStyle("Boss", CreateBoss)
    oUF:SetActiveStyle("Boss")
    local boss = {}
    for i = 1, 5 do
        boss[i] = oUF:Spawn("boss"..i, "oUF_Boss"..i)
        local moverWidth, moverHeight = boss[i]:GetWidth(), boss[i]:GetHeight()+8
        local title = i > 5 and "Boss"..i or L["BossFrame"]..i
        if i == 1 then
            boss[i].mover = Core.Mover(boss[i], title, "Boss1", {"BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -775, 620}, moverWidth, moverHeight)
        elseif i == 6 then
            boss[i].mover = Core.Mover(boss[i], title, "Boss"..i, {"BOTTOMLEFT", boss[1].mover, "BOTTOMRIGHT", 50, 0}, moverWidth, moverHeight)
        else
            boss[i].mover = Core.Mover(boss[i], title, "Boss"..i, {"BOTTOMLEFT", boss[i-1], "TOPLEFT", 0, 50}, moverWidth, moverHeight)
        end
    end

    if Config.DB["UFs"]["ShowArena"] then
        oUF:RegisterStyle("Arena", CreateArena)
        oUF:SetActiveStyle("Arena")
        local arena = {}
        for i = 1, 5 do
            arena[i] = oUF:Spawn("arena"..i, "oUF_Arena"..i)
            arena[i]:SetPoint("TOPLEFT", boss[i].mover)
        end
    end

    UF:ToggleUFClassPower()
    UF:ToggleAllAuras()
    UF:CheckPowerBars()
    SetCVar("predictedHealth", 1)
    -- SpawnHeader with showParty suppresses Blizzard's party frames in oUF.
    -- Keep all group ownership changes behind the group-frame master switch.
    if not Config.DB.UFs.EnableRaidFrame then return end
    UF:UpdateRaidInfo()
    UF:UpdateCornerSpells()
    UF:UpdateRaidDebuffsBlack()
    Core:HideDefaultRaidFrame()

    UF.headers = {}
    UF:SetupParty()
    UF:SetupRaid()
end

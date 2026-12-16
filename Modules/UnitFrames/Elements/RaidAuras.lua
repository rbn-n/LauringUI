local _, ns = ...
local Core, Config = unpack(ns)
local UF = Core:GetModule("UnitFrames")

-- Layout and mouse edits to allocated buttons must wait until they are accessible.
local pending = {}
local function StyleAllocated(element)
	if C_Secrets.ShouldAurasBeSecret() then
		pending[element] = true
		return
	end
	pending[element] = nil
	for _, key in pairs(element.keys) do
		for i = 1, element:GetAuraGroupFrameCount(key) do
			local button = element:GetAuraGroupFrame(key, i)
			button:SetSize(element.size, element.size)
			button:EnableMouse(not element.disableMouse)
		end
	end
end

local function OnRestrictionChanged()
	if next(pending) then
		C_Timer.After(0, function()
			for element in pairs(pending) do StyleAllocated(element) end
		end)
	end
end

local function StyleButton(element, button, options)
	UF:StyleAuraIcon(button, element.encounter)
	button.Count:ClearAllPoints()
	if element.corner then
		button.Count:SetPoint("BOTTOMRIGHT", -3, -1)
	else
		button.Count:SetPoint("BOTTOMRIGHT", 6, -3)
	end
	Core.SetFontSize(button.Count, element.corner and 10 or 12)
	if button.Cooldown then
		button.Cooldown:SetReverse(true)
		button.Cooldown:SetHideCountdownNumbers(true)
	end
	if button.Time then
		button.Time:ClearAllPoints()
		button.Time:SetPoint("CENTER", 1, 0)
		Core.SetFontSize(button.Time, 12)
	end
	if options.flash then
		local glow = button:CreateTexture(nil, "OVERLAY")
		glow:SetAtlas("bags-newitem")
		glow:SetBlendMode("ADD")
		glow:SetPoint("TOPLEFT", -3, 3)
		glow:SetPoint("BOTTOMRIGHT", 3, -3)
		local pulse = glow:CreateAnimationGroup()
		local alpha = pulse:CreateAnimation("Alpha")
		alpha:SetFromAlpha(.25)
		alpha:SetToAlpha(1)
		alpha:SetDuration(.5)
		pulse:SetLooping("BOUNCE")
		pulse:Play()
	end
end

function UF:CreateRaidAuraRow(frame, anchor, x, y, level, policy)
	local viewport = CreateFrame("Frame", nil, frame.Health)
	viewport:SetPoint(anchor, frame.Health, anchor, x, y)
	viewport:SetFrameLevel(frame:GetFrameLevel() + level)
	viewport:SetSize(1, 1)
	-- The Blizzard row has one native group with its own four-icon limit.
	viewport:SetClipsChildren(anchor ~= "BOTTOMLEFT")
	local right = anchor:find("RIGHT") ~= nil
	local origin = anchor == "BOTTOM" and "BOTTOMLEFT" or anchor
	local row = frame:CreateAurasElement({initialAnchor = origin, growthX = right and "LEFT" or "RIGHT",
		growthY = anchor == "TOPRIGHT" and "DOWN" or "UP", layoutLimit = 10000, policy = policy})
	row:SetParent(viewport)
	row:SetFrameLevel(viewport:GetFrameLevel() + 1)
	row:SetPoint(origin, viewport, origin, right and -1 or 1, anchor == "TOPRIGHT" and -1 or 1)
	row:SetSize(1, 1)
	row.viewport = viewport
	row.keys = {}
	row.showCount = true
	row.PostCreateButton = StyleButton
	return row
end

function UF:SizeRaidAuraRow(row, size, columns, rows, spacing, clickThrough)
	local changed = row.size ~= size or row.disableMouse ~= clickThrough
	row.size, row.disableMouse = size, clickThrough
	local width = columns * size + (columns - 1) * spacing
	row.viewport:SetSize(width + 2, rows * size + (rows - 1) * spacing + 2)
	row:SetFlowLayoutMaximumLineSize(rows == 1 and 10000 or width + .001)
	if changed then StyleAllocated(row) end
end

function UF:SetRaidAuraGroup(row, index, filter, rules, limit, spacing, flash)
	local key = row.keys[index]
	if limit == 0 then
		if key then row:SetAuraGroupEnabled(key, false) end
		return
	end
	local layout = {layoutIndex = index, elementWidth = row.size, elementHeight = row.size,
		elementSpacing = spacing, lineSpacing = spacing}
	if key then
		row:SetAuraGroupCandidateFilters(key, rules)
		row:SetAuraGroupLayout(key, layout)
		row:SetAuraGroupEnabled(key, true)
	else
		row.keys[index] = row:AddGroup(filter, {candidateFilters = rules, maxFrameCount = limit,
			layout = layout, flash = flash})
	end
end

local listening
function UF:CreateRaidIndicators(frame)
	if not listening then
		Core:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", OnRestrictionChanged)
		listening = true
	end
	frame.encounterRow = UF:CreateRaidAuraRow(frame, "BOTTOM", 0, 2, 5)
	frame.encounterRow.encounter = true
	frame.encounterRow.showDuration = true
	frame.encounterRow.disableCooldown = true
	frame.encounterRow.durationFormatter = UF.AuraDurationFormatter
	frame.encounterRow.sortDirection = AuraContainerSortDirection.Reverse
	frame.cornerRows = {}
	for _, anchor in ipairs({"TOPRIGHT", "BOTTOMRIGHT"}) do
		local row = UF:CreateRaidAuraRow(frame, anchor, 0, 0, 10)
		row.corner = true
		frame.cornerRows[anchor] = row
	end
	frame.raidDebuffRow = UF:CreateRaidAuraRow(frame, "BOTTOMLEFT", -1, -1, 5, {ignoreBuffs = true})
	frame.raidDebuffRow.showDebuffBorder = true
	frame.raidDebuffRow.sortMethod = AuraContainerSortMethod.UnitFrameDebuff
	UF:ConfigureRaidIndicators(frame)
end

function UF:ConfigureRaidIndicators(frame)
	UF:ConfigureEncounterRow(frame.encounterRow)
	UF:ConfigureCornerRows(frame.cornerRows)
	UF:ConfigureRaidDebuffRow(frame.raidDebuffRow)
end

function UF:RefreshRaidIndicators()
	for _, frame in ipairs(ns.oUF.objects) do
		if frame.raidDebuffRow then UF:ConfigureRaidIndicators(frame) end
	end
end

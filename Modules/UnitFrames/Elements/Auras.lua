local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local UF = Core:GetModule("UnitFrames")
local Nameplates = Core:GetModule("Nameplates")

local x1, x2, y1, y2 = unpack(DB.TexCoord)

UF.AuraDirections = {
	[1] = {name = L["RIGHT_DOWN"], initialAnchor = "TOPLEFT", relAnchor = "BOTTOMLEFT", x = 0, y = -1, growthX = "RIGHT", growthY = "DOWN"},
	[2] = {name = L["RIGHT_UP"], initialAnchor = "BOTTOMLEFT", relAnchor = "TOPLEFT", x = 0, y = 1, growthX = "RIGHT", growthY = "UP"},
	[3] = {name = L["LEFT_DOWN"], initialAnchor = "TOPRIGHT", relAnchor = "BOTTOMRIGHT", x = 0, y = -1, growthX = "LEFT", growthY = "DOWN"},
	[4] = {name = L["LEFT_UP"], initialAnchor = "BOTTOMRIGHT", relAnchor = "TOPRIGHT", x = 0, y = 1, growthX = "LEFT", growthY = "UP"},
}

local plateDuration = C_StringUtil.CreateNumericRuleFormatter()
plateDuration:SetBreakpoints({
	{threshold = 0, format = "|cffff0000%.1f|r"},
	{threshold = 3.001, format = "|cffffff00%.0f|r"},
	{threshold = 10.001, format = "|cffcccc33%.0f|r"},
	{threshold = 60, format = "%.0f"..DB.MyColor.."m|r", components = {{div = 60}}},
	{threshold = 3600, format = "%.0f"..DB.MyColor.."h|r", components = {{div = 3600}}},
	{threshold = 86400, format = "%.0f"..DB.MyColor.."d|r", components = {{div = 86400}}},
})

UF.AuraDurationFormatter = plateDuration

-- GlowTexture stores four edges followed by four corners. Stretch the edges
-- between anchors so BackdropTemplate never has to read secret aura dimensions.
local function AddShadowPiece(button, border, index, point, anchor, point2, anchor2)
	local piece = button:CreateTexture(nil, "BACKGROUND", nil, -1)
	piece:SetTexture(DB.GlowTexture)
	piece:SetVertexColor(0, 0, 0, .4)
	piece:SetSize(5, 5)
	piece:SetPoint(point, border, anchor)
	if point2 then piece:SetPoint(point2, border, anchor2) end
	local left = index / 8 + 1 / 128
	local right = (index + 1) / 8 - 1 / 128
	if index == 2 or index == 3 then
		piece:SetTexCoord(left, .9375, right, .9375, left, .0625, right, .0625)
	else
		piece:SetTexCoord(left, right, .0625, .9375)
	end
end

function UF:StyleAuraIcon(button, shadow)
	button.Icon:SetTexCoord(x1, x2, y1, y2)
	local border = button:CreateTexture(nil, "BACKGROUND")
	border:SetColorTexture(0, 0, 0, 1)
	local pixel = Config.PixelMultiplexer
	border:SetPoint("TOPLEFT", button.Icon, "TOPLEFT", -pixel, pixel)
	border:SetPoint("BOTTOMRIGHT", button.Icon, "BOTTOMRIGHT", pixel, -pixel)
	if not shadow then return end

	AddShadowPiece(button, border, 0, "TOPRIGHT", "TOPLEFT", "BOTTOMRIGHT", "BOTTOMLEFT")
	AddShadowPiece(button, border, 1, "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT")
	AddShadowPiece(button, border, 2, "BOTTOMLEFT", "TOPLEFT", "BOTTOMRIGHT", "TOPRIGHT")
	AddShadowPiece(button, border, 3, "TOPLEFT", "BOTTOMLEFT", "TOPRIGHT", "BOTTOMRIGHT")
	AddShadowPiece(button, border, 4, "BOTTOMRIGHT", "TOPLEFT")
	AddShadowPiece(button, border, 5, "BOTTOMLEFT", "TOPRIGHT")
	AddShadowPiece(button, border, 6, "TOPRIGHT", "BOTTOMLEFT")
	AddShadowPiece(button, border, 7, "TOPLEFT", "BOTTOMRIGHT")
end

local function StyleButton(element, button, options)
	local width, height = element.width, element.height
	button:SetSize(width, height)
	local inset = (1 - height / width) / 2
	button.Icon:SetTexCoord(x1, x2, y1 + inset, y2 - inset)
	button.Icon:SetDesaturated(options.foreignDebuff and element.desaturate or false)

	local font = element.fontSize or width * .6
	Core.SetFontSize(button.Count, font)
	if button.Time then Core.SetFontSize(button.Time, font) end

	button:ClearDispelTypeTextures()
	button.dispel:Hide()
	button.glow:Hide()
	if options.harmful and element.colorDebuffs then
		button:AddDispelTypeTexture(button.dispel, {
			style = Enum.CustomAuraButtonDispelTypeTextureStyle.Border,
			showWhenHarmful = true,
			customDispelColorMap = element.__owner.colors.dispel,
		})
	elseif not options.harmful and element.glowMode ~= 3 then
		local glow = {
			style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
			showWhenHelpful = true, showWithoutDispelType = true,
			stealableFilter = Enum.CustomAuraButtonDispelTypeStealableFilter.Stealable,
		}
		-- The dedicated NPC magic group already enforces its dispel type.
		if options.magicGroup and element.glowMode == 2 then glow.stealableFilter = nil end
		button:AddDispelTypeTexture(button.glow, glow)
	end
end

local function PostCreateButton(element, button, options)
	UF:StyleAuraIcon(button, true)
	local highlight = button:CreateTexture(nil, "HIGHLIGHT")
	highlight:SetColorTexture(1, 1, 1, .25)
	highlight:SetAllPoints()

	button.dispel = button:CreateTexture(nil, "OVERLAY")
	button.dispel:SetAllPoints()
	button.glow = button:CreateTexture(nil, "OVERLAY")
	button.glow:SetPoint("TOPLEFT", -3, 3)
	button.glow:SetPoint("BOTTOMRIGHT", 3, -3)
	button.glow:SetAtlas("bags-newitem")
	button.Count:ClearAllPoints()
	if button.Time then
		button.Time:ClearAllPoints()
		button.Time:SetPoint("LEFT", button, "TOPLEFT", -2, 0)
		button.Count:SetPoint("RIGHT", button, "BOTTOMRIGHT", 5, 0)
	else
		button.Cooldown:SetReverse(true)
		button.Count:SetPoint("BOTTOMRIGHT", 6, -3)
	end
	StyleButton(element, button, options)
end

local pendingStyles = {}
local function Restyle(element)
	if C_Secrets.ShouldAurasBeSecret() then
		pendingStyles[element] = true
		return
	end
	pendingStyles[element] = nil
	for _, options in pairs(element.groups) do
		local key = options.key
		for i = 1, element:GetAuraGroupFrameCount(key) do
			StyleButton(element, element:GetAuraGroupFrame(key, i), options)
		end
	end
end

local function ApplyPendingStyles()
	for element in pairs(pendingStyles) do Restyle(element) end
end
local function OnRestrictionChanged()
	if next(pendingStyles) then C_Timer.After(0, ApplyPendingStyles) end
end

local listening
local function CreateElement(frame, plate)
	-- Shared with nameplates even when custom unit frames are disabled.
	if not listening then
		Core:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", OnRestrictionChanged)
		listening = true
	end
	local element = frame:CreateAurasElement()
	element.groups = {}
	element.showCount = true
	element.durationFormatter = plate and plateDuration
	element.showDuration = plate
	element.disableCooldown = plate
	element.disableMouse = plate
	element.PostCreateButton = PostCreateButton
	element.spacing = plate and 5 or 3
	element.sortMethod = AuraContainerSortMethod.AuraInstanceIDOnly
	element:SetFrameLevel(frame:GetFrameLevel() + 2)
	return element
end

local function SetStyle(element, width, height, fontSize, color, desaturate, glowMode)
	if element.width == width and element.height == height and element.fontSize == fontSize
		and element.colorDebuffs == color and element.desaturate == desaturate and element.glowMode == glowMode then return end
	element.width, element.height, element.fontSize = width, height, fontSize
	element.colorDebuffs, element.desaturate, element.glowMode = color, desaturate, glowMode
	Restyle(element)
end

local order = {
	buffs = 1, debuffs = 2, otherDebuffs = 3,
	buffList = 1, steal = 2, magic = 2, buffOwn = 3, buffAll = 4,
	debuffList = 5, debuffListOther = 6, debuffOwn = 7, debuffAll = 8,
}

local function SetGroup(element, name, harmful, count, filters, gap, foreign, magic)
	local options = element.groups[name]
	if count == 0 and not options then return end
	local space = element.spacing
	local layout = {
		elementSpacing = space, lineSpacing = element.rowSpacing or space, groupLineSpacing = element.rowSpacing or space,
		groupSpacing = gap and element.width + space or 0,
		elementWidth = element.width, elementHeight = element.height, layoutIndex = order[name],
	}
	if not options then
		options = {harmful = harmful, foreignDebuff = foreign, magicGroup = magic,
			maxFrameCount = count, candidateFilters = filters, layout = layout}
		options.key = element:AddGroup(harmful and "HARMFUL" or "HELPFUL", options)
		element.groups[name] = options
	elseif count == 0 then
		element:SetAuraGroupEnabled(options.key, false)
	else
		element:SetAuraGroupLayout(options.key, layout)
		element:SetAuraGroupMaxFrameCount(options.key, count)
		element:SetAuraGroupCandidateFilters(options.key, filters or {})
		element:SetAuraGroupEnabled(options.key, true)
	end
end

-- Restrict multiple native groups to one visible budget without inspecting assignments.
local function GridColumns(count, fit)
	local columns = math.max(1, math.min(count, fit))
	while columns > 1 and count % columns ~= 0 do columns = columns - 1 end
	return columns
end

local function ConfigureUnit(frame, element, kind)
	local separate = kind ~= nil
	local db = Config.DB.UFs
	local style = separate and "Boss" or frame.mystyle
	local direction = separate and (kind == "Buff" and UF.AuraDirections[2] or UF.AuraDirections[3])
		or UF.AuraDirections[db[style.."AuraDirection"]]
	local perRow = db[style..(kind or "Auras").."PerRow"]
	local width = frame:GetWidth()
	local size = math.max(1, (width - (perRow - 1) * element.spacing) / perRow)
	local buffs = kind ~= "Debuff" and db[style.."BuffType"] ~= 1 and db[style.."NumBuff"] or 0
	local debuffs = kind ~= "Buff" and db[style.."DebuffType"] ~= 1 and db[style.."NumDebuff"] or 0
	element:SetSize(math.max(1, width), math.max(1, math.ceil((buffs + debuffs + 1) / perRow) * (size + element.spacing)))
	element:ClearAllPoints()
	if kind == "Debuff" then
		local viewport = element.viewport
		local columns = GridColumns(debuffs, perRow)
		local rows = math.max(1, math.ceil(debuffs / columns))
		viewport:SetSize(columns * (size + element.spacing) - element.spacing + 2, rows * (size + element.spacing) - element.spacing + 2)
		viewport:SetPoint("TOPRIGHT", frame, "TOPLEFT", -4, 1)
		element:SetPoint("TOPRIGHT", viewport, -1, -1)
		width = columns * (size + element.spacing) - element.spacing
	else
		element:SetPoint(direction.initialAnchor, frame, direction.relAnchor, 0, direction.y * (separate and 5 or db[style.."AuraOffset"]))
	end
	element:SetFlowLayoutAnchorPoint(direction.initialAnchor)
	element:SetFlowLayoutGrowthDirection(direction.growthX == "LEFT" and -1 or 1, direction.y)
	element:SetFlowLayoutMaximumLineSize(math.max(1, width) + .001)
	local desaturate = db.Desaturate
	if separate then desaturate = db.DebuffsDesaturate end
	SetStyle(element, size, size, nil, db.DebuffColor, desaturate, 1)
	SetGroup(element, "buffs", false, buffs, db[style.."BuffType"] == 3 and {isStealable = true} or nil)
	local playerOnly = db[style.."DebuffType"] == 3
	if kind == "Debuff" then
		SetGroup(element, "debuffs", true, debuffs, {isFromPlayerOrPlayerPet = true})
		SetGroup(element, "otherDebuffs", true, playerOnly and 0 or debuffs, {isFromPlayerOrPlayerPet = false}, false, true)
	else
		SetGroup(element, "debuffs", true, debuffs, playerOnly and {isFromPlayerOrPlayerPet = true} or nil, not separate)
	end
end

local function ConfigurePlate(frame)
	local element, db = frame.Auras, Config.DB.Nameplates
	local size, height = db.AuraSize, db.AuraSize * db.SizeRatio
	local count, space = db.MaxAuras, element.spacing
	local plateWidth = frame.configuredPlateWidth
	if element.plateWidth == plateWidth and element.width == size and element.height == height
		and element.fontSize == db.FontSize and element.colorDebuffs == db.DebuffColor
		and element.desaturate == db.Desaturate and element.glowMode == db.DispellMode
		and element.limit == count and element.plateType == frame.plateType and element.isPlayer == frame.isPlayer
		and element.filterMode == db.AuraFilter and element.revision == Nameplates.auraListRevision then return end
	element.plateWidth, element.plateType, element.isPlayer = plateWidth, frame.plateType, frame.isPlayer
	element.limit, element.filterMode, element.revision = count, db.AuraFilter, Nameplates.auraListRevision
	-- Native limits are per group. Clip the combined flow to exactly count cells.
	local columns = GridColumns(count, math.floor((plateWidth + space) / (size + space)))
	local width = columns * (size + space) - space
	local rows = math.ceil(count / columns)
	local padding = math.max(6, math.ceil(db.FontSize / 2) + 2)
	element.rowSpacing = math.max(size - height + space, 2 * padding + 1)
	element.viewport:SetSize(width + 2 * padding, rows * height + (rows - 1) * element.rowSpacing + 2 * padding)
	element.viewport:SetPoint("BOTTOMLEFT", frame.nameText, "TOPLEFT", -padding, 5 - padding)
	element:SetPoint("BOTTOMLEFT", element.viewport, padding, padding)
	element:SetFlowLayoutMaximumLineSize(width + .001)
	SetStyle(element, size, height, db.FontSize, db.DebuffColor, db.Desaturate, db.DispellMode)

	local white, black = Nameplates.NameplateWhite, Nameplates.NameplateBlack
	local nameOnly = frame.plateType == "NameOnly"
	local player = not nameOnly and db.AuraFilter ~= 1
	local showAll = not nameOnly and db.AuraFilter == 3
	local special = not nameOnly and not frame.isPlayer and db.DispellMode ~= 3
	local excluded = Nameplates.auraListExclusions
	local magic = {Magic = true, [""] = true}
	for _, filter in ipairs({"buff", "debuff"}) do
		local harmful = filter == "debuff"
		local listed = {includeSpellIDs = white}
		if not nameOnly then listed.excludeSpellIDs = black end
		local owned = {excludeSpellIDs = excluded, isFromPlayerOrPlayerPet = true}
		local flagged = {excludeSpellIDs = excluded, isFromPlayerOrPlayerPet = false, nameplateShowAll = true}
		-- Keep the native groups disjoint even when a listed buff is also stealable.
		if special and not harmful then
			for _, rule in ipairs({listed, owned, flagged}) do
				if db.DispellMode == 1 then rule.isStealable = false else rule.excludeDispelTypes = magic end
			end
		end
		local listCount = next(white) and count or 0
		if harmful then
			listed.isFromPlayerOrPlayerPet = true
			SetGroup(element, "debuffListOther", true, listCount, {
				includeSpellIDs = white, excludeSpellIDs = listed.excludeSpellIDs, isFromPlayerOrPlayerPet = false,
			}, false, true)
		end
		SetGroup(element, filter.."List", harmful, listCount, listed)
		SetGroup(element, filter.."Own", harmful, player and count or 0, owned)
		SetGroup(element, filter.."All", harmful, showAll and count or 0, flagged, false, harmful)
	end
	SetGroup(element, "steal", false, special and db.DispellMode == 1 and count or 0,
		{excludeSpellIDs = black, isStealable = true})
	SetGroup(element, "magic", false, special and db.DispellMode == 2 and count or 0,
		{excludeSpellIDs = black, includeDispelTypes = magic}, false, false, true)
end

function UF:CreateAuras(frame)
	local plate = frame.mystyle == "Nameplate"
	local element = CreateElement(frame, plate)
	frame.Auras = element
	if plate then
		local viewport = CreateFrame("Frame", nil, frame)
		viewport:SetSize(1, 1)
		viewport:SetClipsChildren(true)
		element.viewport = viewport
		element:SetParent(viewport)
		element:SetSize(Config.DB.Nameplates.AuraSize, Config.DB.Nameplates.AuraSize * Config.DB.Nameplates.SizeRatio)
		element:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
		element:SetFlowLayoutGrowthDirection(1, 1)
		if Config.DB.Nameplates.PlateAuras then ConfigurePlate(frame) end
	else
		ConfigureUnit(frame, element)
	end
end

function UF:CreateBuffs(frame)
	frame.Buffs = CreateElement(frame)
	ConfigureUnit(frame, frame.Buffs, "Buff")
end

function UF:CreateDebuffs(frame)
	frame.Debuffs = CreateElement(frame)
	local viewport = CreateFrame("Frame", nil, frame)
	viewport:SetClipsChildren(true)
	frame.Debuffs.viewport = viewport
	frame.Debuffs:SetParent(viewport)
	ConfigureUnit(frame, frame.Debuffs, "Debuff")
end

function UF:ToggleUFAuras(frame, enable)
	if not frame then return end
	-- The player shares the oUF Auras lifecycle with an independent dispel slot.
	if frame.DebuffHighlight and frame.Auras then
		frame.Auras:SetEnabled(enable)
		return
	end
	if enable and not frame:IsElementEnabled("Auras") then
		frame:EnableElement("Auras")
		for _, element in pairs({frame.Auras, frame.Buffs, frame.Debuffs}) do
			element:SetUnit(frame.__unit)
			element:ForceUpdate()
		end
	elseif not enable and frame:IsElementEnabled("Auras") then
		frame:DisableElement("Auras")
	end
end

function UF:ToggleAllAuras()
	for _, frame in ipairs(ns.oUF.objects) do
		if frame.Auras and frame.mystyle ~= "Nameplate" then UF:ToggleUFAuras(frame, Config.DB.UFs.ShowAuras) end
	end
end

function UF:UpdateUFAuras()
	for _, frame in ipairs(ns.oUF.objects) do
		if frame.Auras and frame.mystyle ~= "Nameplate" then ConfigureUnit(frame, frame.Auras) end
		if frame.Buffs then ConfigureUnit(frame, frame.Buffs, "Buff") end
		if frame.Debuffs then ConfigureUnit(frame, frame.Debuffs, "Debuff") end
	end
end

function UF:RefreshPlateAuras(frame)
	if Config.DB.Nameplates.PlateAuras then ConfigurePlate(frame) end
	UF:ToggleUFAuras(frame, Config.DB.Nameplates.PlateAuras)
end

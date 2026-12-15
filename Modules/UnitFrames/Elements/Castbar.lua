local _, ns = ...
local Core, Config, L, DB = unpack(ns)

local UF = Core:GetModule("UnitFrames")

local x1, x2, y1, y2 = unpack(DB.TexCoord)

local CastbarCompleteColor = {.1, .8, 0}
local CastbarFailColor = {1, .1, 0}

local channelingTicks = {
	-- Death Knight
	[42650]	= 8, -- Army of the Dead
	--Druid
	[740]	= 4, -- Tranquility (Rank 1)
	[8918]	= 4, -- Tranquility (Rank 2)
	[9862]	= 4, -- Tranquility (Rank 3)
	[9863]	= 4, -- Tranquility (Rank 4)
	[26983]	= 4, -- Tranquility (Rank 5)
	[48446]	= 4, -- Tranquility (Rank 6)
	[48447]	= 4, -- Tranquility (Rank 7)
	[16914]	= 10, -- Hurricane (Rank 1)
	[17401]	= 10, -- Hurricane (Rank 2)
	[17402]	= 10, -- Hurricane (Rank 3)
	[27012]	= 10, -- Hurricane (Rank 4)
	[48467]	= 10, -- Hurricane (Rank 5)
	--Hunter
	[1510]	= 6, -- Volley (Rank 1)
	[14294]	= 6, -- Volley (Rank 2)
	[14295]	= 6, -- Volley (Rank 3)
	[27022]	= 6, -- Volley (Rank 4)
	[58431]	= 6, -- Volley (Rank 5)
	[58434]	= 6, -- Volley (Rank 6)
	-- Mage
	[10]	= 8, -- Blizzard (Rank 1)
	[6141]	= 8, -- Blizzard (Rank 2)
	[8427]	= 8, -- Blizzard (Rank 3)
	[10185]	= 8, -- Blizzard (Rank 4)
	[10186]	= 8, -- Blizzard (Rank 5)
	[10187]	= 8, -- Blizzard (Rank 6)
	[27085]	= 8, -- Blizzard (Rank 7)
	[42939]	= 8, -- Blizzard (Rank 8)
	[42940]	= 8, -- Blizzard (Rank 9)
	[5143]	= 3, -- Arcane Missiles (Rank 1)
	[5144]	= 4, -- Arcane Missiles (Rank 2)
	[5145]	= 5, -- Arcane Missiles (Rank 3)
	[8416]	= 5, -- Arcane Missiles (Rank 4)
	[8417]	= 5, -- Arcane Missiles (Rank 5)
	[10211]	= 5, -- Arcane Missiles (Rank 6)
	[10212]	= 5, -- Arcane Missiles (Rank 7)
	[25345]	= 5, -- Arcane Missiles (Rank 8)
	[27075]	= 5, -- Arcane Missiles (Rank 9)
	[38699]	= 5, -- Arcane Missiles (Rank 10)
	[38704]	= 5, -- Arcane Missiles (Rank 11)
	[42843]	= 5, -- Arcane Missiles (Rank 12)
	[42846]	= 5, -- Arcane Missiles (Rank 13)
	[12051]	= 4, -- Evocation
	-- Priest
	[15407]	= 3, -- Mind Flay (Rank 1)
	[17311]	= 3, -- Mind Flay (Rank 2)
	[17312]	= 3, -- Mind Flay (Rank 3)
	[17313]	= 3, -- Mind Flay (Rank 4)
	[17314]	= 3, -- Mind Flay (Rank 5)
	[18807]	= 3, -- Mind Flay (Rank 6)
	[25387]	= 3, -- Mind Flay (Rank 7)
	[48155]	= 3, -- Mind Flay (Rank 8)
	[48156]	= 3, -- Mind Flay (Rank 9)
	[64843]	= 4, -- Divine Hymn
	[64901]	= 4, -- Hymn of Hope -- TODO: Accurate without glyph - with glyph it is 5 ticks
	[48045]	= 5, -- Mind Sear (Rank 1)
	[53023]	= 5, -- Mind Sear (Rank 2)
	[47540]	= 2, -- Penance (Rank 1) (Dummy)
	[47750]	= 2, -- Penance (Rank 1) (Heal A)
	[47757]	= 2, -- Penance (Rank 1) (Heal B)
	[47666]	= 2, -- Penance (Rank 1) (DPS A)
	[47758]	= 2, -- Penance (Rank 1) (DPS B)
	[53005]	= 2, -- Penance (Rank 2) (Dummy)
	[52983]	= 2, -- Penance (Rank 2) (Heal A)
	[52986]	= 2, -- Penance (Rank 2) (Heal B)
	[52998]	= 2, -- Penance (Rank 2) (DPS A)
	[53001]	= 2, -- Penance (Rank 2) (DPS B)
	[53006]	= 2, -- Penance (Rank 3) (Dummy)
	[52984]	= 2, -- Penance (Rank 3) (Heal A)
	[52987]	= 2, -- Penance (Rank 3) (Heal B)
	[52999]	= 2, -- Penance (Rank 3) (DPS A)
	[53002]	= 2, -- Penance (Rank 3) (DPS B)
	[53007]	= 2, -- Penance (Rank 4) (Dummy)
	[52985]	= 2, -- Penance (Rank 4) (Heal A)
	[52988]	= 2, -- Penance (Rank 4) (Heal B)
	[53000]	= 2, -- Penance (Rank 4) (DPS A)
	[53003]	= 2, -- Penance (Rank 4) (DPS B)
	-- Warlock
	[1120]	= 5, -- Drain Soul (Rank 1)
	[8288]	= 5, -- Drain Soul (Rank 2)
	[8289]	= 5, -- Drain Soul (Rank 3)
	[11675]	= 5, -- Drain Soul (Rank 4)
	[27217]	= 5, -- Drain Soul (Rank 5)
	[47855]	= 5, -- Drain Soul (Rank 6)
	[755]	= 10, -- Health Funnel (Rank 1)
	[3698]	= 10, -- Health Funnel (Rank 2)
	[3699]	= 10, -- Health Funnel (Rank 3)
	[3700]	= 10, -- Health Funnel (Rank 4)
	[11693]	= 10, -- Health Funnel (Rank 5)
	[11694]	= 10, -- Health Funnel (Rank 6)
	[11695]	= 10, -- Health Funnel (Rank 7)
	[27259]	= 10, -- Health Funnel (Rank 8)
	[47856]	= 10, -- Health Funnel (Rank 9)
	[689]	= 5, -- Drain Life (Rank 1)
	[699]	= 5, -- Drain Life (Rank 2)
	[709]	= 5, -- Drain Life (Rank 3)
	[7651]	= 5, -- Drain Life (Rank 4)
	[11699]	= 5, -- Drain Life (Rank 5)
	[11700]	= 5, -- Drain Life (Rank 6)
	[27219]	= 5, -- Drain Life (Rank 7)
	[27220]	= 5, -- Drain Life (Rank 8)
	[47857]	= 5, -- Drain Life (Rank 9)
	[5740]	= 4, -- Rain of Fire (Rank 1)
	[6219]	= 4, -- Rain of Fire (Rank 2)
	[11677]	= 4, -- Rain of Fire (Rank 3)
	[11678]	= 4, -- Rain of Fire (Rank 4)
	[27212]	= 4, -- Rain of Fire (Rank 5)
	[47819]	= 4, -- Rain of Fire (Rank 6)
	[47820]	= 4, -- Rain of Fire (Rank 7)
	[1949]	= 15, -- Hellfire (Rank 1)
	[11683]	= 15, -- Hellfire (Rank 2)
	[11684]	= 15, -- Hellfire (Rank 3)
	[27213]	= 15, -- Hellfire (Rank 4)
	[47823]	= 15, -- Hellfire (Rank 5)
	[5138]	= 5, -- Drain Mana
	-- First Aid
	[45544]	= 8, -- Heavy Frostweave Bandage
	[45543]	= 8, -- Frostweave Bandage
	[27031]	= 8, -- Heavy Netherweave Bandage
	[27030]	= 8, -- Netherweave Bandage
	[23567]	= 8, -- Warsong Gulch Runecloth Bandage
	[23696]	= 8, -- Alterac Heavy Runecloth Bandage
	[24414]	= 8, -- Arathi Basin Runecloth Bandage
	[18610]	= 8, -- Heavy Runecloth Bandage
	[18608]	= 8, -- Runecloth Bandage
	[10839]	= 8, -- Heavy Mageweave Bandage
	[10838]	= 8, -- Mageweave Bandage
	[7927]	= 8, -- Heavy Silk Bandage
	[7926]	= 8, -- Silk Bandage
	[3268]	= 7, -- Heavy Wool Bandage
	[3267]	= 7, -- Wool Bandage
	[1159]	= 6, -- Heavy Linen Bandage
	[746]	= 6, -- Linen Bandage
}

local formatter = C_StringUtil.CreateNumericRuleFormatter()
formatter:SetBreakpoints({{threshold = 0, format = "%.1f"}})
local properties = Enum.DurationTextBindingProperty
local total = {property = properties.TotalDuration, formatter = formatter}
local castTime = {{property = properties.ElapsedDuration, formatter = formatter}, total}
local channelTime = {{property = properties.RemainingDuration, formatter = formatter}, total}

local function UpdateSpellTarget(bar, unit)
	local label = bar.spellTarget
	if not label then return end
	local target = unit.."target"
	if not bar.castActive or not Config.DB.Nameplates.CastTarget or not UnitExists(target) then
		label:SetText("")
	elseif not C_Secrets.ShouldUnitComparisonBeSecret(target, "player") and UnitIsUnit(target, "player") then
		label:SetTextColor(1, 0, 0)
		label:SetText(">"..strupper(YOU).."<")
	else
		if C_Secrets.ShouldUnitIdentityBeSecret(target) then
			label:SetTextColor(1, 1, 1)
		else
			label:SetTextColor(Core.UnitColor(target))
		end
		label:SetText(UnitName(target))
	end
end

local function UpdateCastBarColor(bar, unit, _, notInterruptible)
	if not bar.castActive then return end
	local normal = Config.DB.Castbars.CastingColor
	if unit == "player" or (not C_Secrets.ShouldUnitComparisonBeSecret(unit, "player") and UnitIsUnit(unit, "player"))
		or (not issecretvalue(notInterruptible) and notInterruptible == nil) then
		bar:SetStatusBarColor(normal.r, normal.g, normal.b)
	else
		local locked = Config.DB.Castbars.NotInterruptColor
		local selectColor = C_CurveUtil.EvaluateColorValueFromBoolean
		bar:SetStatusBarColor(selectColor(notInterruptible, locked.r, normal.r),
			selectColor(notInterruptible, locked.g, normal.g), selectColor(notInterruptible, locked.b, normal.b))
	end
end

local function CreateAndUpdateBarTicks(bar, numTicks)
	local ticks = bar.channelTicks
	for i = 1, #ticks do
		ticks[i]:Hide()
	end

	if numTicks and numTicks > 0 then
		local width, height = bar:GetSize()
		local delta = width / numTicks
		for i = 1, numTicks-1 do
			if not ticks[i] then
				ticks[i] = bar:CreateTexture(nil, "OVERLAY")
				ticks[i]:SetTexture(DB.StatusBarTexture2)
				ticks[i]:SetVertexColor(0, 0, 0, .7)
				ticks[i]:SetWidth(Config.PixelMultiplexer)
				ticks[i]:SetHeight(height)
			end
			ticks[i]:ClearAllPoints()
			ticks[i]:SetPoint("RIGHT", bar, "LEFT", delta * i, 0 )
			ticks[i]:Show()
		end
	end
end

local function PostCastStart(bar, unit, spellID, notInterruptible, _, texture)
	if bar.failureFade then bar.failureFade:Stop() end
	bar.castActive = true
	-- isEmpowered is NeverSecret, false for ordinary channels and absent outside channels.
	local channel = select(9, UnitChannelInfo(unit)) == false
	bar.Time.binding:SetTextFormat("{} | {}", channel and channelTime or castTime)
	bar.Time.binding:SetEnabled(true)
	if bar.SafeZone then
		bar.SafeZone:SetShown(unit == "player")
		local ticks
		if unit == "player" and channel and not issecretvalue(spellID) then ticks = channelingTicks[spellID] end
		CreateAndUpdateBarTicks(bar, ticks)
	end
	if not issecretvalue(texture) and texture == 136235 then bar.Icon:SetTexture(136243) end
	UpdateCastBarColor(bar, unit, spellID, notInterruptible)
	if bar.glowFrame then
		if Config.DB.Nameplates.CastbarGlow and not issecretvalue(spellID) and bar.majorSpells[spellID] then
			Core.ShowOverlayGlow(bar.glowFrame)
		else
			Core.HideOverlayGlow(bar.glowFrame)
		end
		UpdateSpellTarget(bar, unit)
	end
end

local function PostCastUpdate(bar, unit, _, duration, direction)
	if unit == "player" and direction == Enum.StatusBarTimerDirection.ElapsedTime then
		-- Build 71139 exposes casting pushback in milliseconds as NeverSecret.
		local delay = select(11, UnitCastingInfo(unit))
		bar.Time.binding:SetTextFormat(delay and delay > 0 and "{} | |cffff0000{}|r" or "{} | {}", castTime)
	end
	UpdateSpellTarget(bar, unit)
end

local function ClearCastPresentation(bar)
	bar.castActive = nil
	if bar.failureFade then bar.failureFade:Stop() end
	bar.Time.binding:SetEnabled(false)
	bar.Time:SetText("")
	if bar.SafeZone then
		bar.SafeZone:Hide()
		CreateAndUpdateBarTicks(bar)
	end
	if bar.Shield then bar.Shield:SetAlpha(0) end
	if bar.spellTarget then bar.spellTarget:SetText("") end
	if bar.glowFrame then Core.HideOverlayGlow(bar.glowFrame) end
end

local function PostCastStop(bar)
	if not bar.castActive then return end
	ClearCastPresentation(bar)
	bar:SetStatusBarColor(unpack(CastbarCompleteColor))
end

local function PostCastFail(bar)
	ClearCastPresentation(bar)
	bar:SetStatusBarColor(unpack(CastbarFailColor))
	if bar.failureFade then bar.failureFade:Play() end
end

local function PostCastInterrupted(bar, unit, spellID, interruptedBy)
	PostCastFail(bar)
	bar.Text:SetText(INTERRUPTED)
	if not bar.spellTarget or not Config.DB.Nameplates.Interruptor or issecretvalue(interruptedBy) or not interruptedBy then return end
	local name = UnitNameFromGUID(interruptedBy)
	if issecretvalue(name) or not name or name == "" then return end
	local _, class = UnitClassFromGUID(interruptedBy)
	if issecretvalue(class) then return end
	bar.Text:SetText(INTERRUPTED.." > "..Core.HexRGB(Core:ClassColor(class))..name.."|r")
end

function UF:ToggleCastBar(unit)
	if not self or not unit then return end

    local showCastBar = Config.DB["Castbars"]["Show"..unit]

	if showCastBar and not self:IsElementEnabled("Castbar") then
		self:EnableElement("Castbar")
	elseif not showCastBar and self:IsElementEnabled("Castbar") then
		self:DisableElement("Castbar")
	end
end

local function CreateSpark(castbar)
	castbar.Spark = castbar:CreateTexture(nil, "OVERLAY")
	castbar.Spark:SetTexture(DB.SparkTexture)
	castbar.Spark:SetBlendMode("ADD")
	castbar.Spark:SetAlpha(.8)
	castbar.Spark:SetPoint("TOPLEFT", castbar:GetStatusBarTexture(), "TOPRIGHT", -10, 10)
	castbar.Spark:SetPoint("BOTTOMRIGHT", castbar:GetStatusBarTexture(), "BOTTOMRIGHT", 10, -10)
end

local function CreateIcon(castbar, mystyle)
	castbar.Icon = castbar:CreateTexture(nil, "ARTWORK")
	if mystyle == "Focus" then
		castbar.Icon:SetSize(50, 50)
		castbar.Icon:SetPoint("BOTTOMLEFT", castbar, "BOTTOMRIGHT", 4, 0)
	else
		castbar.Icon:SetSize(castbar:GetHeight(), castbar:GetHeight())
		castbar.Icon:SetPoint("BOTTOMRIGHT", castbar, "BOTTOMLEFT", -3, 0)
	end

	castbar.Icon:SetTexCoord(x1, x2, y1, y2)
	Core.SetBD(castbar.Icon)
end

-- Nameplate dimensions can be secret during a cast. Stretch each edge by
-- anchoring it to the bar so BackdropTemplate never measures it.
local function AddBarEdge(bar, from, x1, y1, to, x2, y2)
	local edge = bar:CreateTexture(nil, "BACKGROUND")
	edge:SetColorTexture(0, 0, 0, 1)
	edge:SetPoint("TOPLEFT", bar, from, x1, y1)
	edge:SetPoint("BOTTOMRIGHT", bar, to, x2, y2)
end

local function CreateSafeZone(castbar)
	local safeZone = castbar:CreateTexture(nil, "OVERLAY")
	safeZone:SetTexture(DB.StatusBarTexture2)
	safeZone:SetVertexColor(1, 0, 0, .6)
	safeZone:SetPoint("TOPRIGHT")
	safeZone:SetPoint("BOTTOMRIGHT")
	castbar:SetFrameLevel(10)
	castbar.SafeZone = safeZone

	castbar.channelTicks = {}
end

local function CreateBarMover(bar, text, value, anchor)
	local mover = Core.Mover(bar, text, value, anchor, bar:GetHeight() + bar:GetWidth() + 3, bar:GetHeight() + 3)
	bar:ClearAllPoints()
	bar:SetPoint("RIGHT", mover)
	bar.mover = mover
end

local function UpdateNameplateSpellTarget(self, _, unit)
	UpdateSpellTarget(self.Castbar, unit)
end

local function SetupNameplateSpecifics(frame, castbar, name, timer)
	local background = castbar:CreateTexture(nil, "BACKGROUND")
	background:SetAllPoints()
	background:SetColorTexture(.1, .1, .1, .6)
	AddBarEdge(castbar, "TOPLEFT", -1, 1, "TOPRIGHT", 1, 0)
	AddBarEdge(castbar, "BOTTOMLEFT", -1, 0, "BOTTOMRIGHT", 1, -1)
	AddBarEdge(castbar, "TOPLEFT", -1, 0, "BOTTOMLEFT", 0, 0)
	AddBarEdge(castbar, "TOPRIGHT", 0, 0, "BOTTOMRIGHT", 1, 0)

	name:SetPoint("TOPLEFT", castbar, "LEFT", 0, -1)
	timer:SetPoint("TOPRIGHT", castbar, "RIGHT", 0, -1)

	local shield = castbar:CreateTexture(nil, "OVERLAY")
	shield:SetAtlas("nameplates-InterruptShield")
	shield:SetSize(18, 18)
	shield:SetPoint("TOP", castbar, "CENTER", 0, -1)
	castbar.Shield = shield

	local iconSize = Config.DB.Nameplates.PlateHeight * 2 + 5
	castbar.Icon = castbar:CreateTexture(nil, "ARTWORK")
	castbar.Icon:SetSize(iconSize, iconSize)
	castbar.Icon:SetPoint("BOTTOMRIGHT", castbar, "BOTTOMLEFT", -5, 0)
	UF:StyleAuraIcon(castbar, true)
	castbar.timeToHold = .5
	-- Finish even if the pinned hold countdown lands exactly on zero.
	local fade = castbar:CreateAnimationGroup()
	local alpha = fade:CreateAnimation("Alpha")
	alpha:SetFromAlpha(1)
	alpha:SetToAlpha(0)
	alpha:SetStartDelay(.4)
	alpha:SetDuration(.1)
	fade:SetScript("OnFinished", function() castbar:Hide() end)
	castbar.failureFade = fade
	castbar.majorSpells = Core:GetModule("Nameplates").MajorSpells

	castbar.glowFrame = Core.CreateGlowFrame(castbar, iconSize)
	castbar.glowFrame:SetPoint("CENTER", castbar.Icon)

	local spellTarget = Core.CreateFS(castbar, Config.DB["Nameplates"]["NameTextSize"] + 3)
	spellTarget:ClearAllPoints()
	spellTarget:SetJustifyH("LEFT")
	spellTarget:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -2)
	castbar.spellTarget = spellTarget

	frame:RegisterEvent("UNIT_TARGET", UpdateNameplateSpellTarget)
end

function UF:CreateCastbar(frame)
	local mystyle = frame.mystyle
	if mystyle ~= "Nameplate" and (not Config.DB.Castbars.Enable or not Config.DB.Castbars["Show"..mystyle]) then return end

	local barName
	if mystyle ~= "Nameplate" and mystyle ~= "Arena" and mystyle ~= "Boss" then barName = "oUF_Castbar"..mystyle end
	local castbar = CreateFrame("StatusBar", barName, frame)
	castbar:SetStatusBarTexture(DB.StatusBarTexture2)
	castbar:SetStatusBarColor(.3, .7, 1)

	CreateSpark(castbar)
	if mystyle == "Boss" or mystyle == "Arena" then
		castbar:SetPoint("TOPLEFT", frame.Power, "BOTTOMLEFT", 0, -3)
		castbar:SetPoint("TOPRIGHT", frame.Power, "BOTTOMRIGHT", 0, -3)
		castbar:SetHeight(10)
		castbar:SetWidth(frame:GetWidth() - 22)
	elseif mystyle == "Nameplate" then
		castbar:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -5)
		castbar:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, -5)
		castbar:SetHeight(Config.DB.Nameplates.PlateHeight)
	else
		castbar:SetHeight(Config.DB.Castbars[mystyle.."Height"])
		castbar:SetWidth(Config.DB.Castbars[mystyle.."Width"])
		castbar:SetFrameLevel(10)
		CreateBarMover(castbar, L[mystyle.." Castbar"], mystyle.."Castbar", Config.UFs[mystyle.."Castbar"])
	end

	local timer = Core.CreateFS(castbar, 12, "", false, "RIGHT", -2, 0)
	local name = Core.CreateFS(castbar, 12, "", false, "LEFT", 2, 0)
	name:SetPoint("RIGHT", timer, "LEFT", -5, 0)
	name:SetJustifyH("LEFT")

	if mystyle == "Nameplate" then
		SetupNameplateSpecifics(frame, castbar, name, timer)
	else
		CreateIcon(castbar, mystyle)
		Core:CreateBorder(castbar, 1)
		if mystyle == "Player" then CreateSafeZone(castbar) end
	end

	timer.binding = C_DurationUtil.CreateDurationTextBinding()
	timer.binding:SetTextFormat("{} | {}", castTime)
	castbar.Time = timer
	castbar.Text = name
	castbar.PostCastStart = PostCastStart
	castbar.PostCastUpdate = PostCastUpdate
	castbar.PostCastStop = PostCastStop
	castbar.PostCastFail = PostCastFail
	castbar.PostCastInterrupted = PostCastInterrupted
	castbar.PostCastInterruptible = UpdateCastBarColor
	castbar:HookScript("OnHide", ClearCastPresentation)

	frame.Castbar = castbar
end

local addonName, ns = ...
local Core, Config, L, DB = unpack(ns)
local Loot = Core:GetModule("Loot")
-------------------------
-- Credit: ElvUI teksLoot
-------------------------
--Lua functions
local _G = _G
local pairs, unpack, next = pairs, unpack, next
local tinsert, format = tinsert, format
--WoW API / Variables
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip
local GetLootRollItemInfo = GetLootRollItemInfo
local GetLootRollItemLink = GetLootRollItemLink
local GetLootRollTimeLeft = GetLootRollTimeLeft
local IsModifiedClick = IsModifiedClick
local RollOnLoot = RollOnLoot

local GameTooltip_Hide = GameTooltip_Hide

local ITEM_QUALITY_COLORS = ITEM_QUALITY_COLORS
local GREED, NEED, PASS = GREED, NEED, PASS
local ROLL_DISENCHANT = ROLL_DISENCHANT

local roll = Enum.LootRollType
local state = Enum.EncounterLootDropRollState
local historyTypes = {
	[state.NeedMainSpec] = roll.Need,
	[state.NeedOffSpec] = roll.Need,
	[state.Greed] = roll.Greed,
	[state.Pass] = roll.Pass,
	[state.Transmog] = roll.Transmog,
}

Loot.RollBars = {}

local function NameGenerator(name)
    local index = 0
    return function()
        index = index + 1
        return name .. index
    end
end

local fontSize = 14
local parentFrame
local GenerateName = NameGenerator(addonName.."_LootRoll")

local RefreshItem, StatusUpdate

local function ClickRoll(button)
	local bar = button.parent
	local id = bar.rollID
	if bar.isTest or not id or button.pressedID ~= id then return end
	button.pressedID = nil
	local left = GetLootRollTimeLeft(id)
	if not left or left <= 0 or InputUtil.IsGamepadUIEnabled() then return end
	RefreshItem(bar)
	if button:IsEnabled() and button:IsVisible() then
		RollOnLoot(id, button.rolltype)
	end
end

local function SetTip(button)
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	GameTooltip:AddLine(button.tiptext)
	local rolls = button.parent.rolls
	if rolls then
		for _, info in ipairs(rolls) do
			if historyTypes[info.state] == button.rolltype then
				GameTooltip:AddLine(info.playerName, Core:ClassColor(info.playerClass))
			end
		end
	end
	GameTooltip:Show()
end

local function ItemButton_OnEnter(self)
	local id = self:GetParent().rollID
	if not id and not self.link then return end
	GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
	if id then
		GameTooltip:SetLootRollItem(id)
	else
		GameTooltip:SetHyperlink(self.link)
	end
	self:RegisterEvent("MODIFIER_STATE_CHANGED")
end

local function ItemButton_OnLeave(self)
	GameTooltip_Hide()
	self:UnregisterEvent("MODIFIER_STATE_CHANGED")
end

local function ItemButton_OnClick(self)
	if self.link and IsModifiedClick() then
		_G.HandleModifiedItemClick(self.link)
	end
end

local function ItemButton_OnEvent(self, _, key)
	if (key == "LSHIFT" or key == "RSHIFT") and self:IsMouseOver() and GameTooltip:GetOwner() == self then
		ItemButton_OnEnter(self)
	end
end

local iconCoords = {
	[0] = {-0.05, 1.05, -0.05, 1.05}, -- pass
	[1] = {0, 1, -0.05, 0.95}, -- need
	[2] = {0, 1, -0.025, 0.85}, -- greed
	[3] = {0, 1, -0.05, 0.95}, -- disenchant
}

local function RollTexCoords(button, icon, minX, maxX, minY, maxY)
	local offset = icon == button.pushedTex and 0.05 or 0
	icon:SetTexCoord(minX - offset, maxX, minY - offset, maxY)

	if icon == button.disabledTex then
		icon:SetDesaturated(true)
		icon:SetAlpha(0.25)
	end
end

local function RollButtonTextures(button, texture, rolltype, atlas)
	if atlas then
		button:SetNormalAtlas(texture.."-up")
		button:SetPushedAtlas(texture.."-down")
		button:SetHighlightAtlas(texture.."-highlight")
		button.highlightTex = button:GetHighlightTexture()
		return
	else
		button:SetNormalTexture(texture)
		button:SetPushedTexture(texture)
		button:SetDisabledTexture(texture)
		button:SetHighlightTexture(texture)
	end

	button.normalTex = button:GetNormalTexture()
	button.disabledTex = button:GetDisabledTexture()
	button.pushedTex = button:GetPushedTexture()
	button.highlightTex = button:GetHighlightTexture()

	local minX, maxX, minY, maxY = unpack(iconCoords[rolltype])
	RollTexCoords(button, button.normalTex, minX, maxX, minY, maxY)
	RollTexCoords(button, button.disabledTex, minX, maxX, minY, maxY)
	RollTexCoords(button, button.pushedTex, minX, maxX, minY, maxY)
	RollTexCoords(button, button.highlightTex, minX, maxX, minY, maxY)
end

local function RollMouseDown(button)
	button.pressedID = button.parent.rollID
	if button.highlightTex then
		button.highlightTex:SetAlpha(0)
	end
end

local function RollMouseUp(button)
	if button.highlightTex then
		button.highlightTex:SetAlpha(1)
	end
end

local function CreateRollButton(parent, texture, rolltype, tiptext, points, atlas)
	local button = CreateFrame("Button", nil, parent)
	button:SetPoint(unpack(points))
	button:SetWidth(Config.DB["Loot"]["Height"] - 4)
	button:SetHeight(Config.DB["Loot"]["Height"] - 4)
	button:SetScript("OnMouseDown", RollMouseDown)
	button:SetScript("OnMouseUp", RollMouseUp)
	button:SetScript("OnClick", ClickRoll)
	button:SetScript("OnEnter", SetTip)
	button:SetScript("OnLeave", GameTooltip_Hide)
	button:SetMotionScriptsWhileDisabled(true)
	button:SetHitRectInsets(3, 3, 3, 3)

	RollButtonTextures(button, atlas and texture or texture.."-Up", rolltype, atlas)

	button.parent = parent
	button.rolltype = rolltype
	button.label = tiptext
	button.tiptext = tiptext

	button.text = button:CreateFontString(nil, nil)
	button.text:SetFont(DB.Font[1], fontSize, DB.Font[3])
	button.text:SetPoint("CENTER", 0, rolltype == 2 and 1 or rolltype == 0 and -1.2 or 0)

	return button
end

function Loot:CreateRollBar(name)
	local bar = CreateFrame("Frame", name or GenerateName(), UIParent)
	bar:SetSize(Config.DB["Loot"]["Width"], Config.DB["Loot"]["Height"])
	bar:SetFrameStrata("MEDIUM")
	bar:SetFrameLevel(10)
	bar:Hide()

	local button = CreateFrame("Button", nil, bar)
	button:SetPoint("RIGHT", bar, "LEFT", - (Config.PixelMultiplexer*2), 0)
	button:SetSize(bar:GetHeight() - (Config.PixelMultiplexer*2), bar:GetHeight() - (Config.PixelMultiplexer*2))
	button:SetScript("OnEnter", ItemButton_OnEnter)
	button:SetScript("OnLeave", ItemButton_OnLeave)
	button:SetScript("OnClick", ItemButton_OnClick)
	button:SetScript("OnEvent", ItemButton_OnEvent)
	bar.button = button

	button.icon = button:CreateTexture(nil, "OVERLAY")
	button.icon:SetAllPoints()
	button.icon:SetTexCoord(unpack(DB.TexCoord))
	button.bg = Core.CreateShadowedBackdrop(button.icon)

	button.stack = button:CreateFontString(nil, "OVERLAY")
	button.stack:SetPoint("BOTTOMRIGHT", -1, 2)
	button.stack:SetFont(unpack(DB.Font))

	button.ilvl = button:CreateFontString(nil, "OVERLAY")
	button.ilvl:SetPoint("BOTTOMLEFT", 1, 1)
	button.ilvl:SetFont(DB.Font[1], fontSize - 2, DB.Font[3])

	local status = CreateFrame("StatusBar", nil, bar)
	status:SetPoint("TOPLEFT", Config.PixelMultiplexer, -(Config.DB["Loot"]["Style"] == 2 and bar:GetHeight() / 1.6 or Config.PixelMultiplexer))
	status:SetPoint("BOTTOMRIGHT", -Config.PixelMultiplexer, Config.PixelMultiplexer)
	status:SetScript("OnUpdate", StatusUpdate)
	status:SetFrameLevel(status:GetFrameLevel()-1)
    Core.ApplyStatusBarStyle(status, true)
	status:SetStatusBarColor(.8, .8, .8, .9)
	status.parent = bar
	bar.status = status

	bar.need = CreateRollButton(bar, [[Interface\Buttons\UI-GroupLoot-Dice]], roll.Need, NEED, {"LEFT", bar.button, "RIGHT", 6, 0})
	bar.greed = CreateRollButton(bar, [[Interface\Buttons\UI-GroupLoot-Coin]], roll.Greed, GREED, {"LEFT", bar.need, "RIGHT", 3, 0})
	bar.transmog = CreateRollButton(bar, "lootroll-toast-icon-transmog", roll.Transmog, TRANSMOGRIFICATION, {"LEFT", bar.need, "RIGHT", 3, 0}, true)
	bar.transmog:Hide()
	bar.disenchant = CreateRollButton(bar, [[Interface\Buttons\UI-GroupLoot-DE]], roll.Disenchant, ROLL_DISENCHANT, {"LEFT", bar.greed, "RIGHT", 3, 0})
	bar.pass = CreateRollButton(bar, [[Interface\Buttons\UI-GroupLoot-Pass]], roll.Pass, PASS, {"LEFT", bar.disenchant, "RIGHT", 3, 0})

	bar.options = {bar.need, bar.greed, bar.transmog, bar.disenchant, bar.pass}

	local bind = bar:CreateFontString()
	bind:SetPoint("LEFT", bar.pass, "RIGHT", 3, 0)
	bind:SetFont(DB.Font[1], fontSize, DB.Font[3])
	bar.fsbind = bind

	local loot = bar:CreateFontString(nil, "ARTWORK")
	loot:SetFont(DB.Font[1], fontSize, DB.Font[3])
	loot:SetPoint("LEFT", bind, "RIGHT", 0, 0)
	loot:SetPoint("RIGHT", bar, "RIGHT", -5, 0)
	loot:SetSize(200, 10)
	loot:SetJustifyH("LEFT")
	bar.fsloot = loot

	return bar
end

local function GetFrame()
	for _, bar in next, Loot.RollBars do
		if not bar.rollID then
			return bar
		end
	end

	local bar = Loot:CreateRollBar()
	if next(Loot.RollBars) then
		if Config.DB["Loot"]["Direction"] == 2 then
			bar:SetPoint("TOP", Loot.RollBars[#Loot.RollBars], "BOTTOM", 0, -4)
		else
			bar:SetPoint("BOTTOM", Loot.RollBars[#Loot.RollBars], "TOP", 0, 4)
		end
	else
		bar:SetPoint("TOP", parentFrame, "TOP")
	end

	tinsert(Loot.RollBars, bar)
	return bar
end

local function UpdateHistory()
	if not next(Loot.RollBars) then return end
	-- Encounter drops have no rollID. Only display unique, still-active matches.
	local byLink, matches = {}, {}
	for _, bar in ipairs(Loot.RollBars) do
		local link = bar.button.link
		if bar.rollID and link then
			if byLink[link] == nil then
				byLink[link] = bar
			else
				byLink[link] = false
			end
		end
	end
	if next(byLink) then
		local now = C_LootHistory.GetLootHistoryTime()
		for _, encounter in ipairs(C_LootHistory.GetAllEncounterInfos()) do
			if now < encounter.startTime + encounter.duration then
				local drops = C_LootHistory.GetSortedDropsForEncounter(encounter.encounterID)
				for _, drop in ipairs(drops or {}) do
					local bar = byLink[drop.itemHyperlink]
					if bar and not drop.winner and not drop.allPassed and now < drop.startTime + drop.duration then
						if matches[bar] == nil then
							matches[bar] = drop.rollInfos
						else
							matches[bar] = false
						end
					end
				end
			end
		end
	end

	for _, bar in ipairs(Loot.RollBars) do
		if bar.rollID then
			bar.rolls = matches[bar]
			for _, button in ipairs(bar.options) do
				local count = 0
				if bar.rolls then
					for _, info in ipairs(bar.rolls) do
						if historyTypes[info.state] == button.rolltype then
							count = count + 1
						end
					end
				end
				button.text:SetText(bar.rolls and button ~= bar.disenchant and count or "")
				if GameTooltip:GetOwner() == button then SetTip(button) end
			end
		end
	end
end

local function ResetBar(bar)
	bar:Hide()
	bar.rollID, bar.time, bar.rolls, bar.pending = nil, nil, nil, nil
	bar.status.elapsed = 0
	bar.status:SetValue(0)
	bar.status:SetStatusBarColor(.8, .8, .8, .9)
	bar.fsbind:SetText("")
	bar.fsloot:SetText(RETRIEVING_ITEM_INFO)
	local item = bar.button
	if GameTooltip:GetOwner() == item then GameTooltip_Hide() end
	item:UnregisterEvent("MODIFIER_STATE_CHANGED")
	item.link = nil
	item.icon:SetTexture(nil)
	item.stack:SetText("")
	item.ilvl:SetText("")
	item.bg:SetBackdropBorderColor(0, 0, 0)
	for _, button in ipairs(bar.options) do
		if GameTooltip:GetOwner() == button then GameTooltip_Hide() end
		button.pressedID = nil
		button.tiptext = button.label
		button.highlightTex:SetAlpha(1)
		button.text:SetText("")
		button:Disable()
	end
	bar.greed:Show()
	bar.transmog:Hide()
end

local function SetOption(button, allowed, reason, skill)
	button:SetEnabled(not not allowed)
	local tip = not allowed and reason and _G["LOOT_ROLL_INELIGIBLE_REASON"..reason]
	button.tiptext = tip and skill and format(tip, skill) or tip or button.label
end

RefreshItem = function(bar)
	local id = bar.rollID
	local texture, name, count, quality, bop, need, greed, disenchant, needReason, greedReason, deReason, skill, transmog = GetLootRollItemInfo(id)
	bar.pending = true
	local color = ITEM_QUALITY_COLORS[quality]
	if not name or not color then
		for _, option in ipairs(bar.options) do option:Disable() end
		return
	end

	local item = bar.button
	item.icon:SetTexture(texture)
	item.stack:SetText(count > 1 and count or "")
	item.ilvl:SetTextColor(color.r, color.g, color.b)
	if Config.DB["Loot"]["ItemQuality"] then
		item.bg:SetBackdropBorderColor(color.r, color.g, color.b)
	else
		item.bg:SetBackdropBorderColor(0, 0, 0)
	end

	SetOption(bar.need, need, needReason)
	SetOption(bar.greed, greed and not transmog, greedReason)
	SetOption(bar.transmog, transmog)
	bar.greed:SetShown(not transmog)
	bar.transmog:SetShown(not not transmog)
	SetOption(bar.disenchant, disenchant, deReason, skill)
	bar.pass:Enable()
	bar.fsbind:SetText(bop and "BoP" or "BoE")
	bar.fsbind:SetVertexColor(bop and 1 or .3, bop and .3 or 1, bop and .1 or .3)
	bar.fsloot:SetText(name)
	bar.status:SetStatusBarColor(color.r, color.g, color.b, .7)

	local link = GetLootRollItemLink(id)
	if link ~= item.link then
		item.link = link
		UpdateHistory()
	end
	local level
	if link then
		bar.pending = false
		if Config.DB["Loot"]["ItemLevel"] and quality > Enum.ItemQuality.Common then
			local itemName, _, _, itemLevel, _, _, _, _, _, _, _, classID = C_Item.GetItemInfo(link)
			bar.pending = not itemName or not classID or not itemLevel
			if classID == Enum.ItemClass.Weapon or classID == Enum.ItemClass.Armor then
				level = itemLevel
			end
		end
	end
	item.ilvl:SetText(level or "")
end

local function GetRollBarByID(rollID)
	for _, bar in ipairs(Loot.RollBars) do
		if bar.rollID == rollID then return bar end
	end
end

local function CancelRoll(event, rollID)
	for _, bar in ipairs(Loot.RollBars) do
		if bar.rollID and (event == "CANCEL_ALL_LOOT_ROLLS" or bar.rollID == rollID) then
			StaticPopup_Hide("CONFIRM_LOOT_ROLL", bar.rollID)
			ResetBar(bar)
		end
	end
	UpdateHistory()
end

local function StartRoll(rollID, rollTime)
	if InputUtil.IsGamepadUIEnabled() then return end
	local left = GetLootRollTimeLeft(rollID)
	if not left or left <= 0 then return end

	local bar = GetRollBarByID(rollID)
	if not bar then
		bar = GetFrame()
		ResetBar(bar)
		bar.rollID = rollID
	end
	bar.time = rollTime or left
	bar.status:SetMinMaxValues(0, bar.time)
	bar.status:SetValue(left)
	RefreshItem(bar)
	bar:Show()

	-- Release only this mouse roll through Blizzard's normal queue management.
	for _, frame in pairs(GroupLootContainer.rollFrames) do
		if frame.rollID == rollID then
			GroupLootContainer_RemoveFrame(GroupLootContainer, frame)
			break
		end
	end
end

StatusUpdate = function(status, elapsed)
	local bar = status.parent
	if not bar.rollID then return end
	status.elapsed = status.elapsed + elapsed
	if status.elapsed < 0.1 then return end
	status.elapsed = 0
	local left = GetLootRollTimeLeft(bar.rollID)
	if not left or left <= 0 then
		CancelRoll(nil, bar.rollID)
	else
		status:SetValue(left)
		if bar.pending then RefreshItem(bar) end
	end
end

function Loot:InitializeRolls()
	if parentFrame then return end

	parentFrame = CreateFrame("Frame", nil, UIParent)
	parentFrame:SetSize(Config.DB["Loot"]["Width"], Config.DB["Loot"]["Height"])
	Core.Mover(parentFrame, L["teksLoot LootRoll"], "teksLoot", {"TOP", UIParent, 0, -200})
	fontSize = Config.DB["Loot"]["Height"] / 2

	Core:RegisterEvent("LOOT_HISTORY_UPDATE_DROP", UpdateHistory)
	Core:RegisterEvent("LOOT_HISTORY_UPDATE_ENCOUNTER", UpdateHistory)
	Core:RegisterEvent("LOOT_HISTORY_CLEAR_HISTORY", UpdateHistory)
	Core:RegisterEvent("CANCEL_LOOT_ROLL", CancelRoll)
	Core:RegisterEvent("CANCEL_ALL_LOOT_ROLLS", CancelRoll)
	Core:RegisterEvent("MAIN_SPEC_NEED_ROLL", CancelRoll)

	-- Forever routes START_LOOT_ROLL and mouse-mode restores through AddRoll.
	hooksecurefunc("GroupLootContainer_AddRoll", StartRoll)
	hooksecurefunc("GroupLootContainer_InitGamepad", function()
		CancelRoll("CANCEL_ALL_LOOT_ROLLS")
	end)
	for _, id in ipairs(GetActiveLootRollIDs()) do
		StartRoll(id, C_Loot.GetLootRollDuration(id))
	end
end

local testFrame
local previewItemID = 17103

local function SetPreviewItem(bar, name, link, color, level, icon)
	local button = bar.button
	button.link, button.itemLevel, button.color = link, level, color
	button.icon:SetTexture(icon)
	button.ilvl:SetText(Config.DB["Loot"]["ItemLevel"] and level or "")
	button.ilvl:SetTextColor(color.r, color.g, color.b)
	if Config.DB["Loot"]["ItemQuality"] then
		button.bg:SetBackdropBorderColor(color.r, color.g, color.b)
	else
		button.bg:SetBackdropBorderColor(0, 0, 0)
	end
	bar.fsloot:SetText(name)
	bar.status:SetStatusBarColor(color.r, color.g, color.b, .7)
end

local function StopPreviewLoad(bar)
	bar:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
	bar:UnregisterEvent("GET_ITEM_INFO_RECEIVED")
end

local function LoadPreviewItem(bar)
	if bar.button.link or not C_Item.DoesItemExistByID(previewItemID) then return end
	bar:RegisterEvent("ITEM_DATA_LOAD_RESULT")
	C_Item.RequestLoadItemDataByID(previewItemID)
end

local function PreviewItemResult(bar, event, itemID, success)
	if itemID ~= previewItemID or not bar.isTest or not bar:IsShown() then return end
	bar:UnregisterEvent(event)
	if not success then return end

	-- A load notification can precede the full item record.
	if event == "ITEM_DATA_LOAD_RESULT" then
		bar:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	end
	local name, link, quality, level, _, _, _, _, _, icon = C_Item.GetItemInfo(itemID)
	local color = ITEM_QUALITY_COLORS[quality]
	if name and link and color and level and icon then
		StopPreviewLoad(bar)
		SetPreviewItem(bar, name, link, color, level, icon)
	end
end

local function OnClick_Hide(self)
	self:GetParent():Hide()
end

function Loot:LootRollTest()
	if not parentFrame then return end

	if testFrame then
		if testFrame:IsShown() then
			testFrame:Hide()
		else
			testFrame:Show()
		end
		return
	end

	testFrame = Loot:CreateRollBar("LauringUI_LootRoll")
	testFrame.isTest = true
	testFrame:SetPoint("TOP", parentFrame, "TOP")
	for _, option in ipairs(testFrame.options) do
		option:SetScript("OnClick", OnClick_Hide)
	end

	-- Keep the original Classic preview usable even when Forever lacks the item data.
	SetPreviewItem(testFrame, "Azuresong Mageblade", nil, ITEM_QUALITY_COLORS[Enum.ItemQuality.Epic], 71, [[Interface\Icons\INV_Sword_39]])
	testFrame.fsbind:SetText("BoP")
	testFrame.fsbind:SetVertexColor(1, .3, .1)
	testFrame.status:SetMinMaxValues(0, 100)
	testFrame.status:SetValue(80)
	testFrame:SetScript("OnEvent", PreviewItemResult)
	testFrame:SetScript("OnShow", LoadPreviewItem)
	testFrame:SetScript("OnHide", StopPreviewLoad)
	testFrame:Show()
end

function Loot:UpdateLootRollTest()
	if not parentFrame then return end

	if not testFrame then
		Loot:LootRollTest()
	end

	local width, height = Config.DB["Loot"]["Width"], Config.DB["Loot"]["Height"]
	testFrame:Show()
	testFrame:SetSize(width, height)
	testFrame.button:SetSize(height - (Config.PixelMultiplexer*2), height - (Config.PixelMultiplexer*2))
	testFrame.fsbind:SetFont(DB.Font[1], height / 2, DB.Font[3])
	testFrame.fsloot:SetFont(DB.Font[1], height / 2, DB.Font[3])
	for _, option in ipairs(testFrame.options) do
		option:SetSize(height-4, height-4)
	end
	testFrame.status:SetPoint("TOPLEFT", Config.PixelMultiplexer, -(Config.DB["Loot"]["Style"] == 2 and testFrame:GetHeight() / 1.6 or Config.PixelMultiplexer))

	local itemLevel, color = testFrame.button.itemLevel, testFrame.button.color
	testFrame.button.ilvl:SetText(Config.DB["Loot"]["ItemLevel"] and itemLevel or "")
	testFrame.button.ilvl:SetFont(DB.Font[1], height / 2 - 2, DB.Font[3])

	if Config.DB["Loot"]["ItemQuality"] and color then
		testFrame.button.bg:SetBackdropBorderColor(color.r, color.g, color.b)
	else
		testFrame.button.bg:SetBackdropBorderColor(0, 0, 0)
	end
end

SlashCmdList["LAURINGUI_TEKS"] = function()
	Loot:LootRollTest()
end
SLASH_LAURINGUI_TEKS1 = "/teks"

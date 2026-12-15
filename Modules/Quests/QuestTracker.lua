local _, ns = ...
local Core, Config, _, DB = unpack(ns)

local Quests = Core:RegisterModule("Quests")
local initialized, loadRequested
local hookedBlocks = {}

local function styleQuestText(text)
	local _, size = ObjectiveTrackerLineFont:GetFont()
	local face, currentSize, flags = text:GetFont()
	if face ~= DB.Font[1] or currentSize ~= size or flags ~= DB.Font[3] then
		Core.SetFontSize(text, size)
	end
end

local function styleLine(line)
	styleQuestText(line.Text)
end

local function onGetLine(block, key)
	-- GetLine runs before Blizzard measures the text and positions the next objective.
	if block.parentModule == QuestObjectiveTracker then styleLine(block:GetExistingLine(key)) end
end

local function styleBlock(block)
	if block.template ~= QuestObjectiveTracker.blockTemplate then return end
	styleQuestText(block.HeaderText)
	if not hookedBlocks[block] then
		hooksecurefunc(block, "GetLine", onGetLine)
		hookedBlocks[block] = true
	end
end

local function styleItemButton(_, block)
	if block.ItemButton then
		block.ItemButton.icon:SetTexCoord(unpack(DB.TexCoord))
	end
end

local function styleExistingBlock(block)
	styleBlock(block)
	if hookedBlocks[block] then
		block:ForEachUsedLine(styleLine)
		styleItemButton(nil, block)
	end
end

local function updateQuestCount(quests)
	local _, count = C_QuestLog.GetNumQuestLogEntries()
	quests.Header.Text:SetFormattedText("%s %d/%d", QUESTS_LABEL, count, Constants.QuestLogConsts.MAXIMUM_NUM_QUESTS_LOG_CAN_ACCEPT)
end

local function createMover()
	local frame = CreateFrame("Frame", "LauringUIQuestMover", UIParent)
	frame:SetSize(240, 50)
	local mover = Core.Mover(frame, TRACKER_HEADER_QUESTS.." - "..HUD_EDIT_MODE_TITLE, "QuestTracker",
		{"TOPRIGHT", Minimap, "BOTTOMRIGHT", -170, -155})

	-- Preview the handle position in the active Edit Mode layout. Blizzard owns
	-- the resulting anchor and the user can save or discard the layout change.
	local function previewPosition()
		if InCombatLockdown() or not mover:IsShown() or not EditModeManagerFrame:CanEnterEditMode() then return end
		local left, top = mover:GetLeft(), mover:GetTop()
		if not left or not top then return end
		local scale = mover:GetEffectiveScale() / UIParent:GetEffectiveScale()
		local x, y = left * scale + 5, top * scale - UIParent:GetHeight() - 5
		ShowUIPanel(EditModeManagerFrame)
		if not EditModeManagerFrame:IsShown() or EditModeManagerFrame:IsEditModeLocked() then return end

		local tracker = ObjectiveTrackerFrame
		EditModeManagerFrame:SelectSystem(tracker)
		if not tracker:CanBeMoved() then return end
		Core:GetModule("Mover"):LockElements()
		if tracker:IsInDefaultPosition() then tracker:BreakFromFrameManager() end
		tracker:ClearAllPoints()
		tracker:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / tracker:GetScale(), y / tracker:GetScale())
		tracker:OnSystemPositionChange()
		tracker:UpdateHeight()
	end

	local dragging
	mover:HookScript("OnDragStart", function() dragging = true end)
	mover:HookScript("OnDragStop", function()
		dragging = false
		previewPosition()
	end)
	mover:HookScript("OnMouseUp", function(_, button)
		if button == "LeftButton" and not dragging then previewPosition() end
	end)
end

local function initialize()
	if initialized or not Config.DB["Quests"]["Tracker"] then return end
	if InCombatLockdown() then
		Core:RegisterEvent("PLAYER_REGEN_ENABLED", initialize)
		return
	end
	Core:UnregisterEvent("PLAYER_REGEN_ENABLED", initialize)
	initialized = true

	local quests = QuestObjectiveTracker
	quests.lineSpacing = 5
	Core.SetFontSize(quests.Header.Text, 16)
	local separator = quests.Header.Background
	separator:SetTexture("Interface\\LFGFrame\\UI-LFG-SEPARATOR")
	separator:SetTexCoord(0, .66, 0, .31)
	separator:SetVertexColor(DB.r, DB.g, DB.b, .8)
	separator:SetSize(250, 30)

	hooksecurefunc(quests, "GetBlock", function(module, id, template)
		styleBlock(module:GetExistingBlock(id, template))
	end)
	hooksecurefunc(quests, "LayoutBlock", styleItemButton)
	hooksecurefunc(quests, "EndLayout", updateQuestCount)
	quests:EnumerateActiveBlocks(styleExistingBlock)
	updateQuestCount(quests)
	quests:MarkDirty()

	createMover()
end

function Quests:OnLogin()
	if loadRequested or not Config.DB["Quests"]["Tracker"] then return end
	loadRequested = true
	EventUtil.ContinueOnAddOnLoaded("Blizzard_ObjectiveTracker", initialize)
end

local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local UF = Core:GetModule("UnitFrames")

local function ApplyTimerTexture(bar)
	bar.StatusBar:SetStatusBarTexture(DB.StatusBarTexture)
end

local function ReskinTimerBar(bar)
	bar:SetSize(280, 15)
	Core.RemoveBlizzTextures(bar, true)
	bar.StatusBar:ClearAllPoints()
	bar.StatusBar:SetAllPoints(bar)
	bar.Text:ClearAllPoints()
	bar.Text:SetAllPoints(bar)

	Core:CreateBorder(bar, 1)
	Core:CreateShadow(bar, 5)

	-- Blizzard replaces the fill atlas whenever a timer starts or reuses a slot.
	ApplyTimerTexture(bar)
	hooksecurefunc(bar, "Setup", ApplyTimerTexture)
end

local styled = {}
function UF:ReskinMirrorBars()
	local container = MirrorTimerContainer
	container.spacing = 5
	for _, bar in ipairs(container.mirrorTimers) do
		if not styled[bar] then
			ReskinTimerBar(bar)
			styled[bar] = true
		end
	end
	container:Layout()
end

EventUtil.ContinueOnAddOnLoaded("Blizzard_MirrorTimer", UF.ReskinMirrorBars)

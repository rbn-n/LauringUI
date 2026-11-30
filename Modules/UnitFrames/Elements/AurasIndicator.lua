local _, ns = ...
local Core, Config = unpack(ns)
local UF = Core:GetModule("UnitFrames")

UF.DebuffList = {}
local priorities = {}

local function SelectInstance()
	local name = IsInInstance() and GetInstanceInfo()
	local spells = UF.DebuffList[name] or UF.DebuffList[0]
	wipe(priorities)
	for id, priority in pairs(spells or {}) do
		if not priorities[priority] then priorities[priority] = {} end
		priorities[priority][id] = true
	end
	UF:RefreshRaidIndicators()
end

function UF:UpdateRaidDebuffs()
	wipe(UF.DebuffList)
	local overrides = LauringUIAccountDB.RaidDebuffs
	for name, defaults in pairs(Config.RaidDebuffs) do
		local spells = {}
		for id, priority in pairs(defaults) do
			if not overrides[name] or overrides[name][id] == nil then spells[id] = priority end
		end
		UF.DebuffList[name] = spells
	end
	for name, entries in pairs(overrides) do
		for id, priority in pairs(entries) do
			if priority > 0 then
				if not UF.DebuffList[name] then UF.DebuffList[name] = {} end
				UF.DebuffList[name][id] = priority
			end
		end
	end
	SelectInstance()
end

function UF:ConfigureEncounterRow(row)
	local db = Config.DB.UFs
	UF:SizeRaidAuraRow(row, db.CustomInstanceAuraSize, 2, 1, 4, db.CustomInstanceAuraClickThrough)
	for priority = 6, 1, -1 do
		local ids = priorities[priority]
		UF:SetRaidAuraGroup(row, 7 - priority, "HARMFUL", {includeSpellIDs = ids},
			db.ShowCustomInstanceAuras and ids and 2 or 0, 4, priority == 6)
	end
end

function UF:UpdateRaidInfo()
	UF:UpdateRaidDebuffs()
	Core:RegisterEvent("PLAYER_ENTERING_WORLD", SelectInstance)
end

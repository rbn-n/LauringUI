local _, ns = ...
local Core, Config = unpack(ns)
local UF = Core:GetModule("UnitFrames")

UF.RaidDebuffsBlack = {}
function UF:UpdateRaidDebuffsBlack()
	local excluded = UF.RaidDebuffsBlack
	wipe(excluded)
	local overrides = LauringUIAccountDB.RaidDebuffsBlack
	for id in pairs(Config.RaidDebuffsBlack) do
		if overrides[id] == nil then excluded[id] = true end
	end
	for id, enabled in pairs(overrides) do
		if enabled then excluded[id] = true end
	end
	UF:RefreshRaidIndicators()
end

function UF:ConfigureRaidDebuffRow(row)
	local db = Config.DB.UFs
	UF:SizeRaidAuraRow(row, db.BlizzardDebuffSize, 3, 2, 2, db.BlizzardDebuffClickThrough)
	-- ProcessAura already rejects hidden candidates. Both Debuff and Dispel can be visible.
	UF:SetRaidAuraGroup(row, 1, "HARMFUL", {excludeSpellIDs = UF.RaidDebuffsBlack},
		db.ShowBlizzardDebuff and 4 or 0, 2)
end

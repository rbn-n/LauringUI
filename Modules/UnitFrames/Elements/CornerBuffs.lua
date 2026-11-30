local _, ns = ...
local Core, Config, _, DB = unpack(ns)
local UF = Core:GetModule("UnitFrames")

UF.CornerSpells = {}
local lists = {}

function UF:UpdateCornerSpells()
	local spells = UF.CornerSpells
	wipe(spells)
	for _, entries in pairs(Config.CornerBuffs) do
		for id, value in pairs(entries) do
			if value[2] then spells[id] = value end
		end
	end
	for id, value in pairs(Config.CornerBuffs[DB.MyClass] or {}) do spells[id] = value end
	for id, value in pairs(LauringUIAccountDB.CornerSpells[DB.MyClass] or {}) do
		spells[id] = next(value) and value or nil
	end
	wipe(lists)
	for id, value in pairs(spells) do
		if not Config.CornerBlackList[id] then
			local anchor = value[1]
			if not lists[anchor] then lists[anchor] = {{}, {}} end
			lists[anchor][value[2] and 1 or 2][id] = true
		end
	end
	UF:RefreshRaidIndicators()
end

function UF:ConfigureCornerRows(rows)
	local db = Config.DB.UFs
	for anchor, row in pairs(rows) do
		UF:SizeRaidAuraRow(row, db.CornerBuffsSize, 3, 1, 2, true)
		local listsAtAnchor = lists[anchor]
		for index = 1, 4 do
			local owned = index % 2 == 0
			local ids = listsAtAnchor and listsAtAnchor[owned and 2 or 1]
			local rules = {includeSpellIDs = ids}
			if owned then rules.isFromPlayerOrPlayerPet = true end
			UF:SetRaidAuraGroup(row, index, index <= 2 and "HARMFUL" or "HELPFUL", rules,
				db.ShowCornerBuffs and ids and next(ids) and 3 or 0, 2)
		end
	end
end

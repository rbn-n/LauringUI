local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local QoL = Core:GetModule("QoL")
local GetLootMethod = C_PartyInfo.GetLootMethod

local lootDelay = 0
function QoL:LootFaster(autoLoot)
	if not Config.DB.QoL.LootFaster or not autoLoot or GetLootMethod() == Enum.LootMethod.Masterlooter then return end

	if GetTime() - lootDelay >= .3 then
		lootDelay = GetTime()
		if GetCVarBool("autoLootDefault") ~= IsModifiedClick("AUTOLOOTTOGGLE") then
			for i = GetNumLootItems(), 1, -1 do
				local _, _, _, _, _, locked = GetLootSlotInfo(i)
				if locked == false then LootSlot(i) end
			end
			lootDelay = GetTime()
		end
	end
end

function QoL:UpdateLootFaster()
	if Config.DB["QoL"]["LootFaster"] then
		Core:RegisterEvent("LOOT_READY", QoL.LootFaster)
	else
		Core:UnregisterEvent("LOOT_READY", QoL.LootFaster)
	end
end

QoL:RegisterQoL("LootFaster", QoL.UpdateLootFaster)

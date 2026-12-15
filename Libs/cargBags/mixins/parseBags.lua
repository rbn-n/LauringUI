--[[
LICENSE
	cargBags: An inventory framework addon for World of Warcraft

	Copyright (C) 2010  Constantin "Cargor" Schomburg <xconstruct@gmail.com>

	cargBags is free software; you can redistribute it and/or
	modify it under the terms of the GNU General Public License
	as published by the Free Software Foundation; either version 2
	of the License, or (at your option) any later version.

	cargBags is distributed in the hope that it will be useful,
	but WITHOUT ANY WARRANTY; without even the implied warranty of
	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
	GNU General Public License for more details.

	You should have received a copy of the GNU General Public License
	along with cargBags; if not, write to the Free Software
	Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.

DESCRIPTION
	Provides multiple easy ways to specify a range of bags to use within different contexts

	:ParseBags(bags) accepts the following:
		- a bag string, e.g. "backpack+bags"
		- an indexed table of bagIDs, e.g. { 0, 1, 2, 3, 4 }
		- a string defining a range, e.g. "0-4"
		- a single number, e.g. 0
	and returns an indexed table of all bagIDs
]]
local _, ns = ...
local cargBags = ns.cargBags

local id = Enum.BagIndex
local bank = Enum.BankType.Character
local carried, equipped, tabs = {id.Backpack}, {}, {}
local storage = {Bag = carried, Bank = tabs}
cargBags.Storage = storage

for bag = id.Bag_1, id.Bag_4 do
	equipped[#equipped + 1] = bag
	carried[#carried + 1] = bag
end

function storage.IsCarried(bag)
	return bag >= id.Backpack and bag <= id.Bag_4
end

local purchased = {}
function storage.RefreshBank(open)
	wipe(tabs)
	wipe(purchased)
	if open and C_Bank.CanViewBank(bank) then
		for _, tab in ipairs(C_Bank.FetchPurchasedBankTabData(bank) or {}) do
			if tab.ID >= id.CharacterBankTab_1 and tab.ID <= id.CharacterBankTab_9 then
				tabs[#tabs + 1] = tab.ID
				purchased[tab.ID] = tab
			end
		end
	end
end

function storage.BankTab(bag)
	return purchased[bag]
end

function storage.CanMove(bag)
	return storage.IsCarried(bag) or purchased[bag] and C_Bank.CanUseBank(bank)
end

function storage.Accepts(bag, itemID)
	if not storage.CanMove(bag) then return false end
	local _, family = C_Container.GetContainerNumFreeSlots(bag)
	if family == 0 then return true end
	local mask = C_Item.GetItemFamily(itemID)
	return family and mask and bit.band(family, mask) ~= 0
end

local bagStrings = {
	backpack = {id.Backpack}, bags = equipped, ["backpack+bags"] = carried,
	bank = tabs, ["bankframe+bank"] = tabs, keyring = {id.Keyring},
}
cargBags.BagStrings = bagStrings

--[[!
	Parses a range of bags and outputs a table of indexed bagIDs
	@param bags <BagType>
	@return bags <table>
]]
function cargBags:ParseBags(bags)
	if not bags then return end
	if(type(bags) == "table") then return bags end
	if type(bags) == "number" then return {bags} end
	if(bagStrings[bags]) then return bagStrings[bags] end
	local min, max = bags:match("(%d+)-(%d+)")
	if(min) then
		local t = {}
		for i=min, max do
			t[#t+1] = i
		end
		bagStrings[bags] = t
		return t
	elseif(tonumber(bags)) then
		local t = {tonumber(bags)}
		bagStrings[bags] = t
		return t
	end
end
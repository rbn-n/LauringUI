local _, ns = ...
local Core, Config, L, DB = unpack(ns)

local CUSTOM_CLASS_COLORS = CUSTOM_CLASS_COLORS

-- Deprecated
do
	local function EasyMenu_Initialize( frame, level, menuList )
		for index = 1, #menuList do
			local value = menuList[index]
			if (value.text) then
				value.index = index
				UIDropDownMenu_AddButton( value, level )
			end
		end
	end

	function EasyMenu(menuList, menuFrame, anchor, x, y, displayMode, autoHideDelay )
		if ( displayMode == "MENU" ) then
			menuFrame.displayMode = displayMode
		end
		UIDropDownMenu_Initialize(menuFrame, EasyMenu_Initialize, displayMode, nil, menuList)
		ToggleDropDownMenu(1, nil, menuFrame, anchor, x, y, menuList, nil, autoHideDelay)
	end
end

DB.ScreenWidth, DB.ScreenHeight = GetPhysicalScreenSize()

local Media = "Interface\\AddOns\\LauringUI\\Media\\"
DB.Font = {STANDARD_TEXT_FONT, 15, "OUTLINE"}
DB.StatusBarTexture = Media.."Textures\\Dimglass"
DB.StatusBarTexture2 = Media.."Textures\\Melli"
DB.GlowTexture = Media.."Textures\\glowTex2"
DB.BackgroundTexture = "Interface\\ChatFrame\\ChatFrameBackground"
DB.RecycleBinTexture = "Interface\\HelpFrame\\ReportLagIcon-Loot"
DB.EyeTexture = "Interface\\Minimap\\Raid_Icon"
DB.SparkTexture = "Interface\\CastingBar\\UI-CastingBar-Spark"
DB.DebuffIconBorder = Media.."Textures\\iconborder"
DB.GearTexture = "Interface\\WorldMap\\Gear_64"
DB.ArrowUpTexture = Media.."Textures\\arrow"
DB.ArrowTexture = Media.."Textures\\TargetArrow"
DB.StarTexture = Media.."Textures\\star"
DB.TankTexture = Media.."Textures\\Tank"
DB.HealTexture = Media.."Textures\\Healer"
DB.DpsTexture = Media.."Textures\\DPS"
DB.CloseTexture = Media.."Textures\\close"
DB.SortTexture = Media.."Textures\\SortIcon"
DB.CopyTexture = "Interface\\Buttons\\UI-GuildButton-PublicNote-Up"
DB.MailTexture = "Interface\\Minimap\\Tracking\\Mailbox"
DB.QuestTexture = "adventureguide-microbutton-alert"
DB.ObjectTexture = "Warfronts-BaseMapIcons-Horde-Barracks-Minimap"

DB.LeftButton = " |TInterface\\TUTORIALFRAME\\UI-TUTORIAL-FRAME:13:11:0:-1:512:512:12:66:230:307|t "
DB.RightButton = " |TInterface\\TUTORIALFRAME\\UI-TUTORIAL-FRAME:13:11:0:-1:512:512:12:66:333:411|t "
DB.ScrollButton = " |TInterface\\TUTORIALFRAME\\UI-TUTORIAL-FRAME:13:11:0:-1:512:512:12:66:127:204|t "

DB.MyName = UnitName("player")
DB.MyRealm = GetRealmName()
DB.MyFullName = DB.MyName.."-"..DB.MyRealm
DB.MyName = UnitName("player")
DB.MyRealm = GetRealmName()
local _, playerClass, classID = UnitClass("player")
DB.MyClass = playerClass
DB.ClassList = {}
for k, v in pairs(LOCALIZED_CLASS_NAMES_MALE) do
	DB.ClassList[v] = k
end

DB.ClassColors = {}
local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
for class, value in pairs(colors) do
	DB.ClassColors[class] = {}
	DB.ClassColors[class].r = value.r
	DB.ClassColors[class].g = value.g
	DB.ClassColors[class].b = value.b
	DB.ClassColors[class].colorStr = value.colorStr
end
DB.r, DB.g, DB.b = DB.ClassColors[DB.MyClass].r, DB.ClassColors[DB.MyClass].g, DB.ClassColors[DB.MyClass].b
local function Round(x)
	return math.floor(x + 0.5)
end
DB.MyColor = string.format("|cff%02x%02x%02x", Round(DB.r * 255), Round(DB.g * 255), Round(DB.b * 255))
DB.InfoColor = "|cff99ccff" --.6,.8,1
DB.GreyColor = "|cff7b8489"
DB.QualityColors = {}
local qualityColors = BAG_ITEM_QUALITY_COLORS
for index, value in pairs(qualityColors) do
	DB.QualityColors[index] = {r = value.r, g = value.g, b = value.b}
end
DB.QualityColors[-1] = {r = 0, g = 0, b = 0}
DB.QualityColors[Enum.ItemQuality.Poor] = {r = .61, g = .61, b = .61}
DB.QualityColors[Enum.ItemQuality.Common] = {r = 0, g = 0, b = 0}

DB.DebuffHighlightColors = {
	Magic = {r = 0.2, g = 0.6, b = 1, a = 0.45},
	Curse = {r = 0.6, g = 0, b = 1, a = 0.45},
	Disease = {r = 0.6, g = 0.4, b = 0, a = 0.45},
	Poison = {r = 0, g = 0.6, b = 0, a = 0.45}
}

DB.TexCoord = {.08, .92, .08, .92}

DB.AFKTex = "|T"..FRIENDS_TEXTURE_AFK..":14:14:0:0:16:16:1:15:1:15|t"
DB.DNDTex = "|T"..FRIENDS_TEXTURE_DND..":14:14:0:0:16:16:1:15:1:15|t"

ns.DB = DB

-- Deprecated
LE_ITEM_CLASS_CONSUMABLE = LE_ITEM_CLASS_CONSUMABLE or Enum.ItemClass.Consumable
LE_ITEM_CLASS_CONTAINER = LE_ITEM_CLASS_CONTAINER or Enum.ItemClass.Container
LE_ITEM_CLASS_WEAPON = LE_ITEM_CLASS_WEAPON or Enum.ItemClass.Weapon
LE_ITEM_CLASS_GEM = LE_ITEM_CLASS_GEM or Enum.ItemClass.Gem
LE_ITEM_CLASS_ARMOR = LE_ITEM_CLASS_ARMOR or Enum.ItemClass.Armor
LE_ITEM_CLASS_REAGENT = LE_ITEM_CLASS_REAGENT or Enum.ItemClass.Reagent
LE_ITEM_CLASS_PROJECTILE = LE_ITEM_CLASS_PROJECTILE or Enum.ItemClass.Projectile
LE_ITEM_CLASS_TRADEGOODS = LE_ITEM_CLASS_TRADEGOODS or Enum.ItemClass.Tradegoods
LE_ITEM_CLASS_ITEM_ENHANCEMENT = LE_ITEM_CLASS_ITEM_ENHANCEMENT or Enum.ItemClass.ItemEnhancement
LE_ITEM_CLASS_RECIPE = LE_ITEM_CLASS_RECIPE or Enum.ItemClass.Recipe
LE_ITEM_CLASS_QUIVER = LE_ITEM_CLASS_QUIVER or Enum.ItemClass.Quiver
LE_ITEM_CLASS_QUESTITEM = LE_ITEM_CLASS_QUESTITEM or Enum.ItemClass.Questitem
LE_ITEM_CLASS_KEY = LE_ITEM_CLASS_KEY or Enum.ItemClass.Key
LE_ITEM_CLASS_MISCELLANEOUS = LE_ITEM_CLASS_MISCELLANEOUS or Enum.ItemClass.Miscellaneous
LE_ITEM_CLASS_GLYPH = LE_ITEM_CLASS_GLYPH or Enum.ItemClass.Glyph
LE_ITEM_CLASS_BATTLEPET = LE_ITEM_CLASS_BATTLEPET or Enum.ItemClass.Battlepet
LE_ITEM_CLASS_WOW_TOKEN = LE_ITEM_CLASS_WOW_TOKEN or Enum.ItemClass.WoWToken

local GetActiveTalentGroup = C_SpecializationInfo.GetActiveSpecGroup

function Core:GetTalentDistribution(points, names, icons)
	local group = GetActiveTalentGroup()
	local count = C_SpecializationInfo.GetNumSpecializationsForClassID(classID)
	local highest = 0
	local mainName, mainRole
	for index = 1, count do
		local _, name, _, icon, role, _, spent = C_SpecializationInfo.GetSpecializationInfo(index, false, false, nil, nil, group)
		if points then points[index] = spent end
		if names then names[index], icons[index] = name, icon end
		-- Keep the first tree in native order on a tie.
		if spent > highest then
			highest, mainName, mainRole = spent, name, role
		end
	end
	return count, mainName, mainRole
end

-- Forever 71139: Primal Bite (spell 407995) is the Bear-only Feral capstone.
local PRIMAL_BITE_NODE = 104956

local function IsTankBuild()
	if playerClass == "DRUID" then
		local configID = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(GetActiveTalentGroup())
		local node = configID and C_Traits.GetNodeInfo(configID, PRIMAL_BITE_NODE)
		return node ~= nil and node.activeRank > 0
	end

	if playerClass ~= "WARRIOR" and playerClass ~= "PALADIN" then return false end

	local _, name, role = Core:GetTalentDistribution()
	return role == "TANK" or name == "Protection" or (name ~= nil and name == L["Protection"])
end

local function IsAssignedTankRole()
	return scrubsecretvalues(UnitGroupRolesAssigned("player")) == "TANK"
end

local function UpdateTankState()
	-- Config override
	if Config.DB["Nameplates"] and Config.DB["Nameplates"].TankRole then
		DB.IsTank = true
		return
	end

	-- Assigned role
	if IsAssignedTankRole() then
		DB.IsTank = true
		return
	end

	-- Talent-based tank detection
	if IsTankBuild() then
		DB.IsTank = true
		return
	end

	DB.IsTank = false
end

Core:RegisterEvent("PLAYER_LOGIN", UpdateTankState)
Core:RegisterEvent("PLAYER_TALENT_UPDATE", UpdateTankState)
Core:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED", UpdateTankState) -- dual spec swap
Core:RegisterEvent("GROUP_ROSTER_UPDATE", UpdateTankState)
Core:RegisterEvent("PLAYER_ROLES_ASSIGNED", UpdateTankState)

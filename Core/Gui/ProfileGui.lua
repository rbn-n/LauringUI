local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local G = Core:GetModule("GUI")

local spellBooleanValues = {
	["RaidDebuffsBlack"] = true,
	["NameplateWhite"] = true,
	["NameplateBlack"] = true,
}

local booleanTable = {
	["CustomUnits"] = true,
	["DotSpells"] = true,
}

function G:CreateProfileIcon(bar, index, texture, title, description)
	local button = CreateFrame("Button", nil, bar)
	button:SetSize(32, 32)
	button:SetPoint("RIGHT", -5 - (index-1)*37, 0)
	Core.CreateIcon(button, texture, true)
	button.title = title
	Core.AddTooltip(button, "ANCHOR_RIGHT", description, "info")

	return button
end
function G:Reset_OnClick()
	StaticPopup_Show("LAURINGUI_RESET_PROFILE")
end

function G:Apply_OnClick()
	G.CurrentProfile = self:GetParent().index
	StaticPopup_Show("LAURINGUI_APPLY_PROFILE")
end

function G:Download_OnClick()
	G.CurrentProfile = self:GetParent().index
	StaticPopup_Show("LAURINGUI_DOWNLOAD_PROFILE")
end

function G:Upload_OnClick()
	G.CurrentProfile = self:GetParent().index
	StaticPopup_Show("LAURINGUI_UPLOAD_PROFILE")
end

function G:GetClassFromGoldInfo(name, realm)
	local class = "NONE"
	if LauringUIAccountDB["TotalGold"][realm] and LauringUIAccountDB["TotalGold"][realm][name] then
		class = LauringUIAccountDB["TotalGold"][realm][name][2]
	end
	return class
end

function G:FindProfleUser(icon)
	icon.list = {}
	for fullName, index in pairs(LauringUIAccountDB["ProfileIndex"]) do
		if index == icon.index then
			local name, realm = strsplit("-", fullName)
			if not icon.list[realm] then icon.list[realm] = {} end
			icon.list[realm][Ambiguate(fullName, "none")] = G:GetClassFromGoldInfo(name, realm)
		end
	end
end

function G:Icon_OnEnter()
	if not next(self.list) then return end

	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:ClearLines()
	GameTooltip:AddLine(L["SharedCharacters"])
	GameTooltip:AddLine(" ")
	local r, g, b
	for _, value in pairs(self.list) do
		for name, class in pairs(value) do
			if class == "NONE" then
				r, g, b = .5, .5, .5
			else
				r, g, b = Core.ClassColor(class)
			end
			GameTooltip:AddLine(name, r, g, b)
		end
	end
	GameTooltip:Show()
end

function G:Note_OnEscape()
	self:SetText(LauringUIAccountDB["ProfileNames"][self.index])
end

function G:Note_OnEnter()
	local text = self:GetText()
	if text == "" then
		LauringUIAccountDB["ProfileNames"][self.index] = self.__defaultText
		self:SetText(self.__defaultText)
	else
		LauringUIAccountDB["ProfileNames"][self.index] = text
	end
end

function G:CreateProfileBar(parent, index)
	local bar = Core.CreateBackdropFrame(parent, .25)
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", 10, -10 - 45*(index-1))
	bar:SetSize(570, 40)
	bar.index = index

	local icon = CreateFrame("Frame", nil, bar)
	icon:SetSize(32, 32)
	icon:SetPoint("LEFT", 5, 0)
	if index == 1 then
		Core.CreateIcon(icon, nil, true) -- character
		SetPortraitTexture(icon.Icon, "player")
	else
		Core.CreateIcon(icon, 235423, true) -- share
		icon.Icon:SetTexCoord(.6, .9, .1, .4)
		icon.index = index
		G:FindProfleUser(icon)
		icon:SetScript("OnEnter", G.Icon_OnEnter)
		icon:SetScript("OnLeave", Core.HideTooltip)
	end

	local note = Core.CreateEditBox(bar, 150, 32)
	note:SetPoint("LEFT", icon, "RIGHT", 5, 0)
	note:SetMaxLetters(20)
	if index == 1 then
		note.__defaultText = L["DefaultCharacterProfile"]
	else
		note.__defaultText = L["DefaultSharedProfile"]..(index - 1)
	end
	if not LauringUIAccountDB["ProfileNames"][index] then
		LauringUIAccountDB["ProfileNames"][index] = note.__defaultText
	end
	note:SetText(LauringUIAccountDB["ProfileNames"][index])
	note.index = index
	note:HookScript("OnEnterPressed", G.Note_OnEnter)
	note:HookScript("OnEscapePressed", G.Note_OnEscape)
	note.title = L["ProfileName"]
	Core.AddTooltip(note, "ANCHOR_TOP", L["ProfileNameTip"], "info")

	local reset = G:CreateProfileIcon(bar, 1, "Atlas:transmog-icon-revert", L["ResetProfile"], L["ResetProfileTip"])
	reset:SetScript("OnClick", G.Reset_OnClick)
	bar.reset = reset

	local apply = G:CreateProfileIcon(bar, 2, "Interface\\RAIDFRAME\\ReadyCheck-Ready", L["SelectProfile"], L["SelectProfileTip"])
	apply:SetScript("OnClick", G.Apply_OnClick)
	bar.apply = apply

	local download = G:CreateProfileIcon(bar, 3, "Atlas:streamcinematic-downloadicon", L["DownloadProfile"], L["DownloadProfileTip"])
	download.Icon:SetTexCoord(.25, .75, .25, .75)
	download:SetScript("OnClick", G.Download_OnClick)
	bar.download = download

	local upload = G:CreateProfileIcon(bar, 4, "Atlas:bags-icon-addslots", L["UploadProfile"], L["UploadProfileTip"])
	Core.AnchorInside(upload.Icon, nil, 6, 6)
	upload:SetScript("OnClick", G.Upload_OnClick)
	bar.upload = upload

	return bar
end

local function UpdateButtonStatus(button, enable)
	button:EnableMouse(enable)
	button.Icon:SetDesaturated(not enable)
end

function G:UpdateCurrentProfile()
	for index, bar in pairs(G.bars) do
		if index == G.CurrentProfile then
			UpdateButtonStatus(bar.upload, false)
			UpdateButtonStatus(bar.download, false)
			UpdateButtonStatus(bar.apply, false)
			UpdateButtonStatus(bar.reset, true)
			bar:SetBackdropColor(DB.r, DB.g, DB.b, .25)
			bar.apply.bg:SetBackdropBorderColor(1, .8, 0)
		else
			UpdateButtonStatus(bar.upload, true)
			UpdateButtonStatus(bar.download, true)
			UpdateButtonStatus(bar.apply, true)
			UpdateButtonStatus(bar.reset, false)
			bar:SetBackdropColor(0, 0, 0, .25)
			Core.ResetBorderColor(bar.apply.bg)
		end
	end
end

StaticPopupDialogs["LAURINGUI_DELETE_UNIT_PROFILE"] = {
	text = "",
	button1 = YES,
	button2 = NO,
	OnAccept = function(self)
		local name, realm = strsplit("-", self.text.text_arg1)
		if LauringUIAccountDB["TotalGold"][realm] and LauringUIAccountDB["TotalGold"][realm][name] then
			LauringUIAccountDB["TotalGold"][realm][name] = nil
		end
		LauringUIAccountDB["ProfileIndex"][self.text.text_arg1] = nil
	end,
	OnShow = function(self)
		local r, g, b
		local class = self.text.text_arg2
		if class == "NONE" then
			r, g, b = .5, .5, .5
		else
			r, g, b = Core.ClassColor(class)
		end
		self.text:SetText(format(L["Delete unit profile?"], Core.HexRGB(r, g, b), self.text.text_arg1))
	end,
	whileDead = 1,
}

function G:Delete_OnEnter()
	local text = self:GetText()
	if not text or text == "" then return end
	local name, realm = strsplit("-", text)
	if not realm then
		realm = DB.MyRealm
		text = name.."-"..realm
		self:SetText(text)
	end

	if LauringUIAccountDB["ProfileIndex"][text] or (LauringUIAccountDB["TotalGold"][realm] and LauringUIAccountDB["TotalGold"][realm][name]) then
		StaticPopup_Show("LAURINGUI_DELETE_UNIT_PROFILE", text, G:GetClassFromGoldInfo(name, realm))
	else
		UIErrorsFrame:AddMessage(DB.InfoColor..L["Incorrect unit name"])
	end
end

function G:Delete_OnEscape()
	self:SetText("")
end

function G:CreateProfileGUI(parent)
	local reset = Core.CreateButton(parent, 120, 24, L["LauringUI Reset"])
	reset:SetPoint("BOTTOMRIGHT", -10, 10)
	reset:SetScript("OnClick", function()
		StaticPopup_Show("RESET_LAURINGUI")
	end)

	local import = Core.CreateButton(parent, 120, 24, L["Import"])
	import:SetPoint("BOTTOMLEFT", 10, 10)
	import:SetScript("OnClick", function()
		parent:GetParent():Hide()
		G:CreateDataFrame()
		G.ProfileDataFrame.Header:SetText(L["Import Header"])
		G.ProfileDataFrame.text:SetText(L["Import"])
		G.ProfileDataFrame.editBox:SetText("")
	end)

	local export = Core.CreateButton(parent, 120, 24, L["Export"])
	export:SetPoint("LEFT", import, "RIGHT", 5, 0)
	export:SetScript("OnClick", function()
		parent:GetParent():Hide()
		G:CreateDataFrame()
		G.ProfileDataFrame.Header:SetText(L["Export Header"])
		G.ProfileDataFrame.text:SetText(OKAY)
		G:ExportGUIData()
	end)

	Core.CreateFontString(parent, 14, L["Profile Management"], "system", "TOPLEFT", 10, -10)
	local description = Core.CreateFontString(parent, 14, L["Profile Description"], nil, "TOPLEFT", 10, -35)
	description:SetPoint("TOPRIGHT", -10, -30)
	description:SetWordWrap(true)
	description:SetJustifyH("LEFT")

	local delete = Core.CreateEditBox(parent, 245, 24)
	delete:SetPoint("BOTTOMLEFT", import, "TOPLEFT", 0, 2)
	delete:HookScript("OnEnterPressed", G.Delete_OnEnter)
	delete:HookScript("OnEscapePressed", G.Delete_OnEscape)
	delete.title = L["DeleteUnitProfile"]
	Core.AddTooltip(delete, "ANCHOR_TOP", L["DeleteUnitProfileTip"], "info")

	G.CurrentProfile = LauringUIAccountDB["ProfileIndex"][DB.MyFullName]

	local numBars = 3
	local panel = Core.CreateBackdropFrame(parent, .25)
	panel:ClearAllPoints()
	panel:SetPoint("BOTTOMLEFT", delete, "TOPLEFT", 0, 10)
	panel:SetWidth(parent:GetWidth() - 20)
	panel:SetHeight(15 + numBars * 45)
	panel:SetFrameLevel(11)

	G.bars = {}
	for i = 1, numBars do
		G.bars[i] = G:CreateProfileBar(panel, i)
	end

	G:UpdateCurrentProfile()
end

-- Data transfer
local bloodlustFilter = {
	[57723] = true,
	[57724] = true,
	[80354] = true,
	[264689] = true
}

local accountStrValues = {
	["ChatFilterList"] = true,
	["ChatFilterWhiteList"] = true,
	["CustomTex"] = true,
	["IgnoredButtons"] = true,
}

-- Version 2 retains the Base64 record stream. Escape fields before joining them
-- and check the payload byte count so even cuts between records are detectable.
local maxLetters = 99999
local escapes = {["%"] = "%25", [":"] = "%3A", [";"] = "%3B"}
local unescapes = {["25"] = "%", ["3A"] = ":", ["3B"] = ";"}
local function encodeField(value)
	if type(value) == "number" then return string.format("%.17g", value) end
	return (tostring(value):gsub("[%%:;]", escapes))
end

local function readProfile(text)
	if not text or #text == 0 or #text > maxLetters then return end
	if not text:find("^LauringUISettings:") then
		text = text:gsub("[ \r\n\t]", "")
		-- LibBase64 accepts misplaced padding and incomplete quartets.
		if #text % 4 ~= 0 or not text:match("^[A-Za-z0-9+/]+=*$") then return end
		if text:find("===") then return end
		local decoded = Core:Decode(text)
		if Core:Encode(decoded) ~= text then return end
		text = decoded
	end
	if text:find("%z") then return end
	local header, body = text:match("^([^;]+);(.+)$")
	if not header then return end
	local name, class, size = header:match("^LauringUISettings:2:([^:]+):([A-Z]+):(%d+)$")
	if size then
		if size ~= tostring(#body) then return end
	else
		name, class = header:match("^LauringUISettings:([^:]+):([A-Z]+)$")
	end
	if not name or name:find("[%c|]") or not DB.ClassColors[class] then return end
	return body, name, class, size and 2 or 1
end

local function fieldsOf(record, version)
	local fields = {}
	for field in (record..":"):gmatch("([^:]*):") do
		if version == 2 and field:find("%%") then
			local decoded = field:gsub("%%(%x%x)", unescapes)
			if encodeField(decoded) ~= field then return end
			field = decoded
		end
		fields[#fields+1] = field
	end
	return fields
end

local function boolean(value)
	if value == "true" then return true end
	if value == "false" then return false end
end

local function number(value)
	if value:find("[^0-9eE.+%-]") then return end
	local n = tonumber(value)
	if n and math.abs(n) <= 2147483647 then return n end
end

local function id(value, max)
	if not value:match("^%d+$") then return end
	local n = tonumber(value)
	if n and n > 0 and n <= (max or 4294967295) then return n end
end

-- Extra GUI dropdowns are built on demand, outside TabList.
local choices = {
	RaidDirection = 8, PartyDirection = 4, PartyPetDirection = 8,
	PartyPetVisability = 3, InstanceAuraDispellType = 3, CustomInstanceAuraDispellType = 3,
}

local function settingNumber(group, key, value)
	local n = number(value)
	if not n then return end
	for _, options in pairs(G.TabList) do
		for _, option in ipairs(options) do
			if option[2] == group and option[3] == key then
				local data = option[6]
				if option[1] == 3 then
					-- The two aura size sliders still describe legacy scale
					-- factors, while the current defaults are pixel sizes.
					if (key == "CornerBuffsSize" or key == "CustomInstanceAuraSize") and n > data[2] then
						return id(value, 500)
					end
					if n < data[1] or n > data[2] or (data[3] == 1 and n % 1 ~= 0) then return end
				elseif option[1] == 4 and not data[n] then
					return
				end
				return n
			end
		end
	end
	local count = choices[key]
	if key:find("AuraDirection$") then count = 4 end
	if key:find("[Bb]uffType$") then count = 3 end
	if key:find("[HM]PTag$") then count = #G.HealthValues end
	if count then return id(value, count) end
	if key:find("NumBuff$") or key:find("NumDebuff$") then return id(value, 40) end
	if key:find("PerRow$") then return id(value, 20) end
	if key:find("Rows$") or key == "RaidGroups" then return id(value, 8) end
	if key == "PartyPetPerColumn" then return id(value, 40) end
	if key == "PartyPetMaxColumn" then return id(value, 5) end
	if key:find("Offset$") then return n end
	if key == "SplitCount" then return id(value) end
	if key == "MaxAddOns" and n % 1 ~= 0 then return end
	if key:find("Width$") or key:find("Size$") then return id(value, 500) end
	if key:find("PowerHeight$") then
		if n >= 0 and n <= 30 and n % 1 == 0 then return n end
		return
	end
	if key:find("Height$") then return id(value, 200) end
	if n < 0 or (n == 0 and key:find("Scale$")) then return end
	return n
end

local points = {
	TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true,
	RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true,
}

local movers = {
	PlayerUF = true, TargetUF = true, TotUF = true, PetUF = true, FocusUF = true, FotUF = true,
	PartyFrame = true, PartyPet = true, RaidFrame = true, QuestTracker = true, teksLoot = true,
	GameTooltip = true, LeftInfobar = true, RightInfobar = true,
	PlayerCastbar = true, PetCastbar = true, TargetCastbar = true, FocusCastbar = true,
}

local function readMover(f)
	if #f ~= 7 or not points[f[3]] or f[4] ~= "UIParent" or not points[f[5]] then return end
	local x, y = number(f[6]), number(f[7])
	if x and y then return {f[3], f[4], f[5], x, y} end
end

local function readPairs(key, f)
	if #f % 2 ~= 0 then return end
	local values = {}
	for i = 3, #f, 2 do
		local k, v = f[i], f[i+1]
		if key == "ProfileIndex" then
			if not k:match("^[^%-]+%-.+$") then return end
			v = id(v, 3)
		elseif key == "ProfileNames" then
			k = id(k, 3)
		elseif key == "CustomNames" then
			k = id(k, 5)
		elseif key == "CustomItems" then
			k, v = id(k), id(v, 5)
		elseif key == "CustomUnits" and not tonumber(k) then
			if k == "" then return end
			v = boolean(v)
		else
			k, v = id(k), boolean(v)
		end
		if not k or v == nil or values[k] ~= nil then return end
		values[k] = v
	end
	return values
end

local function readCorners(f, class)
	if #f == 2 then return {} end
	if f[3] ~= class or #f % 3 ~= 0 then return end
	local spells = {}
	for i = 4, #f, 3 do
		local spell, anchor, filter = id(f[i]), f[i+1], boolean(f[i+2])
		if not spell or spells[spell] or filter == nil then return end
		if anchor == "" and not filter then
			spells[spell] = {} -- suppress a default spell
		elseif anchor == "TOPRIGHT" or anchor == "BOTTOMRIGHT" then
			spells[spell] = {anchor, filter}
		else
			return
		end
	end
	return spells
end

local function readAccount(account, key, f, class)
	if key == "RaidDebuffs" then
		if #f ~= 5 or f[3] == "" then return end
		local spell, priority = id(f[4]), number(f[5])
		if not spell or not priority or priority < 0 or priority > 6 or priority % 1 ~= 0 then return end
		account.RaidDebuffs = account.RaidDebuffs or {}
		local instance = account.RaidDebuffs[f[3]] or {}
		if instance[spell] ~= nil then return end
		instance[spell] = priority
		account.RaidDebuffs[f[3]] = instance
		return true
	end
	if account[key] ~= nil then return end
	if key == "CornerSpells" then
		account[key] = readCorners(f, class)
	elseif spellBooleanValues[key] or key == "ProfileNames" or key == "ProfileIndex" then
		account[key] = readPairs(key, f)
	elseif #f == 3 then
		if accountStrValues[key] then
			account[key] = f[3]
		elseif type(G.AccountSettings[key]) == "boolean" then
			account[key] = boolean(f[3])
		end
	end
	return account[key] ~= nil
end

-- Keep retired f6c2070 values under their own keys. Old scale factors
-- aren't interchangeable with current pixel sizes.
local legacyUFs = {
	ShowInstanceAuras = true, InstanceAuraClickThrough = false, InstanceAuraScale = 1,
	InstanceAuraDispellType = 1, DebuffClickThrough = false, CornerBuffsScale = 1,
}
local aliases = {InfoStrLeft = "InfoStringLeft", InfoStrRight = "InfoStringRight"}

local function readSetting(group, key, f)
	if group == "Mover" then
		if type(key) == "number" or movers[key] or key:match("^Boss[1-5]$") then return readMover(f) end
		return
	end
	local default = G.DefaultSettings[group][key]
	if default == nil and group == "UFs" then default = legacyUFs[key] end
	if type(default) == "table" then
		if default.r then
			if #f ~= 8 then return end
			local color = {}
			for i = 3, 7, 2 do
				local channel, n = f[i], number(f[i+1])
				if not default[channel] or color[channel] or not n or n < 0 or n > 1 then return end
				color[channel] = n
			end
			return color
		elseif booleanTable[key] or key == "CustomItems" or key == "CustomNames" then
			return readPairs(key, f)
		end
	elseif #f == 3 then
		if type(default) == "string" then return f[3] end
		if type(default) == "boolean" then return boolean(f[3]) end
		if type(default) == "number" then return settingNumber(group, key, f[3]) end
	end
end

local function parseProfile(text, validateOnly)
	local body, _, class, version = readProfile(text)
	if not body then return end
	local changes, account = {}, {}
	for record in (body..";"):gmatch("([^;]*);") do
		local f = fieldsOf(record, version)
		if not f or #f < 2 then return end
		local group, key = f[1], f[2]
		if group == "ACCOUNT" then
			if not readAccount(account, key, f, class) then return end
		else
			if not G.DefaultSettings[group] then return end
			if group == "Infobar" then key = aliases[key] or key end
			if G.ProfileAliases[group] then
				for canonical, alias in pairs(G.ProfileAliases[group]) do
					if key == alias then key = canonical end
				end
			end
			if group == "Mover" then key = id(key) or key end
			changes[group] = changes[group] or {}
			if changes[group][key] ~= nil then return end
			local value = readSetting(group, key, f)
			if value == nil then return end
			changes[group][key] = value
		end
	end

	-- These tables are always emitted, including when empty. Legacy streams
	-- have no byte count, so a missing section is also a truncation signal.
	if not account.ProfileIndex or not account.ProfileNames or not account.CornerSpells then return end
	for key in pairs(spellBooleanValues) do
		if not account[key] then return end
	end
	if validateOnly then return true end

	local candidate = CopyTable(G.DefaultSettings)
	for group, values in pairs(changes) do
		for key, value in pairs(values) do candidate[group][key] = value end
	end
	for group, names in pairs(G.ProfileAliases) do
		for key, alias in pairs(names) do
			if Config.DB[group][alias] ~= nil then candidate[group][alias] = candidate[group][key] end
		end
	end
	-- Account lists merge, unlike the default-backed per-profile lists.
	local shared = {}
	for key, values in pairs(account) do
		if key == "CornerSpells" then
			if class == DB.MyClass then
				local classes = CopyTable(LauringUIAccountDB[key])
				classes[class] = classes[class] or {}
				for spell, data in pairs(values) do classes[class][spell] = data end
				shared[key] = classes
			end
		elseif type(values) == "table" then
			local merged = CopyTable(LauringUIAccountDB[key])
			for k, v in pairs(values) do
				if key == "RaidDebuffs" then
					merged[k] = merged[k] or {}
					for spell, priority in pairs(v) do merged[k][spell] = priority end
				else
					merged[k] = v
				end
			end
			shared[key] = merged
		else
			shared[key] = values
		end
	end
	return candidate, shared
end

function G:ImportGUIData()
	local candidate, shared = parseProfile(G.ProfileDataFrame.editBox:GetText())
	if not candidate then
		UIErrorsFrame:AddMessage(DB.InfoColor..L["Import data error"])
		return
	end
	-- Overlay defined settings only. Keep omitted movers, TempAnchor and
	-- unrecognized SavedVariables on the original active profile.
	for group, values in pairs(candidate) do
		Config.DB[group] = Config.DB[group] or {}
		for key, value in pairs(values) do Config.DB[group][key] = value end
	end
	for key, value in pairs(shared) do LauringUIAccountDB[key] = value end
	ReloadUI()
end

local function addPairs(records, group, key, values)
	local fields = {group, key}
	for k, v in pairs(values) do
		fields[#fields+1] = encodeField(k)
		fields[#fields+1] = encodeField(v)
	end
	records[#records+1] = table.concat(fields, ":")
end

local function exportProfile()
	local records = {}
	for group, defaults in pairs(G.DefaultSettings) do
		for key, value in pairs(Config.DB[group]) do
			local default = defaults[key]
			if group == "Mover" then
				local fields = {group, encodeField(key)}
				for i, v in ipairs(value) do fields[i+2] = encodeField(v) end
				records[#records+1] = table.concat(fields, ":")
			elseif type(default) == "table" then
				addPairs(records, group, key, value)
			elseif (default ~= nil or (group == "UFs" and legacyUFs[key] ~= nil)) and value ~= default then
				records[#records+1] = group..":"..key..":"..encodeField(value)
			end
		end
	end

	for key, value in pairs(LauringUIAccountDB) do
		if spellBooleanValues[key] or key == "ProfileIndex" or key == "ProfileNames" then
			addPairs(records, "ACCOUNT", key, value)
		elseif key == "RaidDebuffs" then
			for instance, spells in pairs(value) do
				for spell, priority in pairs(spells) do
					records[#records+1] = "ACCOUNT:RaidDebuffs:"..encodeField(instance)..":"..spell..":"..priority
				end
			end
		elseif key == "CornerSpells" then
			local fields = {"ACCOUNT", key, DB.MyClass}
			for spell, data in pairs(value[DB.MyClass] or {}) do
				if not bloodlustFilter[spell] then
					fields[#fields+1] = spell
					fields[#fields+1] = encodeField(data[1] or "")
					fields[#fields+1] = tostring(data[2] or false)
				end
			end
			records[#records+1] = table.concat(fields, ":")
		elseif type(G.AccountSettings[key]) == "boolean" or accountStrValues[key] then
			records[#records+1] = "ACCOUNT:"..key..":"..encodeField(value)
		end
	end

	local body = table.concat(records, ";")
	local text = "LauringUISettings:2:"..DB.MyName..":"..DB.MyClass..":"..#body..";"..body
	if #text > math.floor(maxLetters / 4) * 3 or not parseProfile(text, true) then return end
	return Core:Encode(text)
end

function G:ExportGUIData()
	local editBox = G.ProfileDataFrame.editBox
	local text = exportProfile()
	editBox:SetText(text or "")
	if not text then
		UIErrorsFrame:AddMessage(DB.InfoColor..L["Export data error"])
		return
	end
	editBox:HighlightText()
end

local function updateTooltip()
	local frame = G.ProfileDataFrame
	local _, name, class, version = readProfile(frame.editBox:GetText())
	frame.name, frame.class, frame.version = name, class, version
end

function G:CreateDataFrame()
	if G.ProfileDataFrame then G.ProfileDataFrame:Show() return end

	local dataFrame = CreateFrame("Frame", nil, UIParent)
	dataFrame:SetPoint("CENTER")
	dataFrame:SetSize(500, 500)
	dataFrame:SetFrameStrata("DIALOG")
	Core.CreateMF(dataFrame)
	--Core.SetBD(dataFrame)
	Core.ApplyPanelStyle(dataFrame)
	dataFrame.Header = Core.CreateFontString(dataFrame, 16, L["Export Header"], true, "TOP", 0, -5)

	local scrollArea = CreateFrame("ScrollFrame", nil, dataFrame, "UIPanelScrollFrameTemplate")
	scrollArea:SetPoint("TOPLEFT", 10, -30)
	scrollArea:SetPoint("BOTTOMRIGHT", -28, 40)
	Core.CreateBackdropFrame(scrollArea, .25)
	Core.ReskinScroll(scrollArea.ScrollBar)

	local editBox = CreateFrame("EditBox", nil, dataFrame)
	editBox:SetMultiLine(true)
	editBox:SetMaxLetters(maxLetters)
	editBox:EnableMouse(true)
	editBox:SetAutoFocus(true)
	editBox:SetFont(DB.Font[1], 14, "")
	editBox:SetWidth(scrollArea:GetWidth())
	editBox:SetHeight(scrollArea:GetHeight())
	editBox:SetScript("OnEscapePressed", function() dataFrame:Hide() end)
	scrollArea:SetScrollChild(editBox)
	dataFrame.editBox = editBox

	StaticPopupDialogs["LAURINGUI_IMPORT_DATA"] = {
		text = L["Import data warning"],
		button1 = YES,
		button2 = NO,
		OnAccept = function()
			G:ImportGUIData()
		end,
		whileDead = 1,
	}
	local accept = Core.CreateButton(dataFrame, 100, 20, OKAY)
	accept:SetPoint("BOTTOM", 0, 10)
	accept:SetScript("OnClick", function(self)
		if self.text:GetText() ~= OKAY then
			if dataFrame.editBox:GetText() == "" then
				UIErrorsFrame:AddMessage(DB.InfoColor..L["Import data error"])
				return
			end
			StaticPopup_Show("LAURINGUI_IMPORT_DATA")
		end
		dataFrame:Hide()
	end)
	accept:HookScript("OnEnter", function(self)
		if dataFrame.editBox:GetText() == "" then return end
		updateTooltip()

		GameTooltip:SetOwner(self, "ANCHOR_TOP", 0, 10)
		GameTooltip:ClearLines()
		if dataFrame.version then
			GameTooltip:AddLine(L["Data Info"])
			GameTooltip:AddDoubleLine(L["Version"], dataFrame.version, .6,.8,1, 1,1,1)
			GameTooltip:AddDoubleLine(L["Character"], dataFrame.name, .6,.8,1, Core:ClassColor(dataFrame.class))
		else
			GameTooltip:AddLine(L["Data Exception"], 1,0,0)
		end
		GameTooltip:Show()
	end)
	accept:HookScript("OnLeave", Core.HideTooltip)
	dataFrame.text = accept.text

	G.ProfileDataFrame = dataFrame
end

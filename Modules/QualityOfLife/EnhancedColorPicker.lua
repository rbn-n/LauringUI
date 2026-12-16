local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local QoL = Core:GetModule("QoL")

local ColorPickerFrame = _G.ColorPickerFrame
local content = ColorPickerFrame.Content

-- Helper to convert hex to RGB component
local function TranslateColor(color)
	if not color then color = "ff" end
	return tonumber(color, 16) / 255
end

-- Local version of the color update function
local function UpdateColor(self)
	local r, g, b = strmatch(self.colorStr or "", "(%x%x)(%x%x)(%x%x)$")
	r, g, b = TranslateColor(r), TranslateColor(g), TranslateColor(b)
	content.ColorPicker:SetColorRGB(r, g, b)
end

-- Retrieve color safely from input boxes
local function GetBoxColor(box)
	local color = tonumber(box:GetText())
	if not color or color < 0 or color > 255 then color = 255 end
	return color
end

-- Update color from RGB boxes
local function UpdateColorRGB(self)
	local r = GetBoxColor(ColorPickerFrame.__boxR)
	local g = GetBoxColor(ColorPickerFrame.__boxG)
	local b = GetBoxColor(ColorPickerFrame.__boxB)
	self.colorStr = format("%02x%02x%02x", r, g, b)
	UpdateColor(self)
end

-- Helper to create a text input box
local function CreateCodeBox(width, index, text)
	local box = Core.CreateEditBox(ColorPickerFrame, width, 22)
	box:SetMaxLetters(3)
	box:SetTextInsets(0, 0, 0, 0)
	box:SetPoint("TOPLEFT", content.ColorSwatchOriginal, "BOTTOMLEFT", 10, -index*24 + 20)
	Core.CreateFontString(box, 14, text, "system", "LEFT", -15, 0)

	box:HookScript("OnEnterPressed", UpdateColorRGB)

	return box
end

function QoL:EnhancedColorPicker()
	local pickerFrame = ColorPickerFrame

	if pickerFrame._enhancedSetup then return end
	pickerFrame._enhancedSetup = true

	pickerFrame:SetHeight(math.max(pickerFrame:GetHeight(), 260))
	content.HexBox:ClearAllPoints()
	content.HexBox:SetPoint("BOTTOMRIGHT", content, -23, 68)

	-- Class Color Bar
	local colorBar = CreateFrame("Frame", nil, pickerFrame)
	colorBar:SetSize(1, 22)
	colorBar:SetPoint("BOTTOM", 0, 38)

	local count = 0
	for class, name in pairs(LOCALIZED_CLASS_NAMES_MALE) do
		local value = DB.ClassColors[class]
		if value then
			local button = Core.CreateButton(colorBar, 22, 22, true)
			button.Icon:SetColorTexture(value.r, value.g, value.b)
			button:SetPoint("LEFT", count*22, 0)
			button.colorStr = value.colorStr
			button:SetScript("OnClick", UpdateColor)
			Core.AddTooltip(button, "ANCHOR_TOP", "|c" .. value.colorStr .. name)

			count = count + 1
		end
	end
	colorBar:SetWidth(count * 22)

	-- Input boxes
	pickerFrame.__boxR = CreateCodeBox(45, 1, "|cffff0000R")
	pickerFrame.__boxG = CreateCodeBox(45, 2, "|cff00ff00G")
	pickerFrame.__boxB = CreateCodeBox(45, 3, "|cff0000ffB")

	-- The native picker owns the hex field and opacity slider.
	content.ColorPicker:HookScript("OnColorSelect", function(self)
		local r, g, b = self:GetColorRGB()
		r = Core:Round(r * 255)
		g = Core:Round(g * 255)
		b = Core:Round(b * 255)

		pickerFrame.__boxR:SetText(r)
		pickerFrame.__boxG:SetText(g)
		pickerFrame.__boxB:SetText(b)
	end)
end

QoL:RegisterQoL("EnhancedColorPicker", QoL.EnhancedColorPicker)
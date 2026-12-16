local _, ns = ...
local Core, Config, L, DB = unpack(ns)
local type, select, unpack = type, select, unpack
local format = string.format

Core.RedYellowGreenCurve = C_CurveUtil.CreateColorCurve()
Core.RedYellowGreenCurve:SetType(Enum.LuaCurveType.Linear)
Core.RedYellowGreenCurve:AddPoint(0, CreateColor(1, 0, 0))
Core.RedYellowGreenCurve:AddPoint(.5, CreateColor(1, 1, 0))
Core.RedYellowGreenCurve:AddPoint(1, CreateColor(0, 1, 0))

function Core.GetUnitFrameColor(unit, colors)
	local color
	if UnitIsPlayer(unit) then
		local _, class = UnitClass(unit)
		if issecretvalue(class) then
			color = C_ClassColor.GetClassColor(class)
		else
			color = colors.class[class]
		end
	else
		color = colors.reaction[UnitReaction(unit, "player")]
	end
	return color or WHITE_FONT_COLOR
end

function Core.HexRGB(r, g, b)
	if r then
		if type(r) == "table" then
			if r.r then r, g, b = r.r, r.g, r.b else r, g, b = unpack(r) end
		end
		if r and g and b then
			return format("|cff%02x%02x%02x", r * 255, g * 255, b * 255)
		end
	end
	return "|cffffffff"
end

function Core:ClassColor(class)
    local color = DB.ClassColors[class]
    if not color then return 1, 1, 1 end
    return color.r, color.g, color.b
end

function Core.UnitColor(unit)
	local r, g, b = 1, 1, 1
	if UnitIsPlayer(unit) then
		local class = select(2, UnitClass(unit))
		if class then
			r, g, b = Core:ClassColor(class)
		end
	elseif UnitIsTapDenied(unit) then
		r, g, b = .6, .6, .6
	else
		local reaction = UnitReaction(unit, "player")
		if reaction then
			local color = FACTION_BAR_COLORS[reaction]
			r, g, b = color.r, color.g, color.b
		end
	end
	return r, g, b
end

local function SetSwatchColor(swatch, r, g, b)
	swatch.tex:SetVertexColor(r, g, b)
	swatch.color.r, swatch.color.g, swatch.color.b = r, g, b
end

local function UpdateColorPicker()
	local r, g, b = ColorPickerFrame:GetColorRGB()
	SetSwatchColor(ColorPickerFrame:GetExtraInfo(), Core:Round(r, 2), Core:Round(g, 2), Core:Round(b, 2))
end

local function CancelColorPicker()
	local swatch = ColorPickerFrame:GetExtraInfo()
	SetSwatchColor(swatch, ColorPickerFrame:GetPreviousValues())
end

local function OpenColorPicker(swatch)
	local color = swatch.color
	ColorPickerFrame:SetupColorPickerAndShow({
		r = color.r, g = color.g, b = color.b,
		hasOpacity = false,
		extraInfo = swatch,
		swatchFunc = UpdateColorPicker,
		cancelFunc = CancelColorPicker,
	})
end

	local function GetSwatchTexColor(tex)
		local r, g, b = tex:GetVertexColor()
		r = Core:Round(r, 2)
		g = Core:Round(g, 2)
		b = Core:Round(b, 2)
		return r, g, b
	end

	local function ResetColorPicker(swatch)
		local defaultColor = swatch.__default
		if defaultColor then
			ColorPickerFrame.Content.ColorPicker:SetColorRGB(defaultColor.r, defaultColor.g, defaultColor.b)
		end
	end

	local whiteColor = {r=1, g=1, b=1}
	function Core:CreateColorSwatch(name, color)
		color = color or whiteColor

		local swatch = CreateFrame("Button", nil, self, "BackdropTemplate")
		swatch:SetSize(18, 18)
		Core.ApplyBackdrop(swatch, 1)
		if name then
			swatch.text = Core.CreateFontString(swatch, 14, name, false, "LEFT", 26, 0)
		end
		local tex = swatch:CreateTexture()
        Core.AnchorInside(tex)
		tex:SetTexture(DB.BackgroundTexture)
		tex:SetVertexColor(color.r, color.g, color.b)
		tex.GetColor = GetSwatchTexColor

		swatch.tex = tex
		swatch.color = color
		swatch:SetScript("OnClick", OpenColorPicker)
		swatch:SetScript("OnDoubleClick", ResetColorPicker)

		return swatch
	end

local _, ns = ...
local Core, Config, L, DB = unpack(ns)

local borders = {
	bgFile =  "Interface\\Buttons\\WHITE8x8",
	edgeFile = "Interface\\Buttons\\WHITE8x8",
	edgeSize = 1,
	tile = false,
	insets = { left = 0, right = 0, top = 0, bottom = 0 }
}

function Core.ApplyPanelStyle(frame)
    Core.CreatePanelBackgroundTexture(frame)
	Core.CreateBorder(frame, 1.1)
	Core.CreateShadow(frame, 5)
end

function Core.CreateBorder(frame, outset)
    local border = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    border:SetFrameLevel(1)
    border:SetFrameStrata(frame:GetFrameStrata())
    border:SetPoint("TOPLEFT", -outset, outset)
    border:SetPoint("BOTTOMRIGHT", outset, -outset)
    border:SetBackdrop(borders)
    border:SetBackdropColor(0.1, 0.1, 0.1, 0.6)
    border:SetBackdropBorderColor(0, 0, 0)
    frame.__border = border
end

function Core.CreatePanelBackgroundTexture(frame)
    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetTexture(DB.StatusBarTexture)
    background:SetAllPoints()
    background:SetVertexColor(0.1, 0.1, 0.1, 0)
    frame.__backdrop = background
end

local shadowBackdrop = {
	edgeFile = DB.GlowTexture,
}

function Core.CreateShadow(frame, size)
    if frame.__shadow then return end

    local shadow = CreateFrame("Frame", nil, frame, "BackdropTemplate")

    shadowBackdrop.edgeSize = size or 5

    shadow:SetFrameLevel(1)
    shadow:SetFrameStrata(frame:GetFrameStrata())
    shadow:SetPoint("TOPLEFT", -size, size)
    shadow:SetPoint("BOTTOMRIGHT", size, -size)
    shadow:SetBackdrop(shadowBackdrop)
    shadow:SetBackdropBorderColor(0, 0, 0, .4)

    frame.__shadow = shadow
end

function Core.ResetBorderColor(frame)
    frame:SetBackdropBorderColor(0, 0, 0)
end

function Core.CreateHealthBorder(frame, outset)
    local border = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    border:SetFrameLevel(1)
    border:SetFrameStrata(frame:GetFrameStrata())
    border:SetPoint("TOPLEFT", -outset, outset)
    border:SetPoint("BOTTOMRIGHT", outset, -outset)
    border:SetBackdrop(borders)
    border:SetBackdropColor(1, 0, 0, 0)
    border:SetBackdropBorderColor(0, 0, 0)
end

function Core.SetFont(fontObject, size)
    fontObject:SetFont(DB.Font[1], size, DB.Font[3])
end

function Core.CreateFontString(parent, size, text, color, anchor, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    Core.SetFont(fs, size)
    fs:SetText(text)
    fs:SetWordWrap(false)
    if color and type(color) == "boolean" then
        fs:SetTextColor(DB.r, DB.g, DB.b)
    elseif color == "system" then
        fs:SetTextColor(1, .8, 0)
    end
    if anchor and x and y then
        fs:SetPoint(anchor, x, y)
    else
        fs:SetPoint("CENTER", 1, 0)
    end

    return fs
end

local function CreateMoverBackdropHost(parent)
    local bg = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    bg:SetAllPoints(parent)
    bg:SetFrameStrata(parent:GetFrameStrata())
    bg:SetFrameLevel(parent:GetFrameLevel() - 1)
    return bg
end

function Core.CreateMoverBackdrop(parent)
    local bg = CreateMoverBackdropHost(parent)
    Core.CreateBorder(bg, 2)
    Core.CreatePanelBackgroundTexture(bg)
    Core.CreateShadow(bg, 3)
    return bg
end

local function DisablePixelSnap(frame)
    if (frame and not frame:IsForbidden()) and not frame.PixelSnapDisabled then
        if frame.SetSnapToPixelGrid then
            frame:SetSnapToPixelGrid(false)
            frame:SetTexelSnappingBias(0)
        elseif frame.GetStatusBarTexture then
            local texture = frame:GetStatusBarTexture()
            if texture and texture.SetSnapToPixelGrid then
                texture:SetSnapToPixelGrid(false)
                texture:SetTexelSnappingBias(0)
            end
        end

        frame.PixelSnapDisabled = true
    end
end

function Core.AnchorInside(region, anchor, xOffset, yOffset, anchor2)
    xOffset = xOffset or Config.PixelMultiplexer
    yOffset = yOffset or Config.PixelMultiplexer
    anchor = anchor or region:GetParent()

    DisablePixelSnap(region)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", anchor, "TOPLEFT", xOffset, -yOffset)
    region:SetPoint("BOTTOMRIGHT", anchor2 or anchor, "BOTTOMRIGHT", -xOffset, yOffset)
end

function Core.AnchorOutside(region, anchor, xOffset, yOffset, anchor2)
    xOffset = xOffset or Config.PixelMultiplexer
    yOffset = yOffset or Config.PixelMultiplexer
    anchor = anchor or region:GetParent()

    DisablePixelSnap(region)
    region:SetPoint("TOPLEFT", anchor, "TOPLEFT", -xOffset, yOffset)
    region:SetPoint("BOTTOMRIGHT", anchor2 or anchor, "BOTTOMRIGHT", xOffset, -yOffset)
end

function Core.CreatePixelShadow(owner, size)
    if owner.__shadow then return end
    size = size or 5

    local frame = owner
    if owner:IsObjectType("Texture") then frame = owner:GetParent() end

    shadowBackdrop.edgeSize = size
    owner.__shadow = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    owner.__shadow:SetPoint("TOPLEFT", -size, size)
    owner.__shadow:SetPoint("BOTTOMRIGHT", size, -size)
    owner.__shadow:SetBackdrop(shadowBackdrop)
    owner.__shadow:SetBackdropBorderColor(0, 0, 0, .4)
    owner.__shadow:SetFrameLevel(1)

    return owner.__shadow
end

function Core.CreateGlowFrame(parent, size)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("CENTER")
    frame:SetSize(size + 8, size + 8)

    return frame
end

local orientationAbbr = {
    ["V"] = "Vertical",
    ["H"] = "Horizontal",
}
function Core.CreateGradientTexture(parent, orientation, r, g, b, startAlpha, endAlpha, width, height)
    orientation = orientationAbbr[orientation]
    if not orientation then return end

    local tex = parent:CreateTexture(nil, "BACKGROUND")
    tex:SetTexture(DB.BackgroundTexture)
    tex:SetGradient(orientation, CreateColor(r, g, b, startAlpha), CreateColor(r, g, b, endAlpha))
    if width then tex:SetWidth(width) end
    if height then tex:SetHeight(height) end

    return tex
end

function Core.CreateDecorativeBackgroundTexture(owner)
    if owner.__bgTex then return end

    local frame = owner
    if owner:IsObjectType("Texture") then frame = owner:GetParent() end

    local tex = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    tex:SetAllPoints(owner)
    tex:SetTexture(DB.StatusBarTexture)
    tex:SetHorizTile(true)
    tex:SetVertTile(true)
    tex:SetBlendMode("ADD")
    tex:SetVertexColor(0.1, 0.1, 0.1, 0)

    owner.__bgTex = tex
end

function Core.CreateBackdropFrame(owner, alpha, withGradient)
    local frame = owner
    if owner:IsObjectType("Texture") then frame = owner:GetParent() end
    local lvl = frame:GetFrameLevel()

    local bg = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    Core.AnchorOutside(bg, owner)
    bg:SetFrameLevel(lvl == 0 and 0 or lvl - 1)
    Core.ApplyBackdrop(bg, alpha)
    if withGradient then
        owner.__gradient = Core.CreateBackdropGradient(bg)
    end

    return bg
end

function Core.CreateShadowedBackdrop(owner, alpha, x, y, x2, y2)
    local bg = Core.CreateBackdropFrame(owner, alpha)
    if x then
        bg:SetPoint("TOPLEFT", owner, x, y)
        bg:SetPoint("BOTTOMRIGHT", owner, x2, y2)
    end
    Core.CreatePixelShadow(bg)
    Core.CreateDecorativeBackgroundTexture(bg)

    return bg
end

local gradientFrom, gradientTo = CreateColor(0, 0, 0, .5), CreateColor(.3, .3, .3, .3)
function Core.CreateBackdropGradient(parent)
    local tex = parent:CreateTexture(nil, "BORDER")
    Core.AnchorInside(tex, parent)
    tex:SetTexture(DB.BackgroundTexture)
    tex:SetGradient("Vertical", gradientFrom, gradientTo)

    return tex
end

local defaultBackdrop = {bgFile = DB.BackgroundTexture, edgeFile = DB.BackgroundTexture}
function Core.ApplyBackdrop(frame, alpha)
    alpha = alpha or 0.6
    defaultBackdrop.edgeSize = Config.PixelMultiplexer
    frame:SetBackdrop(defaultBackdrop)
    frame:SetBackdropColor(0.1, 0.1, 0.1, alpha)
    frame:SetBackdropBorderColor(0, 0, 0)
end

local x1, x2, y1, y2 = unpack(DB.TexCoord)
function Core.CreateIcon(owner, texture, showHighlight)
    owner.bg = Core.CreateBackdropFrame(owner)
    owner.bg:SetAllPoints()
    owner.Icon = owner:CreateTexture(nil, "ARTWORK")
    Core.AnchorInside(owner.Icon, owner.bg)
    owner.Icon:SetTexCoord(x1, x2, y1, y2)
    if texture then
        local atlas = strmatch(texture, "Atlas:(.+)$")
        if atlas then
            owner.Icon:SetAtlas(atlas)
        else
            owner.Icon:SetTexture(texture)
        end
    end
    if showHighlight and type(showHighlight) == "boolean" then
        owner:EnableMouse(true)
        owner.HL = owner:CreateTexture(nil, "HIGHLIGHT")
        owner.HL:SetColorTexture(1, 1, 1, .25)
        Core.AnchorInside(owner.HL, owner.bg)
    end
end

local CLASS_ICON_TCOORDS = CLASS_ICON_TCOORDS
function Core.SetClassIcon(texture, class)
    local tcoords = CLASS_ICON_TCOORDS[class]
    texture:SetTexCoord(tcoords[1] + .022, tcoords[2] - .025, tcoords[3] + .022, tcoords[4] - .025)
end

function Core.ApplyItemIconStyle(icon, withShadow)
    icon:SetTexCoord(x1, x2, y1, y2)
    local bg = Core.CreateBackdropFrame(icon, .25) -- exclude from opacity control
    if withShadow then Core.CreatePixelShadow(bg) end
    return bg
end

Core.EasyMenu = CreateFrame("Frame", "LauringUI_EasyMenu", UIParent, "UIDropDownMenuTemplate")

function Core.GetRoleTex(role)
    if role == "TANK" then
        return DB.TankTexture
    elseif role == "DPS" or role == "DAMAGER" then
        return DB.DpsTexture
    elseif role == "HEALER" then
        return DB.HealTexture
    end
end

function Core.ReskinSmallRole(texture, role)
    texture:SetTexture(Core.GetRoleTex(role))
    texture:SetTexCoord(0, 1, 0, 1)
end

function Core.ReskinRole(frame)
    if frame.background then
        frame.background:SetTexture("")
    end

    local cover = frame.cover or frame.Cover
    if cover then cover:SetTexture("") end

    local checkButton = frame.checkButton or frame.CheckButton or frame.CheckBox
    if checkButton then
        checkButton:SetFrameLevel(frame:GetFrameLevel() + 2)
        checkButton:SetPoint("BOTTOMLEFT", -2, -2)
        Core.ReskinCheck(checkButton)
    end
end

function Core.CreateHelpButton(parent, tooltip)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(40, 40)
    button.Icon = button:CreateTexture(nil, "ARTWORK")
    button.Icon:SetAllPoints()
    button.Icon:SetTexture(616343)
    button:SetHighlightTexture(616343)
    if tooltip then
        Core.AddTooltip(button, "ANCHOR_BOTTOMLEFT", tooltip, "info", true)
    end

    return button
end

function Core.TogglePanel(frame)
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
    end
end

local function OnDropdownOptionClick(self)
    PlaySound(SOUNDKIT.GS_TITLE_OPTION_OK)
    local opt = self.__owner.options
    for i = 1, #opt do
        if self == opt[i] then
            opt[i]:SetBackdropColor(1, .8, 0, .3)
            opt[i].selected = true
        else
            opt[i]:SetBackdropColor(0, 0, 0, .3)
            opt[i].selected = false
        end
    end
    self.__owner.Text:SetText(self.text)
    self:GetParent():Hide()
end

local function OnDropdownOptionEnter(self)
    if self.selected then return end
    self:SetBackdropColor(1, 1, 1, .25)
end

local function OnDropdownOptionLeave(self)
    if self.selected then return end
    self:SetBackdropColor(0, 0, 0)
end

local function OnDropdownButtonShow(self)
    self.__list:Hide()
end

local function OnDropdownButtonClick(self)
    PlaySound(SOUNDKIT.GS_TITLE_OPTION_OK)
    Core.TogglePanel(self.__list)
end

function Core.CreateDropdown(parent, width, height, options)
    local dropdown = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    dropdown:SetSize(width, height)
    Core.ApplyBackdrop(dropdown)
    dropdown:SetBackdropBorderColor(1, 1, 1, .2)
    dropdown.Text = Core.CreateFontString(dropdown, 14, "", false, "LEFT", 5, 0)
    dropdown.Text:SetPoint("RIGHT", -5, 0)
    dropdown.options = {}

    local button = CreateFrame("Button", nil, dropdown)
    button:SetPoint("RIGHT", -5, 0)
    Core.ReskinArrow(button, "down")
    button:SetSize(18, 18)
    local list = CreateFrame("Frame", nil, dropdown, "BackdropTemplate")
    list:SetPoint("TOP", dropdown, "BOTTOM", 0, -2)
    RaiseFrameLevel(list)
    Core.ApplyBackdrop(list, 1)
    list:SetBackdropBorderColor(1, 1, 1, .2)
    list:Hide()
    button.__list = list
    button:SetScript("OnShow", OnDropdownButtonShow)
    button:SetScript("OnClick", OnDropdownButtonClick)
    dropdown.button = button

    local opt, index = {}, 0
    for i, j in pairs(options) do
        opt[i] = CreateFrame("Button", nil, list, "BackdropTemplate")
        opt[i]:SetPoint("TOPLEFT", 4, -4 - (i-1)*(height+2))
        opt[i]:SetSize(width - 8, height)
        Core.ApplyBackdrop(opt[i])
        local text = Core.CreateFontString(opt[i], 14, j, false, "LEFT", 5, 0)
        text:SetPoint("RIGHT", -5, 0)
        opt[i].text = j
        opt[i].index = i
        opt[i].__owner = dropdown
        opt[i]:SetScript("OnClick", OnDropdownOptionClick)
        opt[i]:SetScript("OnEnter", OnDropdownOptionEnter)
        opt[i]:SetScript("OnLeave", OnDropdownOptionLeave)

        dropdown.options[i] = opt[i]
        index = index + 1
    end
    list:SetSize(width, index*(height+2) + 6)

    dropdown.Type = "DropDown"
    return dropdown
end

function Core.OnButtonTextureEnter(button)
    if button.IsEnabled and button:IsEnabled() then
        if button.bg then
            button.bg:SetBackdropColor(DB.r, DB.g, DB.b, .25)
        else
            button.__texture:SetVertexColor(0, .6, 1)
        end
    end
end

function Core.OnButtonTextureLeave(button)
    if button.bg then
        button.bg:SetBackdropColor(0, 0, 0, .25)
    else
        button.__texture:SetVertexColor(1, 1, 1)
    end
end

local function RestoreCloseButtonAnchor(button)
    if button.isSetting then return end
    button.isSetting = true
    button:ClearAllPoints()
    button:SetPoint("TOPRIGHT", button.__owner, "TOPRIGHT", button.__xOffset, button.__yOffset)
    button.isSetting = nil
end

function Core.ApplyCloseButtonStyle(button, parent, xOffset, yOffset, keepPosition)
    parent = parent or button:GetParent()
    xOffset = xOffset or -6
    yOffset = yOffset or -6

    button:SetSize(16, 16)
    if not keepPosition then
        button:ClearAllPoints()
        button:SetPoint("TOPRIGHT", parent, "TOPRIGHT", xOffset, yOffset)
        button.__owner = parent
        button.__xOffset = xOffset
        button.__yOffset = yOffset
        hooksecurefunc(button, "SetPoint", RestoreCloseButtonAnchor)
    end

    Core.RemoveBlizzTextures(button)
    if button.Border then button.Border:SetAlpha(0) end
    local bg = Core.CreateBackdropFrame(button, 0, true)
    bg:SetAllPoints()

    button:SetDisabledTexture(DB.BackgroundTexture)
    local dis = button:GetDisabledTexture()
    dis:SetVertexColor(0, 0, 0, .4)
    dis:SetDrawLayer("OVERLAY")
    dis:SetAllPoints()

    local tex = button:CreateTexture()
    tex:SetTexture(DB.CloseTexture)
    tex:SetAllPoints()
    button.__texture = tex

    button:HookScript("OnEnter", Core.OnButtonTextureEnter)
    button:HookScript("OnLeave", Core.OnButtonTextureLeave)
end

function Core.ApplyStatusBarStyle(bar, withSpark, r, g, b)
    bar:SetStatusBarTexture(DB.StatusBarTexture2)
    if r and g and b then
        bar:SetStatusBarColor(r, g, b)
    else
        bar:SetStatusBarColor(DB.r, DB.g, DB.b)
    end

    local bg = Core.CreateShadowedBackdrop(bar)
    bar.__shadow = bg.__shadow

    if withSpark then
        bar.Spark = bar:CreateTexture(nil, "OVERLAY")
        bar.Spark:SetTexture(DB.SparkTexture)
        bar.Spark:SetBlendMode("ADD")
        bar.Spark:SetAlpha(.8)
        bar.Spark:SetPoint("TOPLEFT", bar:GetStatusBarTexture(), "TOPRIGHT", -10, 10)
        bar.Spark:SetPoint("BOTTOMRIGHT", bar:GetStatusBarTexture(), "BOTTOMRIGHT", 10, -10)
    end
end
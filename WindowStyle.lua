-- Common window artwork and navigation. These helpers allocate no UI on login.
local ADDON_NAME, SQOL = ...
local L = SQOL.L
local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"
local unpack = unpack or table.unpack
local GOLD, SILVER = { 1, .84, .51 }, { .82, .85, .91 }
local Window = { gold = GOLD, silver = SILVER, header = 62 }
SQOL.Window = Window

-- Stretch only the straight edges. The corners stay round at any aspect ratio.
function SQOL.DarkPanel(parent, anchor, rim, opacity, slim)
    local layer = rim and "OVERLAY" or "BACKGROUND"
    local frame = CreateFrame("Frame", nil, parent)
    frame:EnableMouse(false)
    local pad = slim and 4 or 3
    frame:SetPoint("TOPLEFT", anchor, "TOPLEFT", -pad, pad)
    frame:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", pad, -pad)
    local level = parent:GetFrameLevel()
    if SQOL.CanUseValue(level) and type(level) == "number" then
        frame:SetFrameLevel(rim and level + 3 or math.max(0, level - 1))
    end
    frame:SetAlpha(opacity or 1)
    local uv = { 0, .25, .75, 1 }
    local corner = slim and 7 or 10
    local edges = { 0, corner, -corner, 0 }
    for y = 1, 3 do
        for x = 1, 3 do
            if not rim or x ~= 2 or y ~= 2 then
                local t = frame:CreateTexture(nil, layer)
                t:SetTexture(MEDIA .. (rim and "DarkRim" or "DarkPanel"))
                local a = (y <= 2 and "TOP" or "BOTTOM") .. (x <= 2 and "LEFT" or "RIGHT")
                local b = (y == 1 and "TOP" or "BOTTOM") .. (x == 1 and "LEFT" or "RIGHT")
                t:SetPoint("TOPLEFT", frame, a, edges[x], -edges[y])
                t:SetPoint("BOTTOMRIGHT", frame, b, edges[x+1], -edges[y+1])
                t:SetTexCoord(uv[x], uv[x+1], uv[y], uv[y+1])
            end
        end
    end
    return frame
end

local function Fill(parent, layer, r, g, b, a)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetColorTexture(r, g, b, a or 1)
    return texture
end

local function Surface(parent, left, top, right, bottom, r, g, b)
    local bg = Fill(parent, "BACKGROUND", r, g, b)
    bg:SetPoint("TOPLEFT", parent, "TOPLEFT", left, -top)
    bg:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -right, bottom)
end

-- The sheet contains the seven categories, move, recap, close and both checkbox states.
local function SetIcon(texture, index)
    local u, v = index % 4 / 4, math.floor(index / 4) / 4
    texture:SetTexCoord(u, u + .25, v, v + .25)
end

local function Icon(parent, index, size)
    local texture = parent:CreateTexture(nil, "ARTWORK")
    texture:SetSize(size, size)
    texture:SetTexture(MEDIA .. "OptionsIcons")
    SetIcon(texture, index)
    return texture
end

local function Label(parent, text, width, font, color)
    local label = parent:CreateFontString(nil, "ARTWORK", font or "GameFontHighlight")
    label:SetJustifyH("LEFT")
    if width then
        label:SetWidth(width)
        label:SetWordWrap(true)
        label:SetNonSpaceWrap(true)
    end
    if color then label:SetTextColor(unpack(color)) end
    label:SetText(text)
    return label
end

local function Height(label)
    return math.ceil(label:GetStringHeight()) + 2
end

local function Highlight(button)
    local hover = Fill(button, "HIGHLIGHT", 1, .93, .78, .09)
    hover:SetAllPoints(button)
end

Window.Fill, Window.Label, Window.Height = Fill, Label, Height
Window.Icon, Window.SetIcon, Window.Highlight = Icon, SetIcon, Highlight

local function StyleButton(button)
    SQOL.DarkPanel(button, button, false, 1, true)
    Surface(button, 1, 1, 1, 1, .17, .18, .21)
    Highlight(button)
end

-- Equal-width actions share the height of the tallest translated button.
function Window.Actions(frame, actions)
    local width = (frame:GetWidth() - 36 - (#actions - 1) * 12) / #actions
    local height = 36
    for _, button in ipairs(actions) do
        local label = button.label
        if button.image then
            local textWidth = math.min(math.ceil(label:GetStringWidth()) + 4, width - 46)
            label:SetWidth(textWidth)
            button.image:SetPoint("LEFT", button, "LEFT", (width - textWidth - 26) / 2, 0)
            label:SetPoint("LEFT", button.image, "RIGHT", 8, 0)
        else
            label:SetWidth(width - 18)
            label:SetJustifyH("CENTER")
            label:SetPoint("CENTER")
        end
        label:SetWordWrap(true)
        label:SetNonSpaceWrap(true)
        height = math.max(height, Height(label) + 14)
    end
    frame.footer = height + 28
    for i, button in ipairs(actions) do
        button:SetSize(width, height)
        button:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18 + (i - 1) * (width + 12), 14)
        StyleButton(button)
    end
end

function Window.Fit(frame)
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    if not SQOL.CanUseValue(w) or not SQOL.CanUseValue(h)
        or type(w) ~= "number" or type(h) ~= "number" or w <= 0 or h <= 0 then return end
    frame:SetScale(math.min(1, .96 * w / frame:GetWidth(), .96 * h / frame:GetHeight()))
end

local function Header(frame, title)
    local logo = frame:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(MEDIA .. "smorgsqol-icon-simple-v3-400.png")
    logo:SetSize(46, 46)
    logo:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -8)
    local close = CreateFrame("Button", nil, frame)
    close:SetSize(30, 30)
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -16, -16)
    SQOL.DarkPanel(close, close, false, 1, true)
    local cross = Icon(close, 9, 22)
    cross:SetPoint("CENTER")
    cross:SetVertexColor(unpack(GOLD))
    Highlight(close)
    close:SetScript("OnClick", function() frame:Hide() end)

    local heading = Label(frame, title or "SMoRG's QoL", nil, "GameFontNormalLarge", GOLD)
    heading:SetPoint("LEFT", logo, "RIGHT", 12, 0)
    if title then
        local back = CreateFrame("Button", nil, frame)
        local label = Label(back, L["Back to settings"], nil, "GameFontNormal", GOLD)
        local width = math.min(math.max(128, math.ceil(label:GetStringWidth()) + 26), frame:GetWidth() * .38)
        label:SetWidth(width - 16)
        label:SetJustifyH("CENTER")
        label:SetWordWrap(true)
        label:SetNonSpaceWrap(true)
        label:SetPoint("CENTER")
        back:SetSize(width, math.max(30, Height(label) + 10))
        back:SetPoint("RIGHT", close, "LEFT", -12, 0)
        StyleButton(back)
        back:SetScript("OnClick", function()
            frame:Hide()
            SQOL.OptionsPopup_Back()
        end)
        frame.backButton = back
        heading:SetWidth(frame:GetWidth() - 148 - width)
        heading:SetWordWrap(true)
        heading:SetNonSpaceWrap(true)
    else
        local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or rawget(_G, "GetAddOnMetadata")
        local ok, version = pcall(getMetadata, ADDON_NAME, "Version")
        if ok and type(version) == "string" then
            local text = Label(frame, "v" .. version, nil, "GameFontHighlightSmall", SILVER)
            text:SetPoint("LEFT", heading, "RIGHT", 12, 0)
        end
    end
end

function Window.Create(name, width, title, savePosition, layout)
    local frame = CreateFrame("Frame", name, UIParent)
    frame:Hide()
    frame:SetSize(width, 600)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", savePosition)
    SQOL.DarkPanel(frame, frame)
    SQOL.DarkPanel(frame, frame, true)
    Header(frame, title)
    local header = Fill(frame, "BACKGROUND", .14, .15, .18)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
    header:SetSize(width - 4, Window.header - 2)
    local rule = Fill(frame, "BORDER", .53, .43, .26)
    rule:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -Window.header)
    rule:SetSize(width - 4, 1)
    frame:RegisterEvent("UI_SCALE_CHANGED")
    frame:RegisterEvent("DISPLAY_SIZE_CHANGED")
    local resize = layout or Window.Fit
    frame:SetScript("OnEvent", function(self)
        if self:IsShown() then resize(self) end
    end)
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, name) end
    return frame
end

function Window.Background(frame, side)
    local width = frame:GetWidth()
    local footer = Fill(frame, "BACKGROUND", .09, .105, .13)
    footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 2, 2)
    footer:SetSize(width - 4, frame.footer - 2)
    if side then Surface(frame, 2, Window.header, width - side, frame.footer, .065, .08, .105) end
    Surface(frame, side or 2, Window.header, 2, frame.footer, .105, .12, .15)
end

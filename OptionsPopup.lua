------------------------------------------------------------
-- SMoRGsQoL - Options popup
-- A standalone, movable window opened from the LDB launcher, the addon
-- compartment, the minimap button, the button on the Settings (AddOns) page
-- or /sqol config. It is built from SQOL.OptionSections, and every change
-- goes through SQOL.SetOption like the slash commands do.
------------------------------------------------------------

local ADDON_NAME, SQOL = ...
ADDON_NAME = ADDON_NAME or "SMoRGsQoL"
local L = SQOL.L

local POPUP_NAME = "SQOL_OptionsPopup"
local ICON = "Interface\\AddOns\\SMoRGsQoL\\Media\\smorgsqol-icon-simple-v3-400.png"

local COLUMN_WIDTH = 340
local COLUMN_GAP = 24
local PADDING_X = 18
local CONTENT_TOP = 72     -- below the title bar, portrait and subtitle
local FOOTER_HEIGHT = 44
local HEADER_HEIGHT = 28
local HEADER_ICON_SIZE = 18
local DROPDOWN_WIDTH = 170
local ROW_HEIGHT = 26
local SECTION_GAP = 12

local popup
local controls = {}        -- every control has :Refresh()

------------------------------------------------------------
-- Controls
------------------------------------------------------------
local function SQOL_Popup_ShowTooltip(owner, option)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(option.label, 1, 1, 1)
    GameTooltip:AddLine(option.tooltip, nil, nil, nil, true)
    GameTooltip:Show()
end

local function SQOL_Popup_HideTooltip()
    GameTooltip:Hide()
end

local function SQOL_Popup_PlayCheckboxSound(checked)
    if type(PlaySound) ~= "function" or not SOUNDKIT then return end
    local sound = checked and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF
    if sound then PlaySound(sound) end
end

local function SQOL_Popup_CreateCheckbox(parent, option)
    local checkbox = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    checkbox:SetSize(24, 24)

    local label = checkbox.Text or checkbox.text
    if not label then
        label = checkbox:CreateFontString(nil, "ARTWORK")
        label:SetPoint("LEFT", checkbox, "RIGHT", 2, 0)
    end
    label:SetFontObject("GameFontHighlight")
    -- Translations can be longer than the column; cut them off with "..."
    -- (the tooltip shows the full label).
    label:SetWidth(COLUMN_WIDTH - 30)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText(option.label)
    -- Let the label toggle the checkbox too.
    checkbox:SetHitRectInsets(0, -math.min(COLUMN_WIDTH - 30, (label:GetStringWidth() or 0) + 6), 0, 0)

    checkbox:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        SQOL_Popup_PlayCheckboxSound(checked)
        SQOL.SetOption(option.key, checked)
    end)
    checkbox:SetScript("OnEnter", function(self) SQOL_Popup_ShowTooltip(self, option) end)
    checkbox:SetScript("OnLeave", SQOL_Popup_HideTooltip)

    function checkbox:Refresh()
        self:SetChecked(SQOL.DB and SQOL.DB[option.key] and true or false)
    end
    return checkbox
end

local function SQOL_Popup_CreateDropdown(parent, option)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(COLUMN_WIDTH, ROW_HEIGHT)
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self) SQOL_Popup_ShowTooltip(self, option) end)
    row:SetScript("OnLeave", SQOL_Popup_HideTooltip)

    local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", row, "LEFT", 4, 0)
    label:SetPoint("RIGHT", row, "RIGHT", -(DROPDOWN_WIDTH + 10), 0) -- leave room for the dropdown
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText(option.label)

    -- Blizzard's menu dropdown (11.0+); fall back to a button that cycles the values.
    local ok, dropdown = pcall(CreateFrame, "DropdownButton", nil, row, "WowStyle1DropdownTemplate")
    if ok and dropdown and type(dropdown.SetupMenu) == "function" then
        dropdown:SetWidth(DROPDOWN_WIDTH)
        dropdown:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        dropdown:SetupMenu(function(_, rootDescription)
            for _, entry in ipairs(option.values) do
                rootDescription:CreateRadio(entry.label,
                    function() return SQOL.DB and SQOL.DB[option.key] == entry.value end,
                    function() SQOL.SetOption(option.key, entry.value) end)
            end
        end)
        function row:Refresh()
            dropdown:GenerateMenu()
        end
    else
        local button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        button:SetSize(DROPDOWN_WIDTH, 22)
        button:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        button:SetScript("OnClick", function()
            local current = SQOL.DB and SQOL.DB[option.key]
            local index = 1
            for i, entry in ipairs(option.values) do
                if entry.value == current then index = i end
            end
            SQOL.SetOption(option.key, option.values[index % #option.values + 1].value)
        end)
        function row:Refresh()
            button:SetText(SQOL.GetOptionValueLabel(option, SQOL.DB and SQOL.DB[option.key]))
        end
    end
    return row
end

-- Returns the icon, which the layout anchors; the title sits to its right.
local function SQOL_Popup_CreateSectionHeader(parent, section)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(HEADER_ICON_SIZE, HEADER_ICON_SIZE)
    icon:SetTexture(section.icon)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- trim the icon border

    local header = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    header:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    header:SetText(section.title)

    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 0.82, 0, 0.3)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -3)
    line:SetWidth(COLUMN_WIDTH - 10)
    return icon
end

------------------------------------------------------------
-- Layout
------------------------------------------------------------
-- Collect the available options per section, then split the sections into
-- two columns (in order) so the columns are as even as possible.
local function SQOL_Popup_GetSections()
    local sections, bySection = {}, {}
    SQOL.ForEachOption(function(section, option)
        local entry = bySection[section]
        if not entry then
            entry = { title = section.title, icon = section.icon, options = {} }
            bySection[section] = entry
            sections[#sections + 1] = entry
        end
        entry.options[#entry.options + 1] = option
    end)
    for _, section in ipairs(sections) do
        section.height = HEADER_HEIGHT + #section.options * ROW_HEIGHT + SECTION_GAP
    end
    return sections
end

local function SQOL_Popup_SplitColumns(sections)
    local total = 0
    for _, section in ipairs(sections) do total = total + section.height end

    local bestSplit, bestHeight, left = #sections, total, 0
    for i, section in ipairs(sections) do
        left = left + section.height
        local height = math.max(left, total - left)
        if height < bestHeight then
            bestSplit, bestHeight = i, height
        end
    end
    return bestSplit, bestHeight
end

local function SQOL_Popup_BuildContent(frame)
    local sections = SQOL_Popup_GetSections()
    local split, columnHeight = SQOL_Popup_SplitColumns(sections)

    local y = { -CONTENT_TOP, -CONTENT_TOP }
    for i, section in ipairs(sections) do
        local column = (i <= split) and 1 or 2
        local x = PADDING_X + (column - 1) * (COLUMN_WIDTH + COLUMN_GAP)

        local header = SQOL_Popup_CreateSectionHeader(frame, section)
        header:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y[column])
        y[column] = y[column] - HEADER_HEIGHT

        for _, option in ipairs(section.options) do
            local control
            if option.kind == "dropdown" then
                control = SQOL_Popup_CreateDropdown(frame, option)
                control:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y[column])
            else
                control = SQOL_Popup_CreateCheckbox(frame, option)
                control:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y[column] - 1)
            end
            control.option = option
            controls[#controls + 1] = control
            y[column] = y[column] - ROW_HEIGHT
        end
        y[column] = y[column] - SECTION_GAP
    end

    frame:SetSize(PADDING_X * 2 + COLUMN_WIDTH * 2 + COLUMN_GAP, CONTENT_TOP + columnHeight + FOOTER_HEIGHT)
end

------------------------------------------------------------
-- Window
------------------------------------------------------------
local function SQOL_Popup_GetVersion()
    local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or rawget(_G, "GetAddOnMetadata")
    local ok, version = pcall(getMetadata, ADDON_NAME, "Version")
    return ok and type(version) == "string" and version or "?"
end

local function SQOL_Popup_SavePosition(frame)
    if not SQOL.DB then return end
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    SQOL.DB.PopupPosition = { point, relativePoint, x, y }
end

local function SQOL_Popup_RestorePosition(frame)
    frame:ClearAllPoints()
    local pos = SQOL.DB and SQOL.DB.PopupPosition
    if type(pos) == "table" and pos[1] then
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    end
end

-- The portrait frame gives the Blizzard look (title bar, close button, round icon);
-- fall back to simpler templates if a client lacks it.
local function SQOL_Popup_CreateFrame()
    for _, template in ipairs({ "PortraitFrameTemplate", "BasicFrameTemplateWithInset" }) do
        local ok, frame = pcall(CreateFrame, "Frame", POPUP_NAME, UIParent, template)
        if ok and frame then
            return frame
        end
    end
    return CreateFrame("Frame", POPUP_NAME, UIParent, "BackdropTemplate")
end

local function SQOL_Popup_Create()
    local frame = SQOL_Popup_CreateFrame()
    frame:Hide()
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SQOL_Popup_SavePosition(self)
    end)

    local title = "SMoRG's QoL"
    if type(frame.SetTitle) == "function" then
        frame:SetTitle(title)
    elseif frame.TitleText then
        frame.TitleText:SetText(title)
    else
        local titleText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        titleText:SetPoint("TOP", frame, "TOP", 0, -8)
        titleText:SetText(title)
    end
    if type(frame.SetPortraitToAsset) == "function" then
        frame:SetPortraitToAsset(ICON)
    end
    if frame.SetBackdrop and not frame.CloseButton then
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 },
        })
        local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
    end

    local subtitle = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", frame, "TOPLEFT", 70, -36)
    subtitle:SetJustifyH("LEFT")
    subtitle:SetText(L["Quality-of-life tweaks. Changes apply immediately."] .. "\n" .. L["The custom damage text font only changes after a game client restart."])

    SQOL_Popup_BuildContent(frame)

    local version = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    version:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PADDING_X, 16)
    version:SetText("v" .. SQOL_Popup_GetVersion() .. "  ·  /sqol help")

    local recapButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    recapButton:SetSize(170, 22)
    recapButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PADDING_X, 12)
    recapButton:SetText(L["Adventure Recap"])
    recapButton:SetScript("OnClick", function()
        frame:Hide()
        SQOL.Recap_Command("")
    end)

    -- The floating text starts near the screen center, under this window, so
    -- the window steps aside while the text is moved and comes back on OK.
    if not SQOL.IsClassic then
        local moveButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
        moveButton:SetText(L["Move floating text"])
        local textWidth = type(moveButton.GetTextWidth) == "function" and moveButton:GetTextWidth() or 0
        moveButton:SetSize(math.max(170, textWidth + 24), 22)
        moveButton:SetPoint("RIGHT", recapButton, "LEFT", -8, 0)
        moveButton:SetScript("OnClick", function()
            frame:Hide()
            SQOL.FloatingText_StartMoving(SQOL.OptionsPopup_Open)
        end)
        moveButton:SetScript("OnEnter", function(self)
            SQOL_Popup_ShowTooltip(self, {
                label = L["Move floating text"],
                tooltip = string.format(L["Show a bar where the floating reputation, skill and combat banter text starts. Drag it where you want the text, then click %s. Right-click the bar to put the text back above your character."], OKAY or "Okay"),
            })
        end)
        moveButton:SetScript("OnLeave", SQOL_Popup_HideTooltip)
        frame.moveButton = moveButton

        local restedButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
        restedButton:SetText(L["Characters Summary"])
        local restedWidth = type(restedButton.GetTextWidth) == "function" and restedButton:GetTextWidth() or 0
        restedButton:SetSize(math.max(140, restedWidth + 24), 22)
        restedButton:SetPoint("RIGHT", moveButton, "LEFT", -8, 0)
        restedButton:SetScript("OnClick", function()
            frame:Hide()
            SQOL.RestedXP_Open()
        end)
        restedButton:SetScript("OnEnter", function(self)
            SQOL_Popup_ShowTooltip(self, {
                label = L["Characters Summary"],
                tooltip = L["Show all your characters on this account with their level, professions and rested XP. Each character is saved when you log in, and the window estimates the rest the others have built up since. Also /sqol chars."],
            })
        end)
        restedButton:SetScript("OnLeave", SQOL_Popup_HideTooltip)
    end

    frame:SetScript("OnShow", function()
        for _, control in ipairs(controls) do
            control:Refresh()
        end
    end)

    -- Close with Escape.
    if type(UISpecialFrames) == "table" then
        table.insert(UISpecialFrames, POPUP_NAME)
    end
    return frame
end

------------------------------------------------------------
-- Public API
------------------------------------------------------------
function SQOL.OptionsPopup_Open()
    if not SQOL.DB then return end
    if not popup then
        popup = SQOL_Popup_Create()
    end
    if not popup:IsShown() then
        -- Keep the extra Interface rows and the footer reachable at large UI scales.
        if not SQOL.IsClassic and UIParent.GetHeight and popup.SetScale then
            popup:SetScale(math.min(1, UIParent:GetHeight() * .96 / popup:GetHeight()))
        end
        SQOL_Popup_RestorePosition(popup)
        popup:Show()
    end
end

function SQOL.OptionsPopup_Toggle()
    if popup and popup:IsShown() then
        popup:Hide()
    else
        SQOL.OptionsPopup_Open()
    end
end

-- Keep the window in sync when options change elsewhere (slash commands, reset).
function SQOL.OptionsPopup_Refresh()
    if not popup or not popup:IsShown() then return end
    for _, control in ipairs(controls) do
        control:Refresh()
    end
end

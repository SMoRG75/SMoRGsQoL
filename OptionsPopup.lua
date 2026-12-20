-- The launcher, Settings page and /sqol config share this movable dialog.
local _, SQOL = ...
local L = SQOL.L
local NAME = "SQOL_OptionsPopup"
local Window = SQOL.Window
local WIDTH, SIDE, HEADER = 768, 188, Window.header
local CONTENT, GAP = WIDTH - SIDE - 42, 14
local GOLD, SILVER = Window.gold, Window.silver
local Fill, Label, Height = Window.Fill, Window.Label, Window.Height
local Icon, SetIcon, Highlight = Window.Icon, Window.SetIcon, Window.Highlight
local unpack = unpack or table.unpack
local popup
local pages, controls = {}, {}

local function Tooltip(owner, option)
    owner:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(option.label, 1, 1, 1, 1, true)
        GameTooltip:AddLine(option.tooltip, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    owner:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Checkbox(parent, option, width)
    local box = CreateFrame("CheckButton", nil, parent)
    local mark = Icon(box, 10, 19)
    mark:SetPoint("LEFT", box, "LEFT", 2, 0)
    local label = Label(box, option.label, width - 32)
    label:SetPoint("LEFT", box, "LEFT", 28, 0)
    Highlight(box)
    box:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        if type(PlaySound) == "function" and SOUNDKIT then
            local sound = checked and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF
            if sound then PlaySound(sound) end
        end
        SQOL.SetOption(option.key, checked)
    end)
    function box:Refresh()
        local checked = SQOL.DB[option.key] and true or false
        self:SetChecked(checked)
        SetIcon(mark, checked and 11 or 10)
    end
    return box, math.max(33, Height(label) + 10)
end

-- Keep the full label and the longest translated choice visible, even on clients
-- where the dropdown is a button that cycles through the available values.
local function Dropdown(parent, option, width)
    local row = CreateFrame("Frame", nil, parent)
    row:EnableMouse(true)
    local label = Label(row, option.label)
    local valueWidth = 160
    for _, entry in ipairs(option.values) do
        label:SetText(entry.label)
        valueWidth = math.max(valueWidth, math.ceil(label:GetStringWidth()) + 52)
    end
    valueWidth = math.min(valueWidth, width - 8)
    label:SetText(option.label)
    local stacked = label:GetStringWidth() + valueWidth + 24 > width
    label:SetWidth(stacked and width - 8 or width - valueWidth - 20)
    label:SetWordWrap(true)
    label:SetNonSpaceWrap(true)
    local height = Height(label)
    local ok, button = pcall(CreateFrame, "DropdownButton", nil, row, "WowStyle1DropdownTemplate")
    if ok and button and type(button.SetupMenu) == "function" then
        button:SetWidth(valueWidth)
        button:SetupMenu(function(_, root)
            for _, entry in ipairs(option.values) do
                root:CreateRadio(entry.label,
                    function() return SQOL.DB[option.key] == entry.value end,
                    function() SQOL.SetOption(option.key, entry.value) end)
            end
        end)
        function row:Refresh() button:GenerateMenu() end
    else
        if ok and button then button:Hide() end
        button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        button:SetSize(valueWidth, 24)
        button:SetScript("OnClick", function()
            local value = SQOL.DB[option.key]
            for i, entry in ipairs(option.values) do
                if entry.value == value then
                    SQOL.SetOption(option.key, option.values[i % #option.values + 1].value)
                    return
                end
            end
            SQOL.SetOption(option.key, option.values[1].value)
        end)
        function row:Refresh()
            button:SetText(SQOL.GetOptionValueLabel(option, SQOL.DB[option.key]))
        end
    end
    Tooltip(button, option)
    if stacked then
        label:SetPoint("TOPLEFT", row, "TOPLEFT", 4, -5)
        button:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 4, 5)
        return row, height + 45
    end
    label:SetPoint("LEFT", row, "LEFT", 4, 0)
    button:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    return row, math.max(38, height + 10)
end

local function Control(page, option, width, x, y)
    local create = option.kind == "dropdown" and Dropdown or Checkbox
    local control, height = create(page, option, width)
    control.option = option
    controls[#controls + 1] = control
    control:SetPoint("TOPLEFT", page, "TOPLEFT", x, -y)
    control:SetWidth(width)
    Tooltip(control, option)
    return control, height
end

local function Heading(page, text, y)
    local label = Label(page, text, nil, "GameFontNormal", GOLD)
    label:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -y)
    local width = math.ceil(label:GetStringWidth())
    if width < CONTENT - 24 then
        local rule = Fill(page, "ARTWORK", .55, .45, .27, .7)
        rule:SetPoint("LEFT", label, "RIGHT", 12, 0)
        rule:SetSize(CONTENT - width - 12, 1)
    else
        label:SetWidth(CONTENT)
        label:SetWordWrap(true)
        label:SetNonSpaceWrap(true)
    end
    return y + Height(label) + 5
end

-- A page has a fixed logical width. Each row grows with its tallest translation.
-- Filter before pairing rows, so a hidden option cannot leave an empty heading.
local function BuildPage(page)
    local section, options = page.section, page.options
    local title = Label(page, section.title, CONTENT, "GameFontNormalLarge", GOLD)
    title:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -16)
    local note = Label(page, section.note or L["Quality-of-life tweaks. Changes apply immediately."],
        CONTENT, "GameFontHighlightSmall", SILVER)
    note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    local y = 22 + Height(title) + Height(note)
    local i, group = 1, nil
    while i <= #options do
        local option, nextOption = options[i], options[i + 1]
        if option.group ~= group then
            group = option.group
            y = Heading(page, group, y + 15)
        end
        local pair = section.columns == 2 and nextOption and nextOption.group == group
            and option.kind ~= "dropdown" and nextOption.kind ~= "dropdown"
        local width = pair and (CONTENT - GAP) / 2 or CONTENT
        local first, height = Control(page, option, width, 0, y)
        if pair then
            local second, otherHeight = Control(page, nextOption, width, width + GAP, y)
            height = math.max(height, otherHeight)
            second:SetHeight(height)
            i = i + 1
        end
        first:SetHeight(height)
        y = y + height
        i = i + 1
    end
    page.height = y + 16
    page:SetSize(CONTENT, page.height)
end

-- Keep navigation and actions stationary when a translation needs more room.
local function CreateViewport(frame)
    local scroll = CreateFrame("ScrollFrame", nil, frame)
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", SIDE + 18, -HEADER)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -24, frame.footer)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(CONTENT, 1)
    scroll:SetScrollChild(child)
    local bar = CreateFrame("Slider", nil, frame)
    bar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -7, -HEADER - 12)
    bar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -7, frame.footer + 12)
    bar:SetWidth(11)
    bar:SetOrientation("VERTICAL")
    local track = Fill(bar, "BACKGROUND", .06, .07, .09)
    track:SetAllPoints(bar)
    local thumb = Fill(bar, "ARTWORK", .74, .6, .35)
    thumb:SetSize(7, 36)
    bar:SetThumbTexture(thumb)
    bar:SetScript("OnValueChanged", function(_, value) scroll:SetVerticalScroll(value) end)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        bar:SetValue(math.max(0, math.min(frame.range, bar:GetValue() - delta * 48)))
    end)
    frame.scroll, frame.child, frame.bar = scroll, child, bar
end

local function SelectPage(frame, page)
    for _, entry in ipairs(pages) do
        local selected = entry == page
        entry:SetShown(selected)
        entry.button.fill:SetShown(selected)
        entry.button.stripe:SetShown(selected)
        local color = selected and GOLD or SILVER
        entry.button.label:SetTextColor(unpack(color))
        entry.button.icon:SetVertexColor(unpack(color))
    end
    frame.current = page
    frame.child:SetHeight(page.height)
    frame.range = math.max(0, page.height - frame.viewHeight)
    frame.bar:SetMinMaxValues(0, math.max(1, frame.range))
    frame.bar:SetValue(0)
    frame.bar:SetShown(frame.range > 0)
    frame.scroll:SetVerticalScroll(0)
end

local function Category(frame, page, y)
    local section = page.section
    local button = CreateFrame("Button", nil, frame)
    local width = SIDE - 20
    button.label = Label(button, section.title, width - 46)
    button.label:SetPoint("LEFT", button, "LEFT", 37, 0)
    local height = math.max(40, Height(button.label) + 12)
    button:SetSize(width, height)
    button:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -y)
    button.icon = Icon(button, section.icon, 19)
    button.icon:SetPoint("LEFT", button, "LEFT", 10, 0)
    button.fill = Fill(button, "BACKGROUND", .24, .19, .12)
    button.fill:SetAllPoints(button)
    button.stripe = Fill(button, "ARTWORK", 1, .76, .35)
    button.stripe:SetPoint("LEFT")
    button.stripe:SetSize(3, height)
    Highlight(button)
    button:SetScript("OnClick", function()
        SQOL.DB.PopupCategory = section.id
        SelectPage(frame, page)
    end)
    page.button = button
    return y + height + 4
end

local function BuildPages(frame)
    local page
    SQOL.ForEachOption(function(section, option)
        if not page or page.section ~= section then
            page = CreateFrame("Frame", nil, frame.child)
            page.section, page.options = section, {}
            page:SetPoint("TOPLEFT")
            pages[#pages + 1] = page
        end
        page.options[#page.options + 1] = option
    end)
    local y, tallest = HEADER + 16, 0
    for _, entry in ipairs(pages) do
        y = Category(frame, entry, y)
        BuildPage(entry)
        tallest = math.max(tallest, entry.height)
    end
    local help = Label(frame, "/sqol help", SIDE - 42, "GameFontHighlightSmall", SILVER)
    help:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 22, frame.footer + 18)
    frame.minView = y - HEADER + Height(help) + 36
    frame.preferredView = math.max(frame.minView, math.min(540, tallest))
    frame.viewHeight = frame.preferredView
end

local function Layout(frame)
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    if not SQOL.CanUseValue(width) or not SQOL.CanUseValue(height)
        or type(width) ~= "number" or type(height) ~= "number" or width <= 0 or height <= 0 then return end
    local fixed = HEADER + frame.footer
    local scale = math.min(1, width * .96 / WIDTH, height * .96 / (fixed + frame.minView))
    frame.viewHeight = math.max(frame.minView, math.min(frame.preferredView, math.floor(height * .96 / scale) - fixed))
    frame:SetScale(scale)
    frame:SetSize(WIDTH, fixed + frame.viewHeight)
    if frame:IsShown() and frame.current then SelectPage(frame, frame.current) end
end

local function CreateActions(frame)
    local actions = {}
    local function Add(icon, title, action, tooltip)
        local button = CreateFrame("Button", nil, frame)
        button.image = Icon(button, icon, 18)
        button.image:SetVertexColor(unpack(GOLD))
        button.label = Label(button, title, nil, "GameFontNormal", GOLD)
        button:SetScript("OnClick", function()
            frame:Hide()
            action()
        end)
        if tooltip then Tooltip(button, { label = title, tooltip = tooltip }) end
        actions[#actions + 1] = button
        return button
    end

    if not SQOL.IsClassic then
        frame.charactersButton = Add(3, L["Characters Summary"], SQOL.RestedXP_Open,
            L["Show all your characters on this account with their level, professions and rested XP. Each character is saved when you log in, and the window estimates the rest the others have built up since. Also /sqol chars."])
        frame.moveButton = Add(7, L["Move floating text"], function()
            SQOL.FloatingText_StartMoving(SQOL.OptionsPopup_Open)
        end, string.format(L["Show a bar where the floating reputation, skill and combat banter text starts. Drag it where you want the text, then click %s. Right-click the bar to put the text back above your character."], OKAY or "Okay"))
    end
    frame.recapButton = Add(8, L["Adventure Recap"], function() SQOL.Recap_Command("") end)

    Window.Actions(frame, actions)
end

local function SavePosition(frame)
    frame:StopMovingOrSizing()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    if SQOL.CanUseValue(x) and SQOL.CanUseValue(y) then
        SQOL.DB.PopupPosition = { point, relativePoint, x, y }
    end
end

local function RestorePosition(frame)
    frame:ClearAllPoints()
    local pos = SQOL.DB.PopupPosition
    if type(pos) == "table" and pos[1] then
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    end
end

local function CreatePopup()
    local frame = Window.Create(NAME, WIDTH, nil, SavePosition, Layout)
    CreateActions(frame)
    Window.Background(frame, SIDE)
    CreateViewport(frame)
    BuildPages(frame)
    return frame
end

-- Returning from a summary also restores the scroll offset within the category.
function SQOL.OptionsPopup_Back()
    local page = popup and popup.current
    local offset = popup and popup.bar:GetValue() or 0
    SQOL.OptionsPopup_Open()
    if popup and page == popup.current then
        popup.bar:SetValue(math.min(offset, popup.range))
    end
end

function SQOL.OptionsPopup_Open()
    if not SQOL.DB then return end
    if not popup then popup = CreatePopup() end
    if popup:IsShown() then return end
    local selected = pages[1]
    for _, page in ipairs(pages) do
        if page.section.id == SQOL.DB.PopupCategory then selected = page end
    end
    Layout(popup)
    RestorePosition(popup)
    SelectPage(popup, selected)
    popup:Show()
    SQOL.OptionsPopup_Refresh()
end

function SQOL.OptionsPopup_Toggle()
    if popup and popup:IsShown() then
        popup:Hide()
    else
        SQOL.OptionsPopup_Open()
    end
end

-- Slash commands and resets also update controls on the hidden pages.
function SQOL.OptionsPopup_Refresh()
    if not popup or not popup:IsShown() then return end
    for _, control in ipairs(controls) do control:Refresh() end
end

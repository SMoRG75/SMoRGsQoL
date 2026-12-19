-- Mouse-transparent art on the stock unit buttons. Blizzard retains targeting,
-- menus, unit visibility, aura containers, cast bars and Edit Mode placement.
local _, SQOL = ...
local UI = SQOL.DarkUI
if not UI then return end

local skins, original = {}, {}
local hiddenLayers = {}
local events, targets = CreateFrame("Frame"), CreateFrame("Frame")
local enabled = false

local function Label(frame, size)
    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    local font = text:GetFont()
    if font then text:SetFont(font, size, "OUTLINE") end
    text:SetTextColor(1, 1, 1)
    text:SetShadowOffset(1, -1)
    text:SetWordWrap(false)
    return text
end

local function Bar(parent, mask, texture)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:EnableMouse(false)
    bar:SetStatusBarTexture(texture)
    bar:GetStatusBarTexture():AddMaskTexture(mask)
    return bar
end

local function Build(frame, unit, small)
    local portraitLeft = unit == "player" or small
    local height = small and 29 or (unit == "focus" and 48 or 52)
    local panel = CreateFrame("Frame", nil, frame)
    panel:EnableMouse(false)
    panel:SetPoint("LEFT", frame, "LEFT", 5, 0)
    panel:SetPoint("RIGHT", frame, "RIGHT", -5, 0)
    panel:SetHeight(height)
    local mask = UI.Mask(panel, panel, true)
    local bg = panel:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.075, .074, .09, 1)
    bg:AddMaskTexture(mask)
    local left, right = portraitLeft and height or 0, portraitLeft and 0 or height
    local portrait = panel:CreateTexture(nil, "ARTWORK")
    portrait:SetSize(height, height)
    portrait:SetPoint(portraitLeft and "LEFT" or "RIGHT")
    portrait:AddMaskTexture(mask)
    panel.portrait = portrait
    if not small then
        panel.power = Bar(panel, mask, "Interface\\Buttons\\WHITE8X8")
        panel.power:SetPoint("BOTTOMLEFT", left, 0)
        panel.power:SetPoint("BOTTOMRIGHT", -right, 0)
        panel.power:SetHeight(6)
    end
    panel.health = Bar(panel, mask, UI.media .. "Silver")
    panel.health:SetPoint("TOPLEFT", left, 0)
    panel.health:SetPoint("BOTTOMRIGHT", -right, small and 0 or 6)
    local name = Label(panel.health, 12)
    name:SetPoint("LEFT", 7, 0)
    name:SetJustifyH("LEFT")
    if small then
        name:SetPoint("RIGHT", -5, 0)
    else
        local percent = Label(panel.health, 12)
        percent:SetPoint("RIGHT", -8, 0)
        name:SetPoint("RIGHT", percent, "LEFT", -5, 0)
        panel.percent = percent
    end
    panel.name = name
    UI.Panel(panel, panel, true)
    return panel
end

-- Blizzard animates the status texture's alpha every frame and recolors the
-- target name background on faction changes. Suppress their draw layers on
-- the stock main frames only, leaving child resources and sibling auras live.
local function HideLayer(main, texture, layer)
    if not texture or hiddenLayers[main] then return end
    if main.DisableDrawLayer and main.EnableDrawLayer then
        layer = texture.GetDrawLayer and texture:GetDrawLayer() or layer
        main:DisableDrawLayer(layer)
        hiddenLayers[main] = layer
    else
        UI.Fade(original, texture)
    end
end

local function HideStock(frame, unit, small)
    local player = unit == "player"
    local content = frame.PlayerFrameContent or frame.TargetFrameContent
    local main = content and (content.PlayerFrameContentMain or content.TargetFrameContentMain)
    UI.Fade(original, frame.PlayerFrameContainer or frame.TargetFrameContainer)
    if main then
        UI.Fade(original, main.HealthBarsContainer)
        UI.Fade(original, main.ManaBarArea or main.ManaBar)
        UI.Fade(original, main.LevelBackgroundCircle)
        UI.Fade(original, main.LevelText)
        UI.Fade(original, main.Name)
        if player then
            HideLayer(main, main.StatusTexture, "OVERLAY")
            UI.Fade(original, main.HitIndicator)
        else
            HideLayer(main, main.ReputationColor, "BACKGROUND")
        end
    end
    if player then
        UI.Fade(original, PlayerName)
        UI.Fade(original, PlayerLevelText)
        local context = content and content.PlayerFrameContentContextual
        if context then
            UI.Fade(original, context.AttackIcon)
            UI.Fade(original, context.PlayerPortraitCornerIcon)
            UI.Fade(original, context.PlayerRestLoop)
        end
    end
    if small or not main then
        for _, key in ipairs({ "Portrait", "FrameTexture", "Name", "HealthBar", "ManaBar",
            "portrait", "name", "healthbar", "manabar" }) do
            local region = frame[key]
            if type(region) == "table" then UI.Fade(original, region) end
        end
    end
end

-- Pass restricted combat values directly to Blizzard's display widgets.
local function UpdateHealth(panel, unit)
    local hp, max = UnitHealth(unit), UnitHealthMax(unit)
    panel.health:SetMinMaxValues(0, max)
    panel.health:SetValue(hp)
    if not panel.percent then return end
    if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
        panel.percent:SetFormattedText("%.0f%%", UnitHealthPercent(unit, true, CurveConstants.ScaleTo100))
    elseif SQOL.CanUseValue(hp) and SQOL.CanUseValue(max) and max > 0 then
        panel.percent:SetFormattedText("%.0f%%", 100 * hp / max)
    else
        panel.percent:SetText("")
    end
end

local function UpdatePower(panel, unit)
    if not panel.power then return end
    local max = UnitPowerMax(unit)
    if SQOL.CanUseValue(max) and (not max or max <= 0) then
        panel.power:Hide()
        return
    end
    local kind, token = UnitPowerType(unit)
    local color
    if PowerBarColor and SQOL.CanUseValue(token) and SQOL.CanUseValue(kind) then
        color = PowerBarColor[token] or PowerBarColor[kind]
    end
    if color and color.r then
        panel.power:SetStatusBarColor(color.r, color.g, color.b)
    else
        panel.power:SetStatusBarColor(.06, .34, .64)
    end
    panel.power:SetMinMaxValues(0, max)
    panel.power:SetValue(UnitPower(unit))
    panel.power:Show()
end

-- Prefer the actual NPC plate, including tap and threat colors. Blizzard may
-- hide the plate or restrict its data in instances, so never require access.
local function PlateColor(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate or (plate.IsForbidden and plate:IsForbidden()) then return end
    local frame = plate.UnitFrame or plate.unitFrame
    if not frame or (frame.IsForbidden and frame:IsForbidden()) then return end
    local group = frame.HealthBarsContainer
    local health = frame.healthBar or frame.HealthBar or (group and (group.healthBar or group.HealthBar))
    if health and health.GetStatusBarColor then return health:GetStatusBarColor() end
end

local function ReadableRGB(r, g, b)
    return SQOL.CanUseValue(r) and SQOL.CanUseValue(g) and SQOL.CanUseValue(b)
        and type(r) == "number" and type(g) == "number" and type(b) == "number"
end

local function HealthColor(unit)
    if not UnitIsPlayer then return end
    local player = UnitIsPlayer(unit)
    if not SQOL.CanUseValue(player) then return end
    if not player and unit ~= "player" then
        if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
            local ok, r, g, b = pcall(PlateColor, unit)
            if ok and ReadableRGB(r, g, b) then return r, g, b end
        end
        if UnitSelectionColor then
            local r, g, b = UnitSelectionColor(unit)
            if ReadableRGB(r, g, b) then return r, g, b end
        end
    end
    local color = SQOL.UnitColor(unit)
    if color and ReadableRGB(color.r, color.g, color.b) then return color.r, color.g, color.b end
end

-- Scale all channels equally to preserve the hue and soften bright HDR fills.
local healthBrightness = .70
local function UpdateHealthColor(panel, unit)
    local r, g, b = HealthColor(unit)
    local fill = panel.health:GetStatusBarTexture()
    if r then
        fill:SetTexture("Interface\\Buttons\\WHITE8X8")
        panel.health:SetStatusBarColor(r * healthBrightness, g * healthBrightness, b * healthBrightness)
    else
        fill:SetTexture(UI.media .. "Silver")
        panel.health:SetStatusBarColor(1, 1, 1)
    end
end

local function UpdateUnit(unit)
    local panel = skins[unit]
    if not panel then return end
    if not UnitExists(unit) then
        panel:Hide()
        return
    end
    local name = UnitName(unit)
    if SQOL.CanUseValue(name) and not name then name = UNKNOWN or "?" end
    SetPortraitTexture(panel.portrait, unit)
    if panel.percent then
        local level = UnitLevel(unit)
        if SQOL.CanUseValue(level) and level and level > 0 then
            panel.name:SetFormattedText("%d | %s", level, name)
        else
            panel.name:SetText(name)
        end
    else
        panel.name:SetText(name)
    end
    UpdateHealth(panel, unit)
    UpdatePower(panel, unit)
    if unit == "player" or unit == "target" or unit == "targettarget" then
        UpdateHealthColor(panel, unit)
    end
    panel:Show()
end

local function Attach(frame, unit, small)
    if not frame then return end
    skins[unit] = skins[unit] or Build(frame, unit, small)
    HideStock(frame, unit, small)
    UpdateUnit(unit)
end

local healthEvents = { UNIT_HEALTH = true, UNIT_MAXHEALTH = true }
local powerEvents = { UNIT_POWER_UPDATE = true, UNIT_MAXPOWER = true, UNIT_DISPLAYPOWER = true }
local colorEvents = { UNIT_FACTION = true, UNIT_FLAGS = true, UNIT_THREAT_SITUATION_UPDATE = true }
local colorQueued = false
local function ScheduleTargetColors()
    if colorQueued then return end
    colorQueued = true
    C_Timer.After(0, function()
        colorQueued = false
        if not enabled then return end
        if skins.target and UnitExists("target") then UpdateHealthColor(skins.target, "target") end
        if skins.targettarget and UnitExists("targettarget") then UpdateHealthColor(skins.targettarget, "targettarget") end
    end)
end
local function Register(event)
    -- RegisterUnitEvent accepts at most four units per event and frame.
    events:RegisterUnitEvent(event, "player", "target", "focus")
end

events:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_TARGET_CHANGED" then
        UpdateUnit("target")
        UpdateUnit("targettarget")
    elseif event == "PLAYER_FOCUS_CHANGED" then
        UpdateUnit("focus")
        UpdateUnit("focustarget")
    elseif event == "UNIT_TARGET" then
        UpdateUnit(unit .. "target")
    elseif colorEvents[event] or event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
        ScheduleTargetColors()
    elseif skins[unit] and UnitExists(unit) then
        if healthEvents[event] then
            UpdateHealth(skins[unit], unit)
        elseif powerEvents[event] then
            UpdatePower(skins[unit], unit)
        else
            UpdateUnit(unit)
        end
    end
end)

targets:SetScript("OnEvent", function(_, event, unit)
    if healthEvents[event] and skins[unit] and UnitExists(unit) then
        UpdateHealth(skins[unit], unit)
    else
        UpdateUnit(unit)
    end
end)

function UI.styles.DarkUnitFrames(on)
    if on then
        Attach(PlayerFrame, "player")
        Attach(TargetFrame, "target")
        Attach(FocusFrame, "focus")
        Attach(TargetFrameToT or (TargetFrame and TargetFrame.totFrame), "targettarget", true)
        Attach(FocusFrameToT or (FocusFrame and FocusFrame.totFrame), "focustarget", true)
        SQOL.DarkPlayerFrame = skins.player
        if not enabled then
            for event in pairs(healthEvents) do Register(event) end
            for event in pairs(powerEvents) do Register(event) end
            Register("UNIT_NAME_UPDATE")
            Register("UNIT_LEVEL")
            Register("UNIT_PORTRAIT_UPDATE")
            events:RegisterUnitEvent("UNIT_TARGET", "target", "focus")
            events:RegisterEvent("PLAYER_TARGET_CHANGED")
            events:RegisterEvent("PLAYER_FOCUS_CHANGED")
            for event in pairs(colorEvents) do events:RegisterUnitEvent(event, "target", "targettarget") end
            events:RegisterEvent("NAME_PLATE_UNIT_ADDED")
            events:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
            for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_NAME_UPDATE", "UNIT_PORTRAIT_UPDATE" }) do
                targets:RegisterUnitEvent(event, "targettarget", "focustarget")
            end
        end
    else
        events:UnregisterAllEvents()
        targets:UnregisterAllEvents()
        for _, panel in pairs(skins) do panel:Hide() end
        UI.Restore(original)
        for main, layer in pairs(hiddenLayers) do
            main:EnableDrawLayer(layer)
            hiddenLayers[main] = nil
        end
        SQOL.DarkPlayerFrame = nil
    end
    enabled = on
    SQOL.UpdatePlayerFrameIlvlAnchor()
end

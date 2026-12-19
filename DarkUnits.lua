-- Mouse-transparent art on the stock unit buttons. Blizzard retains targeting,
-- menus, unit visibility, aura containers, cast bars and Edit Mode placement.
local _, SQOL = ...
local UI = SQOL.DarkUI
if not UI then return end
local unpack = unpack or table.unpack

local skins, unitArt, unitLayers = {}, {}, {}
local bossPanels, bossArt, bossLayers = {}, {}, {}
local bossesOn = false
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
    local pet = unit == "pet"
    local boss = unit:match("^boss%d+$")
    local compact = pet or boss
    local portraitLeft = unit == "player" or small or pet
    local height = compact and 38 or small and 29 or (unit == "focus" and 48 or 52)
    local powerHeight = small and 0 or compact and 4 or 6
    local inset, offset = pet and 2 or 5, pet and 2 or 0
    local panel = CreateFrame("Frame", nil, frame)
    panel:EnableMouse(false)
    -- Boss buttons reserve the left edge for side casts and alternate power.
    panel:SetPoint("LEFT", frame, "LEFT", boss and 56 or inset, offset)
    panel:SetPoint("RIGHT", frame, "RIGHT", boss and -72 or -inset, offset)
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
    panel.squarePortrait = unit == "player" or unit == "target"
    if not small then
        panel.power = Bar(panel, mask, "Interface\\Buttons\\WHITE8X8")
        panel.power:SetPoint("BOTTOMLEFT", left, 0)
        panel.power:SetPoint("BOTTOMRIGHT", -right, 0)
        panel.power:SetHeight(powerHeight)
        if unit == "player" then
            -- Build both rows before combat so a form change only moves our own artwork.
            panel.secondary = Bar(panel, mask, "Interface\\Buttons\\WHITE8X8")
            panel.secondary:SetPoint("BOTTOMLEFT", left, 0)
            panel.secondary:SetPoint("BOTTOMRIGHT", -right, 0)
            panel.secondary:SetHeight(powerHeight)
            panel.secondary:Hide()
            panel.powerHeight, panel.powerLeft = powerHeight, left
        end
    end
    panel.health = Bar(panel, mask, UI.media .. "Silver")
    panel.health:SetPoint("TOPLEFT", left, 0)
    panel.health:SetPoint("BOTTOMRIGHT", -right, powerHeight)
    local name = Label(panel.health, compact and 11 or 12)
    if compact then
        -- Stack the two labels to leave room for the name.
        name:SetPoint("TOPLEFT", 3, -4)
        name:SetPoint("TOPRIGHT", -3, -4)
        name:SetJustifyH("CENTER")
        panel.percent = Label(panel.health, 11)
        panel.percent:SetPoint("BOTTOM", 0, 3)
    else
        name:SetPoint("LEFT", 7, 0)
        name:SetJustifyH("LEFT")
        if small then
            name:SetPoint("RIGHT", -5, 0)
        else
            local percent = Label(panel.health, 12)
            percent:SetPoint("RIGHT", -8, 0)
            name:SetPoint("RIGHT", percent, "LEFT", unit == "player" and -24 or -5, 0)
            panel.percent = percent
            if unit == "player" then
                -- Keep the gap stable as the health percentage changes digit count.
                percent:SetText("100%")
                local width = percent:GetStringWidth()
                if SQOL.CanUseValue(width) and type(width) == "number" and width > 0 then
                    percent:SetWidth(math.ceil(width) + 2)
                    percent:SetJustifyH("RIGHT")
                end
                -- A texture without artwork defines the gap between the two labels.
                panel.attackSlot = panel.health:CreateTexture()
                panel.attackSlot:SetPoint("RIGHT", percent, "LEFT", 0, 0)
                panel.attackSlot:SetHeight(1)
            end
        end
    end
    panel.name = name
    local rim = UI.Panel(panel, panel, true)
    if unit == "target" then
        -- Draw above the rim, scaled with Blizzard's 58x58 target portrait.
        panel.dragon = rim:CreateTexture(nil, "OVERLAY", nil, 1)
        panel.dragon:SetScale(height / 58)
        panel.dragon:Hide()
    end
    return panel
end

-- Blizzard animates the status texture's alpha every frame and recolors the
-- target name background on faction changes. Suppress their draw layers on
-- the stock main frames only, leaving child resources and sibling auras live.
local function HideLayer(main, texture, layer, original, hiddenLayers)
    if not texture or hiddenLayers[main] then return end
    if main.DisableDrawLayer and main.EnableDrawLayer then
        layer = texture.GetDrawLayer and texture:GetDrawLayer() or layer
        main:DisableDrawLayer(layer)
        hiddenLayers[main] = layer
    else
        UI.Fade(original, texture)
    end
end

local function HideStock(frame, unit, small, original, hiddenLayers)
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
            HideLayer(main, main.StatusTexture, "OVERLAY", original, hiddenLayers)
            UI.Fade(original, main.HitIndicator)
        else
            HideLayer(main, main.ReputationColor, "BACKGROUND", original, hiddenLayers)
        end
    end
    if player then
        UI.Fade(original, PlayerName)
        UI.Fade(original, PlayerLevelText)
        local context = content and content.PlayerFrameContentContextual
        if context then
            -- Blizzard switches between the crossed swords and the resting animation.
            UI.Fade(original, context.PlayerPortraitCornerIcon)
        end
    end
    if unit == "targettarget" then
        -- Blizzard refreshes the 37x37 portrait behind our 29x29 panel. Alpha alone can be reset.
        HideLayer(frame, frame.Portrait or frame.portrait, "BACKGROUND", original, hiddenLayers)
    end
    if small or not main then
        for _, key in ipairs({ "Portrait", "FrameTexture", "Name", "HealthBar", "ManaBar",
            "portrait", "name", "healthbar", "manabar" }) do
            local region = frame[key]
            if type(region) == "table" then UI.Fade(original, region) end
        end
    end
end

local function RestoreStock(original, hiddenLayers)
    UI.Restore(original)
    for main, layer in pairs(hiddenLayers) do
        main:EnableDrawLayer(layer)
        hiddenLayers[main] = nil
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

local function SetPowerColor(bar, kind, token)
    local color
    if PowerBarColor and SQOL.CanUseValue(token) and SQOL.CanUseValue(kind) then
        color = PowerBarColor[token] or PowerBarColor[kind]
    end
    if color and color.r then
        bar:SetStatusBarColor(color.r, color.g, color.b)
    else
        bar:SetStatusBarColor(.06, .34, .64)
    end
end

local function IsShown(frame)
    local shown = frame:IsShown()
    return SQOL.CanUseValue(shown) and shown
end

local function UpdateAttackSlot(panel)
    -- Center the swords in the unused space. Long or restricted names still
    -- leave a dedicated 24-unit gap before the percentage.
    local name = panel.name
    local width, truncated = name:GetStringWidth(), name:IsTruncated()
    if SQOL.CanUseValue(width) and type(width) == "number" and SQOL.CanUseValue(truncated) and not truncated then
        panel.attackSlot:SetPoint("LEFT", name, "LEFT", width, 0)
    else
        panel.attackSlot:SetPoint("LEFT", name, "RIGHT", 0, 0)
    end
end

-- Only replace a single anchor that we can restore exactly.
local function SingleAnchor(region)
    local count = region:GetNumPoints()
    if not SQOL.CanUseValue(count) or count ~= 1 then return end
    local point = { region:GetPoint(1) }
    for i = 1, 5 do
        if not SQOL.CanUseValue(point[i]) then return end
    end
    if point[1] then return point end
end

local playerIcons = {}
local function RestorePlayerIcon(key)
    local saved = playerIcons[key]
    saved.icon:ClearAllPoints()
    saved.icon:SetPoint(unpack(saved.point, 1, 5))
    playerIcons[key] = nil
end

local function AnchorPlayerIcon(context, key, anchor, relative, edge, y)
    local icon = context and context[key]
    if not SQOL.CanUseTable(icon) then icon = nil end
    if playerIcons[key] and playerIcons[key].icon ~= icon then RestorePlayerIcon(key) end
    if not icon then return end

    -- Save Blizzard's single anchor once, before any Edit Mode refresh.
    if not playerIcons[key] then
        local point = SingleAnchor(icon)
        if not point then return end
        playerIcons[key] = { icon = icon, point = point }
    end
    icon:ClearAllPoints()
    icon:SetPoint(anchor, relative, edge, 0, y)
end

-- Blizzard starts each target aura row 5 units inside FrameTexture, matching
-- our panel inset. Align the hidden texture instead of touching aura buttons.
-- Leave bottom rows alone because the cast bar can be anchored to them.
local auraTexture, auraPoint, auraHookFrame
local function AlignTargetAuras()
    local frame = TargetFrame
    local container = frame and frame.TargetFrameContainer
    local texture = enabled and container and SQOL.CanUseValue(frame.buffsOnTop)
        and frame.buffsOnTop and container.FrameTexture
    if not SQOL.CanUseTable(texture) then texture = nil end
    if auraTexture == texture then return end
    if auraTexture then
        auraTexture:ClearAllPoints()
        auraTexture:SetPoint(unpack(auraPoint, 1, 5))
        auraTexture, auraPoint = nil, nil
    end
    if not texture or (texture.IsForbidden and texture:IsForbidden()) then return end
    local point = SingleAnchor(texture)
    if not point or point[1] ~= "CENTER" or point[2] ~= container or point[3] ~= "CENTER" then return end
    auraTexture, auraPoint = texture, point
    texture:ClearAllPoints()
    texture:SetPoint("LEFT", container, "LEFT", 0, point[5])
end

local function UpdateSecondary(panel)
    local source = panel.secondarySource
    local kind = source and source.powerType
    local area = panel.secondaryArea
    local show = SQOL.CanUseValue(kind) and kind ~= nil and IsShown(source) and (not area or IsShown(area))
    if show ~= IsShown(panel.secondary) then
        local offset = show and panel.powerHeight or 0
        panel.power:SetPoint("BOTTOMLEFT", panel.powerLeft, offset)
        panel.power:SetPoint("BOTTOMRIGHT", 0, offset)
        panel.health:SetPoint("BOTTOMRIGHT", 0, offset + panel.powerHeight)
    end
    if not show then
        panel.secondary:Hide()
        return
    end
    SetPowerColor(panel.secondary, kind, source.powerName)
    panel.secondary:SetMinMaxValues(0, UnitPowerMax("player", kind))
    panel.secondary:SetValue(UnitPower("player", kind))
    panel.secondary:Show()
end

local function AttachSecondary(panel, frame)
    -- Replace only the paired resource bar. Other class mechanics share its parent.
    local source = AlternatePowerBar
    if not source or (source.IsForbidden and source:IsForbidden()) then return end
    UI.Fade(unitArt, source)
    if panel.secondarySource == source then return end
    local content = frame.PlayerFrameContent
    local main = content and content.PlayerFrameContentMain
    panel.secondaryArea = main and main.AlternatePowerBarArea or PlayerFrameAlternatePowerBarArea
    panel.secondarySource = source
    local function Refresh()
        if enabled then UpdateSecondary(panel) end
    end
    source:HookScript("OnShow", Refresh)
    source:HookScript("OnHide", Refresh)
end

local function UpdatePower(panel, unit)
    if not panel.power then return end
    if panel.secondary then UpdateSecondary(panel) end
    local max = UnitPowerMax(unit)
    if SQOL.CanUseValue(max) and (not max or max <= 0) then
        panel.power:Hide()
        return
    end
    SetPowerColor(panel.power, UnitPowerType(unit))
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

local partyUnits = { "player", "party1", "party2", "party3", "party4" }
local function TargetTargetClassColor()
    -- An enemy's target can have a restricted class even in our own party.
    -- Let Blizzard resolve it without indexing a Lua table with a secret.
    if C_ClassColor and C_ClassColor.GetClassColor then
        local _, class = UnitClass("targettarget")
        if not SQOL.CanUseValue(class) then
            local ok, color = pcall(C_ClassColor.GetClassColor, class)
            if ok and SQOL.CanUseTable(color) then
                -- The RGB channels can be passed to the bar even when secret.
                return color, not ReadableRGB(color.r, color.g, color.b)
            end
        end
    end
    -- Older clients may only expose the class on the party token.
    if not UnitIsUnit then return end
    for _, member in ipairs(partyUnits) do
        local ok, same = pcall(UnitIsUnit, "targettarget", member)
        if ok and SQOL.CanUseValue(same) and same then return SQOL.UnitColor(member) end
    end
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
    if not color and player and unit == "targettarget" then
        local restricted
        color, restricted = TargetTargetClassColor()
        if restricted then return color.r, color.g, color.b, true end
    end
    if color and ReadableRGB(color.r, color.g, color.b) then return color.r, color.g, color.b end
end

-- Scale all channels equally to preserve the hue and soften bright HDR fills.
local healthBrightness = .70
local function UpdateHealthColor(panel, unit, nativeColor)
    local r, g, b, restricted = HealthColor(unit)
    local fill = panel.health:GetStatusBarTexture()
    if restricted then
        -- Dim the texture instead of doing arithmetic on display-only channels.
        fill:SetColorTexture(healthBrightness, healthBrightness, healthBrightness, 1)
        panel.health:SetStatusBarColor(r, g, b)
    elseif r then
        fill:SetTexture("Interface\\Buttons\\WHITE8X8")
        panel.health:SetStatusBarColor(r * healthBrightness, g * healthBrightness, b * healthBrightness)
    else
        fill:SetTexture(UI.media .. "Silver")
        if nativeColor then
            -- Arena colors can be restricted. Pass them straight back to the bar.
            panel.health:SetStatusBarColor(unpack(nativeColor))
        else
            panel.health:SetStatusBarColor(1, 1, 1)
        end
    end
end

local function UpdateTargetDragon(panel)
    local dragon = panel.dragon
    local kind = UnitClassification("target")
    if not SQOL.CanUseValue(kind) or (kind ~= "elite" and kind ~= "rare" and kind ~= "rareelite") then
        dragon:Hide()
        return
    end
    -- Retail normally shows only a star for rares. Use its silver dragon too.
    if kind == "rare" and not SQOL.IsForever then kind = "rareelite" end
    local ok, atlas, x, y = pcall(GetBossPortraitFrameData, "target", kind)
    if not ok or not SQOL.CanUseValue(atlas) or type(atlas) ~= "string"
        or not SQOL.CanUseValue(x) or type(x) ~= "number"
        or not SQOL.CanUseValue(y) or type(y) ~= "number" then
        dragon:Hide()
        return
    end
    dragon:SetAtlas(atlas, true)
    -- Blizzard anchors to the container. Its portrait starts 26 left and 19 down.
    dragon:SetPoint("TOPRIGHT", panel.portrait, "TOPRIGHT", 26 + x, 19 + y)
    dragon:Show()
end

local function UpdateUnit(unit, panel)
    panel = panel or skins[unit]
    if not panel then return end
    if not UnitExists(unit) then
        panel:Hide()
        return
    end
    local name = UnitName(unit)
    if SQOL.CanUseValue(name) and not name then name = UNKNOWN or "?" end
    SetPortraitTexture(panel.portrait, unit, panel.squarePortrait)
    if panel.dragon then UpdateTargetDragon(panel) end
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
    if panel.attackSlot then UpdateAttackSlot(panel) end
    UpdateHealthColor(panel, unit)
    panel:Show()
end

local function Attach(frame, unit, small)
    if not frame then return end
    skins[unit] = skins[unit] or Build(frame, unit, small)
    if unit == "player" then
        AttachSecondary(skins[unit], frame)
        local content = frame.PlayerFrameContent
        local context = content and content.PlayerFrameContentContextual
        AnchorPlayerIcon(context, "AttackIcon", "CENTER", skins[unit].attackSlot, "CENTER", 0)
        -- Blizzard selects the leader or guide. Keep both above the portrait,
        -- opposite the item level and movement speed at the right edge.
        AnchorPlayerIcon(context, "LeaderIcon", "BOTTOMLEFT", skins[unit], "TOPLEFT", 3)
        AnchorPlayerIcon(context, "GuideIcon", "BOTTOMLEFT", skins[unit], "TOPLEFT", 3)
    end
    HideStock(frame, unit, small, unitArt, unitLayers)
    UpdateUnit(unit)
end

local healthEvents = { UNIT_HEALTH = true, UNIT_MAXHEALTH = true }
local powerEvents = { UNIT_POWER_UPDATE = true, UNIT_MAXPOWER = true, UNIT_DISPLAYPOWER = true }
local colorEvents = { UNIT_FACTION = true, UNIT_FLAGS = true, UNIT_THREAT_SITUATION_UPDATE = true }
local colorUnits = { "target", "targettarget", "focus", "focustarget" }
local colorQueued = false
local function ScheduleHealthColors()
    if colorQueued then return end
    colorQueued = true
    C_Timer.After(0, function()
        colorQueued = false
        if enabled then
            for _, unit in ipairs(colorUnits) do
                if skins[unit] and UnitExists(unit) then UpdateHealthColor(skins[unit], unit) end
            end
        end
        if bossesOn then
            for unit, panel in pairs(bossPanels) do
                if UnitExists(unit) then UpdateHealthColor(panel, unit) end
            end
        end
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
    elseif event == "GROUP_ROSTER_UPDATE" then
        UpdateUnit("targettarget")
    elseif colorEvents[event] or event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
        ScheduleHealthColors()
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
            events:RegisterUnitEvent("UNIT_CLASSIFICATION_CHANGED", "target")
            events:RegisterUnitEvent("UNIT_TARGET", "target", "focus")
            events:RegisterEvent("PLAYER_TARGET_CHANGED")
            events:RegisterEvent("PLAYER_FOCUS_CHANGED")
            events:RegisterEvent("GROUP_ROSTER_UPDATE")
            for event in pairs(colorEvents) do events:RegisterUnitEvent(event, unpack(colorUnits)) end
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
        for key in pairs(playerIcons) do RestorePlayerIcon(key) end
        RestoreStock(unitArt, unitLayers)
        SQOL.DarkPlayerFrame = nil
    end
    enabled = on
    if on and TargetFrame and TargetFrame.UpdateSystemSettingBuffsOnTop and auraHookFrame ~= TargetFrame then
        auraHookFrame = TargetFrame
        hooksecurefunc(TargetFrame, "UpdateSystemSettingBuffsOnTop", function()
            if enabled and not InCombatLockdown() then AlignTargetAuras() end
        end)
    end
    AlignTargetAuras()
    SQOL.UpdatePlayerFrameIlvlAnchor()
end

-- Prepare the art before combat. Blizzard owns visibility and reuses the same
-- buttons when an encounter changes phases or introduces additional bosses.
local bossEvents = CreateFrame("Frame")
local function RefreshBoss(unit, panel)
    if not bossesOn then return end
    if BossTargetFrameContainer and BossTargetFrameContainer.isInEditMode and not UnitExists(unit) then
        UpdateUnit("player", panel)
    else
        UpdateUnit(unit, panel)
    end
end

bossEvents:SetScript("OnEvent", function(_, event)
    if event == "INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
        for unit, panel in pairs(bossPanels) do RefreshBoss(unit, panel) end
    else
        ScheduleHealthColors()
    end
end)

local function AttachBoss(frame, unit)
    local panel = bossPanels[unit]
    if not panel then
        panel = Build(frame, unit, false)
        bossPanels[unit] = panel
        frame:HookScript("OnShow", function() RefreshBoss(unit, panel) end)
        panel:SetScript("OnEvent", function(_, event)
            if not panel:IsShown() or not UnitExists(unit) then
                RefreshBoss(unit, panel)
            elseif healthEvents[event] then
                UpdateHealth(panel, unit)
            elseif powerEvents[event] then
                UpdatePower(panel, unit)
            elseif colorEvents[event] then
                ScheduleHealthColors()
            else
                RefreshBoss(unit, panel)
            end
        end)
    end
    -- Per-button listeners avoid the four-unit limit of RegisterUnitEvent.
    for event in pairs(healthEvents) do panel:RegisterUnitEvent(event, unit) end
    for event in pairs(powerEvents) do panel:RegisterUnitEvent(event, unit) end
    for event in pairs(colorEvents) do panel:RegisterUnitEvent(event, unit) end
    for _, event in ipairs({ "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_PORTRAIT_UPDATE", "UNIT_TARGETABLE_CHANGED" }) do
        panel:RegisterUnitEvent(event, unit)
    end
    HideStock(frame, unit, false, bossArt, bossLayers)
    local content = frame.TargetFrameContent
    local context = content and content.TargetFrameContentContextual
    UI.Fade(bossArt, context and context.HighLevelTexture)
    RefreshBoss(unit, panel)
end

function UI.styles.DarkBossFrames(on)
    bossesOn = on
    if not on then
        if not next(bossPanels) then return end
        bossEvents:UnregisterAllEvents()
        for _, panel in pairs(bossPanels) do
            panel:UnregisterAllEvents()
            panel:Hide()
        end
        RestoreStock(bossArt, bossLayers)
        return
    end
    UI.ForEachBossFrame(AttachBoss)
    if next(bossPanels) then
        bossEvents:RegisterEvent("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
        bossEvents:RegisterEvent("NAME_PLATE_UNIT_ADDED")
        bossEvents:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    end
end

-- The player's own pet is a separate secure button. Blizzard can reassign it
-- to the player in a vehicle, so only replace the art while it shows a pet.
local petEvents, petArt = CreateFrame("Frame"), {}
local petPanel, petOwner, petOn, petMood

-- Blizzard swaps the atlas on UNIT_HAPPINESS and owns the tooltip. Keep both
-- textures inside the icon so they follow its visibility and Edit Mode scale.
local function StylePetHappiness(frame)
    local icon
    if SQOL.CanUseTable(frame) and not (frame.IsForbidden and frame:IsForbidden())
        and frame.CreateTexture and frame.CreateMaskTexture and SQOL.CanUseTable(frame.Texture) then
        icon = frame.Texture
    end
    if petMood and petMood.icon ~= icon then
        petMood.background:Hide()
        petMood.rim:Hide()
    end
    if not icon then return end
    if not petMood or petMood.icon ~= icon then
        local bg = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
        bg:SetAllPoints(icon)
        bg:SetColorTexture(.025, .032, .046, 1)
        bg:AddMaskTexture(UI.Mask(frame, icon))
        local rim = frame:CreateTexture(nil, "OVERLAY")
        rim:SetTexture(UI.media .. "Rim")
        rim:SetTexCoord(3/64, 61/64, 3/64, 61/64)
        rim:SetAllPoints(icon)
        petMood = { icon = icon, background = bg, rim = rim }
    end
    petMood.background:Show()
    petMood.rim:Show()
end

local function RestorePet()
    if petPanel then petPanel:Hide() end
    StylePetHappiness(nil)
    UI.Restore(petArt)
end

local function RefreshPet()
    if not petOn or not petPanel then return end
    local unit = petOwner.unit
    if not SQOL.CanUseValue(unit) or (unit and unit ~= "pet") or not UnitExists("pet") then
        RestorePet()
        return
    end
    UI.Fade(petArt, petOwner.Portrait or PetPortrait)
    UI.Fade(petArt, PetFrameTexture)
    UI.Fade(petArt, PetFrameHealthBar)
    UI.Fade(petArt, PetFrameManaBar)
    UI.Fade(petArt, PetFrameFlash)
    UI.Fade(petArt, PetAttackModeTexture)
    -- Combat feedback animates the text's own alpha. Fade its label holder
    -- instead, leaving the aura container and happiness indicator visible.
    local labels = PetHitIndicator and PetHitIndicator:GetParent()
    if labels and labels ~= petOwner then
        UI.Fade(petArt, labels)
    else
        UI.Fade(petArt, PetHitIndicator)
    end
    UI.Fade(petArt, PetName)
    StylePetHappiness(PetFrameHappiness)
    UpdateUnit("pet", petPanel)
end

petEvents:SetScript("OnEvent", function(_, event)
    if not petPanel then return end
    if not petPanel:IsShown() or not UnitExists("pet") then
        RefreshPet()
    elseif healthEvents[event] then
        UpdateHealth(petPanel, "pet")
    elseif powerEvents[event] then
        UpdatePower(petPanel, "pet")
    else
        RefreshPet()
    end
end)

function UI.styles.DarkPetFrame(on)
    if not on then
        if petOn then petEvents:UnregisterAllEvents() end
        petOn = false
        RestorePet()
        return
    end
    if not PetFrame or (PetFrame.IsForbidden and PetFrame:IsForbidden()) then return end
    if petOwner ~= PetFrame then
        RestorePet()
        petOwner = PetFrame
        petPanel = Build(petOwner, "pet", false)
        if petOwner.Update then hooksecurefunc(petOwner, "Update", RefreshPet) end
    end
    if not petOn then
        petEvents:RegisterUnitEvent("UNIT_PET", "player")
        petEvents:RegisterUnitEvent("UNIT_ENTERED_VEHICLE", "player")
        petEvents:RegisterUnitEvent("UNIT_EXITED_VEHICLE", "player")
        petEvents:RegisterEvent("PET_UI_UPDATE")
        for event in pairs(healthEvents) do petEvents:RegisterUnitEvent(event, "pet") end
        for event in pairs(powerEvents) do petEvents:RegisterUnitEvent(event, "pet") end
        for _, event in ipairs({ "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_PORTRAIT_UPDATE", "UNIT_FACTION", "UNIT_FLAGS" }) do
            petEvents:RegisterUnitEvent(event, "pet")
        end
    end
    petOn = true
    RefreshPet()
end

-- Keep Blizzard's health bars, heal predictions, role icons and auras.
-- Separate caches let each layout restore its own artwork independently.
local partySkins, raidSkins, arenaSkins = {}, {}, {}
local layoutHooks = {}
local partyEvents = CreateFrame("Frame")
local partyOn, partyQueued = false, false

local function MemberUnit(frame, group)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) then return end
    -- The raid container also enumerates compact party and arena groups.
    if group == "raid" and (not CompactRaidGroupTypeEnum or frame.groupType ~= CompactRaidGroupTypeEnum.Raid
        or frame.inUse == false) then return end
    local unit = frame.overrideUnit
    if not SQOL.CanUseValue(unit) then return end
    if unit == nil then unit = frame.unit end
    if not SQOL.CanUseValue(unit) then return end
    if unit == nil then unit = frame.unitToken end
    if not SQOL.CanUseValue(unit) or type(unit) ~= "string" then return end
    -- Edit Mode fills empty arena slots with the player.
    if group == "arena" then
        if unit == "player" or unit:match("^arena%d+$") then return unit end
        return
    end
    if unit == "player" or unit:match("^party[1-4]$") then return unit end
    if group == "raid" and unit:match("^raid%d+$") then return unit end
end

local function TintMember(skin)
    local unit = MemberUnit(skin.frame, skin.group)
    if not unit or not UnitExists(unit) then return end
    skin.tinting = true
    UpdateHealthColor(skin, unit, skin.group == "arena" and skin.color)
    skin.tinting = false
end

local function RestoreMember(skin)
    if not skin.active then return end
    local frame = skin.frame
    if frame.IsForbidden and frame:IsForbidden() then return end
    skin.active = false
    skin.background:Hide()
    skin.rim:Hide()
    UI.Restore(skin.art)
    if skin.portraitMask then
        frame.Portrait:RemoveMaskTexture(skin.portraitMask)
        frame.Portrait:AddMaskTexture(frame.PortraitMask)
    end
    if skin.compact then skin.fill:RemoveMaskTexture(skin.mask) end
    if skin.atlas then skin.fill:SetAtlas(skin.atlas) else skin.fill:SetTexture(skin.texture) end
    skin.health:SetStatusBarColor(unpack(skin.color))
end

local function BuildMember(frame, health, compact)
    local bg = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
    if compact then
        bg:SetAllPoints(frame)
    else
        -- Leave the space below the portrait free for pets and auras.
        bg:SetPoint("TOPLEFT", 2, -2)
        bg:SetPoint("BOTTOMRIGHT", -1, 9)
    end
    bg:SetColorTexture(.075, .074, .09, 1)
    local mask = UI.Mask(frame, bg, true)
    bg:AddMaskTexture(mask)
    local skin = { frame = frame, health = health, background = bg, mask = mask,
        compact = compact, rim = UI.Panel(frame, bg, true, 1, true), art = {} }
    if not compact and frame.Portrait and frame.PortraitMask then
        skin.portraitMask = UI.Mask(frame, frame.Portrait)
    end
    -- Remember the latest Blizzard color as members change. Hook only this bar.
    hooksecurefunc(health, "SetStatusBarColor", function(bar)
        if not skin.active or skin.tinting then return end
        skin.color = { bar:GetStatusBarColor() }
        TintMember(skin)
    end)
    if not compact and frame.UpdateArt then
        hooksecurefunc(frame, "UpdateArt", function()
            if skin.active and skin.fill:GetAtlas() then
                skin.atlas, skin.texture = skin.fill:GetAtlas(), skin.fill:GetTexture()
                TintMember(skin)
            end
        end)
    end
    return skin
end

local function SkinMember(frame, compact, group)
    if not MemberUnit(frame, group) then return end
    local container = frame.HealthBarContainer
    local health = compact and frame.healthBar or (container and container.HealthBar) or frame.HealthBar
    if not health or not health.GetStatusBarTexture or not health:GetStatusBarTexture() then return end
    local cache = group == "arena" and arenaSkins or group == "raid" and raidSkins or partySkins
    local skin = cache[frame] or BuildMember(frame, health, compact)
    cache[frame] = skin
    skin.group = group
    skin.used = true
    if not skin.active then
        skin.fill = health:GetStatusBarTexture()
        skin.atlas, skin.texture = skin.fill:GetAtlas(), skin.fill:GetTexture()
        skin.color = { health:GetStatusBarColor() }
        if skin.portraitMask then
            frame.Portrait:RemoveMaskTexture(frame.PortraitMask)
            frame.Portrait:AddMaskTexture(skin.portraitMask)
        end
        if compact then skin.fill:AddMaskTexture(skin.mask) end
        skin.active = true
    end
    if compact then
        UI.Fade(skin.art, frame.background)
    else
        UI.Fade(skin.art, frame.Texture)
        UI.Fade(skin.art, frame.VehicleTexture)
        UI.Fade(skin.art, frame.Flash)
        UI.Fade(skin.art, frame.PartyMemberOverlay and frame.PartyMemberOverlay.Status)
    end
    UI.Font(skin.art, frame.Name or frame.name, nil, 1, 1, 1)
    skin.background:Show()
    skin.rim:Show()
    TintMember(skin)
end

local function RestoreUnused(cache)
    for _, skin in pairs(cache) do
        if not skin.used then RestoreMember(skin) end
        skin.used = nil
    end
end

local function RefreshParty()
    if not partyOn or partyQueued then return end
    partyQueued = true
    C_Timer.After(0, function()
        partyQueued = false
        UI.Apply("DarkPartyFrames")
    end)
end

local function HookLayout(owner, method, refresh)
    if owner and owner[method] and not layoutHooks[owner] then
        hooksecurefunc(owner, method, refresh)
        layoutHooks[owner] = true
    end
end

partyEvents:SetScript("OnEvent", RefreshParty)
function UI.styles.DarkPartyFrames(on)
    partyOn = on
    if on then
        partyEvents:RegisterEvent("GROUP_ROSTER_UPDATE")
        partyEvents:RegisterUnitEvent("UNIT_CONNECTION", "party1", "party2", "party3", "party4")
        partyEvents:RegisterUnitEvent("UNIT_NAME_UPDATE", "party1", "party2", "party3", "party4")
        HookLayout(PartyFrame, "InitializePartyMemberFrames", RefreshParty)
        -- Edit Mode can create the compact layout after the option is enabled.
        if not CompactPartyFrame and CompactPartyFrame_Generate and not layoutHooks.party then
            hooksecurefunc("CompactPartyFrame_Generate", RefreshParty)
            layoutHooks.party = true
        end
        HookLayout(CompactPartyFrame, "RefreshMembers", RefreshParty)
        for i = 1, 4 do SkinMember(SQOL.GetPartyMemberFrame(i), false) end
        local members = CompactPartyFrame and CompactPartyFrame.memberUnitFrames
        for i = 1, 5 do SkinMember(members and members[i] or _G["CompactPartyFrameMember" .. i], true) end
    else
        partyEvents:UnregisterEvent("GROUP_ROSTER_UPDATE")
        partyEvents:UnregisterEvent("UNIT_CONNECTION")
        partyEvents:UnregisterEvent("UNIT_NAME_UPDATE")
    end
    RestoreUnused(partySkins)
end

local raidEvents = CreateFrame("Frame")
local raidOn, raidQueued
local function RefreshRaid()
    if not raidOn or raidQueued then return end
    -- Individual groups assign their units during the same roster event.
    raidQueued = true
    C_Timer.After(0, function()
        raidQueued = false
        UI.Apply("DarkRaidFrames")
    end)
end

local function SkinRaidMember(frame)
    SkinMember(frame, true, "raid")
end

raidEvents:SetScript("OnEvent", RefreshRaid)
function UI.styles.DarkRaidFrames(on)
    raidOn = on
    if on then
        raidEvents:RegisterEvent("GROUP_ROSTER_UPDATE")
        local container = CompactRaidFrameContainer
        if container and container.ApplyToFrames then
            HookLayout(container, "LayoutFrames", RefreshRaid)
            -- Includes individual frames and members of the eight raid groups.
            -- Mini frames (pets and tank targets) use a separate list.
            container:ApplyToFrames("normal", SkinRaidMember)
        end
    else
        raidEvents:UnregisterEvent("GROUP_ROSTER_UPDATE")
    end
    RestoreUnused(raidSkins)
end

-- Before the gates open and during stealth, Blizzard shows separate frames
-- with a texture instead of a health bar. Shade it without reading hidden specs.
local arenaExtras = {}
local function SkinArenaExtra(frame)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) or not frame.BarTexture then return end
    local skin = arenaExtras[frame]
    if not skin then
        local shade = frame:CreateTexture(nil, "BORDER", nil, 1)
        shade:SetAllPoints(frame.BarTexture)
        shade:SetColorTexture(0, 0, 0, 1 - healthBrightness)
        local mask = UI.Mask(frame, frame, true)
        shade:AddMaskTexture(mask)
        skin = { shade = shade, mask = mask, rim = UI.Panel(frame, frame, true, 1, true), art = {} }
        arenaExtras[frame] = skin
    end
    if not skin.active then
        frame.BarTexture:AddMaskTexture(skin.mask)
        if frame.BackgroundTexture then frame.BackgroundTexture:AddMaskTexture(skin.mask) end
        skin.active = true
    end
    UI.Font(skin.art, frame.NameText or frame.SpecNameText, nil, 1, 1, 1)
    UI.Font(skin.art, frame.ClassNameText, nil, 1, 1, 1)
    skin.shade:Show()
    skin.rim:Show()
    skin.used = true
end

local arenaEvents = CreateFrame("Frame")
arenaEvents:SetScript("OnEvent", function()
    -- An opponent can become visible in combat without a layout change.
    for _, skin in pairs(arenaSkins) do
        if skin.active then TintMember(skin) end
    end
end)

function UI.styles.DarkArenaFrames(on)
    local arena = on and UI.GetArenaFrame()
    if arena then
        arenaEvents:RegisterEvent("ARENA_OPPONENT_UPDATE")
        local prep = arena.PreMatchFramesContainer
        for i, frame in ipairs(arena.memberUnitFrames or {}) do
            SkinMember(frame, true, "arena")
            SkinArenaExtra(prep and prep.preMatchUnitFrames and prep.preMatchUnitFrames[i])
            SkinArenaExtra(arena.stealthedUnitFrames and arena.stealthedUnitFrames[i])
        end
    else
        arenaEvents:UnregisterEvent("ARENA_OPPONENT_UPDATE")
    end
    RestoreUnused(arenaSkins)
    for frame, skin in pairs(arenaExtras) do
        if skin.active and not skin.used and not (frame.IsForbidden and frame:IsForbidden()) then
            skin.active = false
            skin.shade:Hide()
            skin.rim:Hide()
            frame.BarTexture:RemoveMaskTexture(skin.mask)
            if frame.BackgroundTexture then frame.BackgroundTexture:RemoveMaskTexture(skin.mask) end
            UI.Restore(skin.art)
        end
        skin.used = nil
    end
end

local ADDON_NAME, SQOL = ...
local L = SQOL.L

------------------------------------------------------------
-- PlayerFrame: show equipped iLvl
------------------------------------------------------------
SQOL._ilvlRetryPending = false
SQOL._playerFrameHooked = false
SQOL._ilvlEnsureRetryPending = false

SQOL._lastSpeedPct = nil

SQOL._cachedIlvlText = "--"
SQOL._cachedIlvlMissingInfo = false
SQOL._cachedIlvlAt = 0

SQOL._lastStatLineText = nil

local function SQOL_GetEquippedItemLevel()
    if type(GetAverageItemLevel) == "function" then
        local avg, equipped = GetAverageItemLevel()
        if type(equipped) == "number" and equipped > 0 then
            return equipped
        end
        if type(avg) == "number" and avg > 0 then
            return avg
        end
    end

    local function getItemLevelFromLink(link)
        if C_Item and type(C_Item.GetDetailedItemLevelInfo) == "function" then
            return C_Item.GetDetailedItemLevelInfo(link)
        end
        local legacy = rawget(_G, "GetDetailedItemLevelInfo")
        if type(legacy) == "function" then
            return legacy(link)
        end
        return nil
    end

    local total, count = 0, 0
    local missingInfo = false

    for slot = 1, 17 do
        if slot ~= 4 then -- skip shirt slot
            local link = GetInventoryItemLink("player", slot)
            if link then
                local ilvl = getItemLevelFromLink(link)
                if ilvl then
                    total = total + ilvl
                    count = count + 1
                else
                    missingInfo = true
                end
            end
        end
    end

    if count == 0 then
        return nil
    end

    return (total / count), missingInfo
end

local function SQOL_RefreshIlvlCache(force)
    if not SQOL.DB or not SQOL.DB.ShowItemLevel then return end
    local now = (type(GetTime) == "function") and GetTime() or 0
    if not force and (now - (SQOL._cachedIlvlAt or 0)) < 1.5 then
        return
    end

    local ilvl, missingInfo = SQOL_GetEquippedItemLevel()
    if type(ilvl) == "number" then
        SQOL._cachedIlvlText = string.format("%.1f", ilvl)
    else
        SQOL._cachedIlvlText = "--"
    end

    SQOL._cachedIlvlMissingInfo = (missingInfo == true)
    SQOL._cachedIlvlAt = now
end

-- Returns movement speed as a percentage of normal run speed (100% = base).
-- Note: GetUnitSpeed() returns 0 when standing still; we keep the last non-zero value as fallback.
local function SQOL_GetMovementSpeedPercent()
    local baseRunSpeed = 7 -- yards/sec (100% run speed)

    if type(GetUnitSpeed) ~= "function" then
        return nil
    end

    local speed = GetUnitSpeed("player")
    if type(speed) ~= "number" then
        return nil
    end

    if not SQOL.CanUseValue(speed) then
        return SQOL._lastSpeedPct
    end

    -- When standing still, speed is 0; keep the last known non-zero value.
    if speed <= 0 then
        return SQOL._lastSpeedPct
    end

    local pct = (speed / baseRunSpeed) * 100
    SQOL._lastSpeedPct = pct
    return pct
end

function SQOL.UpdateCharacterIlvlText(forceIlvlRefresh)
    if SQOL.DB and (not SQOL.DB.ShowItemLevel and not SQOL.DB.ShowMovementSpeed) then
        if SQOL.iLvlHolder then SQOL.iLvlHolder:Hide() end
        return
    end
    if not SQOL.iLvlText then return end

    -- Keep iLvl cached so speed polling is cheap.
    SQOL_RefreshIlvlCache(forceIlvlRefresh == true)

    if SQOL.DB.ShowItemLevel and SQOL._cachedIlvlMissingInfo and not SQOL._ilvlRetryPending then
        SQOL._ilvlRetryPending = true
        C_Timer.After(0.5, function()
            SQOL._ilvlRetryPending = false
            SQOL_RefreshIlvlCache(true)
            SQOL.UpdateCharacterIlvlText(true)
        end)
    end

    local speedPct = SQOL.DB.ShowMovementSpeed and SQOL_GetMovementSpeedPercent() or nil

    local ilvlText = SQOL._cachedIlvlText or "--"
    local speedText
    if type(speedPct) == "number" then
        speedText = string.format("%d%%", math.floor(speedPct + 0.5))
    else
        speedText = "--"
    end

    local parts = {}
    if SQOL.DB.ShowItemLevel then parts[#parts + 1] = L["iLvl:"] .. " " .. ilvlText end
    if SQOL.DB.ShowMovementSpeed then parts[#parts + 1] = L["Spd:"] .. " " .. speedText end
    local line = table.concat(parts, "  ")
    if SQOL._lastStatLineText ~= line then
        SQOL._lastStatLineText = line
        SQOL.iLvlText:SetText(line)
    end
end

local function SQOL_GetPlayerPortraitFrame(playerFrame)
    if not playerFrame then return nil end

    local portrait = rawget(_G, "PlayerPortrait") or rawget(_G, "PlayerFramePortrait")
    if portrait then return portrait end

    local container = rawget(playerFrame, "PlayerFrameContainer")
    local containerPortrait = container and (rawget(container, "PlayerPortrait") or rawget(container, "Portrait"))
    if containerPortrait then return containerPortrait end

    local content = rawget(playerFrame, "PlayerFrameContent")
    local main = content and rawget(content, "PlayerFrameContentMain")
    portrait = main and rawget(main, "Portrait")
    if portrait then return portrait end

    portrait = rawget(playerFrame, "portrait")
    return portrait
end

local function SQOL_GetPlayerHealthBarFrame(playerFrame)
    if not playerFrame then return nil end

    local globalHealth = rawget(_G, "PlayerFrameHealthBar")
    if globalHealth then return globalHealth end

    local container = rawget(playerFrame, "PlayerFrameContainer")
    local containerHealth = container and (rawget(container, "HealthBar") or rawget(container, "PlayerFrameHealthBar"))
    if containerHealth then return containerHealth end

    local content = rawget(playerFrame, "PlayerFrameContent")
    local main = content and rawget(content, "PlayerFrameContentMain")
    local healthBarsContainer = main and rawget(main, "HealthBarsContainer")
    local mainHealth = healthBarsContainer and (rawget(healthBarsContainer, "HealthBar") or rawget(healthBarsContainer, "PlayerFrameHealthBar"))
    if mainHealth then return mainHealth end

    local fallback = rawget(playerFrame, "healthbar") or rawget(playerFrame, "HealthBar")
    return fallback
end

function SQOL.UpdatePlayerFrameIlvlAnchor()
    if not SQOL.iLvlHolder or not SQOL.iLvlText then
        return false
    end

    if SQOL.DB and (not SQOL.DB.ShowItemLevel and not SQOL.DB.ShowMovementSpeed) then
        SQOL.iLvlHolder:Hide()
        return true
    end

    local playerFrame = rawget(_G, "PlayerFrame")
    if not playerFrame then
        SQOL.iLvlHolder:Hide()
        return false
    end

    SQOL.iLvlHolder:ClearAllPoints()
    SQOL.iLvlHolder:SetSize(240, 14)
    SQOL.iLvlText:SetWidth(240)

    local levelText = rawget(_G, "PlayerLevelText")
        or rawget(playerFrame, "PlayerLevelText")
        or (playerFrame and playerFrame.PlayerLevelText)
    -- WoW Forever and the Classic clients keep the classic player frame, where
    -- PlayerLevelText sits in the portrait badge instead of above the name.
    local classicFrame = SQOL.IsForever or SQOL.IsClassic
    local classicHealthBar = classicFrame and SQOL_GetPlayerHealthBarFrame(playerFrame)

    if SQOL.DarkPlayerFrame then
        SQOL.iLvlHolder:SetPoint("BOTTOMRIGHT", SQOL.DarkPlayerFrame, "TOPRIGHT", 0, 3)
    elseif classicHealthBar and classicHealthBar.GetCenter then
        -- Classic player frame: above the name box like in Retail, right-aligned
        -- with the bars. The box sits right on top of the health bar, so clear its
        -- height. The holder lives on UIParent, so convert the offset to follow
        -- Edit Mode's frame size.
        -- The Classic clients' frame art reaches higher above the name than Forever's.
        local barScale, holderScale = classicHealthBar:GetEffectiveScale(), SQOL.iLvlHolder:GetEffectiveScale()
        local frameScale = 1
        if SQOL.CanUseValue(barScale) and SQOL.CanUseValue(holderScale)
            and type(barScale) == "number" and type(holderScale) == "number" and holderScale > 0 then
            frameScale = barScale / holderScale
        end
        local nameBoxHeight = SQOL.IsClassic and 20 or 16
        SQOL.iLvlHolder:SetPoint("BOTTOMRIGHT", classicHealthBar, "TOPRIGHT", 0, nameBoxHeight * frameScale)
    elseif not classicFrame and levelText and levelText.GetCenter then
        -- Retail: just above the name/level row, right-aligned with the level.
        -- Beside the level it collides with long names, and under the bars it
        -- collides with druid mana and class resources (soul shards, runes...).
        SQOL.iLvlHolder:SetPoint("BOTTOMRIGHT", levelText, "TOPRIGHT", 0, 2)
    else
        local healthBar = SQOL_GetPlayerHealthBarFrame(playerFrame)
        local portrait = SQOL_GetPlayerPortraitFrame(playerFrame)

        if healthBar and healthBar.GetCenter then
            -- Fallback: top-right of HP bar, shifted left to keep clear of the level badge.
            SQOL.iLvlHolder:SetPoint("TOPRIGHT", healthBar, "TOPRIGHT", -110, 10)
        elseif portrait and portrait.GetCenter then
            SQOL.iLvlHolder:SetPoint("BOTTOM", portrait, "BOTTOM", 0, 4)
        else
            SQOL.iLvlHolder:SetPoint("TOPLEFT", playerFrame, "TOPLEFT", 70, -22)
        end
    end

    local shown = playerFrame.IsShown and playerFrame:IsShown()
    if SQOL.CanUseValue(shown) and shown then
        SQOL.iLvlHolder:Show()
    else
        SQOL.iLvlHolder:Hide()
    end

    return true
end

local function SQOL_EnsurePlayerFrameIlvlUI()
    local playerFrame = rawget(_G, "PlayerFrame")
    if not playerFrame then
        return false
    end

    -- Don't build or show the line when both fields are disabled.
    if SQOL.DB and (not SQOL.DB.ShowItemLevel and not SQOL.DB.ShowMovementSpeed) then
        if SQOL.iLvlHolder then SQOL.iLvlHolder:Hide() end
        return true
    end

    if not SQOL.iLvlHolder then
        SQOL.iLvlHolder = CreateFrame("Frame", "SQOL_PlayerFrameIlvlHolder", UIParent)
        SQOL.iLvlHolder:SetSize(240, 14)
        SQOL.iLvlHolder:SetFrameStrata("MEDIUM")
        SQOL.iLvlHolder:Hide()
    end

    if not SQOL.iLvlText then
        SQOL.iLvlText = SQOL.iLvlHolder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        SQOL.iLvlText:SetPoint("CENTER", SQOL.iLvlHolder, "CENTER", 0, 0)
        SQOL.iLvlText:SetJustifyH("RIGHT")
        SQOL.iLvlText:SetWidth(240)
        SQOL.iLvlText:SetWordWrap(false)
        if SQOL.iLvlText.SetMaxLines then SQOL.iLvlText:SetMaxLines(1) end
        SQOL._lastStatLineText = nil
        SQOL.iLvlText:SetText("")
    end

    if not SQOL._playerFrameHooked and playerFrame.HookScript then
        SQOL._playerFrameHooked = true
        playerFrame:HookScript("OnShow", function()
            SQOL.UpdatePlayerFrameIlvlAnchor()
            SQOL.UpdateCharacterIlvlText(true)
        end)
        playerFrame:HookScript("OnHide", function()
            if SQOL.iLvlHolder then SQOL.iLvlHolder:Hide() end
        end)
        if (SQOL.IsForever or SQOL.IsClassic) and playerFrame.SetScale then
            -- Edit Mode's Frame Size changes the scale; the classic offset follows it.
            hooksecurefunc(playerFrame, "SetScale", SQOL.UpdatePlayerFrameIlvlAnchor)
        end
    end

    -- Poll speed periodically so we still show a meaningful value even when movement events are missed.
    if not SQOL._speedPoller then
        SQOL._speedPoller = CreateFrame("Frame", nil, SQOL.iLvlHolder)
        SQOL._speedPoller._elapsed = 0
        SQOL._speedPoller:SetScript("OnUpdate", function(self, elapsed)
            if not SQOL.DB or not SQOL.DB.ShowMovementSpeed then return end
            self._elapsed = (self._elapsed or 0) + (elapsed or 0)
            if self._elapsed < 0.20 then return end
            self._elapsed = 0

            if SQOL.iLvlHolder and SQOL.iLvlHolder.IsShown and SQOL.iLvlHolder:IsShown() then
                SQOL.UpdateCharacterIlvlText(false)
            end
        end)
    end

    SQOL.UpdatePlayerFrameIlvlAnchor()
    SQOL.UpdateCharacterIlvlText(true)
    return true
end

function SQOL.TryEnsurePlayerFrameIlvlUI(retries)
    retries = retries or 0
    if SQOL_EnsurePlayerFrameIlvlUI() then
        return
    end

    if retries >= 10 then
        return
    end

    if SQOL._ilvlEnsureRetryPending then
        return
    end

    SQOL._ilvlEnsureRetryPending = true
    C_Timer.After(0.2, function()
        SQOL._ilvlEnsureRetryPending = false
        SQOL.TryEnsurePlayerFrameIlvlUI(retries + 1)
    end)
end

------------------------------------------------------------
-- WoW Forever: Blizzard centers the player, target and focus names a little
-- below the middle of their name boxes. Lift them each time Blizzard anchors
-- them: the player name at login, vehicles..., the others once at load.
------------------------------------------------------------
local NAME_LIFT = 2
local liftedY = {}
local liftAfterCombat = false

local function SQOL_UnitFrameNames()
    local names = { rawget(_G, "PlayerName") }
    for _, frameName in ipairs({ "TargetFrame", "FocusFrame" }) do
        local frame = rawget(_G, frameName)
        local content = frame and frame.TargetFrameContent
        local main = content and content.TargetFrameContentMain
        if main and main.Name then names[#names + 1] = main.Name end
    end
    return names
end

function SQOL.LiftUnitFrameNames()
    if not SQOL.IsForever then return end
    if InCombatLockdown and InCombatLockdown() then
        liftAfterCombat = true
        return
    end
    liftAfterCombat = false
    for _, name in ipairs(SQOL_UnitFrameNames()) do
        if name.GetPoint then
            local point, relativeTo, relativePoint, x, y = name:GetPoint(1)
            -- GetPoint can return secret offsets and anchor points even outside combat.
            if SQOL.CanUseValue(y) and type(y) == "number" and y ~= liftedY[name]
                and SQOL.CanUseValue(point) and point and SQOL.CanUseValue(relativeTo)
                and SQOL.CanUseValue(relativePoint) and SQOL.CanUseValue(x) then
                liftedY[name] = y + NAME_LIFT
                name:SetPoint(point, relativeTo, relativePoint, x, liftedY[name])
            end
        end
    end
end

local nameEvents = CreateFrame("Frame")
nameEvents:RegisterEvent("PLAYER_LOGIN")
nameEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
nameEvents:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        if type(rawget(_G, "PlayerFrame_UpdatePlayerNameTextAnchor")) == "function" then
            hooksecurefunc("PlayerFrame_UpdatePlayerNameTextAnchor", SQOL.LiftUnitFrameNames)
        end
        SQOL.LiftUnitFrameNames()
    elseif liftAfterCombat then
        SQOL.LiftUnitFrameNames()
    end
end)

-- Color the current value and append reputation progress/status. Let Blizzard
-- calculate renown, friendship, paragon and capped values and animate the fill.
local _, SQOL = ...
local L = SQOL.L
local hooked = {}

local function IsReadable(value)
    return not issecretvalue or not issecretvalue(value)
end

local function GetReputationStatus()
    local data = C_Reputation and C_Reputation.GetWatchedFactionData
        and C_Reputation.GetWatchedFactionData()
    if not data then return nil end
    local factionID = data.factionID
    if not IsReadable(factionID) then return nil end
    if factionID and C_Reputation.IsMajorFaction and C_Reputation.IsMajorFaction(factionID) then
        local major = C_MajorFactions and C_MajorFactions.GetMajorFactionData(factionID)
        if major and IsReadable(major.renownLevel) and type(major.renownLevel) == "number" then
            return (RENOWN or "Renown") .. " " .. major.renownLevel
        end
        return nil
    end
    local friendship = factionID and C_GossipInfo and C_GossipInfo.GetFriendshipReputation
        and C_GossipInfo.GetFriendshipReputation(factionID)
    if friendship and IsReadable(friendship.friendshipFactionID)
        and type(friendship.friendshipFactionID) == "number" and friendship.friendshipFactionID > 0 then
        return IsReadable(friendship.reaction) and friendship.reaction or nil
    end
    if IsReadable(data.reaction) and type(data.reaction) == "number" then
        return _G["FACTION_STANDING_LABEL" .. data.reaction]
    end
end

local function Apply(bar, text)
    local state = hooked[bar]
    local fs = bar.OverlayFrame and bar.OverlayFrame.Text
    if not state or not fs or not IsReadable(text) or type(text) ~= "string" then return end
    state.text = text
    if not SQOL.DB or not SQOL.DB.ColorStatusBarProgress then
        if state.font then
            fs:SetFont(state.font, state.size, state.flags)
            state.font = nil
        end
        fs:SetText(text)
        return
    end

    -- Match the trailing numeric pair, so digits in faction names are untouched.
    -- Capped bars with only a label have no pair and retain their original text.
    local prefix, current, separator, maximum, suffix = text:match("^(.-)(%d+)(%s*/%s*)(%d+)(.-)$")
    local value, total = tonumber(current), tonumber(maximum)
    if not value or not total or total <= 0 then return end
    local remaining = 100 * (1 - SQOL.clamp01(value / total))
    suffix = suffix .. " · " .. string.format(L["%.1f%% left"], remaining)
    if not state.isReputation and not SQOL.IsClassic and GetXPExhaustion then
        -- Rested XP, as a share of this level. White like the rest: blue text
        -- is hard to read on the blue rested bar.
        local rested = GetXPExhaustion()
        if IsReadable(rested) and type(rested) == "number" and rested > 0 then
            suffix = suffix .. " · " .. string.format(L["Rested %d (%.0f%%)"],
                math.floor(rested), 100 * rested / total)
        end
    end
    if state.isReputation then
        local status = GetReputationStatus()
        if type(status) == "string" and status ~= "" then
            suffix = suffix .. " · " .. status
        end
    end
    if not state.font then
        state.font, state.size, state.flags = fs:GetFont()
    end
    if state.font then
        local flags = state.flags or ""
        if not flags:find("OUTLINE", 1, true) then
            flags = flags == "" and "OUTLINE" or flags .. ",OUTLINE"
        end
        fs:SetFont(state.font, state.size, flags)
    end
    fs:SetText("|cffffffff" .. prefix .. SQOL.GetProgressColor(value / total)
        .. current .. "|cffffffff" .. separator .. maximum .. suffix .. "|r")
end

-- WoW Forever has no setting for xpBarText, so Blizzard only shows the text on
-- hover or while the Character frame is open. Keep the colored numbers visible.
local function UpdateTextVisibility(bar)
    if SQOL.IsForever and SQOL.DB and SQOL.DB.ColorStatusBarProgress then
        bar.OverlayFrame.Text:Show()
    end
end

local function Attach(bar, isReputation)
    if not bar or hooked[bar] or not bar.SetBarText then return end
    if bar.IsForbidden and bar:IsForbidden() then return end
    if not bar.OverlayFrame or not bar.OverlayFrame.Text then return end
    hooked[bar] = { isReputation = isReputation }
    hooksecurefunc(bar, "SetBarText", Apply)
    if bar.UpdateTextVisibility then
        hooksecurefunc(bar, "UpdateTextVisibility", UpdateTextVisibility)
    end
    Apply(bar, bar.OverlayFrame.Text:GetText())
end

local function ForEachBarSet(visit)
    local manager = StatusTrackingBarManager
    local enums = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
    if not manager or not enums then return end
    local function Visit(owner)
        local bars = owner.bars
        if bars then visit(owner, bars[enums.Experience], bars[enums.Reputation]) end
    end
    Visit(manager)
    for _, container in ipairs(manager.barContainers or {}) do Visit(container) end
end

local UI = SQOL.DarkUI
local skins, containers = {}, {}
local dark = false

-- Only change the backdrop and frame. The animated fill, rested prediction,
-- hover target and text still belong to Blizzard.
local function SkinBar(bar)
    if not bar or not bar.StatusBar or (bar.IsForbidden and bar:IsForbidden()) then return end
    local skin = skins[bar]
    if not skin then
        skin = {
            background = UI.Panel(bar, bar.StatusBar, false, 1, true),
            rim = UI.Panel(bar, bar.StatusBar, true, 1, true),
            art = {},
        }
        skins[bar] = skin
    end
    UI.Fade(skin.art, bar.StatusBar.Background)
    skin.background:Show()
    skin.rim:Show()
end

-- The same slot can later display Honor or another unrelated bar. Restore
-- shared art on that transition, including dividers returned to the pool.
local function RefreshContainer(owner)
    local saved = containers[owner]
    local enums = StatusTrackingBarInfo.BarsEnum
    local xp, rep = owner.bars[enums.Experience], owner.bars[enums.Reputation]
    local shown = owner.GetShownBar and owner:GetShownBar()
    if not dark or (owner.GetShownBar and not (shown and (shown == xp or shown == rep))) then
        UI.Restore(saved)
        return
    end
    UI.Fade(saved, owner.BarFrameTexture)
    local pool = owner.HorizontalDividersPool
    if pool and pool.EnumerateActive then
        for divider in pool:EnumerateActive() do
            UI.Fade(saved, divider.BarDividerTexture or divider)
        end
    end
end

local function SkinBarSet(owner, xp, rep)
    if not xp and not rep then return end
    SkinBar(xp)
    SkinBar(rep)
    if not containers[owner] then
        containers[owner] = {}
        local function Changed()
            if dark then RefreshContainer(owner) end
        end
        if owner.ApplyPendingBarToShow then hooksecurefunc(owner, "ApplyPendingBarToShow", Changed) end
        if owner.UpdateDividers then hooksecurefunc(owner, "UpdateDividers", Changed) end
        if owner.CheckIfStillAnimating then hooksecurefunc(owner, "CheckIfStillAnimating", Changed) end
    end
    RefreshContainer(owner)
end

if UI then
    function UI.styles.DarkProgressBars(on)
        dark = on
        if on then
            ForEachBarSet(SkinBarSet)
        else
            for _, skin in pairs(skins) do
                skin.background:Hide()
                skin.rim:Hide()
                UI.Restore(skin.art)
            end
            for _, saved in pairs(containers) do UI.Restore(saved) end
        end
    end
end

function SQOL.RefreshStatusBarProgress()
    ForEachBarSet(function(_, xp, rep)
        Attach(xp)
        Attach(rep, true)
    end)
    for bar, state in pairs(hooked) do
        if state.text then Apply(bar, state.text) end
        if bar.UpdateTextVisibility then bar:UpdateTextVisibility() end
    end
end

local queued = false
local events = CreateFrame("Frame")
if UI then events:RegisterEvent("LOADING_SCREEN_DISABLED") end
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ADDON_LOADED")
-- Blizzard does not rewrite the XP text when rested XP changes.
events:RegisterEvent("UPDATE_EXHAUSTION")
events:SetScript("OnEvent", function(_, event)
    if event ~= "LOADING_SCREEN_DISABLED" then SQOL.RefreshStatusBarProgress() end
    -- Blizzard can finish laying out both containers after PLAYER_ENTERING_WORLD.
    -- Recheck on the next frame, using the current option and combat state.
    if event ~= "PLAYER_ENTERING_WORLD" and event ~= "LOADING_SCREEN_DISABLED" then return end
    if not UI or queued or not SQOL.DB or not SQOL.DB.DarkProgressBars then return end
    queued = true
    C_Timer.After(0, function()
        queued = false
        UI.Apply("DarkProgressBars")
    end)
end)

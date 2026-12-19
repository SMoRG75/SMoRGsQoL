-- Shared artwork and lifecycle for the optional Blizzard UI skins.
local _, SQOL = ...
local media = "Interface\\AddOns\\" .. SQOL.ADDON_NAME .. "\\Media\\Dark"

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
                t:SetTexture(media .. (rim and "Rim" or "Panel"))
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

if SQOL.IsClassic then return end
local unpack = unpack or table.unpack

local UI = { styles = {}, media = media, Panel = SQOL.DarkPanel }
SQOL.DarkUI = UI
local events = CreateFrame("Frame")
local active = {}

-- Save only the properties we touch. A pooled row may be styled many times.
function UI.Fade(state, region)
    if not region or not region.GetAlpha or not region.SetAlpha then return end
    if state[region] == nil then state[region] = { alpha = region:GetAlpha() } end
    region:SetAlpha(0)
end

function UI.Font(state, label, size, r, g, b)
    if not label or not label.GetFont then return end
    local path, oldSize, flags = label:GetFont()
    if not path then return end
    if not state[label] then
        state[label] = { font = path, size = oldSize, flags = flags,
            color = r and { label:GetTextColor() } }
    end
    if flags ~= "OUTLINE" or (size and size ~= oldSize) then
        label:SetFont(path, size or oldSize, "OUTLINE")
    end
    if r then label:SetTextColor(r, g, b) end
end

function UI.Restore(state)
    for region, saved in pairs(state) do
        if saved.font then
            region:SetFont(saved.font, saved.size, saved.flags)
            if saved.color then region:SetTextColor(unpack(saved.color)) end
        else
            region:SetAlpha(saved.alpha)
        end
        state[region] = nil
    end
end

function UI.Mask(parent, anchor, wide)
    local mask = parent:CreateMaskTexture()
    mask:SetTexture(UI.media .. (wide and "Wide" or "Mask"), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(anchor)
    return mask
end

-- Keep the header on Blizzard's button so Edit Mode, zone colors, clock
-- updates and hit areas work even when the map itself scales separately.
local headerArt, headerPanel, headerButton = {}
local zoneLabel, zoneWidth, hover, hoverAtlas

local function RestoreMinimapHeader()
    if headerPanel then headerPanel:Hide() end
    UI.Restore(headerArt)
    if zoneLabel then zoneLabel:SetWidth(zoneWidth) end
    if hover then hover:SetAtlas(hoverAtlas, true) end
    zoneLabel, zoneWidth, hover, hoverAtlas = nil, nil, nil, nil
end

function UI.styles.DarkMinimapHeader(on)
    if not on then return RestoreMinimapHeader() end
    if not SQOL.CanUseTable(MinimapCluster) then return end
    local button = MinimapCluster.ZoneTextButton
    if not SQOL.CanUseTable(button) or (button.IsForbidden and button:IsForbidden()) then return end
    local border = button.BorderTop
    if not SQOL.CanUseValue(border) then return end
    if not border then border = MinimapCluster.BorderTop end
    if not SQOL.CanUseValue(border) then return end
    local art = border or button.StateTexture
    if not SQOL.CanUseTable(art) or (art.IsForbidden and art:IsForbidden())
        or not art.GetAlpha or not SQOL.CanUseValue(art:GetAlpha()) then return end
    if headerButton ~= button then
        RestoreMinimapHeader()
        headerButton = button
        local anchor = border or button
        headerPanel = UI.Panel(button, anchor, false, 1, true)
        -- Forever's button includes the transparent margins beside tracking
        -- and the calendar. Retail's separate border is only 16 units high.
        local inset, pad = border and 0 or 4, border and 2 or 0
        headerPanel:SetPoint("TOPLEFT", anchor, "TOPLEFT", inset, pad)
        headerPanel:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", -inset, -pad)
    end
    UI.Fade(headerArt, art)
    headerPanel:Show()
    if border then return end

    -- Forever changes the additive layer's alpha on hover and mouse-down.
    -- Leave those transitions intact without bringing the gold trim back.
    local add = button.AddTexture
    if not hover and SQOL.CanUseTable(add) then
        local atlas = add:GetAtlas()
        if SQOL.CanUseValue(atlas) and type(atlas) == "string" then
            hover, hoverAtlas = add, atlas
            add:SetTexture(UI.media .. "Panel")
        end
    end
    -- The label starts 8 units in. Reserve 44 for the clock and its inset,
    -- including when Blizzard_TimeManager loads after the minimap.
    if not zoneLabel and SQOL.CanUseTable(MinimapZoneText) then
        local width, current = button:GetWidth(), MinimapZoneText:GetWidth()
        if SQOL.CanUseValue(width) and type(width) == "number"
            and SQOL.CanUseValue(current) and type(current) == "number"
            and width > 52 and current > width - 52 then
            zoneLabel, zoneWidth = MinimapZoneText, current
            zoneLabel:SetWidth(width - 52)
        end
    end
end

local bars = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight",
    "MultiBarRight", "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7" }
local buttons, art = {}, {}

-- Micro buttons overlap their neighbors slightly. Inset the artwork without
-- changing the hit area, layout, normal icon or notification overlays.
local function ButtonTrim(cache, button, icon, inset)
    local skin = cache[button]
    if not skin then
        local slot = button:CreateTexture(nil, "BACKGROUND", nil, -7)
        slot:SetPoint("TOPLEFT", inset, -inset)
        slot:SetPoint("BOTTOMRIGHT", -inset, inset)
        slot:SetColorTexture(.025, .032, .046, cache == buttons and .42 or .83)
        local mask = UI.Mask(button, inset > 0 and slot or button)
        slot:AddMaskTexture(mask)
        local rim = button:CreateTexture(nil, "OVERLAY", nil, 6)
        local pad = inset > 0 and 2 or 4
        rim:SetPoint("TOPLEFT", slot, "TOPLEFT", -pad, pad)
        rim:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", pad, -pad)
        rim:SetTexture(UI.media .. "Rim")
        skin = { slot = slot, mask = mask, rim = rim, icon = icon }
        cache[button] = skin
    end
    if not skin.applied then
        if skin.icon then skin.icon:AddMaskTexture(skin.mask) end
        skin.slot:Show()
        skin.rim:Show()
        skin.applied = true
    end
end

local function RestoreButtons(cache, state)
    for _, skin in pairs(cache) do
        if skin.icon and skin.applied then skin.icon:RemoveMaskTexture(skin.mask) end
        skin.slot:Hide()
        skin.rim:Hide()
        skin.applied = nil
    end
    UI.Restore(state)
end

local function SkinButton(button)
    local icon = button.icon or button.Icon
    if not icon then return end
    ButtonTrim(buttons, button, icon, 0)
    UI.Fade(art, button.NormalTexture or (button.GetNormalTexture and button:GetNormalTexture()))
    UI.Fade(art, button.SlotBackground)
    UI.Fade(art, button.SlotArt)
    local overlay = button.TextOverlayContainer or button
    UI.Font(art, overlay.HotKey or button.HotKey, 12, 1, 1, 1)
    UI.Font(art, overlay.Count or button.Count, 12)
end

function UI.styles.DarkActionBars(enabled)
    if not enabled then
        RestoreButtons(buttons, art)
        return
    end
    for _, name in ipairs(bars) do
        local bar = _G[name]
        if bar then
            UI.Fade(art, bar.BorderArt)
            UI.Fade(art, bar.EndCaps)
            local prefix = name == "MainActionBar" and "ActionButton" or name .. "Button"
            for i = 1, 12 do
                local button = bar.actionButtons and bar.actionButtons[i] or _G[prefix .. i]
                if button then SkinButton(button) end
            end
        end
    end
end

-- Blizzard reuses the same buttons when buffs change or the row collapses.
-- Only the icon is square. The rest of the button holds the duration.
local buffs = {}
local function SkinBuff(button)
    if not SQOL.CanUseTable(button) or (button.IsForbidden and button:IsForbidden()) then return end
    local icon = button.Icon
    if not SQOL.CanUseTable(icon) or not icon.AddMaskTexture then return end
    local skin = buffs[icon]
    if not skin then
        -- Keep the rim below the stack count and crop its outer shadow so
        -- it stays inside the icon even when the duration is beside it.
        local rim = button:CreateTexture(nil, "ARTWORK")
        rim:SetTexture(UI.media .. "Rim")
        rim:SetTexCoord(4/64, 60/64, 4/64, 60/64)
        rim:SetAllPoints(icon)
        skin = { rim = rim, mask = UI.Mask(button, icon) }
        buffs[icon] = skin
    end
    if not skin.applied then
        icon:AddMaskTexture(skin.mask)
        skin.rim:Show()
        skin.applied = true
    end
end

function UI.styles.DarkBuffs(on)
    if not on then
        for icon, skin in pairs(buffs) do
            if skin.applied then icon:RemoveMaskTexture(skin.mask) end
            skin.rim:Hide()
            skin.applied = nil
        end
        return
    end
    if not SQOL.CanUseTable(BuffFrame) or not SQOL.CanUseTable(BuffFrame.auraFrames) then return end
    for _, button in ipairs(BuffFrame.auraFrames) do SkinBuff(button) end
    SkinBuff(BuffFrame.ConsolidatedBuffs)
end

local bags, bagArt, menu, menuArt = {}, {}, {}, {}
local bagNames = { "MainMenuBarBackpackButton", "KeyRingButton", "CharacterReagentBag0Slot",
    "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }
local hookedBags

local function FadeDividers(bar)
    if not active.DarkBagBar then return end
    for _, key in ipairs({ "HorizontalDividersPool", "VerticalDividersPool" }) do
        local pool = bar[key]
        if pool and pool.EnumerateActive then
            for divider in pool:EnumerateActive() do UI.Fade(bagArt, divider) end
        end
    end
end

function UI.styles.DarkBagBar(on)
    if not on then return RestoreButtons(bags, bagArt) end
    if BagsBar then
        UI.Fade(bagArt, BagsBar.BorderArt)
        UI.Fade(bagArt, BagsBar.BackgroundArt)
        FadeDividers(BagsBar)
        if BagsBar.UpdateDividers and hookedBags ~= BagsBar then
            hooksecurefunc(BagsBar, "UpdateDividers", FadeDividers)
            hookedBags = BagsBar
        end
    end
    for _, key in ipairs(bagNames) do
        local button = _G[key]
        if button then
            local icon = button.icon or button.Icon
            ButtonTrim(bags, button, icon, 0)
            -- The Retail backpack picture is itself the normal texture.
            if icon and (SQOL.IsForever or button ~= MainMenuBarBackpackButton) then
                UI.Fade(bagArt, button.NormalTexture or (button.GetNormalTexture and button:GetNormalTexture()))
            end
            UI.Font(bagArt, button.FreeSlots, nil, 1, 1, 1)
        end
    end
end

function UI.styles.DarkMicroMenu(on)
    if not on then return RestoreButtons(menu, menuArt) end
    if not MicroMenu then return end
    UI.Fade(menuArt, MicroMenu.BorderArt)
    UI.Fade(menuArt, MicroMenu.BackgroundArt)
    for _, button in ipairs({ MicroMenu:GetChildren() }) do
        if not (button.IsForbidden and button:IsForbidden()) and button.Background and button.GetNormalTexture then
            ButtonTrim(menu, button, nil, 3)
            UI.Fade(menuArt, button.Background)
            UI.Fade(menuArt, button.PushedBackground)
        end
    end
end

-- The frame and cast bar options share Blizzard's buttons but toggle independently.
function UI.ForEachBossFrame(visit)
    local buttons = BossTargetFrameContainer and BossTargetFrameContainer.BossTargetFrames
    for i = 1, 5 do
        local frame = (buttons and buttons[i]) or _G["Boss" .. i .. "TargetFrame"]
        if frame and not (frame.IsForbidden and frame:IsForbidden()) then
            visit(frame, "boss" .. i)
        end
    end
end

-- Blizzard creates the arena layout on demand, even in Edit Mode. Either
-- option can be the first to need it, so share the creation and layout hooks.
local arenaQueued, hookedArena, hookedArenaGenerator
local function RefreshArena()
    if arenaQueued or not (active.DarkArenaFrames or active.DarkCastBars) then return end
    arenaQueued = true
    C_Timer.After(0, function()
        arenaQueued = false
        UI.Apply("DarkArenaFrames")
        UI.Apply("DarkCastBars")
    end)
end

function UI.GetArenaFrame()
    local arena = CompactArenaFrame
    if not arena and CompactArenaFrame_Generate and not hookedArenaGenerator then
        hooksecurefunc("CompactArenaFrame_Generate", RefreshArena)
        hookedArenaGenerator = true
    elseif arena and arena.RefreshMembers and hookedArena ~= arena then
        hooksecurefunc(arena, "RefreshMembers", RefreshArena)
        hookedArena = arena
    end
    return arena
end

local casts, castArt = {}, {}
local function SkinCast(bar)
    if not bar or (bar.IsForbidden and bar:IsForbidden()) or not bar.Border then return end
    local skin = casts[bar]
    if not skin then
        local shown = bar.TextBorder and bar.TextBorder:IsShown()
        local anchor = SQOL.CanUseValue(shown) and shown and bar.TextBorder or bar
        skin = { background = UI.Panel(bar, anchor, false, 1, true),
            rim = UI.Panel(bar, anchor, true, 1, true) }
        casts[bar] = skin
    end
    skin.background:Show()
    skin.rim:Show()
    UI.Fade(castArt, bar.Background)
    UI.Fade(castArt, bar.Border)
    UI.Fade(castArt, bar.TextBorder)
    UI.Font(castArt, bar.Text, nil, 1, 1, 1)
    UI.Font(castArt, bar.CastTimeText, nil, 1, 1, 1)
end

function UI.styles.DarkCastBars(on)
    if not on then
        for _, skin in pairs(casts) do
            skin.background:Hide()
            skin.rim:Hide()
        end
        UI.Restore(castArt)
        return
    end
    SkinCast(PlayerCastingBarFrame or CastingBarFrame)
    SkinCast(TargetFrame and TargetFrame.spellbar or TargetFrameSpellBar)
    SkinCast(FocusFrame and FocusFrame.spellbar or FocusFrameSpellBar)
    UI.ForEachBossFrame(function(frame) SkinCast(frame.spellbar) end)
    local arena = UI.GetArenaFrame()
    if arena and arena.memberUnitFrames then
        for _, frame in ipairs(arena.memberUnitFrames) do
            if not (frame.IsForbidden and frame:IsForbidden()) then SkinCast(frame.CastingBarFrame) end
        end
    end
end

function UI.Apply(key)
    local enabled = SQOL.DB and SQOL.DB[key] or false
    if not enabled and not active[key] then return end
    if InCombatLockdown() then
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    active[key] = enabled or nil
    UI.styles[key](enabled)
end

function UI.Refresh()
    for key in pairs(UI.styles) do UI.Apply(key) end
end

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("EDIT_MODE_LAYOUTS_UPDATED")
events:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name == "Blizzard_Minimap" then UI.Apply("DarkMinimapHeader") end
        if name == "Blizzard_DamageMeter" then UI.Apply("DarkDamageMeter") end
        if name == "Blizzard_ObjectiveTracker" then UI.Apply("DarkQuestTracker") end
        if name == "Blizzard_StatusTrackingBar" then UI.Apply("DarkProgressBars") end
        if name == "Blizzard_MicroMenu" then UI.Apply("DarkMicroMenu") end
        if name == "Blizzard_BuffFrame" then UI.Apply("DarkBuffs") end
        if name == "Blizzard_MainMenuBarBagButtons" then UI.Apply("DarkBagBar") end
        if name == "Blizzard_UnitFrame" then
            UI.Apply("DarkPartyFrames")
            UI.Apply("DarkPetFrame")
            UI.Apply("DarkBossFrames")
            UI.Apply("DarkArenaFrames")
        end
        if name == "Blizzard_CompactRaidFrames" then UI.Apply("DarkRaidFrames") end
        if name == "Blizzard_UIPanels_Game" or name == "Blizzard_UnitFrame" then UI.Apply("DarkCastBars") end
    elseif event == "PLAYER_REGEN_ENABLED" then
        events:UnregisterEvent(event)
        UI.Refresh()
    elseif event == "EDIT_MODE_LAYOUTS_UPDATED" then
        if next(active) then C_Timer.After(0, UI.Refresh) end
    else
        UI.Refresh()
    end
end)

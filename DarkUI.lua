-- Shared artwork and lifecycle for the optional Blizzard UI skins.
local _, SQOL = ...
if SQOL.IsClassic then return end
local unpack = unpack or table.unpack

local UI = { styles = {}, media = "Interface\\AddOns\\" .. SQOL.ADDON_NAME .. "\\Media\\Dark" }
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

-- Stretch only the straight edges. The corners stay round at any aspect ratio.
function UI.Panel(parent, anchor, rim, opacity, slim)
    local layer = rim and "OVERLAY" or "BACKGROUND"
    local frame = CreateFrame("Frame", nil, parent)
    frame:EnableMouse(false)
    local pad = slim and 4 or 3
    frame:SetPoint("TOPLEFT", anchor, "TOPLEFT", -pad, pad)
    frame:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", pad, -pad)
    frame:SetFrameLevel(rim and parent:GetFrameLevel() + 3 or math.max(0, parent:GetFrameLevel() - 1))
    frame:SetAlpha(opacity or 1)
    local uv = { 0, .25, .75, 1 }
    local corner = slim and 7 or 10
    local edges = { 0, corner, -corner, 0 }
    for y = 1, 3 do
        for x = 1, 3 do
            if not rim or x ~= 2 or y ~= 2 then
                local t = frame:CreateTexture(nil, layer)
                t:SetTexture(UI.media .. (rim and "Rim" or "Panel"))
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

function UI.Mask(parent, anchor, wide)
    local mask = parent:CreateMaskTexture()
    mask:SetTexture(UI.media .. (wide and "Wide" or "Mask"), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(anchor)
    return mask
end

local bars = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight",
    "MultiBarRight", "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7" }
local buttons, art = {}, {}

local function SkinButton(button)
    local icon = button.icon or button.Icon
    if not icon then return end
    local skin = buttons[button]
    if not skin then
        local slot = button:CreateTexture(nil, "BACKGROUND", nil, -7)
        slot:SetAllPoints(button)
        slot:SetColorTexture(.025, .032, .046, .42)
        local mask = UI.Mask(button, button)
        slot:AddMaskTexture(mask)
        local rim = button:CreateTexture(nil, "OVERLAY", nil, 6)
        rim:SetPoint("TOPLEFT", -4, 4)
        rim:SetPoint("BOTTOMRIGHT", 4, -4)
        rim:SetTexture(UI.media .. "Rim")
        skin = { slot = slot, mask = mask, rim = rim, icon = icon }
        buttons[button] = skin
    end
    if not skin.applied then
        icon:AddMaskTexture(skin.mask)
        skin.slot:Show()
        skin.rim:Show()
        skin.applied = true
    end
    UI.Fade(art, button.NormalTexture or (button.GetNormalTexture and button:GetNormalTexture()))
    UI.Fade(art, button.SlotBackground)
    UI.Fade(art, button.SlotArt)
    local overlay = button.TextOverlayContainer or button
    UI.Font(art, overlay.HotKey or button.HotKey, 12, 1, 1, 1)
    UI.Font(art, overlay.Count or button.Count, 12)
end

function UI.styles.DarkActionBars(enabled)
    if not enabled then
        for _, skin in pairs(buttons) do
            skin.icon:RemoveMaskTexture(skin.mask)
            skin.slot:Hide()
            skin.rim:Hide()
            skin.applied = nil
        end
        UI.Restore(art)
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
        if name == "Blizzard_DamageMeter" then UI.Apply("DarkDamageMeter") end
        if name == "Blizzard_ObjectiveTracker" then UI.Apply("DarkQuestTracker") end
        if name == "Blizzard_StatusTrackingBar" then UI.Apply("DarkProgressBars") end
    elseif event == "PLAYER_REGEN_ENABLED" then
        events:UnregisterEvent(event)
        UI.Refresh()
    elseif event == "EDIT_MODE_LAYOUTS_UPDATED" then
        if next(active) then C_Timer.After(0, UI.Refresh) end
    else
        UI.Refresh()
    end
end)

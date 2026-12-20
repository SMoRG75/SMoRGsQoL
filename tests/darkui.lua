-- Standalone UI simulation. No live client or combat protection is emulated.
local frames, combat, target, hp = {}, false, "Soren", 75
local function widget()
    local w = { events = {}, alpha = .8, flags = "", shown = true, masks = {} }
    function w:RegisterEvent(e) self.events[e] = true end
    function w:RegisterUnitEvent(e, ...)
        assert(select("#", ...) <= 4, "Too many units")
        self.events[e] = { ... }
    end
    function w:UnregisterEvent(e) self.events[e] = nil end
    function w:UnregisterAllEvents() self.events = {} end
    function w:SetScript(_, handler) self.handler = handler end
    function w:Hide() self.shown = false end
    function w:Show() self.shown = true end
    function w:IsShown() return self.shown end
    function w:CreateTexture()
        local texture = widget()
        texture.parent = self
        return texture
    end
    w.CreateMaskTexture, w.CreateFontString = w.CreateTexture, w.CreateTexture
    function w:AddMaskTexture(mask) assert(not self.masks[mask]); self.masks[mask] = true end
    function w:RemoveMaskTexture(mask) assert(self.masks[mask]); self.masks[mask] = nil end
    function w:SetAlpha(a) self.alpha = a end
    function w:GetAlpha() return self.alpha end
    function w:DisableDrawLayer(layer) self.disabled = layer end
    function w:EnableDrawLayer(layer) if self.disabled == layer then self.disabled = nil end end
    function w:SetText(value) self.text = value end
    function w:GetText() return self.text end
    function w:GetStringHeight() return 12 end
    function w:GetStringWidth() return self.stringWidth or (self.text == "100%" and 31 or 54) end
    function w:SetWidth(width) self.width = width end
    function w:SetJustifyH(side) self.justify = side end
    function w:IsTruncated() return self.truncated end
    function w:SetFormattedText(fmt, ...) self.text = string.format(fmt, ...) end
    function w:GetFrameLevel() return 5 end
    function w:GetFont() return "font", 11, self.flags end
    function w:SetFont(_, _, flags) self.flags = flags end
    function w:GetTextColor() return .4, .5, .6, 1 end
    function w:SetTextColor(r, g, b) self.r, self.g, self.b = r, g, b end
    w.GetVertexColor, w.SetVertexColor = w.GetTextColor, w.SetTextColor
    function w:SetStatusBarTexture(path) self.fill = widget(); self.fill:SetTexture(path) end
    function w:GetStatusBarTexture() return self.fill end
    function w:GetAtlas() return self.atlas end
    function w:SetAtlas(v, useSize) self.atlas, self.useSize = v, useSize end
    function w:SetScale(scale) self.scale = scale end
    function w:GetEffectiveScale() return (self.scale or 1) * (self.parent and self.parent:GetEffectiveScale() or 1) end
    function w:SetHeight(height) self.height = height end
    function w:SetAllPoints(anchor) self.anchor = anchor or self.parent end
    function w:SetSize(width, height) self.width, self.height = width, height end
    function w:GetTexture() return self.path end
    function w:SetTexture(path) self.path, self.atlas, self.solid = path, nil, nil end
    function w:SetValue(n) self.value = n end
    function w:SetMinMaxValues(_, max) self.max = max end
    function w:SetColorTexture(r, g, b) self.path = nil; self.solid = { r, g, b } end
    for _, key in ipairs({ "SetFrameLevel",
        "SetShadowOffset", "SetWordWrap", "SetTexCoord" }) do
        w[key] = function() end
    end
    function w:EnableMouse(value) assert(not value) end
    function w:SetStatusBarColor(r, g, b) self.color = { r, g, b } end
    function w:SetPoint(point, ...) self.points = self.points or {}; self.points[point] = { ... } end
    function w:GetNumPoints()
        local count = 0
        for _ in pairs(self.points or {}) do count = count + 1 end
        return count
    end
    function w:GetPoint()
        local key, point = next(self.points)
        return key, point[1], point[2], point[3], point[4]
    end
    return w
end
function CreateFrame(_, _, parent)
    local f = widget()
    f.parent = parent
    frames[#frames+1] = f
    return f
end
function hooksecurefunc(obj, key, hook)
    if type(obj) == "string" then obj, key, hook = _G, obj, key end
    local old = assert(obj[key])
    obj[key] = function(...) old(...); hook(...) end
end
local function fire(event, ...)
    for _, f in ipairs(frames) do
        local units = f.events[event]
        if units == true then
            f.handler(f, event, ...)
        elseif units then
            for _, unit in ipairs(units) do
                if unit == (...) then f.handler(f, event, ...) end
            end
        end
    end
end
local hasFocus = true
function UnitExists(unit)
    if unit == "focus" or unit == "focustarget" then return hasFocus end
    return unit ~= "target" or target ~= nil
end
function UnitName(unit) if unit == "target" then return target end return "Soren" end
function UnitLevel() return 2 end
function SetPortraitTexture(t, unit, disableMasking) t.unit, t.square = unit, disableMasking end
local classification = "normal"
function UnitClassification(unit) assert(unit == "target"); return classification end
function UnitHealthMax() return 100 end
function UnitHealth() return hp end
function UnitPowerType() return 0, "MANA" end
function UnitPowerMax(unit) return unit == "target" and target == "Boar" and 0 or 25 end
function UnitPower() return 10 end
function InCombatLockdown() return combat end
C_Timer = { After = function(_, fn) fn() end }
local ns = { ADDON_NAME = "SMoRGsQoL", DB = {}, CanUseValue = function() return true end,
    UpdatePlayerFrameIlvlAnchor = function() end }
function ns.CanUseTable(value) return type(value) == "table" and ns.CanUseValue(value) end
for _, file in ipairs({ "Locales/Locales.lua", "VisualTweaks.lua", "PartyLevels.lua", "WindowStyle.lua", "DarkUI.lua", "DarkUnits.lua", "DarkPanels.lua", "StatusBarProgress.lua" }) do
    assert(loadfile(file))("SMoRGsQoL", ns)
end
local function toggle(key, on)
    ns.DB[key] = on
    ns.DarkUI.Apply(key)
end
local function fixed()
    local object = widget()
    object.SetPoint = function() error("Edit Mode anchors must not change") end
    return object
end
-- Model Blizzard's two minimap headers. The clock loads separately and
-- the original zone label supplies both the text and its clipping bounds.
for _, forever in ipairs({ false, true }) do
    ns.IsForever = forever
    local header, label, art = fixed(), fixed(), fixed()
    local originalWidth = forever and 110 or 130
    header:SetSize(forever and 152 or 175, forever and 23 or 12)
    label:SetSize(originalWidth, 12)
    function header:GetWidth() return self.width end
    label.GetWidth = header.GetWidth
    MinimapCluster, MinimapZoneText = fixed(), label
    MinimapCluster.ZoneTextButton, header.parent = header, MinimapCluster
    label.parent = header
    if forever then
        header.StateTexture, header.AddTexture = art, fixed()
        header.AddTexture:SetAtlas("ui-hud-minimap-header-button", true)
    else
        header.BorderTop = art
        art:SetSize(175, 16)
    end
    local tracking = fixed()
    MinimapCluster.Tracking, GameTimeFrame, AddonCompartmentFrame = { Button = tracking }, fixed(), fixed()
    local function click(self) return self end
    local function tooltip(self) return self.tip end
    for _, button in ipairs({ header, tracking, GameTimeFrame, AddonCompartmentFrame }) do
        button.OnClick, button.OnEnter, button.tip = click, tooltip, "Blizzard"
    end
    local before, canUse = #frames, ns.CanUseValue
    ns.CanUseValue = function(value) return value ~= art end
    toggle("DarkMinimapHeader", true)
    assert(#frames == before and art.alpha == .8, "Skip inaccessible artwork")
    ns.CanUseValue = canUse
    fire("ADDON_LOADED", "Blizzard_Minimap")
    local panel = frames[before + 1]
    assert(panel.parent == header and art.alpha == 0 and panel:IsShown())
    local anchor = forever and header or art
    local left, right = panel.points.TOPLEFT, panel.points.BOTTOMRIGHT
    assert(left[1] == anchor and right[1] == anchor and panel:GetNumPoints() == 2)
    TimeManagerClockButton, TimeManagerClockTicker = fixed(), fixed()
    TimeManagerClockButton.OnClick, TimeManagerClockButton.OnEnter = click, tooltip
    TimeManagerClockButton.tip = "Time"
    fire("ADDON_LOADED", "Blizzard_TimeManager")
    for _, scale in ipairs({ .75, 1, 1.4, 2 }) do
        MinimapCluster:SetScale(scale)
        fire("EDIT_MODE_LAYOUTS_UPDATED")
        assert(panel:GetEffectiveScale() == scale)
        local clockCenter = header.width - (forever and 20 or 21)
        local calendarLeft = header.width + (forever and -4 or 1)
        assert(left[3] >= 0 and header.width + right[3] <= calendarLeft)
        assert(anchor.height + left[4] - right[4] >= label.height)
        for _, name in ipairs({ "The Hall of Thanes", "A very long subzone name that cannot fit beside the clock", "Dalaran" }) do
            label:SetText(name)
            label:SetTextColor(.1, 1, .1)
            header.tip = name
            TimeManagerClockTicker:SetText("23:59")
            fire("ZONE_CHANGED")
            local textEnd = (forever and 8 or 4) + math.min(#name * 6, label.width)
            assert((clockCenter - 16 - textEnd) * scale >= 2, "Leave space for a five-character clock")
            assert(label:GetText() == name and label.g == 1 and header:OnEnter() == name)
            assert(TimeManagerClockTicker:GetText() == "23:59" and TimeManagerClockButton:OnEnter() == "Time")
        end
    end
    for _, button in ipairs({ header, tracking, GameTimeFrame, AddonCompartmentFrame, TimeManagerClockButton }) do
        assert(button:OnClick() == button and button:OnEnter() == button.tip and button:IsShown())
    end
    if forever then
        header.AddTexture:SetAlpha(.2)
        art:SetAtlas("ui-hud-minimap-header-button", true)
        assert(header.AddTexture.path == ns.DarkUI.media .. "Panel" and art.alpha == 0)
    end
    art:SetAlpha(1)
    fire("PLAYER_ENTERING_WORLD", false, true)
    assert(art.alpha == 0 and #frames == before + 1, "Reuse the panel after refresh")
    combat = true
    toggle("DarkMinimapHeader", false)
    assert(art.alpha == 0 and panel:IsShown())
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    assert(art.alpha == .8 and not panel:IsShown() and label.width == originalWidth)
    if forever then
        assert(header.AddTexture:GetAtlas() == "ui-hud-minimap-header-button" and header.AddTexture.alpha == .2)
    end
    ns.DB.DarkMinimapHeader = true
    fire("PLAYER_ENTERING_WORLD", false, true)
    assert(panel:IsShown() and art.alpha == 0 and #frames == before + 1)
    toggle("DarkMinimapHeader", false)
    MinimapCluster, MinimapZoneText, TimeManagerClockButton, TimeManagerClockTicker = nil, nil, nil, nil
    GameTimeFrame, AddonCompartmentFrame, ns.IsForever = nil, nil, false
end
PlayerFrame, TargetFrame, FocusFrame = fixed(), fixed(), fixed()
PlayerFrame.PlayerFrameContainer = widget()
local playerMain, targetMain = widget(), widget()
playerMain.StatusTexture, playerMain.HitIndicator = widget(), widget()
function playerMain.StatusTexture:GetDrawLayer() return "OVERLAY", 2 end
playerMain.AlternatePowerBarArea = widget()
AlternatePowerBar = fixed()
AlternatePowerBar:Hide()
function AlternatePowerBar:HookScript(event, handler)
    assert(not self[event], "Do not duplicate alternate power hooks")
    self[event] = handler
end
function AlternatePowerBar:Show()
    self.shown = true
    if self.OnShow then self:OnShow() end
end
function AlternatePowerBar:Hide()
    self.shown = false
    if self.OnHide then self:OnHide() end
end
local context, rest = widget(), widget()
context.AttackIcon, context.PlayerPortraitCornerIcon, context.PlayerRestLoop = widget(), widget(), rest
local swords = context.AttackIcon
function swords:ClearAllPoints()
    assert(not combat, "Only move Blizzard's icon outside combat")
    self.points = {}
end
swords:SetPoint("TOPLEFT", context, "TOPLEFT", 64, -62)
local crown, guide = widget(), widget()
context.LeaderIcon, context.GuideIcon = crown, guide
context.parent = PlayerFrame
for _, icon in ipairs({ crown, guide }) do
    icon.parent, icon.ClearAllPoints = context, swords.ClearAllPoints
    icon:SetPoint("TOPLEFT", context, "TOPLEFT", 86, -10)
    icon:Hide()
end
context.AttackIcon:Hide()
rest:Hide()
PlayerFrame.PlayerFrameContent = { PlayerFrameContentMain = playerMain, PlayerFrameContentContextual = context }
targetMain.HealthBarsContainer, targetMain.ReputationColor = widget(), widget()
function targetMain.ReputationColor:GetDrawLayer() return "BACKGROUND", 0 end
TargetFrame.TargetFrameContent = { TargetFrameContentMain = targetMain, TargetFrameContentContextual = widget() }
TargetFrame.TargetFrameContainer = widget()
TargetFrame.totFrame = fixed()
local stockToT = TargetFrame.totFrame
stockToT.Portrait = stockToT:CreateTexture()
stockToT.Portrait:SetSize(37, 37)
function stockToT.Portrait:GetDrawLayer() return "BACKGROUND", 1 end
stockToT.portrait = stockToT.Portrait
FocusFrame.totFrame = fixed()
MainActionBar, ActionButton1 = fixed(), fixed()
ActionButton1.icon, ActionButton1.NormalTexture = widget(), widget()
ActionButton1.TextOverlayContainer = { HotKey = widget() }
MainActionBar.EndCaps = widget()
fire("PLAYER_ENTERING_WORLD")
assert(not ns.DarkPlayerFrame and MainActionBar.EndCaps.alpha == .8)
combat = true
toggle("DarkUnitFrames", true)
toggle("DarkActionBars", true)
assert(not ns.DarkPlayerFrame and not next(ActionButton1.icon.masks))
combat = false
fire("PLAYER_REGEN_ENABLED")
local panel = assert(ns.DarkPlayerFrame)
local function checkLeader(active)
    for _, icon in ipairs({ crown, guide }) do
        local anchor = icon.points.BOTTOMLEFT
        assert(anchor and anchor[1] == panel and anchor[2] == "TOPLEFT", "Align the crown above the left edge")
        assert(anchor[3] == 0 and anchor[4] == 3 and icon:GetNumPoints() == 1)
        assert(icon:GetEffectiveScale() == panel:GetEffectiveScale())
        assert(icon:IsShown() == (icon == active) and icon.alpha == .8, "Blizzard owns leader visibility")
    end
end
checkLeader(nil)
-- Blizzard switches between the leader and group guide without moving either icon.
for _, scale in ipairs({ .75, 1, 1.4, 2 }) do
    PlayerFrame:SetScale(scale)
    fire("EDIT_MODE_LAYOUTS_UPDATED")
    combat = true
    crown:Show()
    fire("GROUP_ROSTER_UPDATE")
    checkLeader(crown)
    crown:Hide()
    guide:Show()
    fire("PARTY_LEADER_CHANGED")
    checkLeader(guide)
    guide:Hide()
    fire("GROUP_ROSTER_UPDATE")
    checkLeader(nil)
    combat = false
end
PlayerFrame:SetScale(1)
crown:Show()
local function checkSwords(visible)
    local point = swords.points.CENTER
    assert(point and point[1] == panel.attackSlot and point[2] == "CENTER" and not swords.points.TOPLEFT,
        "Center the swords in the gap between the name and percentage")
    assert((point[3] or 0) == 0 and (point[4] or 0) == 0)
    assert(swords:IsShown() == visible)
    local left, right = panel.name.points.LEFT, panel.percent.points.RIGHT
    assert(left[1] == 7 and left[2] == 0 and right[1] == -8 and right[2] == 0,
        "Keep both labels centered vertically in and out of combat")
    local start, finish = panel.attackSlot.points.LEFT, panel.attackSlot.points.RIGHT
    assert(start[1] == panel.name and start[2] == "LEFT" and start[3] == panel.name:GetStringWidth() and start[4] == 0)
    assert(finish[1] == panel.percent and finish[2] == "LEFT" and finish[3] == 0 and finish[4] == 0)
    assert(panel.name.points.RIGHT[1] == panel.percent and panel.name.points.RIGHT[3] == -24)
end
checkSwords(false)
assert(not rest:IsShown(), "Do not force the resting animation outside an inn")
-- Blizzard shows the resting animation on entry and may already show it at login.
rest:Show()
assert(rest:GetAlpha() == .8, "Dark unit frames must leave the resting animation visible")
fire("PLAYER_ENTERING_WORLD", false, true)
checkLeader(crown)
assert(rest:IsShown() and rest:GetAlpha() == .8 and context.alpha == .8)
assert(not context.AttackIcon:IsShown(), "Resting must not force the combat swords on")
checkSwords(false)
assert(context.PlayerPortraitCornerIcon.alpha == 0 and playerMain.disabled == "OVERLAY")
rest:Hide()
assert(panel.name.text == "2 | Soren" and panel.percent.text == "75%" and panel.power.value == 10)
assert(PlayerFrame.PlayerFrameContainer.alpha == 0 and MainActionBar.EndCaps.alpha == 0)
assert(next(ActionButton1.icon.masks) and ActionButton1.TextOverlayContainer.HotKey.flags == "OUTLINE")
local count = #frames
fire("EDIT_MODE_LAYOUTS_UPDATED")
assert(count == #frames, "Refresh must reuse existing art")
assert(not rest:IsShown() and rest:GetAlpha() == .8, "Leaving the inn must keep Blizzard in control")
local targetPanel, totPanel, focusPanel, focusTarget
for _, f in ipairs(frames) do
    if f.parent == TargetFrame then targetPanel = f end
    if f.parent == TargetFrame.totFrame then totPanel = f end
    if f.parent == FocusFrame then focusPanel = f end
    if f.parent == FocusFrame.totFrame then focusTarget = f end
end
-- Combat feedback and reaction changes rewrite the stock textures after login.
combat = true
context.AttackIcon:Show()
checkSwords(true)
assert(not rest:IsShown() and panel.health.points.BOTTOMRIGHT[2] == 6)
for _, value in ipairs({ 100, 99, 9, 75 }) do
    hp = value
    fire("UNIT_HEALTH", "player")
    assert(panel.percent.text == value .. "%" and panel.percent.width == 33 and panel.percent.justify == "RIGHT")
    checkSwords(true)
end
target = "Boar"
fire("PLAYER_TARGET_CHANGED")
playerMain.StatusTexture:SetAlpha(.9)
targetMain.ReputationColor:SetAlpha(1)
assert(playerMain.disabled == "OVERLAY", "Stock combat ring became visible")
assert(playerMain.HitIndicator.alpha == 0, "Stock hit text overlaps the portrait")
assert(context.AttackIcon:IsShown() and context.AttackIcon:GetAlpha() == .8, "Keep Blizzard's crossed swords visible")
assert(playerMain.AlternatePowerBarArea.alpha == .8 and playerMain.alpha == .8)
assert(targetMain.disabled == "BACKGROUND", "Reaction color leaked over target")
assert(TargetFrame.TargetFrameContent.TargetFrameContentContextual.alpha == .8, "Keep target auras")
assert(not targetPanel.power.shown and targetPanel.portrait.unit == "target")
assert(totPanel.portrait.unit == "targettarget" and totPanel.portrait.points.LEFT)
assert(focusTarget.portrait.unit == "focustarget" and totPanel.name.text == "Soren")
for _, frame in ipairs({ panel, targetPanel }) do
    assert(frame.portrait.square and frame.portrait.width == frame.portrait.height)
    assert(next(frame.portrait.masks), "Keep the dark panel mask")
end
assert(not panel.dragon and not focusPanel.dragon and not focusPanel.portrait.square)
assert(not totPanel.portrait.square and not focusTarget.portrait.square)
do
    local dragon = targetPanel.dragon
    assert(not dragon.shown and TargetFrame.TargetFrameContainer.alpha == 0)
    -- Retail normally gives non-elite rares only a star. Forever uses a winged dragon.
    function GetBossPortraitFrameData(unit, kind)
        assert(unit == "target")
        if kind == "elite" then
            if ns.IsForever then return "gold", 0, 1 end
            return "gold", -11, -8
        end
        if ns.IsForever and (kind == "rare" or kind == "rareelite") then return "winged", 8, -7 end
        if kind == "rareelite" then return "silver", -11, -8 end
    end
    for _, forever in ipairs({ false, true }) do
        ns.IsForever = forever
        classification = "elite"
        fire("PLAYER_TARGET_CHANGED")
        assert(dragon.shown and dragon.atlas == "gold" and dragon.useSize)
        assert(dragon.scale == targetPanel.portrait.height / 58)
        local anchor = dragon.points.TOPRIGHT
        assert(anchor[1] == targetPanel.portrait and anchor[2] == "TOPRIGHT")
        assert(anchor[3] == (forever and 26 or 15) and anchor[4] == (forever and 20 or 11))
        classification = "rare"
        fire("UNIT_CLASSIFICATION_CHANGED", "target")
        assert(dragon.shown and dragon.atlas == (forever and "winged" or "silver"))
        classification = "normal"
        fire("PLAYER_TARGET_CHANGED")
        assert(not dragon.shown)
        classification = "rareelite"
        fire("PLAYER_TARGET_CHANGED")
        assert(dragon.shown and dragon.atlas == (forever and "winged" or "silver"))
        classification = "normal"
        fire("UNIT_CLASSIFICATION_CHANGED", "target")
        assert(not dragon.shown)
    end
    ns.IsForever = false
end
totPanel.portrait.unit = nil
fire("UNIT_PORTRAIT_UPDATE", "targettarget")
assert(totPanel.portrait.unit == "targettarget")
combat = false
context.AttackIcon:Hide()
checkSwords(false)
fire("EDIT_MODE_LAYOUTS_UPDATED")
assert(not context.AttackIcon:IsShown() and context.AttackIcon:GetAlpha() == .8)
target = nil
fire("PLAYER_TARGET_CHANGED")
assert(not targetPanel.shown)
target = "New"
fire("PLAYER_TARGET_CHANGED")
assert(targetPanel.shown and targetPanel.name.text == "2 | New")
assert(targetPanel.power.shown and targetPanel.power.value == 10)
assert(targetPanel.power.points.BOTTOMLEFT and targetPanel.power.points.BOTTOMRIGHT)
local playerTarget, targetClass, playerToT = true, "PRIEST", true
local playerFocus, playerFocusTarget = true, true
function UnitIsPlayer(unit)
    if unit == "focus" then return playerFocus end
    if unit == "focustarget" then return playerFocusTarget end
    if unit == "targettarget" then return playerToT end
    if unit == "party1" or unit == "party2" then return true end
    return unit == "player" or playerTarget
end
function UnitClass(unit)
    if unit == "focustarget" then return "Mage", "MAGE" end
    return "Class", unit == "target" and targetClass or "PRIEST"
end
RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 }, MAGE = { r = .25, g = .78, b = .92 } }
local function checkTint(frame, r, g, b)
    local color = frame.health.color
    assert(frame.health.fill.path:find("WHITE8X8", 1, true))
    assert(color[1] == r * .70 and color[2] == g * .70 and color[3] == b * .70)
end
local function checkToTPortrait()
    local portrait = totPanel.portrait
    local mask = assert(next(portrait.masks))
    assert(mask.anchor == totPanel and portrait.unit == "targettarget" and totPanel.shown)
    -- Blizzard refreshes the larger stock portrait even while the dark panel is active.
    stockToT.Portrait:SetAlpha(1)
    assert(stockToT.disabled == stockToT.Portrait:GetDrawLayer(), "Stock portrait extends beyond the dark frame")
    local scale = stockToT:GetEffectiveScale()
    local size = portrait:GetEffectiveScale() * portrait.height
    assert(portrait.width == portrait.height and portrait.points.LEFT and not next(portrait.points.LEFT))
    assert(size == totPanel.height * scale and size == totPanel.health.points.TOPLEFT[1] * scale,
        "Fit the portrait between the left edge and the health bar at the current scale")
end
function UnitSelectionColor(unit)
    if unit == "targettarget" then return 0, 1, 0 end
    return 1, 1, 0
end
local colorBar = { GetStatusBarColor = function() return .85, .1, .2 end }
local plate = { UnitFrame = { HealthBarsContainer = { healthBar = colorBar } } }
local totPlate = { UnitFrame = { healthBar = { GetStatusBarColor = function() return .1, .6, .3 end } } }
local focusPlate = { UnitFrame = { healthBar = { GetStatusBarColor = function() return .4, .8, .2 end } } }
local focusTargetPlate = { UnitFrame = { healthBar = { GetStatusBarColor = function() return .9, .2, .1 end } } }
C_NamePlate = { GetNamePlateForUnit = function(unit)
    if unit == "focus" then return focusPlate end
    if unit == "focustarget" then return focusTargetPlate end
    if unit == "targettarget" then return totPlate end
    return plate
end }
fire("EDIT_MODE_LAYOUTS_UPDATED")
checkTint(panel, 1, 1, 1)
checkTint(targetPanel, 1, 1, 1)
assert(RAID_CLASS_COLORS.PRIEST.r == 1, "Do not change Blizzard's shared class colors")
targetClass = "MAGE"
fire("PLAYER_TARGET_CHANGED")
checkTint(targetPanel, .25, .78, .92)
checkTint(panel, 1, 1, 1)
checkTint(totPanel, 1, 1, 1)
checkTint(focusPanel, 1, 1, 1)
checkTint(focusTarget, .25, .78, .92)
-- Focus can change targets without changing the player's target.
playerFocus = false
fire("PLAYER_FOCUS_CHANGED")
checkTint(focusPanel, .4, .8, .2)
checkTint(focusTarget, .25, .78, .92)
playerFocusTarget = false
fire("UNIT_TARGET", "focus")
checkTint(focusTarget, .9, .2, .1)
checkTint(targetPanel, .25, .78, .92)
checkTint(totPanel, 1, 1, 1)
focusTargetPlate = nil
fire("NAME_PLATE_UNIT_REMOVED", "nameplate3")
checkTint(focusTarget, 1, 1, 0)
focusPlate = nil
fire("UNIT_FACTION", "focus")
checkTint(focusPanel, 1, 1, 0)
playerFocusTarget = true
fire("UNIT_FLAGS", "focustarget")
checkTint(focusTarget, .25, .78, .92)
hasFocus = false
fire("PLAYER_FOCUS_CHANGED")
assert(not focusPanel.shown and not focusTarget.shown)
hasFocus, playerFocus = true, true
fire("PLAYER_FOCUS_CHANGED")
assert(focusPanel.shown and focusTarget.shown)
checkTint(focusPanel, 1, 1, 1)
checkTint(focusTarget, .25, .78, .92)
-- Only the target's target changes. Its plate and selection color are independent.
playerToT = false
fire("UNIT_TARGET", "target")
checkTint(totPanel, .1, .6, .3)
checkTint(targetPanel, .25, .78, .92)
totPlate = nil
fire("NAME_PLATE_UNIT_REMOVED", "nameplate2")
checkTint(totPanel, 0, 1, 0)
playerToT = true
fire("UNIT_TARGET", "target")
checkTint(totPanel, 1, 1, 1)
playerTarget = false
fire("UNIT_FACTION", "target")
checkTint(targetPanel, .85, .1, .2)
function plate:IsForbidden() return true end
fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
checkTint(targetPanel, 1, 1, 0)
checkTint(totPanel, 1, 1, 1)
local secret = {}
ns.CanUseValue = function(value) return value ~= secret end
do
    panel.name.stringWidth = 80
    fire("UNIT_NAME_UPDATE", "player")
    checkSwords(false)
    for _, state in ipairs({ { 135, true }, { secret, false }, { 80, secret } }) do
        panel.name.stringWidth, panel.name.truncated = state[1], state[2]
        fire("UNIT_NAME_UPDATE", "player")
        local start = panel.attackSlot.points.LEFT
        assert(start[1] == panel.name and start[2] == "RIGHT" and start[3] == 0,
            "Use the reserved gap for long or restricted names")
    end
    panel.name.stringWidth, panel.name.truncated = nil, false
    fire("UNIT_NAME_UPDATE", "player")
    checkSwords(false)
end
do
    -- Keep the enemy selected while its target joins the party and changes.
    local oldClass = UnitClass
    local direct, member = "MAGE", nil
    function UnitClass(unit)
        if unit == "targettarget" then return "Class", direct end
        if unit == "party1" then return "Mage", "MAGE" end
        return oldClass(unit)
    end
    function UnitIsUnit(unit, other)
        assert(unit == "targettarget")
        if member == secret then return secret end
        return member == other
    end
    local function checkMageScales()
        for _, scale in ipairs({ .75, 1, 1.4, 2 }) do
            stockToT:SetScale(scale)
            fire("EDIT_MODE_LAYOUTS_UPDATED")
            checkToTPortrait()
            checkTint(totPanel, .25, .78, .92)
        end
        stockToT:SetScale(1)
    end
    fire("UNIT_TARGET", "target")
    checkMageScales()
    direct, member, combat = secret, "party1", true
    -- Blizzard can supply display-only RGB channels for a restricted class.
    C_ClassColor = { GetClassColor = function(class)
        assert(class == secret)
        return { r = secret, g = secret, b = secret }
    end }
    fire("UNIT_TARGET", "target")
    local bar = totPanel.health
    assert(bar.color[1] == secret and bar.color[2] == secret and bar.color[3] == secret,
        "Pass restricted class colors directly to the target-of-target bar")
    assert(bar.fill.solid[1] == .70 and bar.fill.solid[2] == .70 and bar.fill.solid[3] == .70)

    -- With no native color, use only a readable, confirmed party match.
    C_ClassColor.GetClassColor = function() return secret end
    fire("GROUP_ROSTER_UPDATE")
    checkToTPortrait()
    checkTint(totPanel, .25, .78, .92)
    assert(not bar.fill.solid)
    C_ClassColor, direct = nil, nil
    member = "party2"
    fire("UNIT_TARGET", "target")
    checkTint(totPanel, 1, 1, 1)
    playerToT, member = false, nil
    fire("UNIT_TARGET", "target")
    checkTint(totPanel, 0, 1, 0)
    playerToT, member, direct = true, secret, secret
    fire("UNIT_TARGET", "target")
    assert(bar.fill.path:find("DarkSilver", 1, true), "Never guess a restricted party match")
    member = "party1"
    fire("UNIT_TARGET", "target")
    checkTint(totPanel, .25, .78, .92)
    combat = false
    toggle("DarkUnitFrames", false)
    assert(not stockToT.disabled and stockToT.Portrait:GetAlpha() == .8, "Restore the stock portrait")
    fire("GROUP_ROSTER_UPDATE")
    assert(not totPanel.shown, "Roster changes must not reactivate disabled unit frames")
    toggle("DarkUnitFrames", true)
    fire("PLAYER_ENTERING_WORLD", false, true)
    checkToTPortrait()
    checkTint(totPanel, .25, .78, .92)
    checkMageScales()
    member, direct = nil, "MAGE"
    fire("GROUP_ROSTER_UPDATE")
    checkTint(totPanel, .25, .78, .92)
    checkTint(targetPanel, 1, 1, 0)
    UnitClass, UnitIsUnit = oldClass, nil
end
classification = "elite"
fire("PLAYER_TARGET_CHANGED")
assert(targetPanel.dragon.shown)
local portraitData = GetBossPortraitFrameData
GetBossPortraitFrameData = function() return "gold", secret, 1 end
fire("UNIT_CLASSIFICATION_CHANGED", "target")
assert(not targetPanel.dragon.shown, "Never calculate with restricted dragon offsets")
GetBossPortraitFrameData = portraitData
fire("UNIT_PORTRAIT_UPDATE", "target")
assert(targetPanel.dragon.shown and targetPanel.portrait.square)
classification = secret
playerTarget = secret
fire("PLAYER_TARGET_CHANGED")
assert(not targetPanel.dragon.shown, "Never retain a previous dragon for restricted classifications")
classification = "normal"
assert(targetPanel.health.fill.path:find("DarkSilver", 1, true), "Do not retain a previous target color")
assert(targetPanel.health.color[1] == 1 and targetPanel.health.color[3] == 1)
checkTint(panel, 1, 1, 1)
ns.CanUseValue = function() return true end
playerTarget = true
-- Pass the restricted value directly to the bar. Arithmetic on it would fail.
hp, CurveConstants = {}, { ScaleTo100 = {} }
function UnitHealthPercent(_, _, scale) assert(scale == CurveConstants.ScaleTo100); return 42 end
fire("UNIT_HEALTH", "player")
assert(panel.health.value == hp and panel.percent.text == "42%")
-- Mage uses one resource. Shaman and Balance Druid also show mana, even
-- with an empty primary bar. Only the player gets the extra row.
do
    local oldKind, oldMax, oldPower = UnitPowerType, UnitPowerMax, UnitPower
    local kind, token, mana = 11, "MAELSTROM", 50000
    assert(AlternatePowerBar.alpha == 0, "Stock mana and its numbers must not hang below the dark frame")
    assert(not panel.secondary.shown and not targetPanel.secondary and not focusPanel.secondary)
    assert(panel.power.points.BOTTOMLEFT[2] == 0 and panel.health.points.BOTTOMRIGHT[2] == 6)
    function UnitPowerType(unit)
        if unit == "player" then return kind, token end
        return oldKind(unit)
    end
    function UnitPowerMax(unit, power)
        if unit == "player" then return power == 0 and 50000 or 100 end
        return oldMax(unit)
    end
    function UnitPower(unit, power)
        if unit == "player" then return power == 0 and mana or 0 end
        return oldPower(unit)
    end
    PowerBarColor = { MANA = { r = 0, g = 0, b = 1 }, MAELSTROM = { r = 0, g = .5, b = 1 } }
    AlternatePowerBar.powerType, AlternatePowerBar.powerName = 0, "MANA"
    AlternatePowerBar:Show()
    fire("UNIT_DISPLAYPOWER", "player")
    assert(panel.secondary.shown and panel.secondary.max == 50000 and panel.secondary.value == mana)
    assert(panel.power.shown and panel.power.value == 0 and panel.power.max == 100)
    assert(panel.secondary.color[2] == 0 and panel.power.color[2] == .5)
    assert(panel.secondary.points.BOTTOMLEFT[1] == panel.power.points.BOTTOMLEFT[1])
    assert(panel.secondary.points.BOTTOMRIGHT[1] == panel.power.points.BOTTOMRIGHT[1])
    assert(panel.secondary.points.BOTTOMLEFT[2] == 0 and panel.power.points.BOTTOMLEFT[2] == 6)
    assert(panel.health.points.BOTTOMRIGHT[2] == 12)
    local total = #frames
    fire("PLAYER_ENTERING_WORLD", false, true)
    assert(#frames == total and panel.secondary.shown and AlternatePowerBar.alpha == 0)
    combat = true
    swords:Show()
    checkSwords(true)
    mana = secret
    ns.CanUseValue = function(value) return value ~= secret end
    fire("UNIT_POWER_UPDATE", "player", "MANA")
    assert(panel.secondary.value == secret)
    AlternatePowerBar.shown = secret
    fire("UNIT_DISPLAYPOWER", "player")
    assert(not panel.secondary.shown, "Hide secondary power when its visibility is restricted")
    AlternatePowerBar.shown = true
    fire("UNIT_DISPLAYPOWER", "player")
    assert(panel.secondary.shown)
    ns.CanUseValue = function() return true end
    AlternatePowerBar:Hide()
    assert(not panel.secondary.shown and panel.power.points.BOTTOMLEFT[2] == 0)
    assert(panel.health.points.BOTTOMRIGHT[2] == 6)
    kind, token, mana = 8, "LUNAR_POWER", 0
    AlternatePowerBar:Show()
    assert(panel.secondary.shown and panel.secondary.value == 0 and panel.health.points.BOTTOMRIGHT[2] == 12)
    checkSwords(true)
    swords:Hide()
    rest:Show()
    checkSwords(false)
    assert(rest:IsShown() and rest:GetAlpha() == .8)
    rest:Hide()
    combat = false
    UnitPowerType, UnitPowerMax, UnitPower, PowerBarColor = oldKind, oldMax, oldPower, nil
end
classification = "rareelite"
fire("PLAYER_ENTERING_WORLD", false, true)
assert(targetPanel.dragon.shown and targetPanel.dragon.atlas == "silver")
combat = true
toggle("DarkUnitFrames", false)
checkLeader(crown)
combat = false
fire("PLAYER_REGEN_ENABLED")
assert(not targetPanel.shown and TargetFrame.TargetFrameContainer.alpha == .8)
do
    local key, parent, relative, x, y = swords:GetPoint()
    assert(key == "TOPLEFT" and parent == context and relative == "TOPLEFT" and x == 64 and y == -62)
    assert(not swords.points.CENTER, "Remove the dark anchor when disabled")
    for _, icon in ipairs({ crown, guide }) do
        local p, owner, edge, dx, dy = icon:GetPoint()
        assert(p == "TOPLEFT" and owner == context and edge == "TOPLEFT" and dx == 86 and dy == -10)
        assert(icon:GetNumPoints() == 1 and icon:IsShown() == (icon == crown))
    end
end
classification = "normal"
swords:Show()
assert(panel.name.points.LEFT[2] == 0, "Ignore stock icon changes while disabled")
-- An unreadable anchor cannot safely be restored. Leave it alone and retry on refresh.
swords.points.TOPLEFT[4] = secret
crown.points.TOPLEFT[3] = secret
context.GuideIcon = nil
ns.CanUseValue = function(value) return value ~= secret end
toggle("DarkUnitFrames", true)
assert(swords.points.TOPLEFT[4] == secret and not swords.points.CENTER)
assert(crown.points.TOPLEFT[3] == secret and not crown.points.BOTTOMLEFT)
ns.CanUseValue = function() return true end
swords.points.TOPLEFT[4] = -62
crown.points.TOPLEFT[3], context.GuideIcon = 86, guide
fire("EDIT_MODE_LAYOUTS_UPDATED")
checkLeader(crown)
checkSwords(true)
swords:Hide()
checkSwords(false)
assert(targetPanel.shown and not targetPanel.dragon.shown)
toggle("DarkUnitFrames", false)
assert(AlternatePowerBar.alpha == .8 and AlternatePowerBar.shown)
AlternatePowerBar:Hide()
assert(not ns.DarkPlayerFrame and not panel.shown and PlayerFrame.PlayerFrameContainer.alpha == .8)
assert(not playerMain.disabled and not targetMain.disabled and targetMain.alpha == .8)
assert(context.AttackIcon.alpha == .8 and playerMain.HitIndicator.alpha == .8 and not totPanel.shown)
assert(MainActionBar.EndCaps.alpha == 0)
toggle("DarkActionBars", false)
assert(not next(ActionButton1.icon.masks) and MainActionBar.EndCaps.alpha == .8)
assert(ActionButton1.TextOverlayContainer.HotKey.flags == "")
-- Boss buttons load late, then receive different units across encounter phases.
do
    local exists, name, level, player, powerMax = UnitExists, UnitName, UnitLevel, UnitIsPlayer, UnitPowerMax
    local getPlate, names, buttons, bosses = C_NamePlate.GetNamePlateForUnit, {}, {}, {}
    function UnitExists(unit)
        if unit:match("^boss") then return names[unit] ~= nil end
        return exists(unit)
    end
    function UnitName(unit) return names[unit] or name(unit) end
    function UnitLevel(unit) return names[unit] and -1 or level(unit) end
    function UnitIsPlayer(unit) return not names[unit] and player(unit) end
    function UnitPowerMax(unit) return unit == "boss5" and 0 or powerMax(unit) end
    toggle("DarkBossFrames", true)
    toggle("DarkCastBars", true)
    BossTargetFrameContainer = { BossTargetFrames = {} }
    for i = 1, 5 do
        local button, main = fixed(), widget()
        main.HealthBarsContainer, main.ManaBar, main.Name, main.ReputationColor = widget(), widget(), widget(), widget()
        button.TargetFrameContainer, button.spellbar, button.powerBarAlt = widget(), fixed(), fixed()
        local bar = button.spellbar
        bar.Border, bar.Background, bar.TextBorder = widget(), widget(), widget()
        bar.Text, bar.CastTimeText, bar.BorderShield = widget(), widget(), widget()
        bar:SetStatusBarTexture("boss-cast")
        if i == 5 then bar.TextBorder:Hide() end
        button.TargetFrameContent = { TargetFrameContentMain = main,
            TargetFrameContentContextual = { RaidTargetIcon = widget(), HighLevelTexture = widget() } }
        function button:HookScript(event, handler)
            assert(event == "OnShow" and not self.onShow)
            self.onShow = handler
        end
        buttons[i] = button
        if i < 5 then BossTargetFrameContainer.BossTargetFrames[i] = button else Boss5TargetFrame = button end
    end
    fire("ADDON_LOADED", "Blizzard_UnitFrame")
    for i, button in ipairs(buttons) do
        for _, f in ipairs(frames) do
            if f.parent == button then bosses[i] = f end
        end
        assert(not bosses[i].shown and button.TargetFrameContainer.alpha == 0)
        assert(button.spellbar.alpha == .8 and button.powerBarAlt.alpha == .8)
        local bar = button.spellbar
        assert(bar.Border.alpha == 0 and bar.Background.alpha == 0 and bar.TextBorder.alpha == 0)
        assert(bar.Text.flags == "OUTLINE" and bar.CastTimeText.flags == "OUTLINE")
        assert(bar.fill.path == "boss-cast" and bar.BorderShield.alpha == .8)
        local layers = 0
        for _, f in ipairs(frames) do
            if f.parent == bar then
                assert(f.shown and f.points.TOPLEFT[1] == (i == 5 and bar or bar.TextBorder))
                layers = layers + 1
            end
        end
        assert(layers == 2, "Each boss cast needs a background and a rim")
        assert(button.TargetFrameContent.TargetFrameContentContextual.RaidTargetIcon.alpha == .8)
    end
    local first, last = bosses[1], bosses[5]
    local main = buttons[1].TargetFrameContent.TargetFrameContentMain
    assert(main.disabled and main.HealthBarsContainer.alpha == 0 and main.ManaBar.alpha == 0)
    assert(not targetMain.disabled and targetMain.HealthBarsContainer.alpha == .8)
    BossTargetFrameContainer.isInEditMode = true
    buttons[1]:onShow()
    assert(first.shown and first.portrait.unit == "player")
    BossTargetFrameContainer.isInEditMode = false
    local total = #frames
    fire("EDIT_MODE_LAYOUTS_UPDATED")
    assert(#frames == total and not first.shown)
    combat = true
    names.boss1, names.boss5 = "Dragon", "Whelp"
    fire("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
    assert(first.shown and first.name.text == "Dragon" and first.portrait.points.RIGHT)
    assert(first.portrait.unit == "boss1" and first.power.value == 10 and first.percent.text == "42%")
    assert(not bosses[2].shown and last.shown and last.name.text == "Whelp" and not last.power.shown)
    checkTint(first, 1, 1, 0)
    C_NamePlate.GetNamePlateForUnit = function(unit)
        if unit == "boss1" then return { UnitFrame = { healthBar = colorBar } } end
        return getPlate(unit)
    end
    fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
    checkTint(first, .85, .1, .2)
    checkTint(last, 1, 1, 0)
    last.health.value = nil
    fire("UNIT_HEALTH", "boss5")
    assert(last.health.value == hp)
    names.boss1, names.boss5 = nil, "Drake"
    fire("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
    assert(not first.shown and last.name.text == "Drake")
    names.boss1 = "Hydra"
    fire("UNIT_TARGETABLE_CHANGED", "boss1")
    assert(first.shown and first.name.text == "Hydra")
    toggle("DarkBossFrames", false)
    assert(first.shown and main.disabled)
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    buttons[1]:onShow()
    assert(not first.shown and not last.shown and not next(first.events))
    assert(not main.disabled and main.HealthBarsContainer.alpha == .8 and main.Name.alpha == .8)
    assert(buttons[5].spellbar.Border.alpha == 0, "Cast bars stay dark without dark boss frames")
    assert(buttons[1].TargetFrameContent.TargetFrameContentContextual.HighLevelTexture.alpha == .8)
    toggle("DarkUnitFrames", true)
    toggle("DarkBossFrames", true)
    assert(first.shown and main.disabled and targetMain.disabled)
    combat = true
    toggle("DarkCastBars", false)
    assert(buttons[1].spellbar.Border.alpha == 0)
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    for _, button in ipairs(buttons) do
        local bar = button.spellbar
        assert(bar.Border.alpha == .8 and bar.TextBorder.alpha == .8 and bar.Background.alpha == .8)
        assert(bar.Text.flags == "" and bar.CastTimeText.flags == "" and bar.BorderShield.alpha == .8)
        for _, f in ipairs(frames) do
            if f.parent == bar then assert(not f.shown) end
        end
    end
    assert(first.shown and main.disabled, "Restoring cast bars must not change boss frames")
    toggle("DarkBossFrames", false)
    assert(not main.disabled and targetMain.disabled)
    toggle("DarkUnitFrames", false)
    UnitExists, UnitName, UnitLevel, UnitIsPlayer, UnitPowerMax = exists, name, level, player, powerMax
    C_NamePlate.GetNamePlateForUnit = getPlate
    BossTargetFrameContainer, Boss5TargetFrame = nil, nil
end
-- The pet button survives dismissals, summons and vehicle transitions.
do
    local exists, name, player, powerMax = UnitExists, UnitName, UnitIsPlayer, UnitPowerMax
    local originalHP, originalCurve = hp, CurveConstants
    local petName, petPower
    function UnitExists(unit)
        if unit == "pet" then return petName ~= nil end
        return exists(unit)
    end
    function UnitName(unit) if unit == "pet" then return petName end return name(unit) end
    function UnitIsPlayer(unit) return unit ~= "pet" and player(unit) end
    function UnitPowerMax(unit) if unit == "pet" then return petPower end return powerMax(unit) end
    toggle("DarkPetFrame", true)
    PetFrame = fixed()
    PetFrame.unit, PetFrame.Portrait, PetFrame.AuraFrameContainer = "pet", fixed(), fixed()
    function PetFrame:Update() end
    PetFrameTexture, PetFrameFlash, PetAttackModeTexture = widget(), widget(), widget()
    PetName, PetFrameHealthBar, PetFrameManaBar = widget(), fixed(), fixed()
    -- Blizzard changes the atlas and handles the tooltip on the same 24x23 frame.
    local mood, icon, trim = fixed(), fixed(), {}
    PetFrameHappiness, mood.parent, mood.Texture, icon.parent = mood, PetFrame, icon, mood
    mood:SetSize(24, 23)
    icon:SetAllPoints(mood)
    function mood:CreateTexture(_, layer, _, level)
        assert(not trim[layer], "Reuse the happiness artwork")
        local texture = widget()
        texture.parent, texture.level = self, level
        trim[layer] = texture
        return texture
    end
    local tooltip, currentAtlas
    function mood:OnEnter() tooltip = self.Texture:GetAtlas() end
    function mood:OnLeave() tooltip = nil end
    local function updateHappiness(self)
        if not currentAtlas then self:Hide(); return end
        self.Texture:SetAtlas(currentAtlas)
        self:Show()
    end
    mood:RegisterEvent("UNIT_HAPPINESS")
    mood:SetScript("OnEvent", updateHappiness)
    frames[#frames+1] = mood
    local function changeMood(atlas)
        currentAtlas = atlas
        fire("UNIT_HAPPINESS", "pet")
    end
    changeMood("UI-PetHappiness")
    local labels = widget()
    PetHitIndicator = widget()
    function PetHitIndicator:GetParent() return labels end
    fire("ADDON_LOADED", "Blizzard_UnitFrame")
    local pet
    for _, f in ipairs(frames) do if f.parent == PetFrame then pet = f end end
    assert(pet and not pet.shown and PetFrameTexture.alpha == .8)
    local frameCount = #frames
    petName, petPower, hp, CurveConstants = "Frost", 100, 75, nil
    fire("UNIT_PET", "player")
    assert(pet.shown and pet.portrait.unit == "pet" and pet.portrait.points.LEFT)
    assert(pet.name.text == "2 | Frost" and pet.percent.text == "75%" and pet.power.value == 10)
    assert(pet.power.points.BOTTOMLEFT and pet.power.points.BOTTOMRIGHT)
    checkTint(pet, 1, 1, 0)
    assert(PetFrameTexture.alpha == 0 and PetFrame.Portrait.alpha == 0 and PetName.alpha == 0)
    assert(PetFrameFlash.alpha == 0 and PetAttackModeTexture.alpha == 0 and labels.alpha == 0)
    assert(PetFrameHealthBar.alpha == 0 and PetFrameManaBar.alpha == 0)
    assert(PetFrameHappiness.alpha == .8 and PetFrame.AuraFrameContainer.alpha == .8 and PetFrame.alpha == .8)
    local bg, rim = trim.BACKGROUND, trim.OVERLAY
    assert(bg and rim, "Missing dark background and rim on PetFrameHappiness")
    assert(bg.level < 0 and bg.solid[1] < .1 and next(bg.masks) and rim.path == ns.DarkUI.media .. "Rim")
    for _, atlas in ipairs({ "UI-PetMad", "UI-PetNeutral", "UI-PetHappiness" }) do
        changeMood(atlas)
        assert(bg.shown and rim.shown and mood.shown and icon.atlas == atlas)
        mood:OnEnter()
        assert(tooltip == atlas and mood.handler == updateHappiness)
        mood:OnLeave()
        assert(not tooltip)
    end
    changeMood(nil)
    PetFrame:Update()
    assert(not mood.shown and rim.parent == mood and bg.parent == mood)
    changeMood("UI-PetNeutral")
    for _, scale in ipairs({ .75, 1, 1.4, 2 }) do
        PetFrame:SetScale(scale)
        fire("EDIT_MODE_LAYOUTS_UPDATED")
        -- Both layers must stay inside the stock icon, clear of the bars and aura row.
        assert(icon.anchor == mood and mood.width == 24 and mood.height == 23)
        assert(bg.anchor == icon and rim.anchor == icon and not bg.points and not rim.points)
        assert(bg:GetEffectiveScale() == scale and rim:GetEffectiveScale() == scale)
        assert(pet.points.RIGHT[3] == -2 and pet.portrait.points.LEFT and icon.atlas == "UI-PetNeutral")
    end
    PetFrame:SetScale(1)
    petName = "Spark"
    fire("UNIT_PET", "player")
    assert(pet.name.text == "2 | Spark" and bg.shown and rim.shown)
    hp, petPower = 23, 0
    fire("UNIT_HEALTH", "pet")
    fire("UNIT_DISPLAYPOWER", "pet")
    assert(pet.percent.text == "23%" and not pet.power.shown)
    petName = nil
    fire("UNIT_PET", "player")
    assert(not pet.shown and PetFrameTexture.alpha == .8 and not bg.shown and not rim.shown)
    petName, petPower = "Ember", 50
    fire("PET_UI_UPDATE")
    assert(pet.shown and pet.name.text == "2 | Ember" and pet.power.shown and bg.shown and rim.shown)
    hp, CurveConstants = originalHP, originalCurve
    fire("UNIT_HEALTH", "pet")
    assert(pet.health.value == originalHP and pet.percent.text == "42%")
    PetFrame.unit = "player"
    PetFrame:Update()
    assert(not pet.shown and labels.alpha == .8 and PetFrameHealthBar.alpha == .8)
    assert(not bg.shown and not rim.shown)
    PetFrame.unit = "pet"
    fire("UNIT_EXITED_VEHICLE", "player")
    fire("PLAYER_ENTERING_WORLD", false, true)
    assert(pet.shown and #frames == frameCount and bg.shown and rim.shown)
    toggle("DarkUnitFrames", true)
    toggle("DarkUnitFrames", false)
    assert(pet.shown and PetFrameTexture.alpha == 0)
    combat = true
    toggle("DarkPetFrame", false)
    assert(pet.shown)
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    PetFrame:Update()
    assert(not pet.shown and PetName.alpha == .8 and PetFrameTexture.alpha == .8)
    assert(PetFrameFlash.alpha == .8 and PetAttackModeTexture.alpha == .8 and labels.alpha == .8)
    assert(not bg.shown and not rim.shown and mood.shown and icon.atlas == "UI-PetNeutral")
    assert(icon.alpha == .8 and not next(icon.masks) and icon.anchor == mood)
    mood:OnEnter()
    assert(tooltip == "UI-PetNeutral")
    mood:OnLeave()
    -- Retail can have no indicator, or a template without a usable texture.
    PetFrameHappiness = nil
    toggle("DarkPetFrame", true)
    fire("PLAYER_ENTERING_WORLD", false, true)
    assert(pet.shown and not rim.shown)
    PetFrameHappiness = fixed()
    PetFrame:Update()
    assert(pet.shown and not rim.shown)
    PetFrameHappiness = mood
    fire("PLAYER_ENTERING_WORLD", false, true)
    assert(bg.shown and rim.shown and icon.atlas == "UI-PetNeutral")
    local canUse = ns.CanUseValue
    ns.CanUseValue = function(value) return value ~= icon end
    PetFrame:Update()
    assert(pet.shown and not bg.shown and not rim.shown)
    ns.CanUseValue = canUse
    PetFrame:Update()
    assert(bg.shown and rim.shown)
    toggle("DarkPetFrame", false)
    mood:UnregisterAllEvents()
    UnitExists, UnitName, UnitIsPlayer, UnitPowerMax = exists, name, player, powerMax
    hp, CurveConstants = originalHP, originalCurve
end
-- Group frames retain native status bars and all their heal/role overlays.
do
    local oldClass = UnitClass
    function UnitClass(unit) return "Class", (unit == "party1" or unit == "raid1") and "MAGE" or "PRIEST" end
    local function member(unit, compact)
        local f, bar = fixed(), fixed()
        f.unit, f.health = unit, bar
        bar:SetStatusBarTexture("stock")
        bar:SetStatusBarColor(0, 1, 0)
        function bar:GetStatusBarColor() return self.color[1], self.color[2], self.color[3] end
        bar.MyHealPredictionBar = widget()
        if compact then
            f.healthBar, f.name, f.background = bar, widget(), widget()
        else
            f.HealthBarContainer = { HealthBar = bar }
            f.Texture, f.Name, f.Portrait, f.PortraitMask = widget(), widget(), widget(), widget()
            f.Portrait:AddMaskTexture(f.PortraitMask)
            f.PartyMemberOverlay = { RoleIcon = widget(), Status = widget() }
            function f:UpdateArt() bar.fill:SetAtlas("new-art") end
        end
        return f
    end
    toggle("DarkPartyFrames", true)
    local regular, compact = member("party1"), member("player", true)
    local raid, pet, forbidden = member("raid1", true), member("partypet1", true), member("party4", true)
    function forbidden:IsForbidden() return true end
    PartyFrame = fixed()
    function PartyFrame:InitializePartyMemberFrames() self.MemberFrame1 = regular end
    function CompactPartyFrame_Generate()
        CompactPartyFrame = { memberUnitFrames = { compact, raid, pet, forbidden } }
        function CompactPartyFrame:RefreshMembers() end
    end
    fire("ADDON_LOADED", "Blizzard_UnitFrame")
    PartyFrame:InitializePartyMemberFrames()
    checkTint(regular, .25, .78, .92)
    CompactPartyFrame_Generate()
    checkTint(compact, 1, 1, 1)
    assert(regular.Texture.alpha == 0 and not regular.Portrait.masks[regular.PortraitMask])
    assert(regular.PartyMemberOverlay.RoleIcon.alpha == .8 and regular.health.MyHealPredictionBar.alpha == .8)
    assert(compact.background.alpha == 0 and compact.name.flags == "OUTLINE")
    assert(raid.background.alpha == .8 and pet.background.alpha == .8 and forbidden.background.alpha == .8)
    local before = #frames
    regular:UpdateArt()
    checkTint(regular, .25, .78, .92)
    compact.unit = "party1"
    CompactPartyFrame:RefreshMembers()
    checkTint(compact, .25, .78, .92)
    compact.health:SetStatusBarColor(.2, .5, .3)
    checkTint(compact, .25, .78, .92)
    regular.unit = "party2"
    fire("GROUP_ROSTER_UPDATE")
    checkTint(regular, 1, 1, 1)
    fire("PLAYER_ENTERING_WORLD", false, true)
    checkTint(compact, .25, .78, .92)
    assert(#frames == before and not ns.DarkPlayerFrame)
    compact.unit = "raid1"
    CompactPartyFrame:RefreshMembers()
    assert(compact.background.alpha == .8 and compact.health.color[1] == .2)
    compact.unit = "party1"
    fire("GROUP_ROSTER_UPDATE")
    combat = true
    toggle("DarkPartyFrames", false)
    assert(regular.Texture.alpha == 0)
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    assert(regular.Texture.alpha == .8 and regular.Portrait.masks[regular.PortraitMask])
    assert(regular.health.fill.atlas == "new-art" and regular.Name.flags == "")
    assert(compact.health.fill.path == "stock" and not next(compact.health.fill.masks))
    assert(compact.health.color[1] == .2 and compact.background.alpha == .8)
    compact.health:SetStatusBarColor(.8, .2, .1)
    assert(compact.health.color[1] == .8, "Disabled hooks must leave native colors alone")

    -- Blizzard enumerates arena and party groups along with the normal raid list.
    toggle("DarkRaidFrames", true)
    CompactRaidGroupTypeEnum = { Raid = 0, Party = 1, Arena = 2 }
    compact.groupType = CompactRaidGroupTypeEnum.Party
    local function raidMember(unit)
        local f = member(unit, true)
        f.groupType = CompactRaidGroupTypeEnum.Raid
        return f
    end
    local single, preview = raidMember("raid1"), raidMember("player")
    local arena, mini, tankTarget = raidMember("raid3"), raidMember("raidpet1"), raidMember("raid1target")
    arena.groupType = CompactRaidGroupTypeEnum.Arena
    single.inUse = true
    single.health.fill:SetAtlas("raid-fill")
    local groups = {}
    CompactRaidFrameContainer = fixed()
    function CompactRaidFrameContainer:LayoutFrames() end
    function CompactRaidFrameContainer:ApplyToFrames(list, visit)
        assert(list == "normal", "Do not touch pets or tank target frames")
        for _, f in ipairs({ single, preview, compact, arena, mini, tankTarget, forbidden }) do visit(f) end
        for _, group in ipairs(groups) do
            for _, f in ipairs(group) do visit(f) end
        end
    end
    fire("ADDON_LOADED", "Blizzard_CompactRaidFrames")
    checkTint(single, .25, .78, .92)
    checkTint(preview, 1, 1, 1)
    assert(single.background.alpha == 0 and single.name.flags == "OUTLINE" and next(single.health.fill.masks))
    assert(single.health.MyHealPredictionBar.alpha == .8)
    assert(compact.background.alpha == .8 and arena.background.alpha == .8 and mini.background.alpha == .8)
    assert(tankTarget.background.alpha == .8 and forbidden.background.alpha == .8)
    single.health:SetStatusBarColor(.1, .2, .3)
    checkTint(single, .25, .78, .92)
    toggle("DarkPartyFrames", true)
    checkTint(compact, .25, .78, .92)
    single.inUse = false
    for group = 1, 8 do
        groups[group] = {}
        for i = 1, 5 do groups[group][i] = raidMember("raid" .. ((group - 1) * 5 + i)) end
    end
    CompactRaidFrameContainer:LayoutFrames()
    assert(single.background.alpha == .8 and single.health.fill.atlas == "raid-fill" and single.health.color[1] == .1)
    checkTint(groups[1][1], .25, .78, .92)
    checkTint(groups[8][5], 1, 1, 1)
    local frameCount = #frames
    groups[8][5].unit, groups[1][1].unit = "raid1", nil
    fire("GROUP_ROSTER_UPDATE")
    assert(groups[1][1].background.alpha == .8)
    checkTint(groups[8][5], .25, .78, .92)
    fire("PLAYER_ENTERING_WORLD", false, true)
    assert(#frames == frameCount, "Reusing raid frames must not duplicate artwork")
    combat = true
    toggle("DarkRaidFrames", false)
    assert(groups[8][5].background.alpha == 0)
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    assert(groups[8][5].background.alpha == .8 and not next(groups[8][5].health.fill.masks))
    assert(groups[8][5].health.fill.path == "stock" and groups[8][5].name.flags == "")
    checkTint(compact, .25, .78, .92)

    -- Arena frames are created on demand, with separate pre-match and stealth art.
    local opponent, enemyPet = member("player", true), member("arenapet1", true)
    opponent.groupType = CompactRaidGroupTypeEnum.Arena
    opponent.CcRemoverFrame, opponent.DebuffFrame, opponent.CastingBarFrame = fixed(), fixed(), fixed()
    opponent.SpellDiminishStatusTray = fixed()
    local bar = opponent.CastingBarFrame
    bar.Border, bar.Background, bar.TextBorder = widget(), widget(), widget()
    bar.Text, bar.CastTimeText, bar.BorderShield = widget(), widget(), widget()
    bar:SetStatusBarTexture("arena-cast")
    bar:Hide()
    forbidden.CastingBarFrame = { Border = widget() }
    enemyPet.CastingBarFrame = { Border = widget() }
    local prep, stealth = fixed(), fixed()
    prep.BarTexture, prep.SpecNameText, prep.ClassNameText, prep.RoleIconTexture = widget(), widget(), widget(), widget()
    stealth.BarTexture, stealth.BackgroundTexture, stealth.NameText, stealth.StealthIcon = widget(), widget(), widget(), widget()
    local class = "MAGE"
    local partyClass = UnitClass
    function UnitClass(unit)
        if unit == "arena1" then return "Class", class end
        return partyClass(unit)
    end
    -- Cast bars alone must handle the initial creation of the arena layout.
    toggle("DarkCastBars", true)
    function CompactArenaFrame_Generate()
        CompactArenaFrame = fixed()
        CompactArenaFrame.memberUnitFrames = { opponent, forbidden }
        CompactArenaFrame.petUnitFrames = { enemyPet }
        CompactArenaFrame.PreMatchFramesContainer = { preMatchUnitFrames = { prep } }
        CompactArenaFrame.stealthedUnitFrames = { stealth }
        function CompactArenaFrame:RefreshMembers() end
    end
    fire("ADDON_LOADED", "Blizzard_UnitFrame")
    CompactArenaFrame_Generate()
    assert(bar.Border.alpha == 0 and bar.Background.alpha == 0 and bar.TextBorder.alpha == 0)
    assert(bar.Text.flags == "OUTLINE" and bar.CastTimeText.flags == "OUTLINE")
    assert(not bar.shown and bar.fill.path == "arena-cast" and bar.BorderShield.alpha == .8)
    assert(forbidden.CastingBarFrame.Border.alpha == .8 and enemyPet.CastingBarFrame.Border.alpha == .8)
    assert(opponent.background.alpha == .8 and not next(prep.BarTexture.masks))
    local second = member("arena2", true)
    second.CastingBarFrame = fixed()
    second.CastingBarFrame.Border = widget()
    CompactArenaFrame.memberUnitFrames[3] = second
    CompactArenaFrame:RefreshMembers()
    assert(second.CastingBarFrame.Border.alpha == 0)
    toggle("DarkArenaFrames", true)
    toggle("DarkCastBars", false)
    assert(bar.Border.alpha == .8 and bar.Text.flags == "" and second.CastingBarFrame.Border.alpha == .8)
    toggle("DarkCastBars", true)
    checkTint(opponent, 1, 1, 1)
    assert(opponent.background.alpha == 0 and opponent.name.flags == "OUTLINE" and next(opponent.health.fill.masks))
    assert(next(prep.BarTexture.masks) and next(stealth.BarTexture.masks) and next(stealth.BackgroundTexture.masks))
    assert(prep.SpecNameText.flags == "OUTLINE" and stealth.NameText.flags == "OUTLINE")
    assert(stealth.StealthIcon.alpha == .8 and prep.RoleIconTexture.alpha == .8)
    assert(opponent.CcRemoverFrame.alpha == .8 and opponent.DebuffFrame.alpha == .8)
    assert(opponent.CastingBarFrame.alpha == .8 and opponent.SpellDiminishStatusTray.alpha == .8)
    assert(enemyPet.background.alpha == .8 and forbidden.background.alpha == .8)
    local arenaCount = #frames
    opponent.unit, opponent.unitToken = nil, "arena1"
    CompactArenaFrame:RefreshMembers()
    checkTint(opponent, .25, .78, .92)
    fire("EDIT_MODE_LAYOUTS_UPDATED")
    fire("PLAYER_ENTERING_WORLD", false, true)
    assert(#frames == arenaCount)
    combat = true
    class = "PRIEST"
    fire("ARENA_OPPONENT_UPDATE", "arena1", "seen")
    checkTint(opponent, 1, 1, 1)
    ns.CanUseValue = function(value) return value ~= secret end
    class = secret
    opponent.health:SetStatusBarColor(.3, .4, .5)
    assert(opponent.health.color[1] == .3 and opponent.health.fill.path:find("DarkSilver", 1, true))
    ns.CanUseValue = function() return true end
    class = "MAGE"
    opponent.health:SetStatusBarColor(.6, .2, .4)
    checkTint(opponent, .25, .78, .92)
    toggle("DarkArenaFrames", false)
    assert(opponent.background.alpha == 0)
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    assert(opponent.background.alpha == .8 and opponent.health.color[1] == .6 and opponent.health.fill.path == "stock")
    assert(not next(opponent.health.fill.masks) and not next(prep.BarTexture.masks))
    assert(not next(stealth.BarTexture.masks) and not next(stealth.BackgroundTexture.masks))
    assert(prep.ClassNameText.flags == "" and stealth.NameText.flags == "")
    CompactArenaFrame:RefreshMembers()
    assert(bar.Border.alpha == 0 and second.CastingBarFrame.Border.alpha == 0)
    combat = true
    toggle("DarkCastBars", false)
    assert(bar.Border.alpha == 0)
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    CompactArenaFrame:RefreshMembers()
    assert(bar.Border.alpha == .8 and bar.Background.alpha == .8 and bar.TextBorder.alpha == .8)
    assert(bar.Text.flags == "" and bar.CastTimeText.flags == "" and bar.BorderShield.alpha == .8)
    local layers = 0
    for _, f in ipairs(frames) do
        if f.parent == bar then
            assert(not f.shown)
            layers = layers + 1
        end
    end
    assert(layers == 2, "Arena casts reuse one background and one rim")
    assert(opponent.background.alpha == .8 and groups[8][5].background.alpha == .8)
    checkTint(compact, .25, .78, .92)
    toggle("DarkPartyFrames", false)
    UnitClass = oldClass
end
PlayerCastingBarFrame = fixed()
local cast = PlayerCastingBarFrame
cast.TextBorder, cast.Border, cast.Background = widget(), widget(), widget()
cast.BorderShield, cast.CastTimeText, cast.Text = widget(), widget(), widget()
cast:SetStatusBarTexture("native-cast")
TargetFrame.spellbar = fixed()
TargetFrame.spellbar.Border = widget()
ns.CanUseValue = function(value) return value ~= secret end
function TargetFrame.spellbar:GetFrameLevel() return secret end
TargetFrame.spellbar.TextBorder = widget()
TargetFrame.spellbar.TextBorder.shown = secret
toggle("DarkCastBars", true)
for _, f in ipairs(frames) do
    if f.parent == TargetFrame.spellbar then
        assert(f.points.TOPLEFT[1] == TargetFrame.spellbar, "Use the bar when border visibility is restricted")
    end
end
ns.CanUseValue = function() return true end
assert(cast.Background.alpha == 0 and cast.Border.alpha == 0 and cast.TextBorder.alpha == 0)
assert(cast.CastTimeText.flags == "OUTLINE" and cast.BorderShield.alpha == .8 and cast.fill.path == "native-cast")
assert(TargetFrame.spellbar.Border.alpha == 0)
toggle("DarkCastBars", false)
assert(cast.Background.alpha == .8 and cast.CastTimeText.flags == "" and TargetFrame.spellbar.Border.alpha == .8)
BagsBar, MicroMenu = fixed(), fixed()
BagsBar.BorderArt, MicroMenu.BackgroundArt = widget(), widget()
local divider = widget()
BagsBar.HorizontalDividersPool = { EnumerateActive = function() return pairs({ [divider] = true }) end }
function BagsBar:UpdateDividers() end
MainMenuBarBackpackButton, CharacterBag0Slot = fixed(), fixed()
MainMenuBarBackpackButton.NormalTexture, MainMenuBarBackpackButton.icon = widget(), widget()
CharacterBag0Slot.NormalTexture, CharacterBag0Slot.icon = widget(), widget()
local micro = fixed()
micro.Background, micro.image = widget(), widget()
function micro:GetNormalTexture() return self.image end
function MicroMenu:GetChildren() return micro end
toggle("DarkBagBar", true)
assert(BagsBar.BorderArt.alpha == 0 and MainMenuBarBackpackButton.NormalTexture.alpha == .8)
assert(CharacterBag0Slot.NormalTexture.alpha == 0 and next(CharacterBag0Slot.icon.masks))
assert(divider.alpha == 0 and micro.Background.alpha == .8)
toggle("DarkMicroMenu", true)
assert(micro.Background.alpha == 0 and micro.image.alpha == .8)
fire("EDIT_MODE_LAYOUTS_UPDATED")
toggle("DarkBagBar", false)
assert(CharacterBag0Slot.NormalTexture.alpha == .8 and not next(CharacterBag0Slot.icon.masks))
assert(divider.alpha == .8 and micro.Background.alpha == 0)
ns.IsForever = true
toggle("DarkBagBar", true)
assert(MainMenuBarBackpackButton.NormalTexture.alpha == 0)
toggle("DarkBagBar", false)
ns.IsForever = false
toggle("DarkMicroMenu", false)
assert(micro.Background.alpha == .8 and MicroMenu.BackgroundArt.alpha == .8)
do
    local function buff()
        local button = fixed()
        button.parent = BuffFrame
        button:SetSize(30, 40)
        button.Icon, button.Duration, button.Count = fixed(), fixed(), fixed()
        button.Icon.parent = button
        button.Icon:SetSize(30, 30)
        button.Duration:SetText("45 m")
        button.Count:SetText("12")
        function button:CreateTexture(_, layer)
            assert(not self.rim and layer == "ARTWORK", "One rim below the stack count")
            self.rim = widget()
            self.rim.parent = self
            return self.rim
        end
        return button
    end
    toggle("DarkBuffs", true)
    BuffFrame = fixed()
    local first, second, arrow = buff(), buff(), fixed()
    local forbidden = buff()
    function forbidden:IsForbidden() return true end
    local tooltip = function() return "original tooltip" end
    first:SetScript("OnEnter", tooltip)
    arrow:SetScript("OnClick", function()
        if second:IsShown() then second:Hide() else second:Show() end
    end)
    arrow.handler()
    BuffFrame.CollapseAndExpandButton = arrow
    BuffFrame.ConsolidatedBuffs = buff()
    DebuffFrame = { auraFrames = { buff() } }
    ns.CanUseValue = function(value) return value ~= secret end
    BuffFrame.auraFrames = secret
    fire("ADDON_LOADED", "Blizzard_BuffFrame")
    BuffFrame.auraFrames = { first, second, forbidden, secret, { Icon = secret } }
    fire("ADDON_LOADED", "Blizzard_BuffFrame")
    ns.CanUseValue = function() return true end
    assert(not forbidden.rim and not DebuffFrame.auraFrames[1].rim)
    assert(not second:IsShown() and second.rim:IsShown() and BuffFrame.ConsolidatedBuffs.rim)
    arrow.handler()
    assert(second:IsShown() and second.rim.parent == second)
    local mask = assert(next(first.Icon.masks))
    assert(mask.anchor == first.Icon and first.rim.path == ns.DarkUI.media .. "Rim")
    for _, scale in ipairs({ .75, 1, 1.4, 2 }) do
        BuffFrame:SetScale(scale)
        for _, vertical in ipairs({ false, true }) do
            first:SetSize(vertical and 60 or 30, vertical and 30 or 40)
            fire("EDIT_MODE_LAYOUTS_UPDATED")
            assert(first.rim.anchor == first.Icon and first.rim:GetEffectiveScale() == scale)
            assert(mask:GetEffectiveScale() == scale and first.Icon.masks[mask])
            assert(first.Duration.text == "45 m" and first.Count.text == "12")
            assert(first.Duration.shown and first.Count.shown and first.handler == tooltip)
        end
    end
    second.Icon:SetTexture("another-buff")
    fire("PLAYER_ENTERING_WORLD", false, true)
    assert(second.Icon.path == "another-buff" and second.rim.anchor == second.Icon)

    -- The self-target screenshot shows the target's aura container. Blizzard
    -- lays its rows out relative to the centered stock texture, even when hidden.
    local container = TargetFrame.TargetFrameContainer
    local texture = container:CreateTexture()
    container.FrameTexture, container.parent = texture, TargetFrame
    function texture:ClearAllPoints()
        assert(not combat, "Never move the target texture in combat")
        self.points = {}
    end
    texture:SetPoint("CENTER", container, "CENTER", 0, 0)
    TargetFrame:SetSize(232, 100)
    texture:SetSize(194, 70)
    local auras = fixed()
    TargetFrame.TargetFrameContent.TargetFrameContentContextual.Auras = auras
    function TargetFrame:UpdateSystemSettingBuffsOnTop(above)
        self.buffsOnTop = above
    end
    TargetFrame:UpdateSystemSettingBuffsOnTop(true)
    local icon = fixed()
    icon.Duration, icon.Count = fixed(), fixed()
    icon.Duration:SetText("12 s")
    icon.Count:SetText("3")
    icon:SetScript("OnEnter", tooltip)
    auras.first = icon
    local function layout(count)
        local anchor, parent, relative, x, y = texture:GetPoint()
        assert(parent == container and anchor == relative and y == 0)
        local left = x + (anchor == "CENTER" and (TargetFrame.width - texture.width) / 2 or 0)
        local scale = texture:GetEffectiveScale()
        -- Blizzard fits five large 21-unit icons with 3-unit gaps in 122 units.
        for i = 1, count do
            local column = (i - 1) % 5
            local position = (left + 5 + column * 24) * scale
            local edge = targetPanel.points.LEFT[3] * targetPanel:GetEffectiveScale()
            assert(math.abs(position - edge - column * 24 * scale) < .001, "Align every row with the target panel")
        end
        assert(auras.first == icon and icon.handler == tooltip and icon.handler() == "original tooltip")
        assert(icon.Duration.text == "12 s" and icon.Count.text == "3")
        assert(first.rim:IsShown() and first.Icon.masks[mask], "Keep the separate player buff skin")
    end
    toggle("DarkUnitFrames", true)
    for _, scale in ipairs({ .75, 1, 1.4, 2 }) do
        TargetFrame:SetScale(scale)
        fire("EDIT_MODE_LAYOUTS_UPDATED")
        combat = true
        for _, count in ipairs({ 1, 2, 5, 6, 12, 5, 0, 1 }) do
            fire("UNIT_AURA", "target")
            layout(count)
        end
        combat = false
    end
    TargetFrame:SetScale(1)
    TargetFrame:UpdateSystemSettingBuffsOnTop(false)
    assert(texture.points.CENTER and not texture.points.LEFT, "Keep bottom rows and the cast bar in place")
    TargetFrame:UpdateSystemSettingBuffsOnTop(true)
    layout(6)
    TargetFrame:UpdateSystemSettingBuffsOnTop(false)
    texture.points.CENTER[4] = secret
    ns.CanUseValue = function(value) return value ~= secret end
    TargetFrame:UpdateSystemSettingBuffsOnTop(true)
    assert(texture.points.CENTER[4] == secret and not texture.points.LEFT)
    ns.CanUseValue = function() return true end
    texture.points.CENTER[4] = 0
    fire("PLAYER_ENTERING_WORLD", false, true)
    layout(7)
    combat = true
    toggle("DarkUnitFrames", false)
    layout(6)
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    assert(texture.points.CENTER and not texture.points.LEFT)
    TargetFrame:UpdateSystemSettingBuffsOnTop(true)
    assert(texture.points.CENTER, "Ignore Edit Mode changes when disabled")
    texture:SetPoint("RIGHT", container, "RIGHT", 0, 0)
    toggle("DarkUnitFrames", true)
    assert(texture:GetNumPoints() == 2 and texture.points.RIGHT and texture.points.CENTER)
    toggle("DarkUnitFrames", false)
    container.FrameTexture = nil

    combat = true
    toggle("DarkBuffs", false)
    assert(first.rim:IsShown())
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    assert(not first.rim:IsShown() and not next(first.Icon.masks))
    assert(not second.rim:IsShown() and not BuffFrame.ConsolidatedBuffs.rim:IsShown())
    toggle("DarkBuffs", true)
    assert(first.rim:IsShown() and first.Icon.masks[mask])
    toggle("DarkBuffs", false)
    BuffFrame, DebuffFrame = nil, nil
end
toggle("DarkQuestTracker", true)
ObjectiveTrackerFrame = fixed()
ObjectiveTrackerFrame.NineSlice = widget()
function ObjectiveTrackerFrame:Update() end
local block = { HeaderText = widget(), usedLines = {} }
block.id = 42
block.HeaderText:SetText("A New Threat")
C_QuestLog = {
    GetLogIndexForQuestID = function(id) assert(id == 42); return 1 end,
    GetNumQuestLogEntries = function() return 4, 3 end,
    GetMaxNumQuestsCanAccept = function() return 40 end,
}
function ns.GetQuestLogInfo(index) assert(index == 1); return { level = 2 } end
QuestObjectiveTracker = { Header = widget(), usedBlocks = { Quest = { block } } }
QuestObjectiveTracker.Header.Text = widget()
local count = widget()
function QuestObjectiveTracker.Header:CreateFontString() return count end
fire("ADDON_LOADED", "Blizzard_ObjectiveTracker")
assert(ObjectiveTrackerFrame.NineSlice.alpha == 0 and QuestObjectiveTracker.Header.Text.r == 1)
assert(count.text == "3/40" and block.HeaderText.text == "[2] A New Threat")
local completed = widget()
block.usedLines.QuestComplete = { Text = completed }
ObjectiveTrackerFrame:Update()
assert(block.HeaderText.text == "[2] A New Threat", "No duplicate level")
block.HeaderText:SetText("A long quest title")
block.HeaderText.truncated = true
ObjectiveTrackerFrame:Update()
assert(block.HeaderText.text == "A long quest title")
block.HeaderText.truncated = false
do
    local height = block.HeaderText.GetStringHeight
    ns.CanUseValue = function(value) return value ~= 17 end
    function block.HeaderText:GetStringHeight() return self.text:find("^%[") and 17 or 20 end
    ObjectiveTrackerFrame:Update()
    assert(block.HeaderText.text == "A long quest title", "Restore the title if its new height is restricted")
    block.HeaderText.GetStringHeight = height
    ns.CanUseValue = function() return true end
end
ObjectiveTrackerFrame:Update()
assert(completed.g == 1 and completed.flags == "OUTLINE")
toggle("DarkQuestTracker", false)
assert(not count.shown and block.HeaderText.text == "A long quest title")
assert(ObjectiveTrackerFrame.NineSlice.alpha == .8 and completed.g == .5 and completed.flags == "")
toggle("DarkDamageMeter", true)
local window = fixed()
window.MinimizeContainer = fixed()
window.MinimizeContainer.Background = widget()
function window:InitEntry() end
DamageMeter = { ForEachSessionWindow = function(_, visit) visit(window) end }
fire("ADDON_LOADED", "Blizzard_DamageMeter")
local entry = { StatusBar = widget() }
entry.StatusBar:SetStatusBarTexture("stock")
local fill = entry.StatusBar.fill
fill:SetAtlas("original")
function entry:SetStatusBarColor(color) self.statusBarColor = color; fill:SetVertexColor(color:GetRGB()) end
window:InitEntry(entry)
assert(fill.path:find("DarkSilver", 1, true) and window.MinimizeContainer.Background.alpha == 0)
entry:SetStatusBarColor({ GetRGB = function() return .7, .1, .2 end })
assert(fill.r == 1 and fill.g == 1, "Recycled meter row keeps the silver tint")
toggle("DarkDamageMeter", false)
assert(fill.atlas == "original" and fill.r == .7 and window.MinimizeContainer.Background.alpha == .8)
window:InitEntry(entry)
assert(fill.atlas == "original", "Disabled hooks must leave new rows alone")

-- A status container can be reassigned to Honor after a fade. Its frame and
-- pooled dividers are shared, but its background and rested fill are not.
local function progress()
    local bar = fixed()
    bar.StatusBar = fixed()
    bar.StatusBar.Background = widget()
    bar.StatusBar:SetStatusBarTexture("native")
    bar.ExhaustionLevelFillBar = widget()
    return bar
end
local xp, rep, honor, legacy = progress(), progress(), progress(), progress()
local slot = { bars = { xp, rep, honor }, BarFrameTexture = widget(), current = 1 }
local dividers = { [widget()] = true }
local first = next(dividers)
slot.HorizontalDividersPool = { EnumerateActive = function() return pairs(dividers) end }
function slot:GetShownBar() return self.bars[self.current] end
function slot:ApplyPendingBarToShow(index) self.current = index end
function slot:UpdateDividers(divider) dividers[divider] = true end
function slot:CheckIfStillAnimating() end
StatusTrackingBarManager = { barContainers = { slot }, bars = { legacy } }
StatusTrackingBarInfo = { BarsEnum = { Experience = 1, Reputation = 2, Honor = 3 } }
toggle("DarkProgressBars", true)
assert(slot.BarFrameTexture.alpha == 0 and first.alpha == 0)
assert(xp.StatusBar.Background.alpha == 0 and rep.StatusBar.Background.alpha == 0)
assert(legacy.StatusBar.Background.alpha == 0 and honor.StatusBar.Background.alpha == .8)
assert(xp.StatusBar.fill.path == "native" and xp.ExhaustionLevelFillBar.alpha == .8)
local extra = widget()
slot:UpdateDividers(extra)
assert(extra.alpha == 0)
slot:ApplyPendingBarToShow(3)
assert(slot.BarFrameTexture.alpha == .8 and first.alpha == .8 and extra.alpha == .8)
slot:ApplyPendingBarToShow(2)
assert(slot.BarFrameTexture.alpha == 0 and extra.alpha == 0)
local size = #frames
fire("EDIT_MODE_LAYOUTS_UPDATED")
assert(#frames == size)
-- On reload the shared border and dividers can return after entering the world.
local callbacks = {}
local after = C_Timer.After
C_Timer.After = function(_, fn) callbacks[#callbacks + 1] = fn end
local function flush()
    local queue = callbacks
    callbacks = {}
    for _, fn in ipairs(queue) do fn() end
end
fire("PLAYER_ENTERING_WORLD", false, true)
fire("LOADING_SCREEN_DISABLED")
assert(#callbacks == 1, "Back-to-back load events should schedule only one refresh")
slot.BarFrameTexture:SetAlpha(1)
first:SetAlpha(1)
rep.StatusBar.Background:SetAlpha(1)
flush()
assert(slot.BarFrameTexture.alpha == 0 and first.alpha == 0 and rep.StatusBar.Background.alpha == 0,
    "Reload left the stock reputation frame or dividers visible")
slot:ApplyPendingBarToShow(1)
slot.BarFrameTexture:SetAlpha(1)
extra:SetAlpha(1)
slot:CheckIfStillAnimating()
flush()
assert(slot.BarFrameTexture.alpha == 0 and extra.alpha == 0, "Stock XP artwork returned after the fade")
assert(#frames == size, "Reload duplicated XP/rep artwork")
fire("LOADING_SCREEN_DISABLED")
slot:ApplyPendingBarToShow(3)
flush()
assert(slot.BarFrameTexture.alpha == .8 and extra.alpha == .8, "A pending refresh must leave Honor alone")
slot:ApplyPendingBarToShow(1)
combat = true
slot.BarFrameTexture:SetAlpha(1)
fire("LOADING_SCREEN_DISABLED")
flush()
assert(slot.BarFrameTexture.alpha == 1, "Defer the reload refresh during combat")
combat = false
fire("PLAYER_REGEN_ENABLED")
assert(slot.BarFrameTexture.alpha == 0)
fire("LOADING_SCREEN_DISABLED")
toggle("DarkProgressBars", false)
flush()
C_Timer.After = after
slot:ApplyPendingBarToShow(1)
assert(slot.BarFrameTexture.alpha == .8 and first.alpha == .8 and extra.alpha == .8)
assert(xp.StatusBar.Background.alpha == .8 and rep.StatusBar.Background.alpha == .8)
print("PASS: dark UI, pet and vehicle changes, party, raid and arena layouts, independent toggles, Edit Mode, combat deferral, late loading, XP/rep and restoration")

-- Standalone Lua smoke test. Run from the repository root: lua tests/smoke.lua
-- This mocks UI objects; it does not replace testing inside the WoW client.
local frames, pending, messages = {}, {}, {}
local function widget()
    local w = { scripts = {}, events = {}, shown = false }
    function w:RegisterEvent(event) self.events[event] = true end
    w.RegisterUnitEvent = w.RegisterEvent
    function w:UnregisterEvent(event) self.events[event] = nil end
    function w:SetScript(event, fn) self.scripts[event] = fn end
    function w:HookScript(event, fn) self.scripts[event] = fn end
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:IsShown() return self.shown end
    function w:IsVisible() return self.shown end
    function w:SetShown(value) self.shown = value end
    function w:SetText(text) self.text = text end
    function w:GetText() return self.text end
    function w:SetFormattedText(...) self.text = string.format(...) end
    function w:SetFont(font, size, flags) self.font, self.size, self.flags = font, size, flags end
    function w:GetFont() return self.font or 'font.ttf', self.size or 12, self.flags or '' end
    function w:GetParent() return self.parent end
    function w:SetParent(parent) self.parent = parent end
    function w:CreateFontString()
        local text = widget()
        text.parent = self
        self.fontStrings = self.fontStrings or {}
        self.fontStrings[#self.fontStrings + 1] = text
        return text
    end
    function w:CreateTexture() return widget() end
    function w:GetEffectiveScale() return 1 end
    function w:GetCenter() return 100, 100 end
    function w:SetChecked(value) self.checked = value end
    function w:GetChecked() return self.checked end
    function w:GetStringWidth() return 100 end
    function w:GetStringHeight() return 14 end
    function w:GetFrameLevel() return 3 end
    function w:SetScrollChild(child) self.child = child end
    function w:SetVerticalScroll(offset) self.offset = offset end
    function w:SetMinMaxValues(low, high) self.min, self.max = low, high end
    function w:SetValue(value)
        self.value = value
        self.scripts.OnValueChanged(self, value)
    end
    function w:GetValue() return self.value end
    function w:GetPoint() return 'CENTER', nil, 'CENTER', 0, 0 end
    for _, method in ipairs({ 'SetPoint', 'ClearAllPoints', 'SetWidth', 'SetDrawLayer',
        'SetFrameStrata', 'SetJustifyH', 'SetWordWrap', 'SetMaxLines', 'SetTextColor',
        'SetTexture', 'SetBlendMode', 'SetAlpha', 'SetAllPoints', 'EnableMouse', 'SetVertexColor',
        'SetFading', 'SetTimeVisible', 'SetFadeDuration', 'SetMaxLines',
        'SetInsertMode', 'SetSpacing', 'AddMessage', 'SetToplevel', 'SetClampedToScreen',
        'SetMovable', 'RegisterForDrag', 'StartMoving', 'StopMovingOrSizing', 'SetHitRectInsets',
        'SetFontObject', 'SetColorTexture', 'SetOwner', 'SetTexCoord', 'SetShadowOffset',
        'SetBackdrop', 'SetBackdropColor', 'SetBackdropBorderColor', 'SetAutoFocus',
        'SetBlinkSpeed', 'HighlightText', 'SetFocus', 'ClearFocus', 'SetFrameLevel', 'SetNonSpaceWrap',
        'EnableMouseWheel', 'SetOrientation', 'SetThumbTexture', 'SetScale' }) do
        w[method] = function() end
    end
    function w:SetSize(width, height) self.width, self.height = width, height end
    function w:SetHeight(height) self.height = height end
    function w:GetWidth() return self.width or 1280 end
    function w:GetHeight() return self.height or 768 end
    function w:IsMouseOver() return self.mouseOver == true end
    function w:EnableKeyboard(value) self.keyboard = value end
    return w
end
function CreateFrame(_, name, parent)
    local frame = widget()
    frame.createdParent = parent
    frames[#frames + 1] = frame
    if name then _G[name] = frame end
    return frame
end
UIParent = widget()
function UIParent:GetWidth() return 1280 end
function UIParent:GetHeight() return 768 end
PlayerFrame = widget()
PlayerFrame:Show()
-- Retail minimap: records the mask and the ring's alpha.
Minimap = widget()
function Minimap:SetMaskTexture(mask) self.mask = mask end
MinimapCompassTexture = widget()
function MinimapCompassTexture:SetAlpha(alpha) self.alpha = alpha end
-- Unit tooltip: captures the post-call and records added lines.
local tooltipPostCalls = {}
Enum = { TooltipDataType = { Unit = 2 } }
TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) tooltipPostCalls[kind] = fn end }
GameTooltip = widget()
GameTooltip.StatusBar = widget()
GameTooltip.lines = {}
function GameTooltip:AddLine(text)
    local line = widget()
    line:SetText(text)
    self.lines[#self.lines + 1] = line
    _G['GameTooltipTextLeft' .. #self.lines] = line
end
function GameTooltip:NumLines() return #self.lines end
function GameTooltip:GetUnit() return 'Mob', self.unit end
SlashCmdList = {}
C_Timer = { After = function(_, fn) pending[#pending + 1] = fn end }
C_AddOns = { IsAddOnLoaded = function() return false end,
    LoadAddOn = function() end, GetAddOnMetadata = function() return 'test' end }
function GetTime() return 100 end
function GetUnitSpeed() return 7 end
function GetAverageItemLevel() return 123, 123 end
function GetCursorPosition() return 100, 100 end
function InCombatLockdown() return false end
function hooksecurefunc() end
function print(...) messages[#messages + 1] = table.concat({...}, ' ') end
UISpecialFrames = {}
-- Quest frame and gossip: record what quest automation clicks.
local questCalls, quest, gossip, modifiers = {}, {}, { active = {}, available = {} }, {}
local function questCall(name)
    return function(...) questCalls[#questCalls + 1] = table.concat({ name, ... }, ' ') end
end
function IsShiftKeyDown() return modifiers.SHIFT end
function IsAltKeyDown() return modifiers.ALT end
function IsControlKeyDown() return modifiers.CONTROL end
function IsMetaKeyDown() return modifiers.CMD end
function GetTitleText() return quest.title end
function QuestIsDaily() return quest.daily == true end
function QuestIsWeekly() return quest.weekly == true end
function QuestFlagsPVP() return quest.pvp == true end
function QuestGetAutoAccept() return quest.autoAccept == true end
function IsQuestCompletable() return quest.completable == true end
function GetQuestMoneyToGet() return quest.money or 0 end
function GetNumQuestCurrencies() return quest.currencies or 0 end
function GetNumQuestItems() return #(quest.items or {}) end
function GetQuestItemLink(_, index) return quest.items[index] end
function GetNumQuestChoices() return quest.choices or 0 end
-- Gnoll Paw is a quest item (class 12), Linen Cloth a trade good (7).
C_Item = { GetItemInfoInstant = function(link) return 1, nil, nil, nil, nil, link == 'Gnoll Paw' and 12 or 7 end }
AcceptQuest, AcknowledgeAutoAcceptQuest = questCall('accept'), questCall('acknowledge')
CompleteQuest, GetQuestReward, ShowQuestComplete = questCall('complete'), questCall('reward'), questCall('show')
C_GossipInfo = {
    GetActiveQuests = function() return gossip.active end,
    GetAvailableQuests = function() return gossip.available end,
    SelectActiveQuest = questCall('turnin'), SelectAvailableQuest = questCall('pick'),
}
-- The embedded libraries need the real client; stand-ins record what the launcher does.
local ldbObjects, minimapButton = {}, {}
local fakeLibs = {
    ['LibDataBroker-1.1'] = { NewDataObject = function(_, name, obj) ldbObjects[name] = obj return obj end },
    ['LibDBIcon-1.0'] = {
        IsRegistered = function() return minimapButton.db ~= nil end,
        Register = function(_, _, _, db) minimapButton.db = db end,
        Refresh = function(_, _, db) minimapButton.db = db end,
        Show = function() minimapButton.shown = true end,
        Hide = function() minimapButton.shown = false end,
        radius = 5,
        SetButtonRadius = function(_, radius)
            minimapButton.repositioned = (minimapButton.repositioned or 0) + 1
            minimapButton.shape = GetMinimapShape and GetMinimapShape() or 'ROUND'
            assert(radius == 5)
        end,
    },
}
LibStub = setmetatable({}, { __call = function(_, name) return fakeLibs[name] end })
local settingsPage
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name)
        settingsPage = { frame = frame, name = name }
        return settingsPage
    end,
    RegisterAddOnCategory = function(category) category.registered = true end,
}
SettingsPanel = widget()
function HideUIPanel(frame) frame:Hide() end

local sqol = {}
local files = {}
if arg[1] then
    -- Optional pre-refactor baseline, for behavioral comparison during extraction.
    files = { arg[1], 'Options.lua', 'StatusBarProgress.lua' }
else
    for line in io.lines('SMoRGsQoL.toc') do
        local file = line:gsub('\\', '/'):match('^([^#].-%.lua)%s*$')
        if file and not file:find('^Libs[\\/]') then files[#files + 1] = file end
    end
end
for _, file in ipairs(files) do assert(loadfile(file))('SMoRGsQoL', sqol) end
local function fire(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] and frame.scripts.OnEvent then
            frame.scripts.OnEvent(frame, event, ...)
        end
    end
end
fire('ADDON_LOADED', 'SMoRGsQoL')
fire('PLAYER_LOGIN')
fire('PLAYER_ENTERING_WORLD')
assert(sqol.DB and sqol.GetProgressColor(0.5) == '|cffffff00')
for _, command in ipairs({ 'ilvl', 'speed', 'speed', 'ilvl', 'color', 'barcolor',
    'color', 'barcolor', 'damagefont', 'damagefont', 'cursor', 'cursor',
    'rep', 'rep', 'nameplate', 'nameplate', 'radar', 'qr', 'partylevel', 'partylevel', 'tt', 'tt',
    'rctest', 'lfgtest', 'help', '' }) do
    SlashCmdList.SQOL(command)
end
assert(not sqol.DB.ShowItemLevel and not sqol.DB.ShowMovementSpeed)
assert(not sqol.DB.ColorProgress and not sqol.DB.ColorStatusBarProgress)
assert(not sqol.DB.ShowTooltipTarget)
assert(not sqol.DB.SmartQuestRadar, 'Radar defaults off and both slash commands toggle it')
assert(not sqol.DB.DarkUnitFrames and not sqol.DB.DarkPetFrame and not sqol.DB.DarkBossFrames
    and not sqol.DB.DarkArenaFrames and not sqol.DB.DarkPartyFrames and not sqol.DB.DarkRaidFrames and not sqol.DB.DarkActionBars
    and not sqol.DB.DarkBuffs and not sqol.DB.DarkQuestTracker and not sqol.DB.DarkDamageMeter and not sqol.DB.DarkProgressBars)
assert(sqol.iLvlHolder and not sqol.iLvlHolder:IsShown())

-- A saved preference must survive login before Blizzard creates the bars.
sqol.DB.DarkProgressBars = true
sqol.DisableUnavailableOptions()
assert(sqol.DB.DarkProgressBars, 'Login discarded the dark XP/rep preference before the bars loaded')
sqol.SetOption('DarkProgressBars', false)

-- Launcher: LDB object, minimap button (off by default) and addon compartment.
local launcher = ldbObjects.SMoRGsQoL
assert(launcher and launcher.type == 'launcher' and launcher.icon:find('smorgsqol', 1, true))
assert(minimapButton.db and minimapButton.db.hide == true and not minimapButton.shown, 'Minimap button is off by default')
SlashCmdList.SQOL('minimap')
assert(minimapButton.shown and sqol.DB.MinimapIcon.hide == false)
SlashCmdList.SQOL('mm')
assert(not minimapButton.shown and sqol.DB.MinimapIcon.hide == true)

-- Square minimap: off by default; on gives a square mask, hides the ring and
-- tells LibDBIcon; off puts Blizzard's round mask and ring back.
assert(not sqol.DB.SquareMinimap and Minimap.mask == nil and GetMinimapShape == nil, 'Square minimap is off by default')
SlashCmdList.SQOL('squareminimap')
assert(sqol.DB.SquareMinimap and Minimap.mask == 'Interface\\Buttons\\WHITE8X8')
assert(MinimapCompassTexture.alpha == 0 and GetMinimapShape() == 'SQUARE' and minimapButton.shape == 'SQUARE')
SlashCmdList.SQOL('sqm')
assert(not sqol.DB.SquareMinimap and Minimap.mask == 'Interface\\Masks\\CircleMaskScalable')
assert(MinimapCompassTexture.alpha == 1 and GetMinimapShape == nil and minimapButton.shape == 'ROUND')
assert(minimapButton.repositioned == 2, 'Buttons move to the new edge each time')
assert(sqol.DB.DarkMinimapHeader == false and sqol.GetOption('DarkMinimapHeader').isAvailable())
SlashCmdList.SQOL('darkminimap')
assert(sqol.DB.DarkMinimapHeader and not sqol.DB.SquareMinimap and not sqol.DB.ShowMinimapButton)
assert(GetMinimapShape == nil and minimapButton.repositioned == 2)

-- The square shape is set at our ADDON_LOADED, so addons loading after us
-- that place their own button then (WhisperMessenger) see it.
sqol.DB.SquareMinimap = true
fire('ADDON_LOADED', 'SMoRGsQoL')
assert(GetMinimapShape and GetMinimapShape() == 'SQUARE' and Minimap.mask == 'Interface\\Masks\\CircleMaskScalable',
    'Early shape only; the rest waits for PLAYER_LOGIN')
sqol.SquareMinimap_Apply() -- what PLAYER_LOGIN does
assert(Minimap.mask == 'Interface\\Buttons\\WHITE8X8' and GetMinimapShape() == 'SQUARE')
SlashCmdList.SQOL('sqm')
assert(not sqol.DB.SquareMinimap and GetMinimapShape == nil, 'Turning it off restores the shape')
assert(sqol.DB.DarkMinimapHeader, 'The map shape and header toggle independently')
SlashCmdList.SQOL('darkminimap')
assert(not sqol.DB.DarkMinimapHeader)

-- WoW Forever: the nameless day/night indicator in MinimapCluster.MinimapContainer
-- moves to the top right corner and back; the calendar (GameTimeFrame) stays.
local function pointWidget(atlas)
    local w = widget()
    w.points = { { 'CENTER', UIParent, 'CENTER', 55, 86 } }
    function w:GetNumPoints() return #self.points end
    function w:GetPoint(i) return table.unpack(self.points[i]) end
    function w:ClearAllPoints() self.points = {} end
    function w:SetPoint(...) self.points[#self.points + 1] = { ... } end
    if atlas then
        w.Background = widget()
        function w.Background:GetAtlas() return atlas end
    end
    return w
end
local dayNight = pointWidget('UI-HUD-Minimap-NightCycle')
GameTimeFrame = pointWidget()
MinimapCluster = { MinimapContainer = { GetChildren = function() return Minimap, pointWidget('Other'), dayNight end } }
sqol.IsForever = true
SlashCmdList.SQOL('sqm')
assert(#dayNight.points == 1 and dayNight.points[1][1] == 'CENTER' and dayNight.points[1][2] == Minimap
    and dayNight.points[1][3] == 'TOPRIGHT', 'Forever day/night indicator centered on the corner')
assert(GameTimeFrame.points[1][1] == 'CENTER', 'The calendar button stays put')
SlashCmdList.SQOL('sqm')
assert(#dayNight.points == 1 and dayNight.points[1][1] == 'CENTER'
    and dayNight.points[1][4] == 55 and dayNight.points[1][5] == 86, 'Back on the round border')
canaccessvalue = function(value) return value ~= 86 end
SlashCmdList.SQOL('sqm')
assert(dayNight.points[1][2] == UIParent, 'Do not move a clock whose position cannot be restored')
SlashCmdList.SQOL('sqm')
canaccessvalue = nil
sqol.IsForever = false
GameTimeFrame, MinimapCluster = nil, nil
assert(SMoRGsQoL_OnAddonCompartmentClick and SMoRGsQoL_OnAddonCompartmentEnter and SMoRGsQoL_OnAddonCompartmentLeave)
GameTooltip.lines = {}
launcher.OnTooltipShow(GameTooltip)
assert(GameTooltip.lines[1].text == "SMoRG's QoL" and GameTooltip.lines[2].text:find('features enabled', 1, true))

-- Options popup: one control per available option, changes go through SetOption
-- and changes made elsewhere show up while it is open.
launcher.OnClick(nil, 'LeftButton')
local popup = SQOL_OptionsPopup
assert(popup.current.section.id == 'quests')
do
    local originalHeight, originalWidth = UIParent.GetHeight, UIParent.GetWidth
    function popup:SetScale(scale) self.scale = scale end
    for _, factor in ipairs({ .75, 1, 1.4, 2 }) do
        function UIParent:GetHeight() return 768 / factor end
        function UIParent:GetWidth() return 1280 / factor end
        fire('UI_SCALE_CHANGED')
        assert(popup.height * popup.scale <= UIParent:GetHeight() and popup.width * popup.scale <= UIParent:GetWidth())
    end
    assert(popup.scale < 1 and popup.bar:IsShown())
    popup.scroll.scripts.OnMouseWheel(popup.scroll, -100)
    assert(popup.scroll.offset == popup.range and popup.range > 0)
    UIParent.GetHeight, UIParent.GetWidth = originalHeight, originalWidth
    fire('DISPLAY_SIZE_CHANGED')
    assert(popup.scale == 1 and popup.scroll.offset == 0)
end
popup:Hide()
sqol.OptionsPopup_Open()
assert(popup and popup:IsShown() and UISpecialFrames[1] == 'SQOL_OptionsPopup')
local popupControls, expectedControls = {}, 0
sqol.ForEachOption(function() expectedControls = expectedControls + 1 end)
for _, frame in ipairs(frames) do
    if frame.option then popupControls[frame.option.key] = frame end
end
local controlCount = 0
for _ in pairs(popupControls) do controlCount = controlCount + 1 end
assert(controlCount == expectedControls, 'Every available option needs a control')
do
    local first = popup.current
    local dark = popupControls.DarkUnitFrames.createdParent
    assert(dark.section.id == 'dark' and #dark.options == 15 and not dark:IsShown())
    for _, option in ipairs(dark.options) do
        assert(option.key:match('^Dark') and popupControls[option.key].createdParent == dark)
    end
    dark.button.scripts.OnClick()
    assert(dark:IsShown() and not first:IsShown() and sqol.DB.PopupCategory == 'dark')
    popup:Hide()
    sqol.OptionsPopup_Open()
    assert(popup.current == dark and dark.button.stripe:IsShown())
    popup:Hide()
    sqol.DB.PopupCategory = 'unknown'
    sqol.OptionsPopup_Open()
    assert(popup.current == first and not dark:IsShown())
    first.button.scripts.OnClick()
end
local partyBox = popupControls.ShowPartyLevel
partyBox:SetChecked(true)
partyBox.scripts.OnClick(partyBox)
assert(sqol.DB.ShowPartyLevel == true)
SlashCmdList.SQOL('pl')
assert(sqol.DB.ShowPartyLevel == false and partyBox.checked == false, 'Popup follows slash commands')
local profileRow = popupControls.QuestSoundProfile
local cycleButton
for _, frame in ipairs(frames) do
    if frame.scripts.OnClick and frame.text == sqol.QuestSoundProfiles.Horde.label then cycleButton = frame end
end
assert(profileRow and cycleButton, 'Dropdown falls back to a cycle button')
cycleButton.scripts.OnClick(cycleButton)
assert(sqol.DB.QuestSoundProfile == 'Alliance' and cycleButton.text == sqol.QuestSoundProfiles.Alliance.label)
sqol.SetOption('QuestSoundProfile', 'Horde')
SMoRGsQoL_OnAddonCompartmentClick('SMoRGsQoL', 'LeftButton')
assert(not popup:IsShown())
SlashCmdList.SQOL('config')
assert(popup:IsShown())
SlashCmdList.SQOL('config')
assert(not popup:IsShown())
launcher.OnClick(nil, 'RightButton')
assert(popup:IsShown(), 'Right-click opens the same window')
launcher.OnClick(nil, 'RightButton')
assert(not popup:IsShown())

-- Settings (AddOns) page: only a button, which closes Settings and opens the window.
assert(settingsPage and settingsPage.registered and settingsPage.name == "SMoRG's QoL")
local openButtons = {}
for _, frame in ipairs(frames) do
    if frame.scripts.OnClick and frame.text == 'Open the options window' then
        openButtons[#openButtons + 1] = frame
    end
end
assert(#openButtons == 1, 'The Settings page has one button')
SettingsPanel:Show()
popup:Show()
openButtons[1].scripts.OnClick(openButtons[1])
assert(popup:IsShown() and not SettingsPanel:IsShown(), 'The button opens the window, never toggles it closed')
popup:Hide()
openButtons[1].scripts.OnClick(openButtons[1])
assert(popup:IsShown())
popup:Hide()
for _, event in ipairs({ 'READY_CHECK_FINISHED', 'LFG_PROPOSAL_FAILED',
    'GROUP_ROSTER_UPDATE', 'PLAYER_EQUIPMENT_CHANGED', 'QUEST_LOG_UPDATE',
    'UPDATE_FACTION', 'EDIT_MODE_LAYOUTS_UPDATED' }) do fire(event) end
-- Reputation suffix uses the current rank and remaining (not earned) percent.
local oldHook = hooksecurefunc
function hooksecurefunc(object, method, callback)
    local original = object[method]
    object[method] = function(self, ...)
        original(self, ...)
        callback(self, ...)
    end
end
local function progressBar(text)
    local bar = { OverlayFrame = { Text = widget() } }
    function bar:SetBarText(value) self.OverlayFrame.Text:SetText(value) end
    -- Blizzard with xpBarText off: text only while hovered or locked.
    function bar:UpdateTextVisibility() self.OverlayFrame.Text:SetShown(self.textLocked == true) end
    bar:SetBarText(text)
    return bar
end
local repBar = progressBar('Avengers of Hyjal 4995 / 6000')
local xpBar = progressBar('XP 4995 / 6000')
StatusTrackingBarInfo = { BarsEnum = { Experience = 1, Reputation = 2 } }
StatusTrackingBarManager = { bars = { xpBar, repBar } }
local watched = { factionID = 1204, reaction = 5 }
C_Reputation = { GetWatchedFactionData = function() return watched end }
FACTION_STANDING_LABEL5, FACTION_STANDING_LABEL6 = 'Friendly', 'Honored'
sqol.SetOption('ColorStatusBarProgress', true)
local function plainRep() return repBar.OverlayFrame.Text.text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '') end
assert(plainRep() == 'Avengers of Hyjal 4995 / 6000 · 16.8% left · Friendly')
sqol.RefreshStatusBarProgress()
assert(plainRep() == 'Avengers of Hyjal 4995 / 6000 · 16.8% left · Friendly')
local function plainXP() return xpBar.OverlayFrame.Text.text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '') end
assert(plainXP() == 'XP 4995 / 6000 · 16.8% left', 'XP shows the percentage left, without a standing')
xpBar:SetBarText('XP: 4122/11400')
assert(plainXP() == 'XP: 4122/11400 · 63.8% left')
-- Rested XP follows, as a share of this level; nothing when there is none.
GetXPExhaustion = function() return 5700 end
sqol.RefreshStatusBarProgress()
assert(plainXP() == 'XP: 4122/11400 · 63.8% left · Rested 5700 (50%)', plainXP())
sqol.IsClassic = true
sqol.RefreshStatusBarProgress()
assert(plainXP() == 'XP: 4122/11400 · 63.8% left', 'No rested XP on Classic')
sqol.IsClassic = false
GetXPExhaustion = function() return nil end
sqol.RefreshStatusBarProgress()
assert(plainXP() == 'XP: 4122/11400 · 63.8% left')
GetXPExhaustion = nil
watched.reaction = 6
repBar:SetBarText('Avengers of Hyjal 0 / 12000')
assert(plainRep() == 'Avengers of Hyjal 0 / 12000 · 100.0% left · Honored')
repBar:SetBarText('Avengers of Hyjal')
assert(plainRep() == 'Avengers of Hyjal')
repBar:SetBarText('Avengers of Hyjal 6000 / 12000')
-- Forever has no xpBarText setting, so the text stays visible after hovering.
assert(not xpBar.OverlayFrame.Text:IsShown(), 'Retail keeps Blizzard text visibility')
sqol.IsForever = true
sqol.RefreshStatusBarProgress()
assert(xpBar.OverlayFrame.Text:IsShown() and repBar.OverlayFrame.Text:IsShown())
xpBar.textLocked = true; xpBar:UpdateTextVisibility()
xpBar.textLocked = false; xpBar:UpdateTextVisibility()
assert(xpBar.OverlayFrame.Text:IsShown(), 'Forever text survives mouse leave')
SlashCmdList.SQOL('darkxp')
assert(sqol.DB.DarkProgressBars and sqol.DB.ColorStatusBarProgress)
assert(plainRep() == 'Avengers of Hyjal 6000 / 12000 · 50.0% left · Honored')
SlashCmdList.SQOL('darkrep')
assert(not sqol.DB.DarkProgressBars and xpBar.OverlayFrame.Text:IsShown())
sqol.SetOption('ColorStatusBarProgress', false)
assert(repBar.OverlayFrame.Text.text == 'Avengers of Hyjal 6000 / 12000')
assert(not repBar.OverlayFrame.Text:IsShown(), 'Disabling the option restores Blizzard visibility')
sqol.IsForever = false
C_Reputation, StatusTrackingBarInfo, StatusTrackingBarManager = nil, nil, nil

-- WoW Forever: unit frame names are lifted 2 px from Blizzard's anchor, once.
local function nameText(y)
    local text = widget()
    text.anchor = { 'TOPLEFT', 'box', 'TOPRIGHT', 10, y }
    function text:GetPoint() return table.unpack(self.anchor) end
    function text:SetPoint(...) self.anchor = { ... } end
    return text
end
PlayerName = nameText(-37)
local targetName = nameText(-4)
TargetFrame = { TargetFrameContent = { TargetFrameContentMain = { Name = targetName } } }
sqol.LiftUnitFrameNames()
assert(PlayerName.anchor[5] == -37 and targetName.anchor[5] == -4, 'Retail keeps the names where Blizzard puts them')
sqol.IsForever = true
function InCombatLockdown() return true end
sqol.LiftUnitFrameNames()
assert(PlayerName.anchor[5] == -37, 'Nothing moves in combat')
function InCombatLockdown() return false end
sqol.LiftUnitFrameNames()
assert(PlayerName.anchor[5] == -35 and PlayerName.anchor[4] == 10 and PlayerName.anchor[2] == 'box')
assert(targetName.anchor[5] == -2, 'The target name is lifted too')
sqol.LiftUnitFrameNames()
assert(PlayerName.anchor[5] == -35 and targetName.anchor[5] == -2, 'Lifting twice does not stack')
PlayerName.anchor[5] = -37 -- Blizzard re-anchors the player name
sqol.LiftUnitFrameNames()
assert(PlayerName.anchor[5] == -35 and targetName.anchor[5] == -2)

-- GetPoint can return inaccessible values that still look like strings or numbers.
do
    local focusName = nameText(-4)
    FocusFrame = { TargetFrameContent = { TargetFrameContentMain = { Name = focusName } } }
    targetName.anchor = { 'LEFT', 'targetBox', 'RIGHT', 12, -6 }
    for i = 5, 1, -1 do
        local secret = targetName.anchor[i]
        canaccessvalue = function(value) return value ~= secret end
        sqol.LiftUnitFrameNames()
        assert(targetName.anchor[5] == -6, 'Skip the target if anchor field ' .. i .. ' is secret')
        assert(focusName.anchor[5] == -2, 'A secret target anchor does not block the focus name')
    end
    canaccessvalue = nil
    sqol.LiftUnitFrameNames()
    assert(targetName.anchor[5] == -4, 'Lift the target when its anchor is readable again')
    FocusFrame = nil
end
sqol.IsForever = false
PlayerName, TargetFrame = nil, nil

-- Use real Lua numbers and strings so a type check alone cannot pass these tests.
do
    PartyFrame = { MemberFrame1 = widget() }
    PartyFrame.MemberFrame1.unit = 'party1'
    CompactPartyFrameMember1 = widget()
    CompactPartyFrameMember1.unit = 'party1'
    function UnitExists() return true end
    function UnitIsPlayer() return true end
    function UnitLevel() return 37 end
    sqol.DB.ShowPartyLevel = true
    sqol.UpdateAllPartyMemberLevels()
    local normal, compact = sqol._partyLevelTexts[1], CompactPartyFrameMember1.SQOL_LevelText
    for _, restricted in ipairs({ 37, 'party1' }) do
        assert(normal.shown and compact.shown)
        canaccessvalue = function(value) return value ~= restricted end
        sqol.UpdateAllPartyMemberLevels()
        assert(not normal.shown and not compact.shown, 'Hide stale levels on restricted party frames')
        canaccessvalue = nil
        sqol.UpdateAllPartyMemberLevels()
    end
    function UnitLevel() return -1 end
    sqol.UpdateAllPartyMemberLevels()
    assert(normal.text == '|cffff2020??|r' and compact.text == normal.text)
    PartyFrame, CompactPartyFrameMember1, UnitExists, UnitIsPlayer, UnitLevel = nil, nil, nil, nil, nil
    sqol.DB.ShowPartyLevel, sqol._partyLevelTexts[1] = false, nil

    sqol.IsForever, sqol.DB.ShowItemLevel = true, true
    PlayerFrameHealthBar = widget()
    function PlayerFrameHealthBar:GetEffectiveScale() return 1.5 end
    local setPoint = sqol.iLvlHolder.SetPoint
    function sqol.iLvlHolder:SetPoint(_, _, _, _, y) self.offset = y end
    canaccessvalue = function(value) return value ~= 1.5 end
    sqol.UpdatePlayerFrameIlvlAnchor()
    assert(sqol.iLvlHolder.offset == 16, 'Use the unscaled offset for a restricted scale')
    canaccessvalue = nil
    sqol.UpdatePlayerFrameIlvlAnchor()
    assert(sqol.iLvlHolder.offset == 24)
    canaccessvalue = function(value) return value ~= true end
    sqol.UpdatePlayerFrameIlvlAnchor()
    assert(not sqol.iLvlHolder.shown, 'Hide stats if player visibility is unreadable')
    canaccessvalue = nil
    sqol.DarkPlayerFrame = widget()
    local statsAnchor
    function sqol.iLvlHolder:SetPoint(...) statsAnchor = { ... } end
    sqol.UpdatePlayerFrameIlvlAnchor()
    assert(statsAnchor[1] == 'BOTTOMRIGHT' and statsAnchor[2] == sqol.DarkPlayerFrame
        and statsAnchor[3] == 'TOPRIGHT' and statsAnchor[4] == 0 and statsAnchor[5] == 3,
        'Keep player stats above the right edge, opposite the leader crown')
    sqol.DarkPlayerFrame = nil
    sqol.iLvlHolder.SetPoint, PlayerFrameHealthBar = setPoint, nil
    sqol.IsForever, sqol.DB.ShowItemLevel = false, false
    sqol.UpdatePlayerFrameIlvlAnchor()
end

-- Quest tracker: only the current count is colored, also on finished lines.
local function trackerLine(text) local line = { Text = widget() } line.Text:SetText(text) return line end
local questBlock = { usedLines = {
    [1] = trackerLine('1/5 Boar Pelt'), [2] = trackerLine('5/5 Wolf Fang'),
    [3] = trackerLine('Speak to Marshal'), QuestComplete = trackerLine('0/1 extra line') } }
QuestObjectiveTracker = { usedBlocks = { QuestBlock = { [42] = questBlock } } }
function QuestObjectiveTracker:DoQuestObjectives(block) end
sqol.HookQuestTrackerColors()
sqol.SetOption('ColorProgress', true)
QuestObjectiveTracker:DoQuestObjectives(questBlock)
assert(questBlock.usedLines[1].Text.text == '|cffff66001|r/5 Boar Pelt')
assert(questBlock.usedLines[2].Text.text == '|cff00ff005|r/5 Wolf Fang')
assert(questBlock.usedLines[3].Text.text == 'Speak to Marshal')
assert(questBlock.usedLines.QuestComplete.Text.text == '0/1 extra line')
sqol.RefreshQuestTrackerColors()
assert(questBlock.usedLines[1].Text.text == '|cffff66001|r/5 Boar Pelt', 'Coloring must be idempotent')
questBlock.usedLines[4] = trackerLine('2/5 hidden')
canaccessvalue = function(value) return value ~= '2/5 hidden' end
QuestObjectiveTracker:DoQuestObjectives(questBlock)
assert(questBlock.usedLines[4].Text.text == '2/5 hidden', 'Leave restricted tracker text unchanged')
canaccessvalue = nil
-- World quests use BonusObjectiveTrackerMixin:SetUpQuestBlock instead.
local wqBlock = { usedLines = { [1] = trackerLine('4/5 Mana Spores gathered'), TimeLeft = trackerLine('1/2 h') } }
WorldQuestObjectiveTracker = { usedBlocks = { WQBlock = { [7] = wqBlock } } }
function WorldQuestObjectiveTracker:SetUpQuestBlock(block) end
sqol.HookQuestTrackerColors()
WorldQuestObjectiveTracker:SetUpQuestBlock(wqBlock)
assert(wqBlock.usedLines[1].Text.text == '|cff66ff004|r/5 Mana Spores gathered')
assert(wqBlock.usedLines.TimeLeft.Text.text == '1/2 h')
QuestObjectiveTracker:DoQuestObjectives(questBlock)
local restrictedText = questBlock.usedLines[4].Text.text
assert(restrictedText:find('|c', 1, true), 'Color the line once it becomes readable')
canaccessvalue = function(value) return value ~= restrictedText end
sqol.SetOption('ColorProgress', false)
assert(questBlock.usedLines[4].Text.text == restrictedText, 'Never replace restricted text during restoration')
canaccessvalue = nil
assert(questBlock.usedLines[1].Text.text == '1/5 Boar Pelt' and questBlock.usedLines[2].Text.text == '5/5 Wolf Fang')
assert(wqBlock.usedLines[1].Text.text == '4/5 Mana Spores gathered')
QuestObjectiveTracker, WorldQuestObjectiveTracker = nil, nil
hooksecurefunc = oldHook

-- Nameplate counts: above the name when Blizzard's style puts it above the bar,
-- otherwise above the health bar (Retail's name-inside-bar style).
-- Nameplate regions are restricted in-game, so the mock name has no anchor data.
NamePlateConstants = { NAME_ANCHOR_STYLES = { InsideHealthBar = 1, CenteredAboveHealthBar = 2, AboveHealthBar = 3 } }
NamePlateSetupOptions = {}
local function nameplateWith(style)
    NamePlateSetupOptions.unitNameAnchorStyle = style
    local name = widget()
    function name:GetStringWidth() return 50 end
    local unitFrame = widget()
    unitFrame.name, unitFrame.HealthBarsContainer = name, widget()
    local nameplate = { UnitFrame = unitFrame }
    unitFrame.parent, unitFrame.shown = nameplate, true
    return nameplate
end
local function objectiveAnchor(nameplate)
    C_NamePlate = { GetNamePlateForUnit = function() return nameplate end }
    function UnitExists() return true end
    sqol.DB.ShowNameplateObjectives = true
    sqol.NameplateObjectives_UpdateUnit('nameplate1')
    local text = nameplate.SQOLObjectiveText
    assert(text, 'Nameplate objective text must be created')
    return text.anchor
end
local oldWidget = widget
widget = function()
    local w = oldWidget()
    function w:SetPoint(point, relativeTo, relativePoint, x, y) self.anchor = { point, relativeTo, relativePoint, x, y } end
    return w
end
for _, style in ipairs({ 2, 3 }) do
    local above = nameplateWith(style)
    local anchor = objectiveAnchor(above)
    assert(anchor[1] == 'BOTTOM' and anchor[2] == above.UnitFrame.name and anchor[3] == 'TOP' and anchor[5] == 3)
end
local inside = nameplateWith(1)
local anchor = objectiveAnchor(inside)
assert(anchor[2] == inside.UnitFrame.HealthBarsContainer and anchor[5] == 15)
local unknown = nameplateWith(nil)
NamePlateSetupOptions = nil
anchor = objectiveAnchor(unknown)
assert(anchor[2] == unknown.UnitFrame.HealthBarsContainer and anchor[5] == 15, 'Unknown style keeps the old anchor')
assert(unknown.SQOLObjectiveText:GetParent() == unknown.UnitFrame and not unknown.SQOLObjectiveHolder,
    'Blizzard plates keep the text on the UnitFrame')

-- Replacement nameplate addons: Platynator reparents the UnitFrame to a hidden
-- frame, others hide it. The text must leave it, and return if it comes back.
NamePlateSetupOptions = { unitNameAnchorStyle = 2 }
local oldCreateFrame = CreateFrame
CreateFrame = function(_, _, parent)
    local holder = widget()
    holder.parent = parent
    return holder
end
local replaced = nameplateWith(2)
replaced.UnitFrame.parent, replaced.UnitFrame.shown = widget(), true
anchor = objectiveAnchor(replaced)
local holder = replaced.SQOLObjectiveHolder
assert(holder and holder:GetParent() == replaced, 'Holder sits on the nameplate')
assert(replaced.SQOLObjectiveText:GetParent() == holder, 'Reparented UnitFrame: text is created on the holder')
assert(anchor[1] == 'BOTTOM' and anchor[2] == replaced and anchor[3] == 'TOP' and anchor[5] == 20)
replaced.UnitFrame.parent = replaced
anchor = objectiveAnchor(replaced)
assert(replaced.SQOLObjectiveText:GetParent() == replaced.UnitFrame, 'Restored UnitFrame: text returns')
assert(anchor[2] == replaced.UnitFrame.name and anchor[5] == 3, 'Restored UnitFrame: Blizzard anchor returns')
replaced.UnitFrame.shown = false
anchor = objectiveAnchor(replaced)
assert(replaced.SQOLObjectiveText:GetParent() == holder and replaced.SQOLObjectiveHolder == holder,
    'Hidden UnitFrame: the existing text and holder are reused')
assert(anchor[2] == replaced)
-- Without readable UnitFrame state the text stays where Blizzard plates have it.
local unreadable = nameplateWith(2)
function unreadable.UnitFrame:GetParent() error('Restricted API') end
anchor = objectiveAnchor(unreadable)
assert(unreadable.SQOLObjectiveText:GetParent() == unreadable.UnitFrame and not unreadable.SQOLObjectiveHolder)
assert(anchor[2] == unreadable.UnitFrame.name)
CreateFrame = oldCreateFrame
widget, C_NamePlate, UnitExists, NamePlateConstants = oldWidget, nil, nil, nil
sqol.DB.ShowNameplateObjectives = false
sqol._npUnits.nameplate1 = nil

-- Tooltip target line: off by default, "You", reaction/class colors, live refresh, secrets.
local units = { mouseovertarget = { name = 'Gnoll', reaction = 2 } }
function UnitExists(unit) return unit == 'mouseover' or units[unit] ~= nil end
function UnitIsUnit(unit, other) return other == 'player' and units[unit] and units[unit].isYou or false end
function UnitName(unit) return units[unit] and units[unit].name end
function UnitIsPlayer(unit) return units[unit] and units[unit].class ~= nil end
function UnitClass(unit) return 'Druid', units[unit] and units[unit].class end
function UnitReaction(unit) return units[unit] and units[unit].reaction end
RAID_CLASS_COLORS = { DRUID = { r = 1, g = 0.49, b = 0.04 } }
FACTION_BAR_COLORS = { [2] = { r = 1, g = 0, b = 0 } }
local showUnitTooltip = tooltipPostCalls[Enum.TooltipDataType.Unit]
assert(showUnitTooltip and GameTooltip.scripts.OnUpdate, 'Tooltip hooks must be installed at load')
local function hoverUnit()
    GameTooltip.lines = {}
    GameTooltip.unit = 'mouseover'
    showUnitTooltip(GameTooltip, {})
    return GameTooltip.lines[#GameTooltip.lines]
end
assert(hoverUnit() == nil, 'Disabled option must not add a line')
SlashCmdList.SQOL('tt')
assert(hoverUnit().text == '|cffffd100Target:|r |cffff0000Gnoll|r')
units.mouseovertarget = { name = 'Soren', class = 'DRUID' }
GameTooltip.scripts.OnUpdate(GameTooltip, 0.1)
assert(GameTooltip.lines[1].text:find('Gnoll', 1, true), 'Refresh is throttled')
GameTooltip.scripts.OnUpdate(GameTooltip, 0.1)
assert(GameTooltip.lines[1].text == '|cffffd100Target:|r |cffff7d0aSoren|r')
units.mouseovertarget = { name = 'Me', isYou = true }
assert(hoverUnit().text == '|cffffd100Target:|r |cffff4040You|r')
units.mouseovertarget = nil
assert(hoverUnit() == nil, 'No target, no line')
units.mouseovertarget = { name = 'Gnoll', reaction = 2 }
issecretvalue = function() return true end
assert(hoverUnit() == nil, 'Secret unit data must be skipped')
issecretvalue = nil
SlashCmdList.SQOL('tt')
-- Colorful unit tooltips: class name/spec/border/bar, <guild>, level and faction colors.
GameTooltip.NineSlice = { SetBorderColor = function(self, r, g, b) self.color = { r, g, b } end }
function GameTooltip.StatusBar:SetStatusBarColor(r, g, b) self.color = { r, g, b } end
units.mouseover = { name = 'Smorg', class = 'DRUID', guild = 'Danish Casuals' }
function GetGuildInfo(unit) return units[unit] and units[unit].guild end
function UnitLevel() return 90 end
function UnitFactionGroup() return 'Horde', 'Horde' end
function GetQuestDifficultyColor() return { r = 1, g = 1, b = 0 } end
local health = { cur = 18807, max = 23771 }
function UnitHealth() return health.cur end
function UnitHealthMax() return health.max end
function AbbreviateLargeNumbers(value) return string.format('%.1fK', value / 1000) end
LEVEL = 'Level'
local function hoverStyled(texts)
    GameTooltip.lines = {}
    for _, text in ipairs(texts) do GameTooltip:AddLine(text) end
    for _, line in ipairs(GameTooltip.lines) do
        function line:SetTextColor(r, g, b) self.color = { r, g, b } end
    end
    GameTooltip.unit = 'mouseover'
    showUnitTooltip(GameTooltip, {})
    return GameTooltip.lines
end
local retailLines = { 'Smorg', 'Danish Casuals', 'Level 90 Highmountain Tauren (Player)', 'Balance Druid',
    'Horde', 'Level 86 Some of the Things' }
local lines = hoverStyled(retailLines)
assert(not lines[1].color and lines[2].text == 'Danish Casuals', 'Disabled option leaves the tooltip alone')
SlashCmdList.SQOL('tc')
lines = hoverStyled(retailLines)
assert(lines[1].color[1] == 1 and lines[1].color[2] == 0.49, 'Player name in class color')
assert(lines[2].text == '<Danish Casuals>' and lines[2].color[2] == 1, 'Guild in green brackets')
assert(lines[3].text == 'Level |cffffff0090|r Highmountain Tauren (Player)', 'Level in difficulty color' .. ': ' .. tostring(lines[3].text))
assert(lines[4].color[2] == 0.49, 'Spec line in class color')
assert(lines[5].color[1] == 1 and lines[5].color[2] == 0.3, 'Horde in red')
assert(lines[6].text == 'Level 86 Some of the Things' and not lines[6].color, 'Other lines are kept')
assert(GameTooltip.NineSlice.color[2] == 0.49 and GameTooltip.StatusBar.color[2] == 0.49, 'Class border and bar')
GameTooltip.StatusBar:SetStatusBarColor(0, 1, 0)
GameTooltip.StatusBar.scripts.OnValueChanged(GameTooltip.StatusBar, 50)
assert(GameTooltip.StatusBar.color[2] == 0.49, 'Health bar keeps the class color')
local healthText = GameTooltip.StatusBar.fontStrings[1]
assert(healthText.shown and healthText.text == '18.8K / 23.8K (79%)', 'Health on the bar: ' .. tostring(healthText.text))
health.cur = 0
GameTooltip.StatusBar.scripts.OnValueChanged(GameTooltip.StatusBar, 0)
assert(healthText.text == '0.0K / 23.8K (0%)', 'Health text follows the bar')
health.cur = 18807
GameTooltip.scripts.OnTooltipCleared(GameTooltip)
assert(GameTooltip.NineSlice.color[2] == 1 and GameTooltip.StatusBar.color[1] == 0, 'Clearing restores Blizzard colors')
assert(not healthText.shown, 'Clearing hides the health text')
lines = hoverStyled({ 'Smorg', '<Danish Casuals>', 'Level 90 Tauren Druid (Player)' })
assert(lines[2].text == '<Danish Casuals>', 'Bracketed guild is not bracketed twice' .. ': ' .. tostring(lines[2].text))
assert(lines[3].text == 'Level |cffffff0090|r Tauren |cffff7d0aDruid|r (Player)', 'Classic level line colors the class word' .. ': ' .. tostring(lines[3].text))
issecretvalue = function() return true end
lines = hoverStyled(retailLines)
assert(lines[2].text == 'Danish Casuals' and not lines[1].color, 'Secret unit data must be skipped')
issecretvalue = nil
SlashCmdList.SQOL('tc')
GameTooltip.scripts.OnTooltipCleared(GameTooltip)
units.mouseover = nil
GetGuildInfo, UnitLevel, UnitFactionGroup, GetQuestDifficultyColor, LEVEL = nil, nil, nil, nil, nil
UnitHealth, UnitHealthMax, AbbreviateLargeNumbers = nil, nil, nil
GameTooltip.NineSlice = nil
UnitExists, UnitIsUnit, UnitName, UnitIsPlayer, UnitClass, UnitReaction = nil, nil, nil, nil, nil, nil
RAID_CLASS_COLORS, FACTION_BAR_COLORS = nil, nil

-- Range icon and distance: the icon shows only when some offensive action is
-- range-checked and none reach; the distance comes from the actions' max ranges.
local target = { exists = true, attackable = true, dead = false }
local actionRange = {}         -- slot -> true/false/nil (nil: no range check)
function UnitExists(unit) return unit == 'target' and target.exists end
function UnitCanAttack() return target.attackable end
function UnitIsDeadOrGhost() return target.dead end
function HasAction(slot) return actionRange[slot] ~= nil or slot == 3 or slot == 65 end
C_ActionBar = { IsActionInRange = function(slot) return slot == 65 or actionRange[slot] end }
-- Slot 65 is a self spell (Play Dead): "in range" for any target, but not offensive.
-- Slot 7 is an offensive macro.
local selfSpells = { [209997] = true }
function GetActionInfo(slot)
    if slot == 65 then return 'spell', 209997 end
    if slot == 7 then return 'macro', 700, 'spell' end
    return 'spell', slot * 100
end
-- Max ranges: slot 1 is melee (0, counted as 5 yd), the slot 7 macro reaches 40 yd.
local maxRanges = { [100] = 0, [700] = 40 }
C_Spell = {
    IsSpellHarmful = function(spellID) return not selfSpells[spellID] end,
    GetSpellInfo = function(spellID) return { maxRange = maxRanges[spellID] or 0 } end,
}
local cvars = { SoftTargetIconEnemy = '1' }
C_CVar = { GetCVar = function(name) return cvars[name] end, SetCVar = function(name, value) cvars[name] = value end }
local meleeButton, healButton, playDeadButton = widget(), widget(), widget()
meleeButton.action, healButton.action, playDeadButton.action = 1, 3, 65
meleeButton:Show(); healButton:Show(); playDeadButton:Show()
ActionBarButtonEventsFrame = { frames = { meleeButton, healButton, playDeadButton } }
TargetFrame = widget()
TargetFrame:Show()
-- Returns whether the icon shows and the distance text (nil when nothing is shown).
local function rangeDisplay()
    fire('PLAYER_TARGET_CHANGED')
    local frame = SQOL_RangeIndicator
    if not frame or not frame:IsShown() then return false, nil end
    return frame.Icon:IsShown(), frame.Text.text
end
actionRange[1] = false
local icon, distance = rangeDisplay()
assert(not icon and not distance, 'Off by default')
assert(cvars.SoftTargetIconEnemy == '1', 'The sword icon is untouched while off')
SlashCmdList.SQOL('range')
assert(cvars.SoftTargetIconEnemy == '0' and sqol.DB.RangeHidSoftTargetIcon, 'Enabling hides Blizzard\'s sword icon')
icon, distance = rangeDisplay()
assert(icon and distance == '> 5 yd', 'Melee out of range; the heal has no range check and Play Dead is not offensive')
do
    local hidden = {}
    canaccessvalue = function(value) return value ~= hidden end
    meleeButton.shown = hidden
    assert(not select(2, rangeDisplay()), 'Ignore unreadable action button visibility')
    healButton:Hide()
    playDeadButton:Hide()
    assert(not select(2, rangeDisplay()), 'Restricted visibility must not trigger the all-slots fallback')
    healButton:Show()
    playDeadButton:Show()
    meleeButton.shown, TargetFrame.shown = true, hidden
    assert(not select(2, rangeDisplay()), 'Ignore unreadable target visibility')
    TargetFrame.shown, canaccessvalue = true, nil
end
actionRange[1] = true
icon, distance = rangeDisplay()
assert(not icon and distance == '< 5 yd', 'In melee range: distance only')
actionRange[1] = nil
icon, distance = rangeDisplay()
assert(not icon and not distance, 'Nothing range-checked, nothing to show')
actionRange[1] = false
target.dead = true
icon, distance = rangeDisplay()
assert(not icon and not distance, 'Dead targets are ignored')
target.dead = false
meleeButton:Hide(); healButton:Hide(); playDeadButton:Hide()
actionRange[7] = false
icon, distance = rangeDisplay()
assert(icon and distance == '> 40 yd', 'Falls back to all action slots without visible Blizzard buttons')
actionRange[7] = true
icon, distance = rangeDisplay()
assert(not icon and distance == '5-40 yd', 'Out of melee but within 40 yd')
-- Placement: where Blizzard's sword icon sits on the target's nameplate, above
-- our quest count when it is shown there, else by the target frame.
local softTarget = widget()
local rangePlate = { UnitFrame = { SoftTargetFrame = softTarget } }
C_NamePlate = { GetNamePlateForUnit = function(unit) return unit == 'target' and rangePlate or nil end }
local function rangeAnchor()
    function SQOL_RangeIndicator:SetPoint(point, relativeTo) self.pointTo = { point, relativeTo } end
    rangeDisplay()
    return SQOL_RangeIndicator.pointTo
end
local anchor = rangeAnchor()
assert(anchor[1] == 'CENTER' and anchor[2] == softTarget, 'On the sword icon spot')
local questCount = widget()
questCount:Show()
rangePlate.SQOLObjectiveText = questCount
anchor = rangeAnchor()
assert(anchor[1] == 'BOTTOM' and anchor[2] == questCount, 'Above the quest count')
-- Replacement plates: Blizzard's sword icon spot doesn't match their layout.
function rangePlate.UnitFrame:GetParent() return widget() end
function rangePlate.UnitFrame:IsShown() return true end
anchor = rangeAnchor()
assert(anchor[2] == questCount, 'The quest count still comes first on a replacement plate')
questCount:Hide()
anchor = rangeAnchor()
assert(anchor[1] == 'BOTTOM' and anchor[2] == rangePlate, 'Above a replacement plate')
function rangePlate.UnitFrame:GetParent() return rangePlate end
anchor = rangeAnchor()
assert(anchor[1] == 'CENTER' and anchor[2] == softTarget, 'Back on the sword icon spot with Blizzard plates')
C_NamePlate = nil
anchor = rangeAnchor()
assert(anchor[2] == TargetFrame, 'Target frame without a nameplate')
TargetFrame:Hide()
icon, distance = rangeDisplay()
assert(not icon and not distance, 'Nowhere to show it')
TargetFrame:Show()
issecretvalue = function() return true end
icon, distance = rangeDisplay()
assert(not icon and not distance, 'Secret values never show anything')
issecretvalue = nil
SlashCmdList.SQOL('range')
actionRange[7] = false
icon, distance = rangeDisplay()
assert(not icon and not distance, 'Turning the option off hides everything')
assert(cvars.SoftTargetIconEnemy == '1' and not sqol.DB.RangeHidSoftTargetIcon, 'Disabling restores the sword icon')
cvars.SoftTargetIconEnemy = '0'
SlashCmdList.SQOL('range')
SlashCmdList.SQOL('range')
assert(cvars.SoftTargetIconEnemy == '0', 'A sword icon the user turned off stays off')
UnitExists, UnitCanAttack, UnitIsDeadOrGhost, HasAction, C_ActionBar = nil, nil, nil, nil, nil
GetActionInfo, C_Spell, C_CVar = nil, nil, nil
ActionBarButtonEventsFrame, TargetFrame = nil, nil

-- Quest automation: off by default, the override key works both ways, and it
-- stops wherever the player has to decide or pay.
local function questEvent(event, ...)
    questCalls = {}
    fire(event, ...)
    return table.concat(questCalls, ', ')
end
quest = { title = 'Wanted: Hogger' }
assert(questEvent('QUEST_DETAIL') == '', 'Quest automation is off by default')
assert(popupControls.AutoAcceptQuests and popupControls.QuestAutomationKey, 'Options window shows quest automation')
SlashCmdList.SQOL('qa')
assert(questEvent('QUEST_DETAIL') == 'accept', 'Regular quest accepted')
quest.daily = true
assert(questEvent('QUEST_DETAIL') == '', 'Daily quests need their own option')
SlashCmdList.SQOL('questdaily')
assert(questEvent('QUEST_DETAIL') == 'accept')
quest.daily, quest.weekly = false, true
assert(questEvent('QUEST_DETAIL') == '', 'Weekly quests need their own option')
SlashCmdList.SQOL('qw')
assert(questEvent('QUEST_DETAIL') == 'accept')
quest = { title = 'Wanted: Hogger', autoAccept = true }
assert(questEvent('QUEST_DETAIL') == 'acknowledge', 'Auto-accepted quests are only acknowledged')
quest = { title = 'Wanted: Hogger', pvp = true }
assert(questEvent('QUEST_DETAIL') == '', 'PvP quests are left alone')
quest = { title = 'Escort: Corporal Keeshan' }
function UnitIsPlayer(unit) return unit == 'npc' end
function UnitIsUnit() return false end
assert(questEvent('QUEST_DETAIL') == '', 'Quests shared by a player are left alone')
function UnitIsUnit(unit, other) return unit == 'npc' and other == 'player' end
assert(questEvent('QUEST_DETAIL') == 'accept', 'Quests from your own items are accepted')
UnitIsPlayer, UnitIsUnit = nil, nil
-- Override key: bypasses by default, required when the option is on.
modifiers.SHIFT = true
assert(questEvent('QUEST_DETAIL') == '', 'Holding SHIFT pauses automation')
SlashCmdList.SQOL('qrk')
assert(questEvent('QUEST_DETAIL') == 'accept', 'Required key held')
modifiers.SHIFT = nil
assert(questEvent('QUEST_DETAIL') == '', 'Required key not held')
SlashCmdList.SQOL('questkey ctrl')
assert(sqol.DB.QuestAutomationKey == 'CONTROL' and messages[#messages]:find('CONTROL', 1, true))
modifiers.CONTROL = true
assert(questEvent('QUEST_DETAIL') == 'accept', 'Chosen key held')
SlashCmdList.SQOL('qk')
assert(sqol.DB.QuestAutomationKey == 'CMD', 'Without an argument the key steps to the next one')
SlashCmdList.SQOL('qk hyper')
assert(sqol.DB.QuestAutomationKey == 'CMD' and messages[#messages]:find('questkey', 1, true), 'Unknown keys print the usage')
SlashCmdList.SQOL('qk shift')
SlashCmdList.SQOL('qrk')
modifiers.CONTROL = nil
-- Turn-ins: only completable quests that cost nothing but quest items.
quest = { title = 'Wanted: Hogger', completable = true }
assert(questEvent('QUEST_PROGRESS') == '', 'Turn-ins have their own option')
SlashCmdList.SQOL('qt')
assert(questEvent('QUEST_PROGRESS') == 'complete')
quest.completable = false
assert(questEvent('QUEST_PROGRESS') == '', 'Unfinished quests are not handed in')
quest = { title = 'Gnoll Paws', completable = true, items = { 'Gnoll Paw' } }
assert(questEvent('QUEST_PROGRESS') == 'complete', 'Quest items are handed in')
quest = { title = 'Cloth Donation', completable = true, items = { 'Gnoll Paw', 'Linen Cloth' } }
assert(questEvent('QUEST_PROGRESS') == '', 'Other items are kept')
quest = { title = 'Pay the Toll', completable = true, money = 500 }
assert(questEvent('QUEST_PROGRESS') == '', 'Quests that cost money are left alone')
quest = { title = 'Spend Valor', completable = true, currencies = 1 }
assert(questEvent('QUEST_PROGRESS') == '', 'Quests that cost currency are left alone')
quest = { title = 'Wanted: Hogger', choices = 0 }
assert(questEvent('QUEST_COMPLETE') == 'reward 0')
quest.choices = 1
assert(questEvent('QUEST_COMPLETE') == 'reward 1', 'A single reward is taken')
quest.choices = 3
assert(questEvent('QUEST_COMPLETE') == '', 'Several rewards are left to the player')
-- Gossip lists: completed quests first, one per event, skipped quests stay skipped for a while.
gossip.active = { { title = 'Bounty', isComplete = false, questID = 1 }, { title = 'Wanted: Hogger', isComplete = true, questID = 2 } }
gossip.available = { { title = 'Daily Chores', frequency = 1, questID = 3 },
    { title = 'Gray Errand', frequency = 0, isTrivial = true, questID = 4 }, { title = 'New Lead', frequency = 0, questID = 5 } }
assert(questEvent('GOSSIP_SHOW') == 'pick 3', 'The quest with a reward choice is not reopened right away')
local realGetTime = GetTime
GetTime = function() return 131 end
assert(questEvent('GOSSIP_SHOW') == 'turnin 2', 'Completed quest picked again later')
GetTime = realGetTime
gossip.active = { gossip.active[1] }
assert(questEvent('GOSSIP_SHOW') == 'pick 3', 'Then available quests')
SlashCmdList.SQOL('qd')
assert(questEvent('GOSSIP_SHOW') == 'pick 5', 'Daily off; low-level quests skipped')
C_Minimap = { IsTrackingHiddenQuests = function() return true end }
assert(questEvent('GOSSIP_SHOW') == 'pick 4', 'Low-level quests while the minimap shows them')
C_Minimap = nil
issecretvalue = function() return true end
assert(questEvent('GOSSIP_SHOW') == '' and questEvent('QUEST_DETAIL') == '', 'Secret values are never acted on')
issecretvalue = nil
-- Greeting panel (NPCs without gossip).
local greeting = { active = { { 'Bounty', false } }, available = { { 'Daily Chores', false, 1 }, { 'New Lead', false, 0 } } }
function GetNumActiveQuests() return #greeting.active end
function GetActiveTitle(i) return greeting.active[i][1], greeting.active[i][2] end
function GetNumAvailableQuests() return #greeting.available end
function GetAvailableTitle(i) return greeting.available[i][1] end
function GetAvailableQuestInfo(i) return greeting.available[i][2], greeting.available[i][3] end
SelectActiveQuest, SelectAvailableQuest = questCall('greet-turnin'), questCall('greet-pick')
assert(questEvent('QUEST_GREETING') == 'greet-pick 2', 'Greeting skips unfinished and daily quests')
greeting.active[1][2] = true
assert(questEvent('QUEST_GREETING') == 'greet-turnin 1', 'Greeting turns in first')
GetNumActiveQuests, GetActiveTitle, GetNumAvailableQuests, GetAvailableTitle = nil, nil, nil, nil
GetAvailableQuestInfo, SelectActiveQuest, SelectAvailableQuest = nil, nil, nil
-- Combat inside instances pauses everything; auto-complete popups open the reward.
function IsInInstance() return true end
function InCombatLockdown() return true end
quest = { title = 'Wanted: Hogger' }
assert(questEvent('QUEST_DETAIL') == '' and questEvent('QUEST_AUTOCOMPLETE', 77) == '', 'No automation in instance combat')
function InCombatLockdown() return false end
IsInInstance = nil
assert(questEvent('QUEST_AUTOCOMPLETE', 77) == 'show 77')
for _, command in ipairs({ 'qa', 'qw', 'qt' }) do SlashCmdList.SQOL(command) end
assert(questEvent('QUEST_DETAIL') == '' and questEvent('GOSSIP_SHOW') == '', 'All off stops listening')

-- Wowhead links: the world map's quest, the opened achievement, and the
-- "Show web link" binding for what the mouse is over.
local plainHook = hooksecurefunc
function hooksecurefunc(object, method, callback)
    if type(object) == 'string' then object, method, callback = _G, object, method end
    local original = object[method]
    object[method] = function(...) original(...) callback(...) end
end
WorldMapFrame = widget()
WorldMapFrame.BorderFrame = widget()
WorldMapFrameTitleText = widget()
WorldMapFrameTitleText:Show()
QuestMapFrame = { DetailsFrame = widget() }
local superTracked, detailQuest = 0, nil
C_SuperTrack = { GetSuperTrackedQuestID = function() return superTracked end }
function QuestMapFrame_GetDetailQuestID() return detailQuest end
function QuestMapFrame_ShowQuestDetails(questID) detailQuest = questID QuestMapFrame.DetailsFrame:Show() end
function QuestMapFrame_CloseQuestDetails() QuestMapFrame.DetailsFrame:Hide() end
local savedQuestLog = C_QuestLog
C_QuestLog = { GetTitleForQuestID = function(id) return id == 176 and 'Wanted: Hogger' or nil end }
local before = #frames
SlashCmdList.SQOL('wowhead')
local mapBox = frames[before + 1]
assert(sqol.DB.ShowWowheadLinks and mapBox and not mapBox:IsShown(), 'No quest, no link')
assert(mapBox.keyboard == true, 'CTRL+C must reach the link, not the C key binding')
assert(WorldMapFrameTitleText:IsShown())
superTracked = 176
fire('SUPER_TRACKING_CHANGED')
assert(mapBox:IsShown() and mapBox.text == 'https://wowhead.com/quest=176' and mapBox.title == 'Wanted: Hogger')
assert(not WorldMapFrameTitleText:IsShown(), 'The link takes the place of the map title')
QuestMapFrame_ShowQuestDetails(26)
assert(mapBox.text == 'https://wowhead.com/quest=26', 'Quest details win over the super-tracked quest')
QuestMapFrame_CloseQuestDetails()
assert(mapBox.text == 'https://wowhead.com/quest=176')
mapBox:SetText('typed')
mapBox.scripts.OnTextChanged(mapBox, true)
assert(mapBox.text == 'https://wowhead.com/quest=176', 'The link cannot be edited')
sqol.Locale = 'deDE'
fire('SUPER_TRACKING_CHANGED')
assert(mapBox.text == 'https://de.wowhead.com/quest=176', 'Retail uses language subdomains')
sqol.Locale = 'enUS'
AchievementFrame = widget()
AchievementTemplateMixin = { DisplayObjectives = function() end }
function AchievementFrameComparisonTab_OnClick() end
function GetAchievementInfo(id) return id, 'Explore Elwynn Forest' end
before = #frames
fire('ADDON_LOADED', 'Blizzard_AchievementUI')
local achievementBox = frames[before + 1]
assert(achievementBox.keyboard == true, 'CTRL+C must reach the achievement link')
AchievementTemplateMixin:DisplayObjectives(776, false)
assert(achievementBox:IsShown() and achievementBox.text == 'https://wowhead.com/achievement=776'
    and achievementBox.title == 'Explore Elwynn Forest')
AchievementFrameComparisonTab_OnClick(2)
assert(not achievementBox:IsShown(), 'Comparison hides the link')
SlashCmdList.SQOL('wh')
AchievementTemplateMixin:DisplayObjectives(776, false)
assert(not sqol.DB.ShowWowheadLinks and not mapBox:IsShown() and not achievementBox:IsShown())
assert(WorldMapFrameTitleText:IsShown(), 'Turning the option off restores the map title')

-- "Show web link" works without the option, in this order: item, spell,
-- tooltip data, a link the tooltip was given, NPC, player, search.
ItemRefTooltip = widget()
function GameTooltip:GetName() return 'GameTooltip' end
function ItemRefTooltip:GetName() return 'ItemRefTooltip' end
local function tooltipShows(title)
    GameTooltip.lines = {}
    GameTooltip:AddLine(title)
    GameTooltip:Show()
end
local function webLink()
    if SQOL_WebLinkPopup then SQOL_WebLinkPopup:Hide() end
    SMoRGsQoL_ShowWebLink()
    local popup = SQOL_WebLinkPopup
    return popup and popup:IsShown() and popup.box.text or nil, popup and popup.label.text
end
tooltipShows('Thunderfury, Blessed Blade of the Windseeker')
GameTooltip.GetItem = function() return 'Thunderfury', '|cffff8000|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r' end
local url, label = webLink()
assert(url == 'https://wowhead.com/item=19019' and label:find('(19019)', 1, true), tostring(url))
assert(UISpecialFrames[#UISpecialFrames] == 'SQOL_WebLinkPopup', 'Escape closes the popup')
GameTooltip.GetItem = nil
GameTooltip.GetSpell = function() return 'Fireball', 133 end
assert(webLink() == 'https://wowhead.com/spell=133')
GameTooltip.GetSpell = nil
GameTooltip.GetPrimaryTooltipData = function() return { type = 23, id = 176 } end
assert(webLink() == 'https://wowhead.com/quest=176', 'Quest tooltip data')
GameTooltip.GetPrimaryTooltipData = function() return { type = 7, id = 1459 } end
assert(webLink() == 'https://wowhead.com/spell=1459', 'Aura tooltip data')
GameTooltip.GetPrimaryTooltipData = nil
-- A link set on the tooltip counts while the tooltip still shows its title.
function GameTooltip:SetHyperlink() tooltipShows('Explore Elwynn Forest') end
sqol._webLinkTooltipsHooked = nil
sqol.WebLink_HookTooltips()
GameTooltip:SetHyperlink('achievement:776:Player-1:0:0:0:0:0:0:0:0')
assert(webLink() == 'https://wowhead.com/achievement=776', 'Hyperlink on the tooltip')
-- NPCs under the mouse; players get their armory page.
local mouseover = { guid = 'Creature-0-1465-0-2105-448-000043F59F', name = 'Hogger' }
function UnitGUID(unit) return unit == 'mouseover' and mouseover.guid or nil end
function UnitName(unit) return mouseover.name, mouseover.realm end
function UnitExists(unit) return unit == 'mouseover' end
function UnitIsPlayer() return mouseover.player == true end
tooltipShows('Hogger')
assert(webLink() == 'https://wowhead.com/npc=448', 'NPC from the mouseover GUID')
mouseover = { guid = 'Player-1305-0ABCDEF1', name = 'Smorg', realm = 'TwistingNether', player = true }
function GetCurrentRegion() return 3 end
tooltipShows('Smorg')
url, label = webLink()
assert(url == 'https://worldofwarcraft.com/en-gb/character/eu/twisting-nether/smorg', tostring(url))
assert(label:find('Twisting Nether', 1, true))
mouseover.realm = 'Area52'
assert(webLink() == 'https://worldofwarcraft.com/en-gb/character/eu/area-52/smorg', 'Realm exceptions')
UnitGUID, UnitName, UnitExists, UnitIsPlayer, GetCurrentRegion = nil, nil, nil, nil, nil
-- Anything else searches Wowhead for the tooltip's title.
tooltipShows('|cffffffffCharacter Info|r')
assert(webLink() == 'https://wowhead.com/search?q=Character%20Info', 'Search fallback')
-- ItemRefTooltip (a link clicked in chat) wins while the mouse is over it.
ItemRefTooltip:Show()
ItemRefTooltip.mouseOver = true
ItemRefTooltip.GetItem = function() return 'Linen Cloth', 'item:2589' end
assert(webLink() == 'https://wowhead.com/item=2589', 'Chat link tooltip')
ItemRefTooltip:Hide()
issecretvalue = function() return true end
assert(webLink() == nil, 'Secret tooltip text is never linked')
issecretvalue = nil
GameTooltip:Hide()
assert(webLink() == nil, 'Nothing under the mouse, no popup')
-- CTRL+C closes the popup.
tooltipShows('Hogger')
webLink()
modifiers.CONTROL = true
SQOL_WebLinkPopup.box.scripts.OnKeyDown(SQOL_WebLinkPopup.box, 'C')
modifiers.CONTROL = nil
pending[#pending]()
table.remove(pending)
assert(not SQOL_WebLinkPopup:IsShown(), 'Copying closes the popup')
assert(BINDING_HEADER_SMORGSQOL == "SMoRG's QoL" and BINDING_NAME_SMORGSQOL_WEBLINK == 'Show web link')
GameTooltip.lines, GameTooltip.SetHyperlink, GameTooltip.GetName = {}, nil, nil
C_QuestLog, C_SuperTrack, QuestMapFrame = savedQuestLog, nil, nil
QuestMapFrame_GetDetailQuestID, QuestMapFrame_ShowQuestDetails, QuestMapFrame_CloseQuestDetails = nil, nil, nil
hooksecurefunc = plainHook

local scheduled = pending
pending = {}
for _, fn in ipairs(scheduled) do fn() end

-- Real chat routing: independent of RepWatch; ignore losses and hidden values.
local before = #frames
fire('CHAT_MSG_COMBAT_FACTION_CHANGE', 'Reputation with Valarjar increased by 25.')
assert(#frames == before, 'Disabled rep text must not allocate a frame')
SlashCmdList.SQOL('reptext')
assert(sqol.DB.ShowRepGains and not sqol.DB.RepWatch)
fire('CHAT_MSG_COMBAT_FACTION_CHANGE', 'Reputation with Valarjar decreased by 25.')
issecretvalue = function() return true end
fire('CHAT_MSG_COMBAT_FACTION_CHANGE', 'Reputation with Valarjar increased by 25.')
issecretvalue = nil
assert(#frames == before, 'Losses and secret messages must be ignored')
fire('CHAT_MSG_COMBAT_FACTION_CHANGE', '|cff00ff00Reputation with Valarjar increased by 1,250.|r')
local repFrame = frames[#frames]
assert(repFrame:IsShown() and repFrame.fontStrings[1].text == '+1250 Rep — Valarjar')
-- A five-faction turn-in shows every gain; bursts beyond the pool replace the
-- oldest label, never the one just shown.
local function shownGains()
    local list = {}
    for _, fs in ipairs(repFrame.fontStrings) do
        if fs:IsShown() then list[#list + 1] = fs.text end
    end
    table.sort(list)
    return table.concat(list, ', ')
end
for _, name in ipairs({ 'Ironforge', 'Gnomeregan Exiles', 'Alliance', 'Stormwind', 'Darnassus' }) do
    fire('CHAT_MSG_COMBAT_FACTION_CHANGE', 'Reputation with ' .. name .. ' increased by 13.')
end
assert(shownGains() == '+1250 Rep — Valarjar, +13 Rep — Alliance, +13 Rep — Darnassus, '
    .. '+13 Rep — Gnomeregan Exiles, +13 Rep — Ironforge, +13 Rep — Stormwind', shownGains())
for i = 1, 8 do
    fire('CHAT_MSG_COMBAT_FACTION_CHANGE', 'Reputation with Faction' .. i .. ' increased by 1.')
end
assert(#repFrame.fontStrings == 6, 'Burst gains must reuse the bounded label pool')
assert(shownGains() == '+1 Rep — Faction3, +1 Rep — Faction4, +1 Rep — Faction5, '
    .. '+1 Rep — Faction6, +1 Rep — Faction7, +1 Rep — Faction8', 'Bursts replace the oldest labels')
fire('CHAT_MSG_COMBAT_FACTION_CHANGE', "Your Warband's reputation with The Wild Hunt increased by 30.")
local warbandShown = false
for _, fs in ipairs(repFrame.fontStrings) do
    if fs.text == '+30 Rep — The Wild Hunt' then warbandShown = true end
end
assert(warbandShown, 'Account-wide (Warband) gains must be shown')
-- Other client languages: patterns come from Blizzard's localized templates.
FACTION_STANDING_INCREASED = "Euer Ruf bei der Fraktion '%s' hat sich um %d verbessert."
FACTION_STANDING_DECREASED = "Réputation auprès de la faction %s baissée de %d |4point:points;."
FACTION_STANDING_INCREASED_ACCOUNT_WIDE = "Отношение |3-7(%s) к вашему отряду улучшилось на %d."
sqol.Rep_ResetPatterns()
local function parsed(msg) return table.concat({ tostring((sqol.Rep_ParseMessage(msg))), tostring(select(2, sqol.Rep_ParseMessage(msg))), tostring(select(3, sqol.Rep_ParseMessage(msg))) }, '|') end
assert(parsed("Euer Ruf bei der Fraktion 'Valdrakken' hat sich um 250 verbessert.") == 'Valdrakken|250|true')
assert(parsed('Réputation auprès de la faction Hurlevent baissée de 10 |4point:points;.') == 'Hurlevent|10|false')
assert(parsed('Réputation auprès de la faction Hurlevent baissée de 10 points.') == 'Hurlevent|10|false')
assert(parsed('Отношение |3-7(Орда) к вашему отряду улучшилось на 30.') == 'Орда|30|true')
assert(parsed('Reputation with Valarjar increased by 25.') == 'Valarjar|25|true', 'enUS fallback stays')
FACTION_STANDING_INCREASED, FACTION_STANDING_DECREASED, FACTION_STANDING_INCREASED_ACCOUNT_WIDE = nil, nil, nil
sqol.Rep_ResetPatterns()
repFrame.scripts.OnUpdate(repFrame, 3)
assert(not repFrame:IsShown(), 'Floating labels must expire')
SlashCmdList.SQOL('reptexttest')
assert(repFrame:IsShown())
SlashCmdList.SQOL('rt')
assert(not repFrame:IsShown() and not sqol.DB.ShowRepGains)
SlashCmdList.SQOL('reptexttest')
-- Skill gains share the floating labels; off by default, independent of rep text.
for _, fs in ipairs(repFrame.fontStrings) do fs.text = nil end
fire('CHAT_MSG_SKILL', 'Your skill in Staves has increased to 17.')
for _, fs in ipairs(repFrame.fontStrings) do assert(fs.text == nil or fs.text:find('Rep'), 'Disabled skill text') end
SlashCmdList.SQOL('sk')
assert(sqol.DB.ShowSkillGains)
GetNumSkillLines = function() return 2 end
GetSkillLineInfo = function(i)
    if i == 1 then return 'Weapon Skills', true end
    return 'Staves', false, nil, 17, 0, 0, 20
end
local function skillShown(text)
    for _, fs in ipairs(repFrame.fontStrings) do
        if fs.text == text and fs:IsShown() then return true end
    end
end
fire('CHAT_MSG_SKILL', '|cff5555ffYour skill in Staves has increased to 17.|r')
assert(skillShown('+1 Staves (17/20)'), 'Skill-up shows rank and cap')
fire('CHAT_MSG_SKILL', 'Your skill in Staves has increased to 19.')
assert(skillShown('+2 Staves (19/20)'), 'Skill-up delta follows the last seen rank')
GetNumSkillLines, GetSkillLineInfo = nil, nil
-- WoW Forever: Mainline engine with weapon skills behind C_SkillInfo.
C_SkillInfo = {
    GetNumSkillLines = function() return 2 end,
    GetSkillLineInfo = function(i)
        if i == 1 then return { name = 'Weapon Skills', isHeader = true, rank = 0, maxRank = 0 } end
        return { name = 'Staves', isHeader = false, rank = 22, maxRank = 25 }
    end,
}
fire('CHAT_MSG_SKILL', 'Your skill in Staves has increased to 22.')
assert(skillShown('+3 Staves (22/25)'), 'WoW Forever weapon skills show their cap')
C_SkillInfo = nil
fire('CHAT_MSG_SKILL', 'Your skill in Mining has increased to 4.')
assert(skillShown('+1 Mining (4)'), 'Unknown cap shows rank only')
SKILL_RANK_UP = "Eure Fertigkeit '%s' hat sich auf %d erhöht."
sqol.Skill_ResetPatterns()
assert(sqol.Skill_ParseMessage("Eure Fertigkeit 'Kürschnerei' hat sich auf 18 erhöht.") == 'Kürschnerei')
assert(select(2, sqol.Skill_ParseMessage('Your skill in Skinning has increased to 18.')) == 18, 'enUS fallback stays')
SKILL_RANK_UP = nil
sqol.Skill_ResetPatterns()
SlashCmdList.SQOL('reptexttest')
SlashCmdList.SQOL('sk')
assert(not sqol.DB.ShowSkillGains and not skillShown('+1 Mining (4)'), 'Turning skill text off hides skill labels')
assert(repFrame:IsShown(), 'Turning skill text off keeps reputation labels')
SlashCmdList.SQOL('skilltexttest')
assert(skillShown('+1 Staves (18/20)'))
-- Combat banter floats with the gains: FIGHT, then GG, PHEW CLOSE or NEXT TIME.
local playerDead = false
local mob = { exists = false, hostile = true, dead = false }
function UnitIsDeadOrGhost(unit) return unit == 'player' and playerDead end
function UnitExists(unit) return unit == 'target' and mob.exists end
function UnitCanAttack(_, unit) return unit == 'target' and mob.hostile end
function UnitIsDead(unit) return unit == 'target' and mob.dead end
local function banterCount(text)
    local count = 0
    for _, fs in ipairs(repFrame.fontStrings) do
        if fs.text == text and fs:IsShown() then count = count + 1 end
    end
    return count
end
fire('PLAYER_REGEN_DISABLED')
assert(banterCount('FIGHT') == 0, 'Combat banter is off by default')
SlashCmdList.SQOL('fight')
assert(sqol.DB.CombatBanter)
fire('PLAYER_REGEN_DISABLED')
assert(banterCount('FIGHT') == 1, 'FIGHT when combat starts')
fire('PLAYER_REGEN_ENABLED')
assert(banterCount('GG') == 1 and banterCount('FIGHT') == 0, 'GG replaces FIGHT when you win')
mob.exists = true
fire('PLAYER_REGEN_DISABLED')
fire('PLAYER_REGEN_ENABLED')
assert(banterCount('PHEW CLOSE') == 1, 'Getting away from a living enemy says PHEW CLOSE')
mob.dead = true
fire('PLAYER_REGEN_DISABLED')
fire('PLAYER_REGEN_ENABLED')
assert(banterCount('GG') == 1, 'A dead target says GG')
fire('PLAYER_REGEN_DISABLED')
playerDead = true
fire('PLAYER_REGEN_ENABLED')
fire('PLAYER_DEAD')
assert(banterCount('NEXT TIME') == 1 and banterCount('GG') == 0, 'Dying says NEXT TIME once')
assert(skillShown('+1 Staves (18/20)'), 'Banter leaves the gain labels alone')
SlashCmdList.SQOL('fight')
assert(not sqol.DB.CombatBanter and banterCount('NEXT TIME') == 0, 'Turning banter off hides it')
fire('PLAYER_REGEN_DISABLED')
assert(banterCount('FIGHT') == 0)
-- /sqol movetext: one bar moves all floating labels and saves the offset.
local function trackPoint(fs) fs.SetPoint = function(self, _, _, _, x, y) self.px, self.py = x, y end end
for _, fs in ipairs(repFrame.fontStrings) do trackPoint(fs) end
local createLabel = repFrame.CreateFontString
repFrame.CreateFontString = function(self, ...) local fs = createLabel(self, ...); trackPoint(fs); return fs end
local function fightLabel()
    for _, fs in ipairs(repFrame.fontStrings) do
        if fs.text == 'FIGHT' and fs:IsShown() then return fs end
    end
end
local framesBefore = #frames
SlashCmdList.SQOL('movetext')
local mover = frames[framesBefore + 1]
assert(mover and mover:IsShown(), 'movetext shows the bar')
assert(banterCount('FIGHT') == 1 and skillShown('+1 Staves (18/20)'), 'The bar previews the floating text')
assert(fightLabel().px == 0 and fightLabel().py == 65, 'Floating text starts above your character by default')
local screenCenter = UIParent.GetCenter
function UIParent:GetCenter() return 400, 300 end
function mover:GetCenter() return 340.4, 210 end
mover.scripts.OnDragStop(mover)
assert(sqol.DB.FloatingTextPosition[1] == -60 and sqol.DB.FloatingTextPosition[2] == -90, 'Dragging saves the offset from the screen center')
assert(fightLabel().px == -60 and fightLabel().py == -90, 'New labels start at the moved place')
repFrame.scripts.OnUpdate(repFrame, 1)
assert(fightLabel().px == -60 and fightLabel().py == -68, 'Labels float up from the moved place')
SlashCmdList.SQOL('movetext')
assert(not mover:IsShown() and sqol.DB.FloatingTextPosition, 'movetext again locks the text where it is')
assert(messages[#messages]:find('locked', 1, true))
SlashCmdList.SQOL('mt')
mover.okay.scripts.OnClick(mover.okay)
assert(not mover:IsShown() and messages[#messages]:find('locked', 1, true), 'OK locks the text')
-- The options window has a button for it; the window steps aside and comes back on OK.
popup:Show()
GameTooltip.lines = {}
popup.moveButton.scripts.OnEnter(popup.moveButton)
assert(GameTooltip.lines[1].text:find('Right-click', 1, true), 'The button explains how to move the text')
popup.moveButton.scripts.OnClick(popup.moveButton)
assert(mover:IsShown() and not popup:IsShown(), 'The window hides while the text is moved')
mover.okay.scripts.OnClick(mover.okay)
assert(not mover:IsShown() and popup:IsShown(), 'OK brings the window back')
popup:Hide()
SlashCmdList.SQOL('mt')
mover.scripts.OnMouseUp(mover, 'RightButton')
assert(sqol.DB.FloatingTextPosition == nil and fightLabel().py == 65, 'Right-click puts the text back above your character')
mover.scripts.OnDragStop(mover)
SlashCmdList.SQOL('mt reset')
assert(sqol.DB.FloatingTextPosition == nil, '/sqol movetext reset puts the text back')
SlashCmdList.SQOL('mt')
assert(not mover:IsShown())
sqol.IsClassic = true
SlashCmdList.SQOL('movetext')
assert(not mover:IsShown() and messages[#messages]:find('not available', 1, true), 'Moving floating text is Retail and WoW Forever only')
sqol.IsClassic = false
UIParent.GetCenter, repFrame.CreateFontString = screenCenter, createLabel
UnitIsDeadOrGhost, UnitExists, UnitCanAttack, UnitIsDead = nil, nil, nil, nil
-- Adventure Recap is routed independently of quest sounds and reputation text.
sqol.SetOption('QuestCompleteSound', false)
sqol.SetOption('QuestObjectiveSound', false)
sqol.SetOption('AdventureRecap', true)
local recapBefore = sqol.Recap_GetSummary().quests
fire('QUEST_LOG_UPDATE')
fire('QUEST_REMOVED', 920001)
assert(sqol.Recap_GetSummary().quests == recapBefore, 'Ready/removal events never count as turn-ins')
fire('QUEST_TURNED_IN', 920001)
fire('QUEST_TURNED_IN', 920001)
assert(sqol.Recap_GetSummary().quests == recapBefore + 1, 'Turn-in routing deduplicates quests')
fire('CHAT_MSG_COMBAT_FACTION_CHANGE', 'Reputation with Valarjar increased by 25.',
    nil, nil, nil, nil, nil, nil, nil, nil, nil, 72001)
fire('CHAT_MSG_COMBAT_FACTION_CHANGE', 'Reputation with Valarjar increased by 25.',
    nil, nil, nil, nil, nil, nil, nil, nil, nil, 72001)
assert(sqol.Recap_GetSummary().reputation == 25, 'Chat line ID reaches recap independently of rep text')
SlashCmdList.SQOL('recap test')
assert(SQOL_AdventureRecap:IsShown() and SQOL_AdventureRecap.values[1].text == '18')
SlashCmdList.SQOL('recap')
assert(SQOL_AdventureRecap.values[1].text == tostring(recapBefore + 1), 'Slash command shows real totals')
fire('PLAYER_LEAVING_WORLD')
fire('PLAYER_LOGOUT')
assert(SQOL_RecapDB.current.quests == recapBefore + 1, 'Logout saves per-character totals')
-- Commands and checkbox state use the same per-character preference.
local memoryWatched = { factionID = 69, name = 'Darnassus', currentStanding = 500 }
C_Reputation = { GetWatchedFactionData = function() return memoryWatched end }
SlashCmdList.SQOL('repfocus')
assert(SQOL_CharacterDB.preferredFaction.factionID == 69, 'Command saves watched faction per character')
SlashCmdList.SQOL('repfocus status')
SlashCmdList.SQOL('config')
SlashCmdList.SQOL('rm')
assert(sqol.DB.RepMemory and popupControls.RepMemory.checked, 'Memory checkbox follows slash command')
SlashCmdList.SQOL('darkminimap')
assert(sqol.DB.DarkMinimapHeader and popupControls.DarkMinimapHeader.checked)
SlashCmdList.SQOL('config')
SlashCmdList.SQOL('rep')
memoryWatched = { factionID = 72, name = 'Stormwind', currentStanding = 800 }
fire('UPDATE_FACTION')
assert(sqol._repLastStanding == nil, 'External selection invalidates pending delta baseline')
SlashCmdList.SQOL('radar')
assert(sqol.DB.SmartQuestRadar, 'Radar enabled before settings reset')
local radarLabel = widget()
radarLabel:Show()
sqol._npUnits.nameplateReset = { SQOLObjectiveText = radarLabel }
UIErrorsFrame = widget()
UIErrorsFrame:RegisterEvent('UI_INFO_MESSAGE')
SlashCmdList.SQOL('color')
SlashCmdList.SQOL('damagefont')
SlashCmdList.SQOL('cursor')
assert(sqol.DB.ColorProgress and not UIErrorsFrame.events.UI_INFO_MESSAGE)
assert(DAMAGE_TEXT_FONT:find('trashhand', 1, true) and sqol.CursorShakeFrame.scripts.OnUpdate)
SlashCmdList.SQOL('darkbuffs')
assert(sqol.DB.DarkBuffs and not sqol.DB.DarkActionBars and not sqol.DB.DarkUnitFrames)
SlashCmdList.SQOL('darkbars')
SlashCmdList.SQOL('darkquests')
SlashCmdList.SQOL('darkmeter')
SlashCmdList.SQOL('darkcast')
SlashCmdList.SQOL('darkpet')
assert(sqol.DB.DarkPetFrame and not sqol.DB.DarkUnitFrames and not sqol.DB.DarkPartyFrames)
SlashCmdList.SQOL('darkboss')
assert(sqol.DB.DarkBossFrames and sqol.DB.DarkPetFrame and not sqol.DB.DarkUnitFrames)
SlashCmdList.SQOL('darkarena')
assert(sqol.DB.DarkArenaFrames and not sqol.DB.DarkPartyFrames and not sqol.DB.DarkRaidFrames)
SlashCmdList.SQOL('darkparty')
assert(sqol.DB.DarkPartyFrames and not sqol.DB.DarkRaidFrames and not sqol.DB.DarkUnitFrames)
SlashCmdList.SQOL('darkraid')
assert(sqol.DB.DarkPartyFrames and sqol.DB.DarkRaidFrames and not sqol.DB.DarkUnitFrames)
SlashCmdList.SQOL('darkbags')
SlashCmdList.SQOL('darkmicro')
assert(sqol.DB.DarkCastBars and sqol.DB.DarkBagBar and sqol.DB.DarkMicroMenu)
local heights = { WorldTextScreenY_v2 = "0.015", WorldTextCritScreenY_v2 = "0.0275" }
local blockCrit = false
C_CVar = {
    GetCVar = function(name) return heights[name] end,
    SetCVar = function(name, value)
        if blockCrit and name == "WorldTextCritScreenY_v2" then error("read only") end
        heights[name] = value
    end,
}
assert(sqol.CanRaiseDamageNumbers() and not sqol.DB.RaiseDamageNumbers)
SlashCmdList.SQOL('damageheight')
assert(tonumber(heights.WorldTextScreenY_v2) == .05 and tonumber(heights.WorldTextCritScreenY_v2) == .0625)
sqol.ApplyDamageHeights()
assert(tonumber(heights.WorldTextScreenY_v2) == .05, 'Height must not accumulate on reload')
heights.WorldTextCritScreenY_v2 = "0.03"
SlashCmdList.SQOL('damageheight')
assert(tonumber(heights.WorldTextScreenY_v2) == .015 and heights.WorldTextCritScreenY_v2 == "0.03")
blockCrit = true
SlashCmdList.SQOL('damageheight')
assert(not sqol.DB.RaiseDamageNumbers and tonumber(heights.WorldTextScreenY_v2) == .015, 'Undo a partial write')
blockCrit = false
SlashCmdList.SQOL('damageheight')
assert(sqol.DB.DarkActionBars and sqol.DB.DarkQuestTracker and sqol.DB.DarkDamageMeter)
SlashCmdList.SQOL('reset')
assert(not sqol.DB.DarkMinimapHeader)
assert(not sqol.DB.DarkCastBars and not sqol.DB.DarkBagBar and not sqol.DB.DarkMicroMenu)
assert(not sqol.DB.DarkPetFrame and not sqol.DB.DarkBossFrames and not sqol.DB.DarkArenaFrames
    and not sqol.DB.DarkPartyFrames and not sqol.DB.DarkRaidFrames)
assert(tonumber(heights.WorldTextScreenY_v2) == .015 and tonumber(heights.WorldTextCritScreenY_v2) == .03)
C_CVar = nil
assert(not sqol.DB.DarkBuffs and not sqol.DB.DarkActionBars and not sqol.DB.DarkQuestTracker and not sqol.DB.DarkDamageMeter)
assert(not sqol.DB.ColorProgress and UIErrorsFrame.events.UI_INFO_MESSAGE, 'Reset restores Blizzard info messages')
assert(DAMAGE_TEXT_FONT == 'Fonts\\FRIZQT__.TTF', 'Reset restores the damage font')
assert(not sqol.CursorShakeFrame.scripts.OnUpdate, 'Reset stops cursor shake detection')
assert(not sqol.DB.SmartQuestRadar and not radarLabel:IsShown()
    and not sqol._npUnits.nameplateReset, 'Settings reset immediately clears radar overlays')
assert(not sqol.DB.RepMemory and not sqol.DB.RepWatch
    and SQOL_CharacterDB.preferredFaction.factionID == 69, 'Reset disables memory and preserves preference')
SlashCmdList.SQOL('repfocus clear')
assert(SQOL_CharacterDB.preferredFaction == nil, 'Clear command removes the preference')
assert(not sqol.DB.AdventureRecap and SQOL_RecapDB.current.quests == recapBefore + 1,
    'Settings reset pauses recap while preserving session data')
assert(not repFrame:IsShown() and not sqol.DB.ShowRepGains)
assert(not sqol.DB.ShowItemLevel and not sqol.DB.ShowMovementSpeed)
assert(not sqol.DB.AutoAcceptQuests and sqol.DB.QuestAutomationKey == 'SHIFT', 'Reset turns quest automation off')
assert(not sqol.DB.ShowWowheadLinks, 'Reset turns Wowhead links off')

-- New WoW Forever quests: a star on quests from Forever's quest ID range.
assert(sqol.IsNewForeverQuest(96606) and sqol.IsNewForeverQuest(97234), 'Forever quest IDs are new')
assert(not sqol.IsNewForeverQuest(176) and not sqol.IsNewForeverQuest(29433)
    and not sqol.IsNewForeverQuest(nil), 'Original and revamped quest IDs are not new')
local foreverHook = hooksecurefunc
function hooksecurefunc(object, method, callback)
    if type(object) == 'string' then object, method, callback = _G, object, method end
    local original = object[method]
    object[method] = function(...)
        local results = table.pack(original(...))
        callback(...)
        return table.unpack(results, 1, results.n)
    end
end
local function questTitleButton(questID)
    local button = CreateFrame('Button')
    button.questID = questID
    function button:GetFrameLevel() return 1 end
    return button
end
local newQuestButton, oldQuestButton = questTitleButton(96606), questTitleButton(176)
QuestScrollFrame = { titleFramePool = { EnumerateActive = function()
    return pairs({ [newQuestButton] = true, [oldQuestButton] = true })
end } }
function QuestLogQuests_Update() end
-- World map "!" pins of quests to pick up, and their tooltips.
local mapPins = {}
WorldMapFrame = {
    AcquirePin = function(self, template, questOffer)
        local pin = CreateFrame('Frame')
        pin.Texture = widget()
        pin.questID = questOffer and questOffer.questID
        function pin:GetFrameLevel() return 1 end
        mapPins[pin] = template
        return pin
    end,
    EnumeratePinsByTemplate = function(self, template)
        local list = {}
        for pin, pinTemplate in pairs(mapPins) do
            if pinTemplate == template then list[pin] = true end
        end
        return pairs(list)
    end,
}
-- Objective tracker block; its "..." button comes with the layout pass.
local trackerPOI = CreateFrame('Button')
function trackerPOI:GetFrameLevel() return 1 end
local trackerBlock = CreateFrame('Frame')
trackerBlock.id, trackerBlock.poiQuestID = 92474, 92474
function trackerBlock:GetFrameLevel() return 0 end
QuestObjectiveTracker = { usedBlocks = { QuestBlock = { [92474] = trackerBlock } } }
function QuestObjectiveTracker:EndLayout() end
local registryCallbacks = {}
EventRegistry = { RegisterCallback = function(self, event, fn, owner) registryCallbacks[event] = { fn, owner } end }
SlashCmdList.SQOL('fq')
assert(not sqol.DB.MarkForeverQuests, 'Forever quest stars are not offered outside WoW Forever')
sqol.IsForever = true
local framesBefore = #frames
function QuestInfo_Display() end
SlashCmdList.SQOL('fq')
assert(sqol.DB.MarkForeverQuests)
QuestLogQuests_Update()
assert(#frames == framesBefore + 1 and frames[#frames]:IsShown(), 'Only the new quest gets a star')
local star = frames[#frames]
do
    local oldID = GetQuestID
    function GetQuestID() return 96606 end
    QuestInfoFrame, QuestInfoTitleHeader = questTitleButton(96606), widget()
    QuestInfoTitleHeader:Show()
    function QuestInfoTitleHeader:GetWidth() return 180 end
    function QuestInfoFrame:GetFrameLevel() return 33 end
    canaccessvalue = function(value) return value ~= 100 and value ~= 33 end
    local create = CreateFrame
    function CreateFrame(...)
        local f = create(...)
        function f:SetFrameLevel() error('Restricted frame level used') end
        function f:SetPoint(point) self.anchor = point end
        return f
    end
    QuestInfo_Display()
    assert(frames[#frames].anchor == 'TOPLEFT', 'Use the outer edge for a restricted title width')
    canaccessvalue, CreateFrame = nil, create
    QuestInfo_Display()
    assert(frames[#frames].anchor == 'LEFT', 'Resume normal placement when the width is readable')
    QuestInfoFrame, QuestInfoTitleHeader, QuestInfo_Display, GetQuestID = nil, nil, nil, oldID
end
framesBefore = #frames
SlashCmdList.SQOL('fq')
assert(not star:IsShown(), 'Turning the option off hides the stars')
QuestLogQuests_Update()
assert(not star:IsShown(), 'Stars stay hidden while the option is off')
SlashCmdList.SQOL('fq')
assert(star:IsShown() and #frames == framesBefore, 'Turning it on again reuses the star')
newQuestButton.questID = 176
QuestLogQuests_Update()
assert(not star:IsShown(), 'A reused title button for an original quest hides the star')
framesBefore = #frames
WorldMapFrame:AcquirePin('QuestOfferPinTemplate', { questID = 97234 })
assert(#frames == framesBefore + 2 and frames[#frames]:IsShown(), 'A new quest offer pin on the map gets a star')
WorldMapFrame:AcquirePin('QuestOfferPinTemplate', { questID = 783 })
assert(#frames == framesBefore + 3, 'An original quest offer pin gets no star')
local tooltipShown = registryCallbacks['TaskPOI.TooltipShown']
assert(tooltipShown, 'Map quest tooltips are hooked')
GameTooltip.lines = {}
GameTooltip:Show()
tooltipShown[1](tooltipShown[2], {}, 97234, {})
assert(#GameTooltip.lines == 1 and GameTooltip.lines[1].text == 'New in WoW Forever', 'New quest tooltips say so')
tooltipShown[1](tooltipShown[2], {}, 783, {})
assert(#GameTooltip.lines == 1, 'Original quest tooltips get no line')
assert(registryCallbacks['MapCanvas.QuestPin.OnEnter'], 'Tooltips of your quests on the map are hooked too')
-- Your quests' pins learn their quest after AcquirePin; stars follow next frame.
framesBefore = #frames
local questPin = WorldMapFrame:AcquirePin('QuestPinTemplate')
function questPin:GetQuestID() return self.id end
questPin.id = 92474 -- Falling With Style
assert(#frames == framesBefore + 1 and #pending > 0, 'Quest pins are starred after the map places them')
pending[#pending]()
assert(#frames == framesBefore + 2 and frames[#frames]:IsShown(), 'A new quest in your log gets a star on the map')
local pinStar = frames[#frames]
questPin.id = 176
WorldMapFrame:AcquirePin('QuestPinTemplate')
pending[#pending]()
assert(not pinStar:IsShown(), 'A reused quest pin for an original quest hides the star')
framesBefore = #frames
trackerBlock.poiButton = trackerPOI -- added by the block's OnLayout
QuestObjectiveTracker:EndLayout()
assert(#frames == framesBefore + 1 and frames[#frames]:IsShown(), 'A new quest in the tracker gets a star')
local trackerStar = frames[#frames]
-- The button's AddAnim scales it; a star parented to it grew to fill the screen.
assert(trackerStar.createdParent == trackerBlock, 'The tracker star belongs to the block, not the animated button')
trackerBlock.poiButton = nil -- released when the block loses its button
QuestObjectiveTracker:EndLayout()
assert(not trackerStar:IsShown(), 'A block without a button hides its star')
trackerBlock.poiButton = trackerPOI
QuestObjectiveTracker:EndLayout()
assert(trackerStar:IsShown() and #frames == framesBefore + 1, 'The block reuses its star')
trackerBlock.id, trackerBlock.poiQuestID = 176, 176
QuestObjectiveTracker:EndLayout()
assert(not trackerStar:IsShown(), 'A reused tracker button for an original quest hides the star')
QuestObjectiveTracker = nil
GameTooltip:Hide()
GameTooltip.lines = {}
sqol.IsForever = false
QuestScrollFrame, QuestLogQuests_Update, WorldMapFrame, EventRegistry = nil, nil, nil, nil
hooksecurefunc = foreverHook
-- Buff thanks: an emote line thanks another player who buffs you, in the open world only.
local emotes, inInstance, now = {}, false, 500
local casters = { party1 = { name = 'Healbot' }, nameplate2 = { name = 'Druid', realm = 'Argent Dawn' },
    pet = { name = 'Wolf', npc = true }, player = { name = 'Me', you = true } }
function IsInInstance() return inInstance, inInstance and 'party' or 'none' end
function UnitIsPlayer(unit) return casters[unit] ~= nil and not casters[unit].npc end
function UnitIsUnit(unit, other) return other == 'player' and casters[unit] ~= nil and casters[unit].you == true end
function UnitName(unit) if casters[unit] then return casters[unit].name, casters[unit].realm end end
C_ChatInfo = { SendChatMessage = function(text, chatType) emotes[#emotes + 1] = chatType .. ': ' .. text end }
local realTime = GetTime
GetTime = function() return now end
local thanksKeys
for _, frame in ipairs(frames) do
    local onKey = frame.scripts.OnKeyDown
    if onKey and debug.getinfo(onKey, 'S').source:find('BuffThanks', 1, true) then thanksKeys = frame end
end
assert(thanksKeys and thanksKeys.keyboard and not thanksKeys.shown, 'Buff thanks wait for a key press, hidden until needed')
local function pressKey()
    if thanksKeys.shown then thanksKeys.scripts.OnKeyDown(thanksKeys, 'W') end
end
local function buffed(source, helpful, full, noKey)
    pending = {}
    fire('UNIT_AURA', 'player', { isFullUpdate = full, addedAuras = { { name = 'Buff', isHelpful = helpful ~= false, sourceUnit = source } } })
    for _, fn in ipairs(pending) do fn() end
    pending = {}
    if not noKey then pressKey() end
end
SlashCmdList.SQOL('thank')
assert(not sqol.DB.ThankBuffs, 'Buff thanks are not offered outside WoW Forever')
sqol.IsForever = true
SlashCmdList.SQOL('thank')
assert(sqol.DB.ThankBuffs)
buffed('party1')
assert(emotes[1] == 'EMOTE: thx for the buff, Healbot!', 'A player who buffs you is thanked with an emote line')
buffed('party1')
assert(#emotes == 1, 'The same player is not thanked again within 5 minutes')
now = now + 301
buffed('party1')
assert(#emotes == 2, 'The same player is thanked again after 5 minutes')
buffed('nameplate2')
assert(emotes[3] == 'EMOTE: thx for the buff, Druid!', 'Players from other realms are thanked by name, without the realm')
buffed('pet'); buffed('player'); buffed(nil); buffed('nameplate2', false); buffed('party1', true, true)
assert(#emotes == 3, 'NPCs, yourself, unknown casters, debuffs and full updates are not thanked')
now = now + 301
inInstance = true
buffed('party1')
assert(#emotes == 3, 'Nobody is thanked inside an instance')
inInstance = false
local inCombat = true
function InCombatLockdown() return inCombat end
buffed('party1')
assert(#emotes == 3, 'Aura data is secret in combat, so nobody is thanked then')
inCombat = false
-- Chat is only sent inside a key press, one line per press.
now = now + 301
buffed('party1', nil, nil, true)
buffed('nameplate2', nil, nil, true)
assert(#emotes == 3 and thanksKeys.shown, 'Thanks wait for a key press')
pressKey()
assert(emotes[4] == 'EMOTE: thx for the buff, Healbot!' and thanksKeys.shown, 'One line per key press')
pressKey()
assert(emotes[5] == 'EMOTE: thx for the buff, Druid!' and not thanksKeys.shown, 'The key frame hides when the queue is empty')
now = now + 301
buffed('party1', nil, nil, true)
now = now + 61
pressKey()
assert(#emotes == 5 and not thanksKeys.shown, 'Thanks without a key press within a minute are dropped')
-- The world can change between receiving a buff and pressing a key.
now = now + 301
buffed('party1', nil, nil, true)
assert(thanksKeys.shown)
inCombat = true
pressKey()
inCombat = false
assert(#emotes == 5 and not thanksKeys.shown, 'Combat at send time drops pending thanks')
now = now + 301
buffed('party1', nil, nil, true)
buffed('nameplate2', nil, nil, true)
inInstance = true
pressKey()
inInstance = false
assert(#emotes == 5 and not thanksKeys.shown, 'Entering an instance drops all pending thanks')
now = now + 301
C_ChatInfo.InChatMessagingLockdown = function() return true end
buffed('party1')
assert(#emotes == 5, 'No thanks during chat lockdown')
C_ChatInfo.InChatMessagingLockdown = nil
emotes[4], emotes[5] = nil, nil
now = now + 301
-- Clients without C_ChatInfo.SendChatMessage use the global one.
C_ChatInfo = nil
function SendChatMessage(text, chatType) emotes[#emotes + 1] = chatType .. ': ' .. text end
buffed('party1')
assert(emotes[4] == 'EMOTE: thx for the buff, Healbot!', 'The global SendChatMessage is the fallback')
SlashCmdList.SQOL('thank')
now = now + 301
buffed('party1')
assert(not sqol.DB.ThankBuffs and #emotes == 4, 'Turning buff thanks off stops them')
do
    local originalDebug, originalAuras = sqol.DB.DebugTrack, C_UnitAuras
    local aura = { name = 'Test buff', auraInstanceID = 12, expirationTime = now + 30,
        isHelpful = true, sourceUnit = 'party1' }
    C_UnitAuras = {
        GetAuraDataByIndex = function(unit, index, filter)
            if unit == 'player' and index == 1 and filter == 'HELPFUL' then return aura end
        end,
        GetAuraDataByAuraInstanceID = function(unit, id)
            if unit == 'player' and id == 12 then return aura end
        end,
    }
    local function update(expires)
        aura.expirationTime = expires
        fire('UNIT_AURA', 'player', { updatedAuraInstanceIDs = { 12 } })
    end
    local function logged(reason)
        return messages[#messages]:find(reason, 1, true)
    end
    sqol.DB.DebugTrack = true
    SlashCmdList.SQOL('thank')
    assert(not thanksKeys.shown, 'Enabling only records existing buffs')
    aura.applications = 2
    update(now + 30)
    assert(not thanksKeys.shown and logged('Not extended'), 'A stack change is not a refresh')
    update(now + 3600)
    assert(thanksKeys.shown and logged('Waiting for a key press'), 'A longer expiration queues a thanks')
    buffed('party1', nil, nil, true)
    assert(logged('Already queued'), 'Two buffs from one player share one queue entry')
    now = now + 45
    pressKey()
    assert(#emotes == 5 and not thanksKeys.shown)
    now = now + 299
    buffed('party1')
    assert(#emotes == 5 and logged('Already thanked'), 'Cooldown starts on send')
    now = now + 1
    buffed('party1', nil, nil, true)
    now = now + 61
    buffed('party1')
    assert(#emotes == 6 and not thanksKeys.shown, 'Expired entries do not block a fresh thanks')

    now = now + 301
    fire('UNIT_AURA', 'player', { removedAuraInstanceIDs = { 12 } })
    update(now + 4000)
    assert(not thanksKeys.shown and logged('No previous expiration'), 'Removed IDs lose their baseline')
    canaccessvalue = function(value) return value ~= 'protected' end
    update('protected')
    assert(not thanksKeys.shown and logged('No readable expiration'))
    canaccessvalue = nil
    update(now + 4500)
    assert(not thanksKeys.shown, 'An unreadable update invalidates the old expiration')
    aura.expirationTime = now + 15
    fire('UNIT_AURA', 'player', { isFullUpdate = true, addedAuras = { aura } })
    assert(not thanksKeys.shown, 'A full update only replaces the baseline')
    aura.sourceUnit = nil
    update(now + 20)
    assert(not thanksKeys.shown and logged('no caster unit'), 'Never reuse the previous caster')
    aura.sourceUnit = 'nameplate2'
    update(now + 30)
    pressKey()
    assert(emotes[7] == 'EMOTE: thx for the buff, Druid!', 'A short refresh thanks the current caster')
    now = now + 301
    aura.sourceUnit = 'player'
    aura.expirationTime = now + 10
    fire('UNIT_AURA', 'player', { addedAuras = { aura } })
    assert(not thanksKeys.shown)
    aura.sourceUnit = 'party1'
    update(now + 30)
    assert(thanksKeys.shown, 'A new aura records a baseline even when the first caster was you')
    C_ChatInfo = { SendChatMessage = function() error('test rejection') end }
    pressKey()
    assert(logged('Emote failed'))
    C_ChatInfo.SendChatMessage = function() return false end
    buffed('party1')
    assert(logged('Emote failed'))
    C_ChatInfo.InChatMessagingLockdown = function() return true end
    buffed('party1')
    assert(logged('Chat is locked down'))
    C_ChatInfo = nil
    buffed('party1')
    assert(#emotes == 8, 'Failed and blocked attempts leave the player eligible')

    now = now + 301
    inCombat = true
    update(now + 30)
    inCombat = false
    assert(not thanksKeys.shown and logged('in combat'))
    fire('PLAYER_REGEN_ENABLED')
    update(now + 30)
    assert(not thanksKeys.shown and logged('Not extended'), 'Leaving combat records a fresh baseline')
    update(now + 60)
    assert(thanksKeys.shown)
    SlashCmdList.SQOL('thank')
    pressKey()
    assert(#emotes == 8 and not thanksKeys.shown, 'Disabling clears pending refreshes')
    sqol.DB.DebugTrack, C_UnitAuras = originalDebug, originalAuras
end
SendChatMessage = nil
sqol.IsForever = false
GetTime = realTime
IsInInstance, UnitIsPlayer, UnitIsUnit, UnitName, InCombatLockdown = nil, nil, nil, nil, nil
-- Equip upgrades: armor and weapons that land in your bags and beat what you
-- wear are offered in a Yes/No window (Retail and WoW Forever).
local clock, upgradeCombat, equipCalls = 1000, false, {}
local gear, bagSlots, worn, canUse, dualWield = {}, {}, {}, {}, false
local function gearItem(id, fields)
    fields.id, fields.link = id, '|cffffffff|Hitem:' .. id .. '::|h[' .. fields.name .. ']|h|r'
    gear[id], gear[fields.link] = fields, fields
    return fields
end
local guidCount = 0
local function newGUID() guidCount = guidCount + 1 return 'Item-' .. guidCount end
local kilt = gearItem(153, { name = 'Primitive Kilt', loc = 'INVTYPE_LEGS', class = 4, sub = 2, ilvl = 1, armor = 14 })
local pants = gearItem(1366, { name = 'Ragged Leather Pants', loc = 'INVTYPE_LEGS', class = 4, sub = 2, ilvl = 5, armor = 17 })
local clothPants = gearItem(1000, { name = 'Silk Pants', loc = 'INVTYPE_LEGS', class = 4, sub = 1, ilvl = 9, armor = 8 })
local highPants = gearItem(1001, { name = 'Lofty Leggings', loc = 'INVTYPE_LEGS', class = 4, sub = 2, ilvl = 30, minLevel = 20, armor = 60 })
local mailPants = gearItem(1002, { name = 'Chain Leggings', loc = 'INVTYPE_LEGS', class = 4, sub = 3, ilvl = 8, armor = 40 })
local toughPants = gearItem(1003, { name = 'Tough Pants', loc = 'INVTYPE_LEGS', class = 4, sub = 2, ilvl = 5, armor = 20 })
local boePants = gearItem(1004, { name = 'Fancy Pants', loc = 'INVTYPE_LEGS', class = 4, sub = 2, ilvl = 12, armor = 25, bind = 2 })
local greatsword = gearItem(2000, { name = 'Greatsword', loc = 'INVTYPE_2HWEAPON', class = 2, sub = 8, ilvl = 5, dps = 5 })
local bigSword = gearItem(2001, { name = 'Big Sword', loc = 'INVTYPE_2HWEAPON', class = 2, sub = 8, ilvl = 9, dps = 8 })
local dagger = gearItem(2002, { name = 'Dagger', loc = 'INVTYPE_WEAPON', class = 2, sub = 15, ilvl = 12, dps = 6 })
local shirt = gearItem(2003, { name = 'Shirt', loc = 'INVTYPE_BODY', class = 4, sub = 0, ilvl = 50 })
local trinket = gearItem(2004, { name = 'Trinket', loc = 'INVTYPE_TRINKET', class = 4, sub = 0, ilvl = 50 })
local itemAPI = C_Item
C_Item = {
    GetItemInfoInstant = function(item)
        local data = gear[item]
        if not data then return itemAPI.GetItemInfoInstant(item) end
        return data.id, nil, nil, data.loc, 1, data.class, data.sub
    end,
    GetItemInfo = function(link)
        local data = gear[link]
        if not data then return nil end
        return data.name, link, 1, data.ilvl, data.minLevel or 1, nil, nil, 1, data.loc, 1, 1, data.class, data.sub, data.bind or 1
    end,
    GetDetailedItemLevelInfo = function(link) return gear[link].ilvl end,
    GetItemStats = function(link)
        return { RESISTANCE0_NAME = gear[link].armor, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = gear[link].dps }
    end,
    DoesItemExist = function(location)
        if location.equip then return worn[location.equip] ~= nil end
        return bagSlots[location.slot] ~= nil
    end,
    GetItemGUID = function(location)
        local entry = location.equip and worn[location.equip] or bagSlots[location.slot]
        return entry.guid
    end,
    EquipItemByName = function(link, slot) equipCalls[#equipCalls + 1] = { link = link, slot = slot } end,
}
ItemLocation = {
    CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = bag == 0 and slot or 99 } end,
    CreateFromEquipmentSlot = function(_, slot) return { equip = slot } end,
}
C_Container = {
    GetContainerNumSlots = function(bag) return bag == 0 and 8 or 0 end,
    GetContainerItemID = function(bag, slot) return bag == 0 and bagSlots[slot] and bagSlots[slot].item.id or nil end,
    GetContainerItemInfo = function(bag, slot)
        local entry = bag == 0 and bagSlots[slot]
        if not entry then return nil end
        return { hyperlink = entry.item.link, itemID = entry.item.id, isBound = entry.bound == true, iconFileID = 133 }
    end,
}
C_PlayerInfo = { CanUseItem = function(id) return canUse[id] ~= false end }
function GetInventoryItemLink(_, slot) return worn[slot] and worn[slot].item.link end
function UnitLevel() return 10 end
function CanDualWield() return dualWield end
function InCombatLockdown() return upgradeCombat end
GetTime = function() return clock end
local function wear(slot, item) worn[slot] = item and { item = item, guid = newGUID() } or nil end
local function loot(slot, item, bound)
    bagSlots[slot] = { item = item, guid = newGUID(), bound = bound }
    fire('BAG_UPDATE_DELAYED')
end
local function flush()
    local run = pending
    pending = {}
    for _, fn in ipairs(run) do fn() end
end
local function offered() return sqol.UpgradePrompt_Current() end
wear(7, kilt)
bagSlots[1] = { item = toughPants, guid = newGUID() } -- already in the bags before login
assert(not sqol.DB.OfferUpgrades, 'Upgrade offers are off by default')
sqol.IsClassic = true
SlashCmdList.SQOL('upgrade')
assert(not sqol.DB.OfferUpgrades, 'Upgrade offers are not offered in Classic')
sqol.IsClassic = false
SlashCmdList.SQOL('upgrade')
assert(sqol.DB.OfferUpgrades)
fire('BAG_UPDATE_DELAYED')
assert(not offered(), 'Items already in the bags are not offered')
clock = clock + 10
loot(2, pants)
local window = SQOL_UpgradePrompt
assert(offered() and offered().link == pants.link and offered().slot == 7, 'A higher item level is an upgrade')
assert(window:IsShown() and window.item.text == pants.link and window.reason.text == 'Item level 5 (you wear 1)')
assert(window.bind.text == '', 'Soulbound items have no bind warning')
window.yes.scripts.OnClick(window.yes)
assert(equipCalls[1].link == pants.link and equipCalls[1].slot == 7, 'Yes equips the item in its slot')
assert(not offered() and not window:IsShown())
local keptGUID = bagSlots[2].guid
wear(7, pants)
worn[7].guid = keptGUID
bagSlots[2] = { item = kilt, guid = 'Item-1' } -- the kilt came off with the GUID it had when worn
fire('PLAYER_EQUIPMENT_CHANGED', 7)
flush()
fire('BAG_UPDATE_DELAYED')
assert(not offered(), 'Gear you took off is not offered back')
loot(3, kilt)
assert(not offered(), 'A lower item level is not an upgrade')
loot(3, clothPants)
assert(not offered(), 'Armor never goes down an armor type')
loot(3, highPants)
assert(not offered(), 'Items above your level are not offered')
canUse[mailPants.id] = false
loot(3, mailPants)
assert(not offered(), 'Armor your class cannot wear is not offered')
loot(3, shirt); loot(4, trinket)
assert(not offered(), 'Shirts and trinkets are left out')
loot(3, toughPants)
assert(offered() and window.reason.text == 'Armor 20 (you wear 17)', 'At the same item level, more armor wins')
window.no.scripts.OnClick(window.no)
assert(not offered() and not window:IsShown() and #equipCalls == 1, 'No closes the window without equipping')
fire('BAG_UPDATE_DELAYED')
flush()
assert(not offered(), 'A declined item is not offered again')
-- The player can change equipment while the prompt is open.
loot(3, toughPants)
assert(offered() and offered().slot == 7)
wear(7, boePants)
fire('PLAYER_EQUIPMENT_CHANGED', 7)
window.yes.scripts.OnClick(window.yes)
assert(#equipCalls == 1 and not offered(), 'Yes cannot replace better gear with a stale offer')
wear(7, pants)
flush()
-- Combat: wait until it ends, and step aside when it starts.
upgradeCombat = true
loot(4, boePants)
assert(not offered(), 'Nothing is offered in combat')
upgradeCombat = false
fire('PLAYER_REGEN_ENABLED')
assert(offered() and offered().link == boePants.link, 'Offered when combat ends')
assert(window.bind.text:find('soulbound', 1, true), 'Bind-on-equip items say so')
upgradeCombat = true
fire('PLAYER_REGEN_DISABLED')
assert(not offered() and not window:IsShown(), 'The window hides when combat starts')
upgradeCombat = false
fire('PLAYER_REGEN_ENABLED')
assert(offered() and offered().link == boePants.link, 'And comes back afterwards')
bagSlots[4] = nil
window.yes.scripts.OnClick(window.yes)
assert(#equipCalls == 1, 'An item that left the bags is not equipped')
flush()
-- Weapons only replace weapons of the same kind.
wear(16, greatsword)
loot(5, dagger)
assert(not offered(), 'A one-hander does not replace a two-hander')
loot(5, bigSword)
assert(offered() and offered().slot == 16, 'A better two-hander replaces a two-hander')
window.no.scripts.OnClick(window.no)
flush()
wear(16, dagger)
dualWield = true
loot(6, gearItem(2005, { name = 'Knife', loc = 'INVTYPE_WEAPON', class = 2, sub = 15, ilvl = 3, dps = 2 }))
assert(offered() and offered().slot == 17 and window.reason.text == 'Fills an empty slot', 'Dual wielders fill the off hand')
window.no.scripts.OnClick(window.no)
flush()
-- Pawn decides when it is loaded, and items it has no stats for yet are looked at again.
local pawnUpgrades = {}
function PawnIsReady() return true end
function PawnGetItemData(link) return { Link = not gear[link].pawnLoading and link or nil } end
function PawnIsItemAnUpgrade(item) return pawnUpgrades[item.Link] end
local shinyPants = gearItem(1005, { name = 'Shiny Pants', loc = 'INVTYPE_LEGS', class = 4, sub = 2, ilvl = 2, armor = 3 })
pawnUpgrades[shinyPants.link] = { { LocalizedScaleName = 'Restoration', PercentUpgrade = 0.12 },
    { LocalizedScaleName = 'Elemental', PercentUpgrade = 0.21, ExistingItemLink = pants.link } }
shinyPants.pawnLoading = true
loot(7, shinyPants)
assert(not offered() and #pending == 1, 'Items Pawn has no stats for yet are looked at again')
shinyPants.pawnLoading = nil
flush()
assert(offered() and offered().slot == 7 and window.reason.text == '+21% upgrade for Elemental', 'Pawn decides')
pawnUpgrades[shinyPants.link] = nil
window.yes.scripts.OnClick(window.yes)
assert(#equipCalls == 1 and not offered(), 'Yes checks the current Pawn verdict')
flush()
loot(8, gearItem(1006, { name = 'Plain Pants', loc = 'INVTYPE_LEGS', class = 4, sub = 2, ilvl = 40, armor = 90 }))
assert(not offered(), 'Not an upgrade when Pawn says no')
PawnIsReady, PawnGetItemData, PawnIsItemAnUpgrade = nil, nil, nil
-- Nothing out of the bank counts as new.
bagSlots[8] = nil
fire('BANKFRAME_OPENED')
loot(8, gearItem(1007, { name = 'Banked Pants', loc = 'INVTYPE_LEGS', class = 4, sub = 2, ilvl = 50, armor = 99 }))
fire('BANKFRAME_CLOSED')
fire('BAG_UPDATE_DELAYED')
assert(not offered(), 'Items from the bank are not offered')
SlashCmdList.SQOL('ug')
bagSlots[8] = nil
loot(8, gearItem(1008, { name = 'Late Pants', loc = 'INVTYPE_LEGS', class = 4, sub = 2, ilvl = 60, armor = 99 }))
assert(not sqol.DB.OfferUpgrades and not offered(), 'Turning upgrade offers off stops them')
C_Item, ItemLocation, C_Container, C_PlayerInfo = itemAPI, nil, nil, nil
GetInventoryItemLink, UnitLevel, CanDualWield, InCombatLockdown = nil, nil, nil, nil
GetTime = realTime
pending = {}

for _, message in ipairs(messages) do io.write(message, '\n') end
io.write('PASS: TOC loading, login, commands, independent options, events, deferred callbacks, Wowhead links, reset\n')

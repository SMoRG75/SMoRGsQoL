-- Layout regression test with estimated glyph sizes, not an in-game rendering.
local function noop() end
local function yes() return true end
local methods = {}
local function widget(parent)
    local obj = { parent = parent, scripts = {}, shown = true }
    return setmetatable(obj, { __index = methods })
end
for _, name in ipairs({ "SetColorTexture", "SetTextColor", "SetVertexColor", "SetJustifyH", "SetTexture",
    "SetTexCoord", "SetWordWrap", "SetNonSpaceWrap", "SetFrameLevel", "EnableMouse", "SetAlpha",
    "SetFrameStrata", "SetToplevel", "SetClampedToScreen", "SetMovable", "RegisterForDrag",
    "StartMoving", "RegisterEvent", "SetAllPoints", "ClearAllPoints", "SetScrollChild", "SetThumbTexture",
    "SetOrientation", "EnableMouseWheel", "SetMinMaxValues", "SetVerticalScroll", "RegisterForClicks",
    "SetStatusBarColor", "SetStatusBarTexture" }) do
    methods[name] = noop
end
methods.CreateTexture = widget
methods.CreateFontString = widget
function methods:GetFrameLevel() return 2 end
function methods:SetScript(event, fn) self.scripts[event] = fn end
methods.HookScript = methods.SetScript
function methods:SetPoint(anchor, _, _, x, y) self.anchor, self.x, self.y = anchor, x, y end
function methods:SetWidth(width) self.width = width end
function methods:SetHeight(height) self.height = height end
function methods:SetSize(w, h) self.width, self.height = w, h end
function methods:SetScale(scale) self.scale = scale end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetValue(value)
    self.value = value
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value) end
end
function methods:GetValue() return self.value end
function methods:SetChecked(value) self.checked = value end
function methods:SetShown(shown) self.shown = shown end
function methods:IsShown() return self.shown end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:SetText(text) self.text = text end
function methods:GetStringWidth()
    local text = tostring(self.text):gsub("|T.-|t", "  "):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    local _, characters = text:gsub("[^\128-\191]", "")
    return characters * 10
end
function methods:GetStringHeight()
    return 17 * math.max(1, math.ceil(self:GetStringWidth() / (self.width or 10000)))
end

local frames
function CreateFrame(kind, name, parent)
    local frame = widget(parent)
    if name then _G[name] = frame end
    frames[#frames + 1] = frame
    if kind == "DropdownButton" then
        function frame:SetupMenu(build) self.build = build end
        function frame:GenerateMenu()
            self.radios = {}
            self.build(self, self)
        end
        function frame:CreateRadio(text, selected, pick)
            self.radios[#self.radios + 1] = { text = text, selected = selected, pick = pick }
        end
    end
    return frame
end

function time() return 100 end
UIParent = widget()
GameTooltip = widget()
function GameTooltip:SetOwner(owner) self.owner = owner end
function GameTooltip:SetText(text, r, g, b, alpha, wrap)
    assert(type(alpha) == "number", "GameTooltip:SetText expects numeric alpha before wrap")
    assert(alpha == 1 and wrap == true)
    self.title, self.description = text, nil
end
function GameTooltip:AddLine(text, r, g, b, wrap)
    assert(wrap == true)
    self.description = text
end
local function checkTooltip(owner, option)
    owner.scripts.OnEnter(owner)
    assert(GameTooltip:IsShown() and GameTooltip.owner == owner)
    assert(GameTooltip.title == option.label and GameTooltip.description == option.tooltip)
    owner.scripts.OnLeave(owner)
    assert(not GameTooltip:IsShown())
end
AcceptQuest, CompleteQuest, GetQuestReward = noop, noop, noop
WorldMapFrame, StatusTrackingBarManager, StatusTrackingBarInfo, TooltipDataProcessor = {}, {}, {}, {}
C_QuestLog = { AddQuestWatch = noop, GetQuestWatchType = noop, IsQuestTask = noop, IsWorldQuest = noop }

local wrapped, stacked = false, false
local function checkPopup(locale, project)
    frames = {}
    WOW_PROJECT_ID = project
    function GetLocale() return locale end
    function GetBuildInfo() return nil, nil, nil, project == 18 and 16001 or 120107 end
    local sqol = { CanRaiseDamageNumbers = yes, IsAchievementFilterSupported = yes }
    local function loadModule(file) assert(loadfile(file .. ".lua"))("SMoRGsQoL", sqol) end
    loadModule("Locales/Locales")
    if locale ~= "enUS" then loadModule("Locales/" .. (locale == "esMX" and "esES" or locale)) end
    loadModule("Core")
    loadModule("WindowStyle")
    loadModule("SessionRecap")
    loadModule("RestedXP")
    if not sqol.IsClassic then
        local events = frames[#frames]
        SQOL_AltsDB = { version = 2, chars = {} }
        for i = 1, 15 do
            SQOL_AltsDB.chars[i] = { name = "Very Long Character Name " .. i, level = 22,
                time = 0, maxXP = 8000, rested = i * 100, resting = true, money = i * 100000 }
        end
        events.scripts.OnEvent(events, "PLAYER_LOGIN")
    end
    loadModule("DarkUI")
    function sqol.IsSquareMinimapSupported() return not sqol.IsClassic end
    loadModule("Options")
    loadModule("OptionsPopup")
    sqol.DB = { PopupCategory = "dark", DarkBuffs = true, QuestAutomationKey = "CONTROL" }
    function sqol.SetOption(key, value) sqol.DB[key] = value end
    UIParent:SetSize(1280, 768)
    sqol.Recap_EnteringWorld(true, false)
    -- Direct /sqol recap before the settings window has ever been built.
    sqol.Recap_Command("last")
    SQOL_AdventureRecap.backButton.scripts.OnClick()
    assert(not SQOL_AdventureRecap.shown and SQOL_OptionsPopup.shown)
    local popup = SQOL_OptionsPopup
    assert(popup.current.section.id == (sqol.IsClassic and "quests" or "dark"))
    assert((popup.moveButton == nil) == sqol.IsClassic)
    local controls, pages, menu, count, actions = {}, {}, nil, 0, 0
    for _, frame in ipairs(frames) do
        if frame.section then
            local id = frame.section.id
            assert(not pages[id] and #frame.options > 0)
            pages[id] = frame
        elseif frame.option then
            local key = frame.option.key
            checkTooltip(frame, frame.option)
            assert(not controls[key] and frame.x >= 0 and frame.x + frame.width <= frame.parent.width)
            assert(-frame.y + frame.height <= frame.parent.height)
            controls[key], count = frame, count + 1
            if frame.option.kind ~= "dropdown" and frame.height > 33 then wrapped = true end
        elseif frame.radios then
            checkTooltip(frame, frame.parent.option)
            if frame.parent.option.key == "QuestAutomationKey" then
                menu = frame
                if frame.anchor == "BOTTOMLEFT" then stacked = true end
            end
        elseif frame.parent == popup and frame.image then
            assert(frame.height >= frame.label:GetStringHeight() and frame.height < popup.footer)
            actions = actions + 1
        end
    end
    assert(actions == (sqol.IsClassic and 1 or 3))
    assert(menu and #menu.radios == 4 and menu.radios[3].selected())
    menu.radios[4].pick()
    assert(sqol.DB.QuestAutomationKey == "CMD")
    if sqol.IsClassic then
        assert(not pages.dark and not controls.DarkBuffs and not sqol.DarkUI)
    else
        assert(controls.DarkBuffs.checked and #pages.dark.options == 15)
        assert(count == (sqol.IsForever and 55 or 53))
    end
    for key, a in pairs(controls) do
        for other, b in pairs(controls) do
            if a.parent == b.parent and key < other then
                assert(a.x + a.width <= b.x or b.x + b.width <= a.x
                    or -a.y + a.height <= -b.y or -b.y + b.height <= -a.y, locale .. " " .. key .. " / " .. other)
            end
        end
    end
    for _, factor in ipairs({ .75, 1, 1.4, 2 }) do
        UIParent:SetSize(1280 / factor, 768 / factor)
        popup.scripts.OnEvent(popup, "UI_SCALE_CHANGED")
        assert(popup.width * popup.scale <= UIParent.width and popup.height * popup.scale <= UIParent.height)
        for id, page in pairs(pages) do
            page.button.scripts.OnClick()
            assert(popup.current == page and sqol.DB.PopupCategory == id and page.shown)
            assert(page.height <= popup.viewHeight + popup.range)
            assert(popup.bar.shown == (page.height > popup.viewHeight))
            assert(-page.button.y + page.button.height < popup.height - popup.footer)
        end
        pages.quests.button.scripts.OnClick()
        local offset = math.min(52, popup.range)
        popup.bar:SetValue(offset)
        local function checkReturn(frame)
            assert(frame.shown and not popup.shown)
            assert(frame.width * frame.scale <= UIParent.width and frame.height * frame.scale <= UIParent.height)
            frame.backButton.scripts.OnClick()
            assert(not frame.shown and popup.shown and popup.current == pages.quests)
            assert(popup.bar:GetValue() == offset, "Back must restore scroll position")
        end
        popup.recapButton.scripts.OnClick()
        local recap = SQOL_AdventureRecap
        assert(recap.actions[1].indicator.shown)
        recap.actions[3].scripts.OnClick()
        assert(recap.values[1].text == "18" and recap.actions[3].indicator.shown)
        checkReturn(recap)
        if sqol.IsClassic then
            assert(not popup.charactersButton)
        else
            popup.charactersButton.scripts.OnClick()
            local summary = SQOL_RestedXP
            assert(summary.more.shown and #summary.rows == 12)
            assert(summary.rows[1].height > 30, "Long names must wrap")
            for i = 2, #summary.rows do
                assert(-summary.rows[i].y >= -summary.rows[i - 1].y + summary.rows[i - 1].height)
            end
            assert(-summary.rows[12].y + summary.rows[12].height <= summary.height - summary.footer)
            summary.scripts.OnMouseWheel(summary, -1)
            assert(summary.rows[1].item.key == 14)
            checkReturn(SQOL_RestedXP)
        end
    end
end

for _, locale in ipairs({ "enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }) do
    for _, project in ipairs({ 1, 18, 2, 5, 19 }) do checkPopup(locale, project) end
end
assert(wrapped and stacked, "Exercise both wrapped rows and stacked dropdowns")
print("PASS: settings and summary windows, back navigation, 11 locales, 5 client profiles and 4 UI scales")

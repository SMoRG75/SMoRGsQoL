------------------------------------------------------------
-- Adventure Recap: event-driven, per-character session totals.
-- Only QUEST_TURNED_IN counts a quest; ready objectives never do.
------------------------------------------------------------
local _, SQOL = ...
local L = SQOL.L
local initialized, clockStarted, recapDB, window, view
local recentLines, lineOrder = {}, {}
local refreshWindow

local function usableNumber(value)
    return SQOL.CanUseValue(value) and type(value) == "number"
        and value == value and value >= 0 and value < math.huge
end

local function now()
    return GetTime()
end

local function newSession()
    return { quests = 0, worldQuests = 0, reputation = 0, elapsed = 0,
        factions = {}, seenQuests = {} }
end

local function validSession(session)
    return type(session) == "table" and usableNumber(session.quests)
        and usableNumber(session.worldQuests) and session.worldQuests <= session.quests
        and usableNumber(session.reputation) and usableNumber(session.elapsed)
        and type(session.factions) == "table" and type(session.seenQuests) == "table"
end

local function checkpoint()
    if clockStarted then
        local timestamp = now()
        recapDB.current.elapsed = recapDB.current.elapsed + math.max(0, timestamp - clockStarted)
        clockStarted = timestamp
    end
end

local function tracking()
    return initialized and SQOL.DB and SQOL.DB.AdventureRecap and recapDB.current
end

local function changed()
    checkpoint()
    if refreshWindow then refreshWindow() end
end

function SQOL.Recap_EnteringWorld(_, isReloadingUI)
    -- Zone changes also fire this event. Only the first event after loading
    -- decides whether to resume the saved session or archive it.
    if initialized then return end
    initialized = true
    if type(SQOL_RecapDB) ~= "table" or SQOL_RecapDB.version ~= 1 then
        SQOL_RecapDB = { version = 1 }
    end
    recapDB = SQOL_RecapDB
    if not validSession(recapDB.current) then recapDB.current = nil end
    if not validSession(recapDB.last) then recapDB.last = nil end
    if isReloadingUI ~= true and recapDB.current then
        recapDB.last = recapDB.current
        -- The previous session needs totals, not its duplicate-event markers.
        recapDB.last.seenQuests = {}
        recapDB.current = nil
    end
    SQOL.Recap_OnOptionChanged()
end

function SQOL.Recap_OnOptionChanged()
    if not initialized then return end
    checkpoint()
    clockStarted = nil
    if SQOL.DB and SQOL.DB.AdventureRecap then
        recapDB.current = recapDB.current or newSession()
        clockStarted = now()
    end
    if refreshWindow then refreshWindow() end
end

function SQOL.Recap_Save()
    if initialized then checkpoint() end
end

function SQOL.Recap_QuestAccepted(questID)
    if not tracking() or not usableNumber(questID) or questID <= 0 then return end
    -- A newly accepted repeatable quest may be completed again this session.
    recapDB.current.seenQuests[questID] = nil
end

local function isWorldQuest(questID)
    local query = C_QuestLog and C_QuestLog.IsWorldQuest
    if type(query) ~= "function" then query = rawget(_G, "QuestUtils_IsQuestWorldQuest") end
    if type(query) ~= "function" then return nil end
    local ok, result = pcall(query, questID)
    if ok and SQOL.CanUseValue(result) and type(result) == "boolean" then return result end
end

function SQOL.Recap_QuestTurnedIn(questID)
    if not tracking() or not usableNumber(questID) or questID <= 0 then return end
    local session = recapDB.current
    if session.seenQuests[questID] then return end
    session.seenQuests[questID] = true
    session.quests = session.quests + 1
    local world = isWorldQuest(questID)
    if world == true then
        session.worldQuests = session.worldQuests + 1
    elseif world == nil then
        session.worldQuestsIncomplete = true
    end
    changed()
end

function SQOL.Recap_ReputationMessage(message, lineID)
    if not tracking() then return end
    -- A chat line ID distinguishes duplicate deliveries from two legitimate
    -- identical gains. Keep only a small in-memory window of IDs.
    if usableNumber(lineID) and lineID > 0 then
        if recentLines[lineID] then return end
        recentLines[lineID] = true
        lineOrder[#lineOrder + 1] = lineID
        if #lineOrder > 128 then recentLines[table.remove(lineOrder, 1)] = nil end
    end
    local session = recapDB.current
    if not SQOL.CanUseValue(message) or type(message) ~= "string" then
        session.reputationIncomplete = true
        changed()
        return
    end
    local ok, name, amount, increased = pcall(SQOL.Rep_ParseMessage, message)
    if not ok or not SQOL.CanUseValue(name) or not SQOL.CanUseValue(amount)
        or not SQOL.CanUseValue(increased) then
        session.reputationIncomplete = true
    elseif increased == false then
        return -- This counter records gains, not net reputation.
    elseif increased ~= true or type(name) ~= "string" or name == ""
        or not usableNumber(amount) then
        session.reputationIncomplete = true
    elseif amount > 0 then
        session.reputation = session.reputation + amount
        local previous = session.factions[name]
        session.factions[name] = (usableNumber(previous) and previous or 0) + amount
    end
    changed()
end

-- Returns a detached summary so previews and callers cannot mutate saved data.
function SQOL.Recap_GetSummary(previous)
    if not initialized then return nil end
    local session = previous and recapDB.last or (not previous and recapDB.current)
    if not session then return nil end
    local elapsed = session.elapsed
    if not previous and clockStarted then elapsed = elapsed + math.max(0, now() - clockStarted) end
    local topName, topAmount
    if not session.reputationIncomplete then
        for name, amount in pairs(session.factions) do
            if type(name) == "string" and usableNumber(amount) and amount > 0
                and (not topAmount or amount > topAmount or (amount == topAmount and name < topName)) then
                topName, topAmount = name, amount
            end
        end
    end
    return { quests = session.quests, worldQuests = session.worldQuests,
        reputation = session.reputation, elapsed = elapsed,
        reputationIncomplete = session.reputationIncomplete,
        worldQuestsIncomplete = session.worldQuestsIncomplete,
        topFaction = topName, topAmount = topAmount }
end

local function duration(seconds)
    local minutes = math.floor(seconds / 60)
    return string.format(L["%dh %dm"], math.floor(minutes / 60), minutes % 60)
end

local function number(value)
    if type(BreakUpLargeNumbers) == "function" then return BreakUpLargeNumbers(value) end
    return string.format("%.0f", value)
end

local Window = SQOL.Window
local WIDTH, PAD = 552, 20
local INNER = WIDTH - 2 * PAD

local function createWindow()
    local frame = Window.Create("SQOL_AdventureRecap", WIDTH, L["Adventure Recap"], function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint(1)
        if SQOL.CanUseValue(x) and SQOL.CanUseValue(y) then
            recapDB.position = { point, relativePoint, x, y }
        end
    end)

    local actions = {}
    local function sessionButton(mode, label, command)
        local button = CreateFrame("Button", nil, frame)
        button.label = Window.Label(button, label, nil, "GameFontNormal", Window.gold)
        button.mode = mode
        button:SetScript("OnClick", function() SQOL.Recap_Command(command) end)
        button.indicator = Window.Fill(button, "ARTWORK", 1, .76, .35)
        button.indicator:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 5, 1)
        button.indicator:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -5, 1)
        button.indicator:SetHeight(2)
        actions[#actions + 1] = button
    end
    sessionButton("current", L["Current session"], "")
    sessionButton("last", L["Previous session"], "last")
    sessionButton("test", L["Preview"], "test")
    frame.actions = actions
    Window.Actions(frame, actions)
    Window.Background(frame)

    local title = Window.Label(frame, L["Your Adventure"], 212, "GameFontNormal", Window.gold)
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -Window.header - 16)
    frame.subtitle = Window.Label(frame, "", INNER - 224, "GameFontHighlightSmall", Window.silver)
    frame.subtitle:SetJustifyH("RIGHT")
    frame.subtitle:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -PAD, -Window.header - 16)
    local top = Window.header + 30 + Window.Height(title)
    for _, mode in ipairs({ L["Current session"], L["Previous session"], L["Preview — sample data"] }) do
        frame.subtitle:SetText(mode)
        top = math.max(top, Window.header + 30 + Window.Height(frame.subtitle))
    end

    local labels = { L["Quests completed"], L["World quests (included)"],
        L["Reputation gained"], L["Session time"] }
    local captions, captionHeight = {}, 0
    local cellWidth = (INNER - 12) / 2
    for i, label in ipairs(labels) do
        captions[i] = Window.Label(frame, label, cellWidth - 28, "GameFontHighlightSmall", Window.silver)
        captionHeight = math.max(captionHeight, Window.Height(captions[i]))
    end
    frame.values = {}
    local cellHeight = captionHeight + 54
    for i, caption in ipairs(captions) do
        local x = PAD + ((i - 1) % 2) * (cellWidth + 12)
        local y = top + math.floor((i - 1) / 2) * (cellHeight + 12)
        local background = Window.Fill(frame, "BORDER", .15, .175, .215)
        background:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y)
        background:SetSize(cellWidth, cellHeight)
        caption:SetPoint("TOPLEFT", background, "TOPLEFT", 14, -12)
        local value = Window.Label(frame, "", cellWidth - 28, "GameFontNormalLarge", Window.gold)
        value:SetPoint("TOPLEFT", background, "TOPLEFT", 14, -captionHeight - 18)
        frame.values[i] = value
    end
    frame.textTop = top + 2 * cellHeight + 30
    frame.highlights = Window.Label(frame, "", INNER)
    frame.highlights:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -frame.textTop)
    frame.notice = Window.Label(frame, "", INNER, "GameFontHighlightSmall", Window.silver)
    frame.notice:SetPoint("TOPLEFT", frame.highlights, "BOTTOMLEFT", 0, -10)
    -- Update the clock once per second only while the live recap is visible.
    frame:SetScript("OnUpdate", function(self, elapsed)
        self.refreshElapsed = (self.refreshElapsed or 0) + elapsed
        if self.refreshElapsed >= 1 then
            self.refreshElapsed = 0
            if view == "current" then refreshWindow() end
        end
    end)
    return frame
end

local function setSummaryText(highlights, notice)
    window.highlights:SetText(highlights)
    window.notice:SetText(notice)
    local lines = Window.Height(window.highlights)
    if notice ~= "" then lines = lines + 10 + Window.Height(window.notice) end
    local height = window.textTop + math.max(42, lines) + 18 + window.footer
    if window:GetHeight() ~= height then
        window:SetHeight(height)
        Window.Fit(window)
    end
end

refreshWindow = function()
    if not window or not window:IsShown() then return end
    local summary
    local mode = L["Current session"]
    if view == "test" then
        summary = { quests = 18, worldQuests = 4, reputation = 2450, elapsed = 8100,
            topFaction = "The Nightfallen", topAmount = 1800 }
        mode = L["Preview — sample data"]
    else
        summary = SQOL.Recap_GetSummary(view == "last")
        if view == "last" then mode = L["Previous session"] end
    end
    window.subtitle:SetText(mode)
    if not summary then
        for _, value in ipairs(window.values) do value:SetText("—") end
        setSummaryText(view == "last" and L["No previous session recorded."]
            or L["Enable Adventure Recap to start recording this character's session."], "")
        return
    end
    window.values[1]:SetText(number(summary.quests))
    window.values[2]:SetText(number(summary.worldQuests) .. (summary.worldQuestsIncomplete and "+" or ""))
    window.values[3]:SetText("+" .. number(summary.reputation) .. (summary.reputationIncomplete and "*" or ""))
    window.values[4]:SetText(duration(summary.elapsed))
    local highlights = { string.format(L["%d quests completed this session."], summary.quests) }
    if summary.topFaction then
        highlights[#highlights + 1] = string.format(L["Most active faction: %s (+%d)"], summary.topFaction, summary.topAmount)
    end
    local notices = {}
    if view == "current" and not tracking() then notices[#notices + 1] = L["Recording paused."] end
    if summary.reputationIncomplete then
        notices[#notices + 1] = L["* Recorded reputation only; some gains could not be read."]
    end
    if summary.worldQuestsIncomplete then
        notices[#notices + 1] = L["World quest count is a minimum; some quest types could not be identified."]
    end
    setSummaryText(table.concat(highlights, "\n"), table.concat(notices, "\n"))
end

local function showWindow(mode)
    if not initialized then return end
    view = mode
    if not window then window = createWindow() end
    for _, button in ipairs(window.actions) do
        button.indicator:SetShown(button.mode == mode)
    end
    if not window:IsShown() then
        Window.Fit(window)
        window:ClearAllPoints()
        local pos = recapDB.position
        local points = { CENTER = true, TOP = true, BOTTOM = true, LEFT = true, RIGHT = true,
            TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true }
        if type(pos) == "table" and points[pos[1]] and points[pos[2]]
            and type(pos[3]) == "number" and type(pos[4]) == "number" then
            window:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
        else
            window:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
        end
        window:Show()
    end
    refreshWindow()
end

function SQOL.Recap_Command(command)
    if command == "" or command == "last" or command == "test" then
        showWindow(command == "" and "current" or command)
    elseif command == "reset" then
        if not initialized then return end
        recapDB.current = SQOL.DB.AdventureRecap and newSession() or nil
        clockStarted = recapDB.current and now() or nil
        print("|cff33ff99SQoL:|r " .. L["Current Adventure Recap reset."])
        if refreshWindow then refreshWindow() end
    else
        print("|cff33ff99SQoL:|r /sqol recap [last | reset | test]")
    end
end

-- Style Blizzard's tracker and meter in place. Never rebuild a quest list or
-- read combat amounts: Blizzard owns their rows, data, clicks and scrolling.
local _, SQOL = ...
local UI = SQOL.DarkUI
if not UI then return end
local unpack = unpack or table.unpack

local questArt, lines, titles = {}, {}, {}
local trackerOn, trackerPanel, hookedTracker, count

local function Header(header)
    if not header then return end
    UI.Fade(questArt, header.Background)
    UI.Fade(questArt, header.Line)
    UI.Fade(questArt, header.LineSheen)
    UI.Fade(questArt, header.LineGlow)
    UI.Font(questArt, header.Text, 15, 1, .68, .42)
    if not lines[header] then
        local rule = header:CreateTexture(nil, "BACKGROUND")
        rule:SetPoint("BOTTOMLEFT", 1, 0)
        rule:SetPoint("BOTTOMRIGHT", -1, 0)
        rule:SetHeight(1)
        rule:SetColorTexture(.91, .61, .38, .32)
        lines[header] = rule
    end
    lines[header]:Show()
end

local function QuestCount(header)
    if not header or not C_QuestLog or not C_QuestLog.GetNumQuestLogEntries
        or not C_QuestLog.GetMaxNumQuestsCanAccept then return end
    if not count then
        count = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        count:SetPoint("RIGHT", header, "RIGHT", -32, 0)
    end
    local _, total = C_QuestLog.GetNumQuestLogEntries()
    local limit = C_QuestLog.GetMaxNumQuestsCanAccept()
    if total and limit and limit > 0 then
        count:SetFormattedText("%d/%d", total, limit)
        count:Show()
    else
        count:Hide()
    end
end

-- A block can be reused or have a level supplied by the game. Keep its
-- original text and height, and only add a prefix if it fits on the same line.
local function QuestLevel(label, level)
    if not label or not label.GetText then return end
    local text = label:GetText()
    if not SQOL.CanUseValue(text) then return end
    local old = titles[label]
    if old and text == old.styled then
        if old.level == level then return end
        text = old.original
        label:SetText(text)
    end
    titles[label] = nil
    if not level or level <= 0 or not text or text == "" or text:find("%[%d+%]") then return end
    local styled = string.format("[%d] %s", level, text)
    local height = label:GetStringHeight()
    if not SQOL.CanUseValue(height) or type(height) ~= "number" then return end
    label:SetText(styled)
    local truncated, newHeight = label:IsTruncated(), label:GetStringHeight()
    if not SQOL.CanUseValue(truncated) or truncated or not SQOL.CanUseValue(newHeight)
        or type(newHeight) ~= "number" or newHeight > height then
        label:SetText(text)
    else
        titles[label] = { original = text, styled = styled, level = level }
    end
end

local function Quest(block)
    local id = block.poiQuestID or block.id
    local level, complete
    if SQOL.CanUseValue(id) and type(id) == "number" and C_QuestLog and C_QuestLog.GetLogIndexForQuestID then
        local info = SQOL.GetQuestLogInfo(C_QuestLog.GetLogIndexForQuestID(id))
        if info and SQOL.CanUseValue(info.level) then level = info.level end
        if info and SQOL.CanUseValue(info.isComplete) then complete = info.isComplete end
    end
    local color = level and level > 0 and GetQuestDifficultyColor and GetQuestDifficultyColor(level)
    if color then
        UI.Font(questArt, block.HeaderText, nil, color.r, color.g, color.b)
    else
        UI.Font(questArt, block.HeaderText, nil, 1, .84, .12)
    end
    QuestLevel(block.HeaderText, level)
    for key, line in pairs(block.usedLines or {}) do
        if key == "QuestComplete" or complete == true then
            UI.Font(questArt, line.Text, nil, .2, 1, .24)
        else
            UI.Font(questArt, line.Text, nil, .86, .86, .86)
        end
    end
end

local function RefreshTracker()
    if not trackerOn then return end
    local frame = ObjectiveTrackerFrame
    UI.Fade(questArt, frame.NineSlice)
    Header(frame.Header or frame.HeaderMenu)
    QuestCount(QuestObjectiveTracker and QuestObjectiveTracker.Header)
    for _, key in ipairs({ "QuestObjectiveTracker", "CampaignQuestObjectiveTracker",
        "WorldQuestObjectiveTracker", "BonusObjectiveTracker" }) do
        local module = _G[key]
        if module then
            Header(module.Header)
            for _, blocks in pairs(module.usedBlocks or {}) do
                for _, block in pairs(blocks) do Quest(block) end
            end
        end
    end
end

function UI.styles.DarkQuestTracker(on)
    trackerOn = on
    if not on then
        if trackerPanel then trackerPanel:Hide() end
        if count then count:Hide() end
        for label in pairs(titles) do QuestLevel(label, nil) end
        for _, line in pairs(lines) do line:Hide() end
        UI.Restore(questArt)
        return
    end
    local frame = ObjectiveTrackerFrame
    if not frame then return end
    if hookedTracker ~= frame then
        -- NineSlice follows the last visible module, unlike the full Edit Mode box.
        trackerPanel = UI.Panel(frame, frame.NineSlice or frame, false, .82)
        if frame.Update then hooksecurefunc(frame, "Update", RefreshTracker) end
        hookedTracker = frame
    end
    trackerPanel:Show()
    RefreshTracker()
end

local meterOn, hookedMeter
local panels, rows, hooks, meterArt = {}, {}, {}, {}

local function Silver(entry)
    if not meterOn then return end
    local bar = entry.StatusBar
    if not bar then return end
    local fill = bar:GetStatusBarTexture()
    if not fill then return end
    if not rows[entry] then
        rows[entry] = { fill = fill, atlas = fill:GetAtlas(), texture = fill:GetTexture(),
            color = { fill:GetVertexColor() } }
        if not hooks[entry] and entry.SetStatusBarColor then
            hooksecurefunc(entry, "SetStatusBarColor", function(self)
                if meterOn and rows[self] then rows[self].fill:SetVertexColor(1, 1, 1) end
            end)
            hooks[entry] = true
        end
    end
    fill:SetTexture(UI.media .. "Silver")
    fill:SetVertexColor(1, 1, 1)
    UI.Font(meterArt, bar.Name, nil, 1, 1, 1)
    UI.Font(meterArt, bar.Value, nil, 1, 1, 1)
end

local function Window(window)
    if not window then return end
    local body = window.MinimizeContainer or window
    if not panels[window] then
        panels[window] = UI.Panel(body, body, false)
        if window.InitEntry then
            hooksecurefunc(window, "InitEntry", function(_, entry) Silver(entry) end)
        end
        if window.SetupEntry then
            hooksecurefunc(window, "SetupEntry", function(_, entry) Silver(entry) end)
        end
    end
    panels[window]:Show()
    UI.Fade(meterArt, body.Background)
    UI.Fade(meterArt, window.Header)
    local scroll = body.ScrollBox
    if scroll and scroll.ForEachFrame then scroll:ForEachFrame(Silver) end
    if body.LocalPlayerEntry then Silver(body.LocalPlayerEntry) end
end

local function RefreshMeter()
    if not meterOn then return end
    if DamageMeter and DamageMeter.ForEachSessionWindow then
        DamageMeter:ForEachSessionWindow(Window)
    else
        for i = 1, 3 do Window(_G["DamageMeterSessionWindow" .. i]) end
    end
end

function UI.styles.DarkDamageMeter(on)
    meterOn = on
    if not on then
        for _, panel in pairs(panels) do panel:Hide() end
        for entry, saved in pairs(rows) do
            local fill = saved.fill
            if saved.atlas then fill:SetAtlas(saved.atlas) else fill:SetTexture(saved.texture) end
            -- A pooled row may represent a different class by now.
            local color = entry.statusBarColor
            if color and color.GetRGB then
                fill:SetVertexColor(color:GetRGB())
            else
                fill:SetVertexColor(unpack(saved.color))
            end
            rows[entry] = nil
        end
        UI.Restore(meterArt)
        return
    end
    if DamageMeter and DamageMeter.SetupSessionWindow and hookedMeter ~= DamageMeter then
        hooksecurefunc(DamageMeter, "SetupSessionWindow", RefreshMeter)
        hookedMeter = DamageMeter
    end
    RefreshMeter()
end

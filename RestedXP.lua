------------------------------------------------------------
-- Characters Summary: level, professions and rested XP of every character
-- on the account (Retail and WoW Forever).
-- Each character saves its level, XP and rested XP when it logs in, as they
-- change and when it logs out. The window lists every saved character on
-- this account and estimates the rest the others have built up since.
------------------------------------------------------------
local _, SQOL = ...
local L = SQOL.L
if SQOL.IsClassic then return end

local WINDOW_NAME = "SQOL_RestedXP"
local ROW_HEIGHT = 30
local MAX_ROWS = 12
local LIST_WIDTH = 760
local PADDING = 20
local LIST_TOP = 92
-- Rest builds 5% of a level per 8 hours in an inn or city, a quarter of that
-- elsewhere while logged out, and stops at one and a half levels.
local REST_PER_SECOND = 0.05 / (8 * 3600)
local OUTSIDE_FACTOR = 0.25
local REST_CAP = 1.5
local FACTION_ICONS = {
    Alliance = "Interface\\FriendsFrame\\PlusManz-Alliance",
    Horde = "Interface\\FriendsFrame\\PlusManz-Horde",
}
local FACTION_COLORS = {
    Alliance = { 0.29, 0.55, 1 },
    Horde = { 1, 0.27, 0.22 },
    Neutral = { 0.8, 0.8, 0.8 },
}
local GOLD_ICON = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t"
local SILVER_ICON = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t"
local COPPER_ICON = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t"
local RESTING_ICON = "|TInterface\\CharacterFrame\\UI-StateIcon:16:16:0:0:64:64:0:32:0:27|t"

local db, playerKey, window
local offset = 0
local refresh

local function usable(value)
    return SQOL.CanUseValue(value) and type(value) == "number" and value == value
        and value >= 0 and value < math.huge
end

local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, result = pcall(fn, ...)
    if ok and SQOL.CanUseValue(result) then return result end
end

local function atMaxLevel(level)
    local result = call(rawget(_G, "IsPlayerAtEffectiveMaxLevel"))
    if type(result) == "boolean" then return result end
    local maxLevel = call(rawget(_G, "GetMaxLevelForPlayerExpansion"))
        or call(rawget(_G, "GetMaxPlayerLevel")) or rawget(_G, "MAX_PLAYER_LEVEL")
    return usable(maxLevel) and maxLevel > 0 and level >= maxLevel
end

-- Primary profession skill lines, for skill lists that do not say which
-- lines are professions by their header.
local PROFESSION_LINES = { [164] = true, [165] = true, [171] = true, [182] = true,
    [186] = true, [197] = true, [202] = true, [333] = true, [393] = true,
    [755] = true, [773] = true }

local function professionIcon(name)
    local spell = rawget(_G, "C_Spell")
    local texture = type(spell) == "table" and call(spell.GetSpellTexture, name)
    if not texture then texture = call(rawget(_G, "GetSpellTexture"), name) end
    if type(texture) == "number" or type(texture) == "string" then return texture end
end

local function addProfession(list, name, icon, rank, maxRank)
    if #list >= 2 or not SQOL.CanUseValue(name) or type(name) ~= "string" or name == ""
        or not usable(rank) then
        return
    end
    if not (SQOL.CanUseValue(icon) and (type(icon) == "number" or type(icon) == "string")) then
        icon = professionIcon(name)
    end
    list[#list + 1] = { name = name, icon = icon, rank = rank,
        maxRank = usable(maxRank) and maxRank or nil }
end

-- The two primary professions: Blizzard's profession list in Retail, the
-- skill list (under the Professions header) where that list is empty.
local function readProfessions()
    local list = {}
    local professions, professionInfo = rawget(_G, "GetProfessions"), rawget(_G, "GetProfessionInfo")
    if type(professions) == "function" and type(professionInfo) == "function" then
        local ok, first, second = pcall(professions)
        if ok then
            for _, index in ipairs({ first, second }) do
                local found, name, icon, rank, maxRank = pcall(professionInfo, index)
                if found then addProfession(list, name, icon, rank, maxRank) end
            end
        end
    end
    if #list > 0 then return list end
    local header = rawget(_G, "TRADE_SKILLS") or "Professions"
    local function consider(current, name, isHeader, rank, maxRank, lineID)
        if not isHeader and (current == header or (lineID and PROFESSION_LINES[lineID])) then
            addProfession(list, name, nil, rank, maxRank)
        end
    end
    pcall(function()
        local skillInfo = rawget(_G, "C_SkillInfo")
        if type(skillInfo) == "table" and type(skillInfo.GetNumSkillLines) == "function"
            and type(skillInfo.GetSkillLineInfo) == "function" then
            local current
            for i = 1, skillInfo.GetNumSkillLines() or 0 do
                local info = skillInfo.GetSkillLineInfo(i)
                if type(info) == "table" then
                    if info.isHeader then current = info.name end
                    consider(current, info.name, info.isHeader, info.rank or info.skillRank,
                        info.maxRank or info.skillMaxRank, info.skillLineID or info.id)
                end
            end
            if #list > 0 then return end
        end
        local numLines, lineInfo = rawget(_G, "GetNumSkillLines"), rawget(_G, "GetSkillLineInfo")
        if type(numLines) == "function" and type(lineInfo) == "function" then
            local current
            for i = 1, numLines() or 0 do
                local name, isHeader, _, rank, _, _, maxRank = lineInfo(i)
                if isHeader then current = name end
                consider(current, name, isHeader, rank, maxRank)
            end
        end
    end)
    return list
end

-- WoW Forever names have a surname, which UnitName leaves out while the
-- "show surname" setting is off; UnitNameUnmodified returns it either way, as
-- its second value or already joined to the name.
local function playerName()
    if call(rawget(_G, "RegionalUniqueNamesEnabled")) then
        local fn = rawget(_G, "UnitNameUnmodified")
        local ok, name, surname = false, nil, nil
        if type(fn) == "function" then ok, name, surname = pcall(fn, "player") end
        if ok and SQOL.CanUseValue(name) and type(name) == "string" and name ~= "" then
            if SQOL.CanUseValue(surname) and type(surname) == "string" and surname ~= ""
                and not name:find(" ", 1, true) then
                return name .. " " .. surname
            end
            return name
        end
    end
    return call(UnitName, "player")
end

-- While logging out (and early in a login) the client reports no XP to the
-- next level and no professions, so those readings never replace saved ones;
-- the professions may only empty out when the skill list itself changes.
local function save(event)
    if not db or not playerKey then return end
    if event == "PLAYER_LOGOUT" then
        -- Rest builds offline from here, at the last saved resting state.
        local entry = db.chars[playerKey]
        if entry then entry.time = time() end
        return
    end
    local level = call(UnitLevel, "player")
    if not usable(level) or level <= 0 then return end
    local maxLevel = atMaxLevel(level)
    local maxXP = call(UnitXPMax, "player")
    if not maxLevel and not (usable(maxXP) and maxXP > 0) then return end
    local professions = readProfessions()
    local entry = db.chars[playerKey] or {}
    db.chars[playerKey] = entry
    entry.name = playerName() or entry.name
    entry.realm = call(GetRealmName) or entry.realm
    local ok, _, classFile = pcall(UnitClass, "player")
    if ok and SQOL.CanUseValue(classFile) and type(classFile) == "string" then
        entry.class = classFile
    end
    local found, faction, factionName = pcall(UnitFactionGroup, "player")
    if found and SQOL.CanUseValue(faction) and type(faction) == "string" and faction ~= "" then
        entry.faction = faction
        if SQOL.CanUseValue(factionName) and type(factionName) == "string" then
            entry.factionName = factionName
        end
    end
    local xp = call(UnitXP, "player")
    local rested = call(rawget(_G, "GetXPExhaustion"))
    entry.level = level
    entry.maxLevel = maxLevel or nil
    entry.xp = usable(xp) and xp or 0
    entry.maxXP = usable(maxXP) and maxXP or 0
    entry.rested = usable(rested) and rested or 0
    entry.resting = call(rawget(_G, "IsResting")) == true
    local money = call(rawget(_G, "GetMoney"))
    if usable(money) then entry.money = money end
    if #professions > 0 or event == "SKILL_LINES_CHANGED" or type(entry.professions) ~= "table" then
        entry.professions = professions
    end
    entry.time = time()
end

-- Returns the rested XP now and the seconds until it is full (nil when it
-- does not grow, such as for the current character outside an inn or city).
local function estimate(key, entry, now)
    local cap = entry.maxXP * REST_CAP
    local rate = entry.maxXP * REST_PER_SECOND
    local rested = math.min(entry.rested, cap)
    if key ~= playerKey then
        if not entry.resting then rate = rate * OUTSIDE_FACTOR end
        rested = math.min(cap, rested + math.max(0, now - entry.time) * rate)
    elseif not entry.resting then
        rate = 0
    end
    if rested >= cap then return rested, 0 end
    if rate > 0 then return rested, (cap - rested) / rate end
    return rested, nil
end

local function number(value)
    value = math.floor(value + 0.5)
    if type(BreakUpLargeNumbers) == "function" then return BreakUpLargeNumbers(value) end
    return tostring(value)
end

-- Gold and silver, or silver and copper below one gold.
local function moneyText(copper)
    copper = math.floor(copper)
    local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
    if gold > 0 then
        return number(gold) .. GOLD_ICON .. " " .. silver .. SILVER_ICON
    elseif silver > 0 then
        return silver .. SILVER_ICON .. " " .. (copper % 100) .. COPPER_ICON
    end
    return copper .. COPPER_ICON
end

local function duration(seconds)
    local minutes = math.ceil(seconds / 60)
    local hours = math.floor(minutes / 60)
    if hours >= 24 then
        return string.format(L["%dd %dh"], math.floor(hours / 24), hours % 24)
    end
    return string.format(L["%dh %dm"], hours, minutes % 60)
end

local function age(seconds)
    if seconds < 3600 then return string.format(L["%dm ago"], math.max(1, math.floor(seconds / 60))) end
    if seconds < 86400 then return string.format(L["%dh ago"], math.floor(seconds / 3600)) end
    return string.format(L["%dd ago"], math.floor(seconds / 86400))
end

local function classColor(classFile)
    local colors = rawget(_G, "RAID_CLASS_COLORS")
    local color = classFile and colors and colors[classFile]
    if color then return color.r, color.g, color.b end
    return 1, 1, 1
end

-- Characters below max level first, the most rested at the top; characters
-- at max level last, by name.
local function sortedCharacters(now)
    local list = {}
    for key, entry in pairs(db.chars) do
        if type(entry) == "table" and usable(entry.level) and usable(entry.time)
            and usable(entry.maxXP) and usable(entry.rested) then
            local item = { key = key, entry = entry }
            if not entry.maxLevel and entry.maxXP > 0 then
                item.rested, item.toFull = estimate(key, entry, now)
                item.percent = item.rested / entry.maxXP * 100
            end
            list[#list + 1] = item
        end
    end
    table.sort(list, function(a, b)
        if (a.percent ~= nil) ~= (b.percent ~= nil) then return a.percent ~= nil end
        if a.percent and a.percent ~= b.percent then return a.percent > b.percent end
        local aName, bName = a.entry.name or a.key, b.entry.name or b.key
        if aName ~= bName then return aName < bName end
        return a.key < b.key
    end)
    return list
end

------------------------------------------------------------
-- Window
------------------------------------------------------------
local function text(parent, template, x, width, justify)
    local label = parent:CreateFontString(nil, "OVERLAY", template)
    label:SetPoint("LEFT", parent, "LEFT", x, 0)
    label:SetWidth(width)
    label:SetJustifyH(justify or "LEFT")
    label:SetWordWrap(false)
    return label
end

-- Saved professions that are still readable (older saves have none).
local function savedProfessions(professions)
    local list = {}
    if type(professions) ~= "table" then return list end
    for _, profession in ipairs(professions) do
        if type(profession) == "table" and type(profession.name) == "string"
            and usable(profession.rank) then
            list[#list + 1] = profession
        end
    end
    return list
end

-- An icon and the skill for each profession, or the name where no icon is known.
local function professionsText(professions)
    local parts = {}
    for _, profession in ipairs(savedProfessions(professions)) do
        local label = profession.icon and ("|T" .. profession.icon .. ":16:16:0:0:64:64:4:60:4:60|t")
            or profession.name
        parts[#parts + 1] = label .. " " .. profession.rank
    end
    if #parts == 0 then return "|cff808080—|r" end
    return table.concat(parts, "   ")
end

local function showRowTooltip(row)
    local item = row.item
    if not item then return end
    local entry = item.entry
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText((entry.name or item.key) .. (entry.realm and (" - " .. entry.realm) or ""), classColor(entry.class))
    GameTooltip:AddLine(string.format(L["Level %d"], entry.level), 1, 1, 1)
    if type(entry.factionName) == "string" then
        local color = FACTION_COLORS[entry.faction] or FACTION_COLORS.Neutral
        GameTooltip:AddLine(entry.factionName, color[1], color[2], color[3])
    end
    for _, profession in ipairs(savedProfessions(entry.professions)) do
        GameTooltip:AddLine((profession.icon and ("|T" .. profession.icon .. ":16:16:0:0:64:64:4:60:4:60|t ") or "")
            .. profession.name .. "  " .. profession.rank
            .. (profession.maxRank and ("/" .. profession.maxRank) or ""), 1, 0.82, 0)
    end
    if item.percent then
        GameTooltip:AddLine(string.format(L["XP: %s / %s"], number(entry.xp), number(entry.maxXP)), 1, 1, 1)
        GameTooltip:AddLine(string.format(L["Rested: %s XP (%d%% of a level)"], number(item.rested), math.floor(item.percent + 0.5)), 0.4, 0.65, 1)
        GameTooltip:AddLine(entry.resting and L["Resting in an inn or city"] or L["Not resting"], 0.8, 0.8, 0.8)
        if item.key ~= playerKey then
            GameTooltip:AddLine(L["Estimated from when this character logged out."], 0.6, 0.6, 0.6, true)
        end
    end
    if item.key ~= playerKey then
        GameTooltip:AddLine(L["Right-click to forget this character."], 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
end

local function createRow(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(LIST_WIDTH, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", PADDING, -LIST_TOP - (index - 1) * ROW_HEIGHT)
    row:RegisterForClicks("RightButtonUp")
    row.background = row:CreateTexture(nil, "BACKGROUND")
    row.background:SetAllPoints()
    row.name = text(row, "GameFontNormal", 8, 140)
    row.level = text(row, "GameFontHighlight", 150, 40, "CENTER")
    row.professions = text(row, "GameFontHighlightSmall", 200, 140)
    row.bar = CreateFrame("StatusBar", nil, row)
    row.bar:SetPoint("LEFT", row, "LEFT", 455, 0)
    row.bar:SetSize(150, 16)
    row.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    row.bar:SetStatusBarColor(0.25, 0.5, 1)
    row.bar:SetMinMaxValues(0, REST_CAP * 100)
    local barBackground = row.bar:CreateTexture(nil, "BACKGROUND")
    barBackground:SetAllPoints()
    barBackground:SetColorTexture(0, 0, 0, 0.5)
    row.barText = row.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.barText:SetPoint("CENTER", row.bar, "CENTER", 0, 0)
    row.gold = text(row, "GameFontHighlightSmall", 345, 95, "RIGHT")
    row.maxText = text(row, "GameFontDisable", 455, 150, "CENTER")
    row.status = text(row, "GameFontHighlightSmall", 615, 80)
    row.seen = text(row, "GameFontHighlightSmall", 697, 62, "RIGHT")
    row:SetScript("OnEnter", showRowTooltip)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function(self)
        local item = self.item
        if not item or item.key == playerKey then return end
        db.chars[item.key] = nil
        print("|cff33ff99SQoL:|r " .. string.format(L["Forgot %s."], item.entry.name or item.key))
        GameTooltip:Hide()
        refresh()
    end)
    return row
end

local function fillRow(row, item, now, index)
    row.item = item
    local entry = item.entry
    local icon = FACTION_ICONS[entry.faction]
    row.name:SetText((icon and ("|T" .. icon .. ":16:16|t ") or "") .. (entry.name or item.key))
    row.name:SetTextColor(classColor(entry.class))
    row.level:SetText(entry.level)
    row.professions:SetText(professionsText(entry.professions))
    row.gold:SetText(usable(entry.money) and moneyText(entry.money) or "|cff808080—|r")
    if item.key == playerKey then
        row.background:SetColorTexture(0.28, 0.60, 0.43, 0.22)
    else
        row.background:SetColorTexture(1, 1, 1, index % 2 == 0 and 0.04 or 0)
    end
    if item.percent then
        row.bar:Show()
        row.maxText:Hide()
        row.bar:SetValue(item.percent)
        row.barText:SetText(string.format("%d%%  ·  %s", math.floor(item.percent + 0.5), number(item.rested)))
        local status
        if item.toFull == 0 then
            status = "|cff4cff4c" .. L["Full"] .. "|r"
        elseif item.toFull then
            status = string.format(L["Full in %s"], duration(item.toFull))
        else
            status = "—"
        end
        row.status:SetText((entry.resting and RESTING_ICON or "") .. status)
    else
        row.bar:Hide()
        row.maxText:Show()
        row.maxText:SetText(L["Max level"])
        row.status:SetText("")
    end
    if item.key == playerKey then
        row.seen:SetText("|cff4cff4c" .. L["Now"] .. "|r")
    else
        row.seen:SetText(age(math.max(0, now - entry.time)))
    end
    row:Show()
end

refresh = function()
    if not window or not window:IsShown() then return end
    save()
    local now = time()
    local list = sortedCharacters(now)
    local visible = math.max(1, math.min(#list, MAX_ROWS))
    offset = math.max(0, math.min(offset, #list - visible))
    window:SetHeight(LIST_TOP + visible * ROW_HEIGHT + 46)
    -- Gold can't move between factions, so total it per faction.
    local totals, parts = {}, {}
    for _, item in ipairs(list) do
        local money = item.entry.money
        if usable(money) then
            local faction = FACTION_ICONS[item.entry.faction] and item.entry.faction or "Other"
            totals[faction] = (totals[faction] or 0) + money
        end
    end
    for _, faction in ipairs({ "Alliance", "Horde", "Other" }) do
        if totals[faction] then
            local icon = FACTION_ICONS[faction]
            parts[#parts + 1] = (icon and ("|T" .. icon .. ":16:16|t ") or "") .. moneyText(totals[faction])
        end
    end
    if #parts == 0 then parts[1] = moneyText(0) end
    window.total:SetText(string.format(L["Total: %s"], table.concat(parts, "    ")))
    window.total:SetShown(#list > 0)
    for i = 1, MAX_ROWS do
        local item = list[i + offset]
        if item and i <= visible then
            window.rows[i] = window.rows[i] or createRow(window, i)
            fillRow(window.rows[i], item, now, i + offset)
        elseif window.rows[i] then
            window.rows[i].item = nil
            window.rows[i]:Hide()
        end
    end
    window.empty:SetShown(#list == 0)
    window.more:SetShown(#list > MAX_ROWS)
end

local function createWindow()
    local frame = CreateFrame("Frame", WINDOW_NAME, UIParent, "BackdropTemplate")
    frame:Hide()
    frame:SetWidth(LIST_WIDTH + PADDING * 2)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:EnableMouseWheel(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    frame:SetBackdropColor(0.025, 0.045, 0.04, 0.97)
    frame:SetBackdropBorderColor(0.28, 0.60, 0.43, 1)
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint(1)
        db.position = { point, relativePoint, x, y }
    end)
    frame:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta
        refresh()
    end)
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() frame:Hide() end)

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", PADDING + 4, -20)
    title:SetText(L["Characters Summary"])
    local subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", frame, "TOPLEFT", PADDING + 4, -44)
    subtitle:SetWidth(LIST_WIDTH - 8)
    subtitle:SetJustifyH("LEFT")
    subtitle:SetText(L["Your characters on this account. Each is saved when you log in; the others' rest is estimated from when they logged out."])

    local header = CreateFrame("Frame", nil, frame)
    header:SetSize(LIST_WIDTH, 16)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", PADDING, -LIST_TOP + 18)
    text(header, "GameFontNormalSmall", 8, 140):SetText(L["Character"])
    text(header, "GameFontNormalSmall", 150, 40, "CENTER"):SetText(L["Level"])
    text(header, "GameFontNormalSmall", 200, 140):SetText(L["Professions"])
    text(header, "GameFontNormalSmall", 345, 95, "RIGHT"):SetText(L["Gold"])
    text(header, "GameFontNormalSmall", 455, 150, "CENTER"):SetText(L["Rested"])
    text(header, "GameFontNormalSmall", 697, 62, "RIGHT"):SetText(L["Last seen"])

    frame.empty = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    frame.empty:SetPoint("TOPLEFT", frame, "TOPLEFT", PADDING + 8, -LIST_TOP - 8)
    frame.empty:SetText(L["No characters saved yet."])
    frame.more = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    frame.more:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", PADDING + 8, 16)
    frame.more:SetText(L["Scroll for more characters."])
    frame.total = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.total:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PADDING - 8, 16)
    frame.total:SetJustifyH("RIGHT")
    frame.rows = {}

    -- The estimates grow slowly; refresh twice a minute while the window is open.
    frame:SetScript("OnUpdate", function(self, elapsed)
        self.sinceRefresh = (self.sinceRefresh or 0) + elapsed
        if self.sinceRefresh >= 30 then
            self.sinceRefresh = 0
            refresh()
        end
    end)
    if type(UISpecialFrames) == "table" then
        table.insert(UISpecialFrames, WINDOW_NAME)
    end
    return frame
end

------------------------------------------------------------
-- Public API
------------------------------------------------------------
function SQOL.RestedXP_Open()
    if not db then return end
    if not window then window = createWindow() end
    if not window:IsShown() then
        window:ClearAllPoints()
        local pos = db.position
        if type(pos) == "table" and type(pos[1]) == "string" and type(pos[2]) == "string"
            and type(pos[3]) == "number" and type(pos[4]) == "number" then
            window:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
        else
            window:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
        end
        offset = 0
        window:Show()
    end
    refresh()
end

function SQOL.RestedXP_Toggle()
    if window and window:IsShown() then
        window:Hide()
    else
        SQOL.RestedXP_Open()
    end
end

------------------------------------------------------------
-- Events
------------------------------------------------------------
local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT",
    "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "PLAYER_UPDATE_RESTING",
    "SKILL_LINES_CHANGED", "PLAYER_MONEY" }) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        -- Version 2 keys characters by GUID; version 1 used name and realm,
        -- which two characters with the same shown name could share.
        if type(SQOL_AltsDB) ~= "table" or SQOL_AltsDB.version ~= 2 then
            SQOL_AltsDB = { version = 2, chars = {} }
        end
        if type(SQOL_AltsDB.chars) ~= "table" then SQOL_AltsDB.chars = {} end
        db = SQOL_AltsDB
        local guid = call(rawget(_G, "UnitGUID"), "player")
        local name, realm = call(UnitName, "player"), call(GetRealmName)
        if type(guid) == "string" and guid ~= "" then
            playerKey = guid
        elseif type(name) == "string" and type(realm) == "string" then
            playerKey = name .. "-" .. realm
        end
    end
    save(event)
    if event ~= "PLAYER_LOGOUT" then refresh() end
end)

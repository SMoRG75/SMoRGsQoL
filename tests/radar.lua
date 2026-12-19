-- Run from the repository root: lua tests/radar.lua
-- Uses the real cache, parser and nameplate lifecycle with mocked client data.
local pending, tooltipCalls = {}, 0
local function widget()
    local w = { shown = false }
    function w:SetText(value) self.text = value end
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:GetParent() return self.parent end
    function w:SetParent(parent) self.parent = parent end
    function w:CreateFontString()
        local text = widget()
        text.parent = self
        return text
    end
    for _, method in ipairs({ "SetJustifyH", "SetWordWrap", "SetMaxLines", "ClearAllPoints", "SetPoint" }) do
        w[method] = function() end
    end
    return w
end
function UnitExists() return true end
C_Timer = { After = function(_, callback) pending[#pending + 1] = callback end }
Enum = { TooltipDataLineType = { None = 0, UnitName = 2, UnitThreat = 7,
    QuestObjective = 8, QuestTitle = 17, QuestPlayer = 18 } }
local types = Enum.TooltipDataLineType
local snapshot, objectives, tooltip, plates = {}, {}, {}, {}
local secret = setmetatable({}, { __index = function() error("Read secret table") end,
    __tostring = function() error("Converted secret value") end })
function canaccessvalue(value) return value ~= secret end
function canaccesstable(value) return value ~= secret end
C_QuestLog = {
    GetNumQuestLogEntries = function() return #snapshot end,
    GetInfo = function(index) return snapshot[index] end,
    GetQuestObjectives = function(id) return objectives[id] end,
}
C_TooltipInfo = { GetUnit = function()
    tooltipCalls = tooltipCalls + 1
    return tooltip
end }
C_NamePlate = {
    GetNamePlateForUnit = function(unit) return plates[unit] end,
    GetNamePlates = function()
        local list = {}
        for _, plate in pairs(plates) do list[#list + 1] = plate end
        return list
    end,
}
local sqol = {}
for _, file in ipairs({ "Locales/Locales.lua", "Core.lua", "QuestProgress.lua", "QuestRadar.lua" }) do
    assert(loadfile(file))("SMoRGsQoL", sqol)
end
sqol.DB = { SmartQuestRadar = true }
sqol.RequestIncrementalGC = function() end
local function line(kind, text) return { type = kind, leftText = text } end
local function quest(title, ...)
    local result = { line(types.QuestTitle, title) }
    for _, text in ipairs({...}) do result[#result + 1] = line(types.QuestObjective, text) end
    return result
end
local function prepare(rows, log, own)
    tooltip = { lines = rows, dataInstanceID = 42 }
    snapshot = log or { { questID = 100, title = "Wolf Hunt" } }
    objectives = own or { [100] = { { text = "Wolves: 2/8", finished = false } } }
    sqol.InvalidateQuestDataCache()
end
local function text()
    local result = sqol.QuestRadar_GetProgressText("nameplate1")
    return result and result:gsub("|T.-|t ", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
end
local function equal(actual, expected, label)
    assert(actual == expected, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end
prepare(quest("Wolf Hunt", "Wolves: 2/8", "Pelts: 1/5"))
equal(text(), "2/8  ·  1/5", "Multiple objectives on the same unit")
sqol.DB.SmartQuestRadar = false
local callsBefore = tooltipCalls
equal(text(), nil, "Disabled")
equal(tooltipCalls, callsBefore, "Disabled radar does not request tooltips")
sqol.DB.SmartQuestRadar = true
prepare(quest("Not in my log", "Wolves: 2/8"))
equal(text(), nil, "Only active player quests")
prepare({ line(types.UnitThreat, "Threat: 1/100"), line(types.UnitName, "Wolf") })
equal(text(), nil, "Threat and names are not quest evidence")
prepare(quest("Wolf Hunt", "Wolves: 8/8", "Progress: 100%", "Invalid: 1/0"))
equal(text(), nil, "Completed and invalid counters are hidden")
prepare(quest("Wolf Hunt", "Progress: 0%", "Wolves: 0/8"))
equal(text(), "0%  ·  0/8", "Zero progress is valid")
prepare({ line(types.QuestTitle, "Wolf Hunt"),
    { type = types.QuestObjective, leftText = "Wolves slain", rightText = "2/8" } })
equal(text(), "2/8", "Typed objective counter in the right column")
prepare({ line(types.QuestTitle, "Wolf Hunt"),
    { type = types.QuestObjective, leftText = "Wolves: 2/8", completed = true } })
equal(text(), nil, "Explicit completion overrides an unfinished counter")
prepare({ line(types.QuestTitle, "Wolf Hunt"),
    { type = types.QuestObjective, leftText = "Speak to the scout", completed = false } }, nil, {})
equal(text(), "Quest objective", "Typed unfinished state without cached objective text")
prepare({ line(types.QuestTitle, "Wolf Hunt"),
    { type = types.QuestObjective, leftText = "Wolves: 2/8", completed = secret } })
equal(text(), nil, "Secret completion state is skipped")
prepare(quest("Wolf Hunt", "Wolves: 2/8", "Wolves: 2/8", "Pelts: 1/5", "Tags: 2/9", "Marks: 3/7"))
equal(text(), "2/8  ·  1/5  ·  2/9  ·  +1", "Deduplicate and cap visible objectives")
prepare({ line(types.QuestTitle, "Wolf Hunt"), line(types.QuestObjective, "Wolves: 2/8"),
    line(types.QuestPlayer, "Friend"), line(types.QuestObjective, "Wolves: 1/8"),
    line(types.QuestTitle, "Pelts"), line(types.QuestObjective, "Pelts: 3/5") },
    { { questID = 100, title = "Wolf Hunt" }, { questID = 200, title = "Pelts" } })
equal(text(), "2/8  ·  3/5", "Skip party progress and resume at the next quest")
function UnitName(unit) return unit == "player" and "Me" or nil end
prepare({ line(types.QuestTitle, "Wolf Hunt"),
    line(types.QuestPlayer, "Me"), line(types.QuestObjective, "Wolves: 2/8"),
    line(types.QuestPlayer, "Friend-OtherRealm"), line(types.QuestObjective, "Wolves: 5/8") })
equal(text(), "2/8", "In a group your own section counts, party members' does not")
prepare({ line(types.QuestTitle, "Wolf Hunt"),
    line(types.QuestPlayer, "Friend"), line(types.QuestObjective, "Wolves: 5/8"),
    line(types.QuestPlayer, "Me"), line(types.QuestObjective, "Wolves: 2/8") })
equal(text(), "2/8", "Your own section counts wherever it is listed")
prepare({ line(types.QuestTitle, "Wolf Hunt"),
    line(types.QuestPlayer, "Me Casualwarden"), line(types.QuestObjective, "Wolves: 4/8"),
    line(types.QuestPlayer, "Friend Ashmoon"), line(types.QuestObjective, "Wolves: 2/8") })
equal(text(), "4/8", "WoW Forever lists your own section under name and surname")
prepare({ line(types.QuestTitle, "Wolf Hunt"),
    line(types.QuestPlayer, "Meadow"), line(types.QuestObjective, "Wolves: 5/8") })
equal(text(), nil, "A party member whose name starts with yours is not you")
function RegionalUniqueNamesEnabled() return true end
function UnitNameUnmodified() return "Me", "Casualwarden" end
prepare({ line(types.QuestTitle, "Wolf Hunt"),
    line(types.QuestPlayer, "Me Casualwarden"), line(types.QuestObjective, "Wolves: 2/8"),
    line(types.QuestPlayer, "Me Ashmoon"), line(types.QuestObjective, "Wolves: 5/8") })
equal(text(), "2/8", "Hidden surnames still distinguish players with the same first name")
function UnitNameUnmodified() return "Me Casualwarden" end
equal(text(), "2/8", "Joined surnames also distinguish players")
RegionalUniqueNamesEnabled, UnitNameUnmodified = nil, nil
equal(text(), nil, "A first name alone cannot identify two players with different surnames")
function GetNormalizedRealmName() return "HomeRealm" end
prepare({ line(types.QuestTitle, "Wolf Hunt"),
    line(types.QuestPlayer, "Me-OtherRealm"), line(types.QuestObjective, "Wolves: 5/8"),
    line(types.QuestPlayer, "Me-HomeRealm"), line(types.QuestObjective, "Wolves: 3/8") })
equal(text(), "3/8", "Only the player's own realm counts")
GetNormalizedRealmName = nil
function GetRealmName() return "Home Realm" end
equal(text(), "3/8", "Realm names with spaces match the compact tooltip suffix")
GetRealmName = nil
equal(text(), nil, "Unknown realm does not match arbitrary realm suffixes")
UnitName = nil
prepare(quest("Wolf Hunt", "Speak to the scout"), nil,
    { [100] = { { text = "Speak to the scout", finished = false } } })
equal(text(), "Quest objective", "Confirmed unfinished non-numeric objective")
objectives[100][1].finished = true
sqol.InvalidateQuestDataCache()
equal(text(), nil, "Finished non-numeric objective")
prepare(quest("Wolf Hunt", "Unknown status"))
equal(text(), nil, "No guessed completion state")
prepare({ line(nil, "Wolf Hunt"), line(nil, "Wolves: 2/8"), line(nil, "Threat: 1/100") })
equal(text(), "2/8", "Text-only client requires an exact own-objective match")
local savedTypes = Enum.TooltipDataLineType
Enum.TooltipDataLineType = nil
equal(text(), "2/8", "Client without tooltip line enums")
Enum.TooltipDataLineType = savedTypes
prepare(quest("|cffffff00Wolf Hunt|r", "Wolves: 2/8"))
equal(text(), "2/8", "Colored quest titles")
prepare(quest("Wolf Hunt", "Wolves: 2/8"), {
    { questID = 100, title = "Wolf Hunt" }, { questID = 101, title = "Wolf Hunt" } })
equal(text(), nil, "Ambiguous quest titles")
prepare(quest("Wolf Hunt", "Wolves: 2/8"))
snapshot = {}
sqol.InvalidateQuestDataCache()
equal(text(), nil, "Abandoned or turned-in quest disappears")

-- Restrictions may apply to the entire tooltip, its lines, or individual fields.
for _, data in ipairs({ secret, { lines = secret }, { lines = { secret } },
    { lines = { line(types.QuestTitle, secret), line(types.QuestObjective, "Wolves: 2/8") } },
    { lines = { line(types.QuestTitle, "Wolf Hunt"), line(types.QuestObjective, secret) } } }) do
    prepare({})
    tooltip = data
    equal(text(), nil, "Unreadable data is skipped")
end
prepare({ line(types.QuestTitle, "Wolf Hunt"), line(types.QuestObjective, "Wolves: 2/8"),
    line(types.QuestTitle, secret), line(types.QuestObjective, "Other: 1/5") })
equal(text(), "2/8", "Unreadable next title ends the previous quest block")

-- Shared UI: radar wins over old counts, recycled plates lose stale text, and
-- pending callbacks cannot redisplay text after disabling both options.
prepare(quest("Wolf Hunt", "Wolves: 2/8"))
plates.nameplate1 = { namePlateUnitToken = "nameplate1", UnitFrame = widget() }
plates.nameplate1.UnitFrame.parent, plates.nameplate1.UnitFrame.IsShown = plates.nameplate1, function() return true end
sqol.NameplateObjectives_RefreshVisibleUnits()
local label = plates.nameplate1.SQOLObjectiveText
assert(label.shown and label.text:find("ActiveQuestIcon", 1, true), "Quest icon on visible plate")
sqol.DB.ColorProgress = true
sqol.NameplateObjectives_UpdateUnit("nameplate1")
assert(label.text:find("|c", 1, true), "Existing progress colors work")
sqol.DB.ShowNameplateObjectives = true
sqol.NameplateObjectives_UpdateUnit("nameplate1")
assert(label.text:find("ActiveQuestIcon", 1, true), "Radar replaces rather than duplicates old counts")
sqol.DB.SmartQuestRadar = false
function UnitName() return "Wolf" end
C_QuestLog.GetQuestsForNamePlate = function() return { 100 } end
sqol.NameplateObjectives_UpdateUnit("nameplate1")
assert(label.shown and label.text:find("2/8", 1, true)
    and not label.text:find("ActiveQuestIcon", 1, true), "Disabling radar restores old counts")
-- Ordinary nameplate counts must survive a restricted field on an earlier line.
do
    local original, access = tooltip, canaccessvalue
    canaccessvalue = function(v) return access(v) and v ~= "1/9 hidden" and v ~= .95 end
    C_QuestLog.GetQuestsForNamePlate = nil
    for _, first in ipairs({
        { leftText = "1/9 hidden" },
        { leftText = "Title", leftColor = { r = 1, g = .95, b = 0 } },
        { leftText = "Title", leftColor = secret },
        secret,
    }) do
        tooltip = { lines = { first, { leftText = "Wolves: 3/8" } } }
        sqol.NameplateObjectives_UpdateUnit("nameplate1")
        assert(label.shown and label.text:find("3/8", 1, true), "Keep later readable objective lines")
    end
    tooltip = { lines = { { leftText = "1/9 hidden", rightText = "4/8" } } }
    sqol.NameplateObjectives_UpdateUnit("nameplate1")
    assert(label.text:find("4/8", 1, true), "Check the right column independently")
    tooltip = { lines = { { leftText = "Threat: 90%" }, { leftText = "1/5" },
        { leftText = "Quest", leftColor = { r = 1, g = 1, b = 0 } }, { leftText = "Progress: 45%" } } }
    sqol.NameplateObjectives_UpdateUnit("nameplate1")
    assert(label.text:find("45%", 1, true), "A readable quest block takes priority over an earlier counter")
    tooltip, canaccessvalue = original, access
    C_QuestLog.GetQuestsForNamePlate = function() return { 100 } end
    local first = objectives[100][1]
    objectives[100][1] = { numRequired = 8, numFulfilled = secret, text = "Wolves: 5/8" }
    sqol.NameplateObjectives_UpdateUnit("nameplate1")
    assert(label.text:find("5/8", 1, true), "Use readable text instead of treating a restricted count as zero")
    objectives[100][1] = first
    local oldName = UnitName
    UnitName, UnitGUID = function() return secret end, function() return secret end
    sqol.NameplateObjectives_UpdateUnit("nameplate1")
    assert(label.shown and label.text:find("2/8", 1, true), "Unreadable identity still allows a single objective")
    UnitName, UnitGUID = oldName, nil
end
sqol.DB.SmartQuestRadar = true
local getUnit = C_TooltipInfo.GetUnit
C_TooltipInfo.GetUnit = function() error("Restricted API") end
sqol.NameplateObjectives_UpdateUnit("nameplate1")
assert(not label.shown and label.text == "", "API failure clears stale text")
C_TooltipInfo.GetUnit = getUnit
sqol.NameplateObjectives_UpdateUnit("nameplate1")
sqol.QuestRadar_OnTooltipDataUpdate(999)
equal(#pending, 0, "Ignore unrelated tooltip updates")
sqol.QuestRadar_OnTooltipDataUpdate(42)
sqol.QuestRadar_OnTooltipDataUpdate(42)
equal(#pending, 1, "Tooltip bursts share one refresh")
local callback = table.remove(pending, 1)
tooltip.lines = quest("Wolf Hunt", "Wolves: 3/8")
callback()
assert(label.text:find("3/8", 1, true), "Deferred tooltip refresh")
sqol.NameplateObjectives_ClearUnit("nameplate1")
assert(not label.shown and not sqol._npUnits.nameplate1, "Removed plate cleared")
sqol.QuestRadar_OnTooltipDataUpdate(42)
equal(#pending, 0, "Removed plate no longer tracks tooltip updates")
sqol.NameplateObjectives_RefreshVisibleUnits()
assert(label.shown, "Visible plates refresh after enabling")
sqol.NameplateObjectives_ScheduleUpdateAll()
sqol.DB.SmartQuestRadar, sqol.DB.ShowNameplateObjectives = false, false
sqol.NameplateObjectives_HideAll()
table.remove(pending, 1)()
assert(not label.shown, "Pending update respects disable")
sqol.DB.SmartQuestRadar = true
sqol.NameplateObjectives_RefreshVisibleUnits()
tooltip.lines = quest("Not in my log", "Other: 2/8")
sqol.NameplateObjectives_UpdateUnit("nameplate1")
assert(not label.shown, "Recycled plate does not retain previous unit progress")
tooltip.lines = quest("Wolf Hunt", "Wolves: 2/8")
sqol.NameplateObjectives_UpdateUnit("nameplate1")
plates = {}
sqol.NameplateObjectives_RefreshVisibleUnits()
assert(not label.shown, "Refresh hides plates no longer enumerated")
C_TooltipInfo = nil
equal(text(), nil, "Missing tooltip API")
print("PASS: radar relevance, multiple objectives, completion, party data, text-only fallback, secrets and nameplate lifecycle")

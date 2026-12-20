-- Run from the repository root: lua tests/rested.lua
-- Checks the saved rested XP, the offline estimate and the window rows.
local now, frames, messages = 1000000, {}, {}
local function widget()
    local w = { scripts = {}, shown = false, children = {} }
    function w:SetScript(key, callback) self.scripts[key] = callback end
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:SetShown(value) self.shown = value and true or false end
    function w:IsShown() return self.shown end
    function w:SetText(value) self.text = value end
    function w:GetText() return self.text end
    function w:SetValue(value) self.value = value end
    function w:RegisterEvent(event) self.events = self.events or {}; self.events[event] = true end
    function w:GetPoint() return "CENTER", UIParent, "CENTER", 0, 0 end
    function w:CreateFontString() return widget() end
    function w:CreateTexture() return widget() end
    for _, method in ipairs({ "SetPoint", "ClearAllPoints", "SetWidth",
        "SetFrameStrata", "SetToplevel", "SetClampedToScreen", "SetMovable", "EnableMouse",
        "EnableMouseWheel", "RegisterForDrag", "RegisterForClicks", "StartMoving",
        "StopMovingOrSizing", "SetNonSpaceWrap", "SetTexCoord", "SetTexture", "SetFrameLevel", "SetVertexColor", "SetAlpha",
        "SetJustifyH", "SetWordWrap", "SetTextColor", "SetColorTexture", "SetAllPoints",
        "SetStatusBarTexture", "SetStatusBarColor", "SetMinMaxValues" }) do
        w[method] = function() end
    end
    function w:SetSize(width, height) self.width, self.height = width, height end
    function w:SetHeight(height) self.height = height end
    function w:GetWidth() return self.width or 1280 end
    function w:GetHeight() return self.height or 768 end
    function w:GetFrameLevel() return 2 end
    function w:GetStringWidth() return 100 end
    function w:GetStringHeight() return 14 end
    function w:SetScale(scale) self.scale = scale end
    return w
end
function CreateFrame(_, name, parent)
    local frame = widget()
    frames[#frames + 1] = frame
    if parent then parent.children[#parent.children + 1] = frame end
    if name then _G[name] = frame end
    return frame
end
function time() return now end
function print(message) messages[#messages + 1] = message end
UIParent, UISpecialFrames, GameTooltip = widget(), {}, widget()
RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }

local ALT, MAIN = "Player-1-0000000A", "Player-1-0000000B"
-- Both characters show the same name; only the GUID tells them apart.
local player = { guid = ALT, name = "Soren", level = 20, xp = 500, maxXP = 10000, rested = 2000, resting = true }
function UnitName() return player.name end
function UnitGUID() return player.guid end
function GetMoney() return player.guid == ALT and 1234567 or 500 end
function UnitFactionGroup()
    if player.guid == ALT then return "Horde", "Horde" end
    return "Alliance", "Alliance"
end
function GetRealmName() return "Realm" end
function UnitClass() return "Mage", "MAGE" end
function UnitLevel() return player.level end
function UnitXP() return player.xp end
function UnitXPMax() return player.maxXP end
function GetXPExhaustion() return player.rested end
function IsResting() return player.resting end
function IsPlayerAtEffectiveMaxLevel() return player.level >= 80 end
-- Retail's profession list for the alt; the main only has a skill list.
function GetProfessions() if player.guid == ALT then return 1, 2 end end
function GetProfessionInfo(index)
    if index == 1 then return "Mining", 136248, 75, 150 end
    return "Herbalism", 136246, 70, 150
end
C_SkillInfo = {
    GetNumSkillLines = function() return player.guid == MAIN and 5 or 0 end,
    GetSkillLineInfo = function(i)
        return ({ { name = "Professions", isHeader = true },
            { name = "Tailoring", rank = 300, maxRank = 300 },
            { name = "Secondary Skills", isHeader = true },
            { name = "Cooking", rank = 225, maxRank = 300 },
            { name = "Enchanting", rank = 1, maxRank = 75 } })[i]
    end,
}

local function equal(actual, expected, label)
    assert(actual == expected, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local function login()
    frames = {}
    local addon = {}
    for _, file in ipairs({ "Locales/Locales.lua", "Core.lua", "WindowStyle.lua", "RestedXP.lua" }) do
        assert(loadfile(file))("SMoRGsQoL", addon)
    end
    local events = frames[1]
    local function fire(event) events.scripts.OnEvent(events, event) end
    fire("PLAYER_LOGIN")
    return addon, fire
end

-- The first character logs in at an inn and logs out there.
SQOL_AltsDB = nil
local _, fire = login()
local saved = SQOL_AltsDB.chars[ALT]
equal(saved.rested, 2000, "saved rested XP")
equal(saved.resting, true, "saved resting state")
equal(saved.class, "MAGE", "saved class")
equal(saved.name, "Soren", "saved name")
equal(saved.faction, "Horde", "saved faction")
equal(saved.money, 1234567, "saved money")
equal(#saved.professions, 2, "two professions")
equal(saved.professions[1].name, "Mining", "first profession")
equal(saved.professions[2].rank, 70, "second profession skill")
-- Early in a login the client may report no XP to the next level yet.
player.maxXP = 0
fire("PLAYER_XP_UPDATE")
equal(saved.maxXP, 10000, "XP kept while the client reports none")
equal(saved.maxLevel, nil, "not max level while the client reports no XP")
player.maxXP = 10000
-- While logging out the client reports no XP and no professions.
now = now + 600
player.maxXP, player.rested, player.resting, player.guid = 0, nil, false, ALT
local professions = GetProfessions
GetProfessions = function() end
fire("PLAYER_LOGOUT")
GetProfessions = professions
equal(saved.time, now, "logout time")
equal(saved.maxXP, 10000, "XP kept at logout")
equal(saved.rested, 2000, "rested XP kept at logout")
equal(saved.resting, true, "resting state kept at logout")
equal(#saved.professions, 2, "professions kept at logout")
-- The skill list loading late does not erase saved professions either.
GetProfessions = function() end
player.maxXP, player.rested, player.resting = 10000, 2000, true
fire("PLAYER_ENTERING_WORLD")
equal(#saved.professions, 2, "professions kept while the skill list loads")
GetProfessions = professions

-- A max-level main logs in 8 hours later; the alt gained 5% of a level.
player = { guid = MAIN, name = "Soren", level = 80, xp = 0, maxXP = 0, resting = false }
now = now + 8 * 3600
local addon = login()
equal(SQOL_AltsDB.chars[MAIN].maxLevel, true, "max level")
addon.RestedXP_Open()
local window = SQOL_RestedXP
equal(window:IsShown(), true, "window shown")
local first, second = window.rows[1], window.rows[2]
equal(first.item.key, ALT, "alt sorted first")
equal(math.floor(first.item.rested + 0.5), 2500, "alt rest after 8 hours at an inn")
equal(first.bar.value, 25, "alt percent")
equal(second.item.key, MAIN, "max level last")
equal(second.bar.shown, false, "no bar at max level")
assert(first.professions.text:find("|T136248", 1, true), "profession icon shown")
assert(first.name.text:find("PlusManz-Horde", 1, true), "Horde icon by the name")
assert(second.name.text:find("PlusManz-Alliance", 1, true), "Alliance icon by the name")
assert(first.gold.text:find("^123|T.-GoldIcon.-|t 45|T.-SilverIcon"), "gold and silver: " .. first.gold.text)
assert(second.gold.text:find("^5|T.-SilverIcon.-|t 0|T.-CopperIcon"), "silver and copper: " .. second.gold.text)
assert(window.total.text:find("PlusManz%-Alliance:16:16|t 5|T.-SilverIcon.-|t 0|T.-CopperIcon.-PlusManz%-Horde:16:16|t 123|T.-GoldIcon.-|t 45|T"),
    "total per faction: " .. window.total.text)
equal(second.professions.text, "Tailoring 300", "skill list fallback, primary professions only")

-- Rest stops at one and a half levels.
now = now + 30 * 24 * 3600
addon.RestedXP_Open()
equal(window.rows[1].item.rested, 15000, "rest cap")
equal(window.rows[1].item.toFull, 0, "full")

-- Outside an inn, the offline rate is a quarter.
SQOL_AltsDB.chars[ALT].resting = false
SQOL_AltsDB.chars[ALT].time = now - 8 * 3600
addon.RestedXP_Open()
equal(math.floor(window.rows[1].item.rested + 0.5), 2125, "rest outside an inn")

-- Right-click forgets another character, never the current one.
window.rows[2].scripts.OnClick(window.rows[2])
assert(SQOL_AltsDB.chars[MAIN], "current character kept")
window.rows[1].scripts.OnClick(window.rows[1])
equal(SQOL_AltsDB.chars[ALT], nil, "alt forgotten")
equal(window.rows[2].shown, false, "row hidden after forgetting")

-- Unlearning the first profession can leave a gap before the second.
function GetProfessions() return nil, 2 end
login()
local remaining = SQOL_AltsDB.chars[MAIN].professions
equal(#remaining, 1, "one remaining profession")
equal(remaining[1].name, "Herbalism", "second profession without the first")
GetProfessions = professions

-- WoW Forever shows the surname even with the "show surname" setting off.
function RegionalUniqueNamesEnabled() return true end
function UnitNameUnmodified() return "Soren", "Casualwarden" end
login()
equal(SQOL_AltsDB.chars[MAIN].name, "Soren Casualwarden", "Forever name with surname")
function UnitNameUnmodified() return "Soren Casualwarden" end
login()
equal(SQOL_AltsDB.chars[MAIN].name, "Soren Casualwarden", "Forever name already joined")
RegionalUniqueNamesEnabled, UnitNameUnmodified = nil, nil

io.write("PASS: rested XP, offline estimates, sorting, professions, surnames and forgetting\n")

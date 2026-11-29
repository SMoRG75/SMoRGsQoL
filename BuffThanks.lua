local _, SQOL = ...

------------------------------------------------------------
-- Thank players who buff you (WoW Forever): when another player puts a
-- helpful aura on you in the open world, send an emote line that thanks
-- them ("Me thx for the buff, Healbot!"). /say would be simpler, but out
-- in the world the game only lets a key press or click send it; emotes go
-- through from addon code.
-- 12.x gives addons no combat log, so the caster comes from the aura's
-- sourceUnit in UNIT_AURA. Casters the client has no unit token for
-- (not targeted, no nameplate, not in your group) can't be named and
-- are skipped. Aura data is secret in combat, so combat is skipped too.
-- /sqol dbg prints why a buff was not thanked.
------------------------------------------------------------
local THANK_COOLDOWN = 300 -- seconds before the same player is thanked again

local thankedAt = {}
local eventFrame = CreateFrame("Frame")

-- Plain values only; nil is fine (a missing realm, for example).
local function SQOL_Plain(value)
    return value == nil or SQOL.CanUseValue(value)
end

local function SQOL_Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok or not SQOL_Plain(a) or not SQOL_Plain(b) then return nil end
    return a, b
end

local function SQOL_Enabled()
    return SQOL.IsForever and SQOL.DB and SQOL.DB.ThankBuffs
end

-- Open world: not in a dungeon, raid, battleground, arena or scenario.
function SQOL.BuffThanks_InOpenWorld()
    local ok, inInstance = pcall(IsInInstance)
    return ok and SQOL.CanUseValue(inInstance) and inInstance == false
end

-- "Name" or "Name-Realm" for another player, plus the name alone to put in
-- the thanks; nil (and why) for anyone else.
local function SQOL_PlayerName(unit)
    if not SQOL_Plain(unit) or type(unit) ~= "string" or unit == "" then
        return nil, "no caster unit"
    end
    if SQOL_Call(UnitIsPlayer, unit) ~= true then return nil, unit .. " is not a player" end
    if SQOL_Call(UnitIsUnit, unit, "player") ~= false then return nil, unit .. " is you" end
    local name, realm = SQOL_Call(UnitName, unit)
    if type(name) ~= "string" or name == "" then return nil, unit .. " has no readable name" end
    if type(realm) == "string" and realm ~= "" then
        return name .. "-" .. realm, name
    end
    return name, name
end

local function SQOL_Thank(name)
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if type(send) ~= "function" then
        SQOL.dprint("BuffThanks -> No chat API in this client")
        return
    end
    local ok, err = pcall(send, string.format(SQOL.L["thx for the buff, %s!"], name), "EMOTE")
    SQOL.dprint("BuffThanks -> Emote to", name, ok and "sent" or tostring(err))
end

local function SQOL_OnAuraAdded(aura)
    if type(aura) ~= "table" then return end
    local helpful, source = aura.isHelpful, aura.sourceUnit
    if not SQOL.CanUseValue(helpful) or helpful ~= true then return end
    local spell = SQOL_Plain(aura.name) and tostring(aura.name) or "?"
    local name, shortOrWhy = SQOL_PlayerName(source)
    if not name then
        SQOL.dprint("BuffThanks -> Skipped", spell .. ":", shortOrWhy)
        return
    end

    local now = GetTime()
    if thankedAt[name] and now - thankedAt[name] < THANK_COOLDOWN then
        SQOL.dprint("BuffThanks -> Already thanked", name, "in the last 5 minutes")
        return
    end
    thankedAt[name] = now
    SQOL.dprint("BuffThanks -> Thanking", name, "for", spell)
    SQOL_Thank(shortOrWhy)
end

eventFrame:SetScript("OnEvent", function(_, _, unit, updateInfo)
    if unit ~= "player" or not SQOL_Enabled() then return end
    if type(updateInfo) ~= "table" or not SQOL_Plain(updateInfo.isFullUpdate) then return end
    -- A full update (login, zoning) lists auras you already had.
    if updateInfo.isFullUpdate or type(updateInfo.addedAuras) ~= "table" then return end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        SQOL.dprint("BuffThanks -> Skipped: in combat")
        return
    end
    if not SQOL.BuffThanks_InOpenWorld() then
        SQOL.dprint("BuffThanks -> Skipped: in an instance")
        return
    end
    for _, aura in ipairs(updateInfo.addedAuras) do
        SQOL_OnAuraAdded(aura)
    end
end)

-- Listens to your own auras only while the option is on.
function SQOL.BuffThanks_OnOptionChanged()
    if SQOL_Enabled() then
        if type(eventFrame.RegisterUnitEvent) == "function" then
            pcall(eventFrame.RegisterUnitEvent, eventFrame, "UNIT_AURA", "player")
        else
            pcall(eventFrame.RegisterEvent, eventFrame, "UNIT_AURA")
        end
    else
        eventFrame:UnregisterEvent("UNIT_AURA")
        SQOL.TableWipe(thankedAt)
    end
end

local _, SQOL = ...

------------------------------------------------------------
-- Thank players who buff you (WoW Forever): when another player puts a
-- helpful aura on you in the open world, send an emote line that thanks
-- them ("Me thx for the buff, Healbot!").
-- The game only lets a key press or click send chat, emotes included
-- (sent straight from UNIT_AURA it is blocked as 'UNKNOWN()'). So the
-- thanks waits for your next key press, one line per press, and is
-- dropped if no key is pressed within a minute. Chat lockdown (boss
-- fights, rated PvP) drops it too.
-- 12.x gives addons no combat log, so the caster comes from the aura's
-- sourceUnit in UNIT_AURA. Casters the client has no unit token for
-- (not targeted, no nameplate, not in your group) can't be named and
-- are skipped. Aura data is secret in combat, so combat is skipped too.
-- Compare absolute expiration times by aura instance. A full scan only
-- establishes a baseline. /sqol dbg explains refresh and queue decisions.
------------------------------------------------------------
local THANK_COOLDOWN = 300 -- seconds before the same player is thanked again
local QUEUE_TIMEOUT = 60    -- seconds a thanks waits for a key press

local thankedAt = {}
local queue = {}            -- { key = "Healbot-Realm", name = "Healbot", at = ... }
local expirations = {}      -- Only readable, timed buffs on the player.
local eventFrame = CreateFrame("Frame")
-- Shown only while a thanks waits. It lets every key through to the game
-- and only borrows the key press to send the line.
local keyFrame = CreateFrame("Frame", nil, UIParent)
keyFrame:Hide()
keyFrame:EnableKeyboard(true)
if type(keyFrame.SetPropagateKeyboardInput) == "function" then
    pcall(keyFrame.SetPropagateKeyboardInput, keyFrame, true)
end

local function SQOL_Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok or not SQOL.CanUseValue(a) or not SQOL.CanUseValue(b) then return nil end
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

local function SQOL_CanThank()
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        SQOL.dprint("BuffThanks -> Skipped: in combat")
        return false
    end
    if not SQOL.BuffThanks_InOpenWorld() then
        SQOL.dprint("BuffThanks -> Skipped: in an instance")
        return false
    end
    return true
end

-- "Name" or "Name-Realm" for another player, plus the name alone to put in
-- the thanks; nil (and why) for anyone else.
local function SQOL_PlayerName(unit)
    if not SQOL.CanUseValue(unit) or type(unit) ~= "string" or unit == "" then
        return nil, "no caster unit"
    end
    local isPlayer = SQOL_Call(UnitIsPlayer, unit)
    if isPlayer == false then return nil, unit .. " is not a player" end
    local isSelf = SQOL_Call(UnitIsUnit, unit, "player")
    if isPlayer ~= true or isSelf == nil then return nil, "cannot identify " .. unit end
    if isSelf then return nil, unit .. " is you" end
    local name, realm = SQOL_Call(UnitName, unit)
    if type(name) ~= "string" or name == "" then return nil, unit .. " has no readable name" end
    if type(realm) == "string" and realm ~= "" then
        return name .. "-" .. realm, name
    end
    return name, name
end

local function SQOL_ChatLocked()
    local locked = C_ChatInfo and SQOL_Call(C_ChatInfo.InChatMessagingLockdown)
    return locked == true
end

local function SQOL_Send(name)
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if type(send) ~= "function" then
        SQOL.dprint("BuffThanks -> No chat API in this client")
        return
    end
    if SQOL_ChatLocked() then
        SQOL.dprint("BuffThanks -> Chat is locked down, not thanking", name)
        return
    end
    local ok, result = pcall(send, string.format(SQOL.L["thx for the buff, %s!"], name), "EMOTE")
    local readable = SQOL.CanUseValue(result)
    if not ok or not readable or result == false then
        SQOL.dprint("BuffThanks -> Emote failed for", name, readable and tostring(result) or "?")
        return false
    end
    SQOL.dprint("BuffThanks -> Emote to", name, "sent")
    return true
end

local function SQOL_DropExpired(now)
    while queue[1] and now - queue[1].at > QUEUE_TIMEOUT do
        SQOL.dprint("BuffThanks -> No key pressed within a minute, dropped", queue[1].key)
        table.remove(queue, 1)
    end
end

-- Runs inside a key press, the only time the game lets addons send chat.
keyFrame:SetScript("OnKeyDown", function(self)
    -- A key press may come after combat starts or the player zones in.
    if not SQOL_CanThank() then
        SQOL.TableWipe(queue)
        self:Hide()
        return
    end
    SQOL_DropExpired(GetTime())
    local entry = table.remove(queue, 1)
    if entry and SQOL_Send(entry.name) then
        thankedAt[entry.key] = GetTime()
    end
    if not queue[1] then self:Hide() end
end)

local function SQOL_Thank(aura, spell)
    local name, shortOrWhy = SQOL_PlayerName(aura.sourceUnit)
    if not name then
        SQOL.dprint("BuffThanks -> Skipped", spell .. ":", shortOrWhy)
        return
    end

    local now = GetTime()
    if thankedAt[name] and now - thankedAt[name] < THANK_COOLDOWN then
        SQOL.dprint("BuffThanks -> Already thanked", name, "in the last 5 minutes, skipped", spell)
        return
    end
    SQOL_DropExpired(now)
    for _, entry in ipairs(queue) do
        if entry.key == name then
            SQOL.dprint("BuffThanks -> Already queued for", name, "skipped", spell)
            return
        end
    end
    queue[#queue + 1] = { key = name, name = shortOrWhy, at = now }
    keyFrame:Show()
    SQOL.dprint("BuffThanks -> Waiting for a key press to thank", name, "for", spell)
end

local function SQOL_Number(value)
    if SQOL.CanUseValue(value) and type(value) == "number" then return value end
end

local function SQOL_Observe(aura, mode, id)
    if not SQOL.CanUseTable(aura) then
        if id then expirations[id] = nil end
        SQOL.dprint("BuffThanks -> Skipped unreadable aura", id or "?")
        return
    end
    id = id or SQOL_Number(aura.auraInstanceID)
    local previous = id and expirations[id]
    if id then expirations[id] = nil end
    if not SQOL.CanUseValue(aura.isHelpful) then
        SQOL.dprint("BuffThanks -> Skipped protected aura", id or "?")
        return
    end
    if aura.isHelpful ~= true then return end
    local expires = SQOL_Number(aura.expirationTime)
    if id and expires and expires > 0 then expirations[id] = expires end
    if mode == "baseline" then return end

    local spell = SQOL.CanUseValue(aura.name) and type(aura.name) == "string" and aura.name or "?"
    if mode == "updated" then
        if not expires or expires <= 0 then
            SQOL.dprint("BuffThanks -> No readable expiration for", spell)
            return
        elseif not previous then
            SQOL.dprint("BuffThanks -> No previous expiration for", spell)
            return
        elseif expires <= previous then
            SQOL.dprint("BuffThanks -> Not extended", spell)
            return
        end
        SQOL.dprint("BuffThanks -> Refreshed", spell)
    end
    SQOL_Thank(aura, spell)
end

-- Login, zoning and combat may hide changes. Never thank for the scan itself.
local function SQOL_ScanBuffs()
    SQOL.TableWipe(expirations)
    local lookup = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not SQOL_CanThank() or type(lookup) ~= "function" then return end
    for index = 1, 255 do
        local aura = SQOL_Call(lookup, "player", index, "HELPFUL")
        if not aura then break end
        SQOL_Observe(aura, "baseline")
    end
    SQOL.dprint("BuffThanks -> Recorded current buffs without thanking")
end

eventFrame:SetScript("OnEvent", function(_, event, unit, updateInfo)
    if not SQOL_Enabled() then return end
    if event ~= "UNIT_AURA" then return SQOL_ScanBuffs() end
    if unit ~= "player" then return end
    if not SQOL.CanUseTable(updateInfo) or not SQOL.CanUseValue(updateInfo.isFullUpdate)
        or updateInfo.isFullUpdate then
        return SQOL_ScanBuffs()
    end
    if not SQOL_CanThank() then
        SQOL.TableWipe(expirations)
        return
    end
    if SQOL.CanUseTable(updateInfo.removedAuraInstanceIDs) then
        for _, id in ipairs(updateInfo.removedAuraInstanceIDs) do
            if SQOL_Number(id) then expirations[id] = nil end
        end
    end
    if SQOL.CanUseTable(updateInfo.addedAuras) then
        for _, aura in ipairs(updateInfo.addedAuras) do
            SQOL_Observe(aura, "added")
        end
    end
    if SQOL.CanUseTable(updateInfo.updatedAuraInstanceIDs) then
        local lookup = C_UnitAuras and C_UnitAuras.GetAuraDataByAuraInstanceID
        for _, id in ipairs(updateInfo.updatedAuraInstanceIDs) do
            if SQOL_Number(id) then
                SQOL_Observe(SQOL_Call(lookup, "player", id), "updated", id)
            else
                SQOL.dprint("BuffThanks -> Skipped protected aura ID")
            end
        end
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
        eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
        eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        SQOL_ScanBuffs()
    else
        eventFrame:UnregisterEvent("UNIT_AURA")
        eventFrame:UnregisterEvent("PLAYER_ENTERING_WORLD")
        eventFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
        SQOL.TableWipe(expirations)
        SQOL.TableWipe(thankedAt)
        SQOL.TableWipe(queue)
        keyFrame:Hide()
    end
end

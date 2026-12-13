local _, SQOL = ...
local L = SQOL.L

------------------------------------------------------------
-- Equip upgrades (Retail and WoW Forever): when armor or a weapon lands in
-- your bags (loot, quest reward, mail, vendor) and it is an upgrade over what
-- you wear in that slot, a small window asks whether to equip it.
--
-- New items are found by item GUID: every bag scan remembers the GUIDs of
-- the armor and weapons it has seen, and so does every equipment change, so
-- moving items around or swapping gear never counts as new. The first scan
-- after login, /reload or turning the option on only records, and so does
-- everything that comes out of the bank.
--
-- The upgrade test:
-- * With Pawn loaded, Pawn decides (PawnIsItemAnUpgrade, the same check
--   behind its "+21% upgrade" tooltip lines and green bag arrows).
-- * Without Pawn: a higher item level; at the same item level, more armor
--   (armor) or more damage per second (weapons). A weapon only replaces one
--   of the same kind (two-hander, one-hander, shield/off-hand, ranged), and
--   armor never goes down an armor type (no cloth over your leather).
--   Trinkets are left out, since their effects can't be compared that way.
-- Both need an item you can wear now: C_PlayerInfo.CanUseItem and the
-- required level.
--
-- Combat: gear can't be swapped in combat, so the window waits until combat
-- ends and hides when combat starts. Bind-on-equip items say so in the
-- window; Blizzard's own confirm dialog (EQUIP_BIND) then appears when you
-- equip, and the item is only soulbound if you accept that one too.
-- /sqol dbg prints why an item was not offered.
------------------------------------------------------------
local QUIET_SECONDS = 3   -- after login/reload/enable: record bag contents only
local RETRY_SECONDS = 1   -- item data not loaded yet: look again
local MAX_RETRIES = 5

local ITEM_CLASS_WEAPON, ITEM_CLASS_ARMOR = 2, 4
local ARMOR_COSMETIC = 5
local BIND_ON_EQUIP = 2
local SLOT_MAINHAND, SLOT_OFFHAND, SLOT_RANGED = 16, 17, 18

-- Armor slots by inventory type. Shirts, tabards, bags and trinkets are left out.
local ARMOR_SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 },
    INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 },
    INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_CLOAK = { 15 },
}

-- Weapon kinds: a weapon only replaces one of the same kind (or an empty slot).
local WEAPON_KIND = {
    INVTYPE_2HWEAPON = "2h",
    INVTYPE_WEAPON = "1h", INVTYPE_WEAPONMAINHAND = "1h", INVTYPE_WEAPONOFFHAND = "1h",
    INVTYPE_SHIELD = "offhand", INVTYPE_HOLDABLE = "offhand",
    INVTYPE_RANGED = "ranged", INVTYPE_RANGEDRIGHT = "ranged",
    INVTYPE_THROWN = "ranged", INVTYPE_RELIC = "ranged",
}

local known = {}        -- item GUIDs already seen in bags or equipped
local retries = {}      -- item GUID -> tries while its data loads
local queue = {}        -- item GUIDs waiting to be offered
local current           -- the offer on screen
local quietUntil = 0
local bankOpen = false
local scanAfterCombat = false
local retryScheduled = false
local prompt
local eventFrame = CreateFrame("Frame")

local function SQOL_Enabled()
    return not SQOL.IsClassic and SQOL.DB and SQOL.DB.OfferUpgrades
end

-- Plain values only; nil is fine.
local function SQOL_Plain(value)
    return value == nil or SQOL.CanUseValue(value)
end

-- Every return value must be plain; nils in between are kept.
local function SQOL_Returns(ok, ...)
    if not ok then return nil end
    for i = 1, select("#", ...) do
        if not SQOL_Plain((select(i, ...))) then return nil end
    end
    return ...
end

local function SQOL_Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    return SQOL_Returns(pcall(fn, ...))
end

local function SQOL_InCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown() == true
end

local function SQOL_ItemApi(name)
    return (C_Item and C_Item[name]) or rawget(_G, name)
end

local function SQOL_ItemInfoInstant(item)
    local _, _, _, equipLoc, _, classID, subclassID = SQOL_Call(SQOL_ItemApi("GetItemInfoInstant"), item)
    return equipLoc, classID, subclassID
end

-- Item level, armor and DPS of a link; nil while the item data is not loaded.
local function SQOL_ItemScore(link)
    local name, _, _, baseLevel, minLevel, _, _, _, _, _, _, _, _, bindType =
        SQOL_Call(SQOL_ItemApi("GetItemInfo"), link)
    if type(name) ~= "string" then return nil end
    local level = SQOL_Call(SQOL_ItemApi("GetDetailedItemLevelInfo"), link)
    local stats = SQOL_Call(SQOL_ItemApi("GetItemStats"), link)
    stats = type(stats) == "table" and stats or {}
    return {
        level = tonumber(level) or tonumber(baseLevel) or 0,
        minLevel = tonumber(minLevel) or 0,
        bindType = bindType,
        armor = tonumber(stats.RESISTANCE0_NAME) or 0,
        dps = tonumber(stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT) or 0,
    }
end

local function SQOL_BagLocation(bag, slot)
    if not (ItemLocation and ItemLocation.CreateFromBagAndSlot) then return nil end
    local ok, location = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
    return ok and location or nil
end

local function SQOL_EquipLocation(slot)
    if not (ItemLocation and ItemLocation.CreateFromEquipmentSlot) then return nil end
    local ok, location = pcall(ItemLocation.CreateFromEquipmentSlot, ItemLocation, slot)
    return ok and location or nil
end

local function SQOL_GUID(location)
    if not location then return nil end
    if SQOL_Call(SQOL_ItemApi("DoesItemExist"), location) ~= true then return nil end
    local guid = SQOL_Call(SQOL_ItemApi("GetItemGUID"), location)
    return type(guid) == "string" and guid ~= "" and guid or nil
end

local function SQOL_EquippedLink(slot)
    local link = SQOL_Call(GetInventoryItemLink, "player", slot)
    return type(link) == "string" and link or nil
end

-- Bags 0-4 (the reagent bag never holds gear).
local function SQOL_ForEachBagSlot(fn)
    local numSlots = C_Container and C_Container.GetContainerNumSlots
    for bag = 0, (tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4) do
        for slot = 1, tonumber(SQOL_Call(numSlots, bag)) or 0 do
            if fn(bag, slot) then return end
        end
    end
end

-- Armor or a weapon worth looking at: its inventory type and the slots it can go in.
local function SQOL_GearSlots(equipLoc, classID, subclassID)
    if classID == ITEM_CLASS_ARMOR and subclassID == ARMOR_COSMETIC then return nil end
    if classID ~= ITEM_CLASS_ARMOR and classID ~= ITEM_CLASS_WEAPON then return nil end
    if ARMOR_SLOTS[equipLoc] then return ARMOR_SLOTS[equipLoc] end
    local kind = WEAPON_KIND[equipLoc]
    if kind == "ranged" then
        -- WoW Forever keeps the ranged slot; Retail bows and guns go in the main hand.
        if SQOL.IsForever then return { SLOT_RANGED } end
        if equipLoc == "INVTYPE_RANGED" or equipLoc == "INVTYPE_RANGEDRIGHT" then return { SLOT_MAINHAND } end
        return nil
    end
    if equipLoc == "INVTYPE_WEAPON" then
        if SQOL_Call(CanDualWield) == true then return { SLOT_MAINHAND, SLOT_OFFHAND } end
        return { SLOT_MAINHAND }
    end
    if equipLoc == "INVTYPE_WEAPONOFFHAND" then
        if SQOL_Call(CanDualWield) ~= true then return nil end
        return { SLOT_OFFHAND }
    end
    if kind == "offhand" then return { SLOT_OFFHAND } end
    if kind then return { SLOT_MAINHAND } end
    return nil
end

-- A two-hander (or a Retail bow or gun) in the main hand leaves no off-hand
-- slot to fill.
local function SQOL_UsableSlots(slots)
    local usable = {}
    local mainLink = SQOL_EquippedLink(SLOT_MAINHAND)
    local mainKind = mainLink and WEAPON_KIND[(SQOL_ItemInfoInstant(mainLink))]
    for _, slot in ipairs(slots) do
        if slot ~= SLOT_OFFHAND or (mainKind ~= "2h" and mainKind ~= "ranged") then
            usable[#usable + 1] = slot
        end
    end
    return usable[1] and usable or nil
end

-- The equipped item can be compared with the new one (same weapon kind,
-- armor type not going down).
local function SQOL_Comparable(equipLoc, subclassID, wornLink)
    local wornLoc, wornClass, wornSubclass = SQOL_ItemInfoInstant(wornLink)
    local kind = WEAPON_KIND[equipLoc]
    if kind then
        return WEAPON_KIND[wornLoc] == kind
    end
    -- Cloth, leather, mail, plate (1-4). Cloaks are cloth for everyone.
    if equipLoc ~= "INVTYPE_CLOAK" and wornClass == ITEM_CLASS_ARMOR
        and type(subclassID) == "number" and type(wornSubclass) == "number"
        and subclassID >= 1 and subclassID <= 4 and wornSubclass >= 1 and wornSubclass <= 4 then
        return subclassID >= wornSubclass
    end
    return true
end

local function SQOL_Better(new, worn)
    if new.level ~= worn.level then return new.level > worn.level end
    if new.armor ~= worn.armor then return new.armor > worn.armor end
    return new.dps > worn.dps
end

-- Pawn's verdict: false (not an upgrade), "pending" (Pawn has no stats for
-- it yet), a table (upgrade) or nil (Pawn not available).
local function SQOL_PawnVerdict(link)
    if type(PawnIsReady) ~= "function" or type(PawnGetItemData) ~= "function"
        or type(PawnIsItemAnUpgrade) ~= "function" then
        return nil
    end
    local okReady, ready = pcall(PawnIsReady)
    if not okReady or not ready then return nil end
    local okItem, item = pcall(PawnGetItemData, link)
    if not okItem then return nil end
    if type(item) ~= "table" then return false end
    if item.Link == nil then return "pending" end
    local okUpgrade, upgrades = pcall(PawnIsItemAnUpgrade, item)
    if not okUpgrade then return nil end
    if type(upgrades) ~= "table" or type(upgrades[1]) ~= "table" then return false end
    local best = upgrades[1]
    for _, upgrade in ipairs(upgrades) do
        if type(upgrade) == "table" and (tonumber(upgrade.PercentUpgrade) or 0) > (tonumber(best.PercentUpgrade) or 0) then
            best = upgrade
        end
    end
    return {
        percent = tonumber(best.PercentUpgrade) or 0,
        scale = tostring(best.LocalizedScaleName or best.ScaleName or "?"),
        existing = best.ExistingItemLink,
    }
end

local function SQOL_ItemID(link)
    return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

-- Is the item in this bag slot an upgrade? Returns the offer, false (and
-- why), or "pending" while its data is still loading.
function SQOL.UpgradePrompt_Evaluate(bag, slot)
    local info = SQOL_Call(C_Container and C_Container.GetContainerItemInfo, bag, slot)
    if type(info) ~= "table" or type(info.hyperlink) ~= "string" then return false, "no item" end
    local link, itemID = info.hyperlink, info.itemID
    local equipLoc, classID, subclassID = SQOL_ItemInfoInstant(itemID or link)
    local slots = SQOL_GearSlots(equipLoc, classID, subclassID)
    if not slots then return false, "not armor or a weapon for a slot" end
    slots = SQOL_UsableSlots(slots)
    if not slots then return false, "your two-hander leaves no off-hand slot" end

    local new = SQOL_ItemScore(link)
    if not new then return "pending" end
    local playerLevel = tonumber(SQOL_Call(UnitLevel, "player")) or 0
    if new.minLevel > playerLevel then return false, "requires level " .. new.minLevel end
    local canUse = C_PlayerInfo and C_PlayerInfo.CanUseItem
    if type(canUse) == "function" and itemID and SQOL_Call(canUse, itemID) == false then
        return false, "you can't wear it"
    end

    local offer = {
        link = link,
        icon = info.iconFileID,
        bindsOnEquip = info.isBound == false and new.bindType == BIND_ON_EQUIP,
    }

    local pawn = SQOL_PawnVerdict(link)
    if pawn == "pending" then return "pending" end
    if pawn == false then return false, "Pawn: not an upgrade" end
    if pawn then
        offer.pawn = pawn
        local existingID = SQOL_ItemID(pawn.existing)
        for _, slotID in ipairs(slots) do
            local worn = SQOL_EquippedLink(slotID)
            if not worn or (existingID and SQOL_ItemID(worn) == existingID) then
                offer.slot, offer.worn = slotID, worn
                break
            end
        end
        offer.slot = offer.slot or slots[1]
        return offer
    end

    -- No Pawn: the weakest comparable item in the slots it fits, or an empty slot.
    local weakest
    for _, slotID in ipairs(slots) do
        local wornLink = SQOL_EquippedLink(slotID)
        if not wornLink then
            offer.slot, offer.worn, offer.wornScore = slotID, nil, nil
            offer.score = new
            return offer
        end
        if SQOL_Comparable(equipLoc, subclassID, wornLink) then
            local worn = SQOL_ItemScore(wornLink)
            if worn and (not weakest or SQOL_Better(weakest.score, worn)) then
                weakest = { slot = slotID, link = wornLink, score = worn }
            end
        end
    end
    if not weakest then return false, "nothing comparable equipped" end
    if not SQOL_Better(new, weakest.score) then return false, "not better than " .. weakest.link end
    offer.slot, offer.worn, offer.wornScore, offer.score = weakest.slot, weakest.link, weakest.score, new
    return offer
end

------------------------------------------------------------
-- Bag scanning
------------------------------------------------------------
local function SQOL_RememberEquipped()
    for slot = 1, 19 do
        local guid = SQOL_GUID(SQOL_EquipLocation(slot))
        if guid then known[guid] = true end
    end
end

local SQOL_ShowNext

local function SQOL_ScheduleRetry()
    if retryScheduled or not (C_Timer and C_Timer.After) then return end
    retryScheduled = true
    C_Timer.After(RETRY_SECONDS, function()
        retryScheduled = false
        SQOL.UpgradePrompt_Scan()
    end)
end

-- Looks for armor and weapons that were not in your bags before. With
-- record set (or right after login, or at the bank) it only remembers them.
function SQOL.UpgradePrompt_Scan(record)
    if not SQOL_Enabled() then return end
    if SQOL_InCombat() then
        scanAfterCombat = true
        return
    end
    record = record or bankOpen or GetTime() < quietUntil
    local getID = C_Container and C_Container.GetContainerItemID
    local found, retry = false, false
    SQOL_ForEachBagSlot(function(bag, slot)
        local itemID = SQOL_Call(getID, bag, slot)
        if not itemID then return end
        -- Remember all armor and weapons, also ones you can't use yet.
        local _, classID = SQOL_ItemInfoInstant(itemID)
        if classID ~= ITEM_CLASS_ARMOR and classID ~= ITEM_CLASS_WEAPON then return end
        local guid = SQOL_GUID(SQOL_BagLocation(bag, slot))
        if not guid or known[guid] then return end
        if record then
            known[guid] = true
            return
        end
        local offer, why = SQOL.UpgradePrompt_Evaluate(bag, slot)
        if offer == "pending" then
            retries[guid] = (retries[guid] or 0) + 1
            if retries[guid] < MAX_RETRIES then
                retry = true
                return
            end
            why = "item data did not load"
            offer = false
        end
        known[guid], retries[guid] = true, nil
        if offer then
            queue[#queue + 1] = guid
            found = true
            SQOL.dprint("UpgradePrompt -> Upgrade:", offer.link)
        else
            SQOL.dprint("UpgradePrompt -> Not offered:", tostring(itemID), why)
        end
    end)
    if retry then SQOL_ScheduleRetry() end
    if found then SQOL_ShowNext() end
end

local function SQOL_FindGUID(guid)
    local foundBag, foundSlot
    SQOL_ForEachBagSlot(function(bag, slot)
        if SQOL_GUID(SQOL_BagLocation(bag, slot)) == guid then
            foundBag, foundSlot = bag, slot
            return true
        end
    end)
    return foundBag, foundSlot
end

------------------------------------------------------------
-- The window
------------------------------------------------------------
local function SQOL_Reason(offer)
    if offer.pawn then
        if offer.pawn.percent >= 100 or offer.pawn.percent <= 0 then
            return string.format(L["Upgrade for %s"], offer.pawn.scale)
        end
        return string.format(L["+%d%% upgrade for %s"], math.floor(offer.pawn.percent * 100 + 0.5), offer.pawn.scale)
    end
    local new, worn = offer.score, offer.wornScore
    if not worn then return L["Fills an empty slot"] end
    if new.level ~= worn.level then
        return string.format(L["Item level %d (you wear %d)"], new.level, worn.level)
    end
    if new.armor ~= worn.armor then
        return string.format(L["Armor %d (you wear %d)"], new.armor, worn.armor)
    end
    return string.format(L["Damage per second %.1f (you wear %.1f)"], new.dps, worn.dps)
end

local function SQOL_Close()
    current = nil
    if prompt then prompt:Hide() end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.3, function() SQOL_ShowNext() end)
    end
end

function SQOL.UpgradePrompt_Accept()
    local offer = current
    if not offer then return end
    if SQOL_InCombat() then return end -- the window hides in combat; just in case
    -- Equipment and Pawn's verdict can change while the prompt is open.
    local bag, slot = SQOL_FindGUID(offer.guid)
    local checked = bag and SQOL.UpgradePrompt_Evaluate(bag, slot)
    if type(checked) == "table" and checked.slot == offer.slot and checked.link == offer.link
        and checked.bindsOnEquip == offer.bindsOnEquip then
        local equip = SQOL_ItemApi("EquipItemByName")
        local ok, err = pcall(equip, offer.link, offer.slot)
        SQOL.dprint("UpgradePrompt -> Equip", offer.link, "in slot", offer.slot, ok and "sent" or tostring(err))
    end
    SQOL_Close()
end

function SQOL.UpgradePrompt_Decline()
    SQOL_Close()
end

local function SQOL_CreatePrompt()
    local frame = CreateFrame("Frame", "SQOL_UpgradePrompt", UIParent, "BackdropTemplate")
    frame:Hide()
    frame:SetSize(340, 150)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 180)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    frame:SetBackdropColor(0.025, 0.045, 0.04, 0.97)
    frame:SetBackdropBorderColor(0.28, 0.60, 0.43, 1)

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", frame, "TOP", 0, -14)
    title:SetText(L["Equip this upgrade?"])

    -- The icon shows the item tooltip.
    local iconButton = CreateFrame("Button", nil, frame)
    iconButton:SetSize(36, 36)
    iconButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -38)
    frame.icon = iconButton:CreateTexture(nil, "ARTWORK")
    frame.icon:SetAllPoints()
    iconButton:SetScript("OnEnter", function(self)
        if not current then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        pcall(GameTooltip.SetHyperlink, GameTooltip, current.link)
        GameTooltip:Show()
    end)
    iconButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

    frame.item = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.item:SetPoint("TOPLEFT", iconButton, "TOPRIGHT", 10, 0)
    frame.item:SetWidth(266)
    frame.item:SetJustifyH("LEFT")
    frame.item:SetWordWrap(false)

    frame.reason = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.reason:SetPoint("TOPLEFT", frame.item, "BOTTOMLEFT", 0, -4)
    frame.reason:SetWidth(266)
    frame.reason:SetJustifyH("LEFT")
    frame.reason:SetTextColor(0.45, 1, 0.66)

    frame.bind = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.bind:SetPoint("TOPLEFT", iconButton, "BOTTOMLEFT", 0, -8)
    frame.bind:SetWidth(308)
    frame.bind:SetJustifyH("LEFT")
    frame.bind:SetTextColor(1, 0.6, 0.2)

    local yes = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    yes:SetSize(110, 24)
    yes:SetPoint("BOTTOMRIGHT", frame, "BOTTOM", -6, 14)
    yes:SetText(rawget(_G, "YES") or "Yes")
    yes:SetScript("OnClick", function() SQOL.UpgradePrompt_Accept() end)
    frame.yes = yes

    local no = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    no:SetSize(110, 24)
    no:SetPoint("BOTTOMLEFT", frame, "BOTTOM", 6, 14)
    no:SetText(rawget(_G, "NO") or "No")
    no:SetScript("OnClick", function() SQOL.UpgradePrompt_Decline() end)
    frame.no = no

    -- Escape closes it like No.
    if type(UISpecialFrames) == "table" then
        table.insert(UISpecialFrames, "SQOL_UpgradePrompt")
    end
    -- (Hiding the whole UI with Alt+Z leaves it shown, so that is no answer.)
    frame:SetScript("OnHide", function(self)
        if current and not self:IsShown() then SQOL_Close() end
    end)
    return frame
end

-- Shows the next queued upgrade, checked again against what you wear now.
SQOL_ShowNext = function()
    if current or not SQOL_Enabled() or SQOL_InCombat() then return end
    while #queue > 0 do
        local guid = table.remove(queue, 1)
        local bag, slot = SQOL_FindGUID(guid)
        local offer = bag and SQOL.UpgradePrompt_Evaluate(bag, slot)
        if type(offer) == "table" then
            offer.guid = guid
            current = offer
            prompt = prompt or SQOL_CreatePrompt()
            prompt.icon:SetTexture(offer.icon)
            prompt.item:SetText(offer.link)
            prompt.reason:SetText(SQOL_Reason(offer))
            prompt.bind:SetText(offer.bindsOnEquip
                and L["Binds when equipped: equipping makes it soulbound. The game asks you to confirm first."] or "")
            prompt:SetHeight(offer.bindsOnEquip and 150 or 120)
            prompt:Show()
            return
        end
        SQOL.dprint("UpgradePrompt -> No longer an upgrade or gone:", guid)
    end
end

function SQOL.UpgradePrompt_Current()
    return current
end

------------------------------------------------------------
-- Events
------------------------------------------------------------
local function SQOL_StartQuiet()
    quietUntil = GetTime() + QUIET_SECONDS
    SQOL_RememberEquipped()
    SQOL.UpgradePrompt_Scan(true)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    if not SQOL_Enabled() then return end
    if event == "BAG_UPDATE_DELAYED" then
        SQOL.UpgradePrompt_Scan()
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        SQOL_RememberEquipped()
    elseif event == "PLAYER_ENTERING_WORLD" then
        local isLogin, isReload = ...
        if isLogin or isReload then SQOL_StartQuiet() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- Put the offer back in line and wait for combat to end.
        if current then
            table.insert(queue, 1, current.guid)
            current = nil
            if prompt then prompt:Hide() end
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if scanAfterCombat then
            scanAfterCombat = false
            SQOL.UpgradePrompt_Scan()
        end
        SQOL_ShowNext()
    elseif event == "BANKFRAME_OPENED" then
        bankOpen = true
    elseif event == "BANKFRAME_CLOSED" then
        -- Record what came out of the bank before it counts as new.
        SQOL.UpgradePrompt_Scan(true)
        bankOpen = false
    end
end)

local EVENTS = { "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }

-- Listens to bag changes only while the option is on.
function SQOL.UpgradePrompt_OnOptionChanged()
    if SQOL_Enabled() then
        for _, event in ipairs(EVENTS) do
            pcall(eventFrame.RegisterEvent, eventFrame, event)
        end
        SQOL_StartQuiet()
    else
        for _, event in ipairs(EVENTS) do
            pcall(eventFrame.UnregisterEvent, eventFrame, event)
        end
        SQOL.TableWipe(known)
        SQOL.TableWipe(retries)
        SQOL.TableWipe(queue)
        bankOpen, scanAfterCombat = false, false
        if current then
            current = nil
            if prompt then prompt:Hide() end
        end
    end
end

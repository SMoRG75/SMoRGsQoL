------------------------------------------------------------
-- SMoRGsQoL - Options list and the Settings (Interface -> AddOns) page
-- Slash commands are kept as-is in SMoRGsQoL.lua.
------------------------------------------------------------

local ADDON_NAME, SQOL = ...
ADDON_NAME = ADDON_NAME or "SMoRGsQoL"
SQOL = SQOL or {}
local L = SQOL.L

------------------------------------------------------------
-- Option list, shared by the options popup, the launcher and the slash commands
------------------------------------------------------------
-- kind defaults to "checkbox"; "dropdown" entries list their values.
-- Stable section IDs survive locale changes. Icons index the options texture sheet.
-- An entry with isAvailable is left out when it returns false.

-- Auto-track needs the questID-based watch API (Retail and WoW Forever).
local function SQOL_HasQuestWatchAPI()
    return C_QuestLog and type(C_QuestLog.AddQuestWatch) == "function"
        and type(C_QuestLog.GetQuestWatchType) == "function"
        and type(C_QuestLog.IsQuestTask) == "function"
        and type(C_QuestLog.IsWorldQuest) == "function"
end

-- Classic unit tooltips and nameplates carry no quest objective data.
local function SQOL_HasNameplateQuestData()
    return not SQOL.IsClassic
end

-- Classic Era and TBC have no group finder queue pop.
local function SQOL_HasLFGProposal()
    return SQOL.HasLFGQueue
end

local function SQOL_HasStatusTrackingBars()
    return rawget(_G, "StatusTrackingBarManager") ~= nil
        and rawget(_G, "StatusTrackingBarInfo") ~= nil
end

local function SQOL_HasTooltipDataProcessor()
    return rawget(_G, "TooltipDataProcessor") ~= nil
end

-- The quest frame and gossip quest APIs (every client so far).
local function SQOL_HasQuestAutomationAPI()
    return type(AcceptQuest) == "function" and type(CompleteQuest) == "function"
        and type(GetQuestReward) == "function"
end

-- Wowhead links go on the world map's quest log (Retail and WoW Forever)
-- or on the quest log window (Classic).
local function SQOL_HasQuestLogFrame()
    return rawget(_G, "WorldMapFrame") ~= nil or rawget(_G, "QuestLogFrame") ~= nil
end

-- Classic hunters' minimum range (the 5-8 yd dead zone) makes the distance
-- unreliable there, so the range icon is Retail and WoW Forever only.
local function SQOL_HasReliableRange()
    return not SQOL.IsClassic
end

SQOL.OptionSections = {
    {
        id = "quests", title = L["Quests"], icon = 0,
        columns = 2,
        options = {
            { key = "AdventureRecap", group = L["Progress"], label = L["Adventure Recap"],
              tooltip = L["Record quests, reputation gains and playtime per character. Open with /sqol recap. Reload continues the session; a new login starts another. No automatic popups."] },
            { key = "AutoTrack", group = L["Progress"], label = L["Auto-track newly accepted quests"],
              tooltip = L["Automatically track newly accepted quests in the objective tracker."],
              isAvailable = SQOL_HasQuestWatchAPI },
            { key = "ColorProgress", group = L["Progress"], label = L["Color quest progress"],
              tooltip = L["Colorize quest and scenario progress messages, the current count of quest objectives in the objective tracker, and quest objective counts on nameplates (red → yellow → green)."] },
            { key = "SmartQuestRadar", group = L["Progress"], label = L["Smart Quest Radar"],
              tooltip = L["Mark relevant nameplates with a quest icon and up to three unfinished objectives. Uses readable tooltip data for your active quests. Replaces objective counts while enabled; unavailable data is hidden."],
              isAvailable = SQOL_HasNameplateQuestData },
            { key = "MarkForeverQuests", group = L["Progress"], label = L["Mark new WoW Forever quests"],
              tooltip = L["Show a small blue star on quests that are new in WoW Forever and were not in the original game: in quest giver lists, next to the title of the quest text, on the quest buttons in the quest log and the objective tracker and on the world map's quest pins. New quests are recognized by their quest ID, which is far higher than the original quests'."],
              isAvailable = function() return SQOL.IsForever end },
            { key = "ShowNameplateObjectives", group = L["Progress"], label = L["Show objective counts on nameplates"],
              tooltip = L["Show quest objective counts (e.g., 0/10) above relevant nameplates."],
              isAvailable = SQOL_HasNameplateQuestData },
            { key = "QuestCompleteSound", group = L["Sounds"], label = L["Quest completion sound"],
              tooltip = L["Play a sound when a quest is ready to turn in (or done for bonus/world quests)."] },
            { key = "QuestObjectiveSound", group = L["Sounds"], label = L["Quest objective completion sound"],
              tooltip = L["Play a worker voice line when one objective is completed but the quest is not yet done."] },
            { key = "QuestSoundProfile", group = L["Sounds"], label = L["Quest sound profile"], kind = "dropdown",
              tooltip = L["Choose the worker voice used for objective and full quest completion."],
              values = {
                  { value = "Horde", label = SQOL.QuestSoundProfiles.Horde.label },
                  { value = "Alliance", label = SQOL.QuestSoundProfiles.Alliance.label },
              } },
            { key = "AutoAcceptQuests", group = L["Automation"], label = L["Accept regular quests automatically"],
              tooltip = L["Accept quests from quest givers without clicking. Skips quests shared by other players, quests that flag you for PvP and low-level quests (unless the minimap shows them)."],
              isAvailable = SQOL_HasQuestAutomationAPI },
            { key = "AutoAcceptDailyQuests", group = L["Automation"], label = L["Accept daily quests automatically"],
              tooltip = L["Accept daily quests from quest givers without clicking."],
              isAvailable = SQOL_HasQuestAutomationAPI },
            { key = "AutoAcceptWeeklyQuests", group = L["Automation"], label = L["Accept weekly quests automatically"],
              tooltip = L["Accept weekly quests from quest givers without clicking."],
              isAvailable = SQOL_HasQuestAutomationAPI },
            { key = "AutoTurnInQuests", group = L["Automation"], label = L["Turn in completed quests automatically"],
              tooltip = L["Turn in completed quests at quest givers. Stops when you have to choose a reward, or when the quest takes money, currency or items that are not quest items."],
              isAvailable = SQOL_HasQuestAutomationAPI },
            { key = "QuestAutomationRequireKey", group = L["Automation"], label = L["Require override key for quest automation"],
              tooltip = L["On: quests are only automated while you hold the override key. Off: quests are automated unless you hold the override key."],
              isAvailable = SQOL_HasQuestAutomationAPI },
            { key = "QuestAutomationKey", group = L["Automation"], label = L["Quest automation override key"], kind = "dropdown",
              tooltip = L["The key that pauses quest automation, or that you hold to automate when the override key is required."],
              isAvailable = SQOL_HasQuestAutomationAPI,
              values = {
                  { value = "SHIFT", label = L["SHIFT"] },
                  { value = "ALT", label = L["ALT"] },
                  { value = "CONTROL", label = L["CONTROL"] },
                  { value = "CMD", label = L["CMD (MAC)"] },
              } },
        },
    },
    {
        id = "character", title = L["Character"], icon = 1,
        options = {
            { key = "ShowItemLevel", group = L["Player frame"], label = L["Show item level on PlayerFrame"],
              tooltip = L["Show your equipped item level on the player frame, independently of movement speed."] },
            { key = "ShowMovementSpeed", group = L["Player frame"], label = L["Show movement speed on PlayerFrame"],
              tooltip = L["Show movement speed on the player frame, independently of item level."] },
            { key = "OfferUpgrades", group = L["Equipment"], label = L["Offer to equip upgrades"],
              tooltip = L["When armor or a weapon that is an upgrade over what you wear lands in your bags, ask whether to equip it. With Pawn installed, Pawn decides what is an upgrade. Without it: a higher item level, or at the same item level more armor or damage per second. Waits until combat ends. Bind-on-equip items say so, and the game asks you to confirm before they become soulbound."],
              isAvailable = function() return not SQOL.IsClassic end },
        },
    },
    {
        id = "reputation", title = L["Reputation & XP"], icon = 2,
        options = {
            { key = "ColorStatusBarProgress", group = L["Progress"], label = L["Color XP/reputation numbers"],
              tooltip = L["Colorize the current XP/reputation number (red → yellow → green), with outlined text, and show the percentage remaining after the total. XP also shows your rested XP (Retail and WoW Forever), and reputation its current standing. Labels and maximum values stay white; bar colors stay unchanged. Independent of quest progress colors."],
              isAvailable = SQOL_HasStatusTrackingBars },
            { key = "RepWatch", group = L["Progress"], label = L["Auto-watch reputation gains"],
              tooltip = L["When a faction reputation changes, automatically switch your watched faction to the one that changed."] },
            { key = "RepMemory", group = L["Progress"], label = L["Return to preferred reputation"],
              tooltip = L["Save your watched faction with /sqol repfocus. With auto-watch enabled, return to it after 10 seconds without new reputation gains. Changing the watched faction cancels the pending return. Saved per character."] },
            { key = "ShowRepGains", group = L["Floating text"], label = L["Floating reputation gains"],
              tooltip = L["Show reputation gains as simple green text near your character that floats upward and fades out. Independent of auto-watch."] },
            { key = "ShowSkillGains", group = L["Floating text"], label = L["Floating skill gains"],
              tooltip = L["Show skill increases, such as professions and weapon skills, as simple blue text near your character that floats upward and fades out, with your new skill level."] },
            { key = "CombatBanter", group = L["Floating text"], label = L["Floating combat banter"],
              tooltip = L["Just for fun: floating text near your character says FIGHT when combat starts, then GG when you win, PHEW CLOSE when combat ends with a living enemy still targeted (you got away), or NEXT TIME when you die. Independent of the floating reputation gains."],
              isAvailable = function() return not SQOL.IsClassic end },
        },
    },
    {
        id = "group", title = L["Group"], icon = 3,
        options = {
            { key = "ShowReadyCheckTimer", group = L["Countdowns"], label = L["Ready check countdown timer"],
              tooltip = L["Show a live countdown on the ready check popup for how long until it expires."] },
            { key = "ShowLFGProposalTimer", group = L["Countdowns"], label = L["LFG queue pop countdown timer"],
              tooltip = L["Show a live countdown on the group finder queue pop for how long you have left to accept (40 seconds)."],
              isAvailable = SQOL_HasLFGProposal },
            { key = "ShowPartyLevel", group = L["Group members"], label = L["Show party member levels"],
              tooltip = L["Show each party member's level on the party frames (both default and raid-style), handy in 5-man instances."] },
            { key = "ThankBuffs", group = L["Group members"], label = L["Thank players who buff you"],
              tooltip = L["In the open world, send an emote that thanks another player who buffs you (\"thx for the buff, Name!\"). Never in combat, dungeons, raids, battlegrounds or other instances. Each player is thanked at most once every 5 minutes. Only players the game can name are thanked: your target, a group member or someone whose nameplate is shown."],
              isAvailable = function() return SQOL.IsForever end },
        },
    },
    {
        id = "interface", title = L["Interface"], icon = 4,
        note = L["The custom damage text font only changes after a game client restart."],
        options = {
            { key = "ShowTooltipTarget", group = L["Tooltips & links"], label = L["Show target in unit tooltips"],
              tooltip = L["Add a \"Target:\" line to unit tooltips showing who the unit is targeting: class-colored for players, reaction-colored for NPCs, and a red \"You\" when it is you. Updates live while you hover."],
              isAvailable = SQOL_HasTooltipDataProcessor },
            { key = "ColorUnitTooltips", group = L["Tooltips & links"], label = L["Colorful unit tooltips"],
              tooltip = L["Color unit tooltips: players' names, specs, borders and health bars in their class color (reaction colors for NPCs), the guild in green between <brackets>, the level by how hard the unit is for you, and Horde in red or Alliance in blue. Shows the health on the bar. Skipped when the client hides the unit's data."],
              isAvailable = SQOL_HasTooltipDataProcessor },
            { key = "ShowRangeIndicator", group = L["Tooltips & links"], label = L["Range icon and distance for your target"],
              tooltip = L["On your target's nameplate, where Blizzard's soft target sword icon sits (or next to the target frame portrait without a nameplate), show the distance to an attackable target in yards (e.g. \"8-30 yd\", from the range of the abilities on your action bars), and a pulsing icon when none of your offensive abilities can reach it. Uses the same range check that tints action buttons red, so it follows forms and bonus bars. While enabled, Blizzard's soft target sword icon (SoftTargetIconEnemy) is turned off; it is turned back on when you disable this."],
              isAvailable = SQOL_HasReliableRange },
            { key = "ShowWowheadLinks", group = L["Tooltips & links"], label = L["Show Wowhead links"],
              tooltip = L["Show a Wowhead link for the quest in the quest log (on the world map in Retail and WoW Forever) and for the opened achievement. Hover the link and press CTRL+C to copy it. The \"Show web link\" key binding (Key Bindings > SMoRG's QoL) works without this option: it shows a link for the item, spell, quest, NPC or player under the mouse."],
              isAvailable = SQOL_HasQuestLogFrame },
            { key = "DamageTextFont", group = L["Combat text"], label = L["Custom damage text font"],
              tooltip = L["Use the TrashHand damage text font for floating combat text. Restart the game client after changing this; the font is only loaded when the game starts."] },
            { key = "RaiseDamageNumbers", group = L["Combat text"], label = L["Raise damage numbers"],
              tooltip = L["Start normal and critical damage numbers higher above enemies. Turn off to restore the previous heights."],
              isAvailable = SQOL.CanRaiseDamageNumbers },
            { key = "CursorShakeHighlight", group = L["Display"], label = L["Highlight cursor on shake"],
              tooltip = L["Highlight the cursor when you shake the mouse."] },
            { key = "HideDoneAchievements", group = L["Display"], label = L["Hide completed achievements"],
              tooltip = L["Achievement UI will default to showing incomplete achievements only."],
              isAvailable = function() return SQOL.IsAchievementFilterSupported() end },
            { key = "SquareMinimap", group = L["Display"], label = L["Square minimap"],
              tooltip = L["Make the minimap square with a thin black border instead of Blizzard's round frame. Minimap buttons from addons that use LibDBIcon follow the square edge."],
              isAvailable = function() return SQOL.IsSquareMinimapSupported() end },
            { key = "ShowMinimapButton", group = L["Display"], label = L["Show minimap button"],
              tooltip = L["Show a SMoRG's QoL button on the minimap. The addon is also available from the addon compartment menu and from LibDataBroker displays such as Bazooka or Titan Panel."] },
            { key = "ShowSplash", group = L["Display"], label = L["Show splash on login"],
              tooltip = L["Show the status splash message when you log in."] },
        },
    },
    {
        id = "dark", title = L["Dark UI"], icon = 5,
        columns = 2,
        note = L["Changes made in combat apply when combat ends."],
        options = {
            { key = "DarkUnitFrames", group = L["Unit frames"], label = L["Dark unit frames"],
              tooltip = L["Show square portraits and thin power bars. Health bars use muted class colors for players and nameplate colors for NPCs."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkPetFrame", group = L["Unit frames"], label = L["Dark pet frame"],
              tooltip = L["Show your pet with a square portrait, a dark health bar, health percentage and a thin resource bar."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkPartyFrames", group = L["Unit frames"], label = L["Dark party frames"],
              tooltip = L["Use dark frames and muted class colors for both party layouts. Raid frames stay unchanged."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkRaidFrames", group = L["Unit frames"], label = L["Dark raid frames"],
              tooltip = L["Use dark frames and muted class colors for raid members. Keep the raid layout and indicators."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkBossFrames", group = L["Unit frames"], label = L["Dark boss frames"],
              tooltip = L["Show bosses with square portraits, muted nameplate colors, health percentages and thin resource bars."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkArenaFrames", group = L["Unit frames"], label = L["Dark arena frames"],
              tooltip = L["Use dark arena frames and muted class colors for opponents. Keep PvP indicators and the Edit Mode layout."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkActionBars", group = L["Bars & menus"], label = L["Dark action bars"],
              tooltip = L["Round the buttons and darken empty slots. Keep the layout from Edit Mode."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkCastBars", group = L["Bars & menus"], label = L["Dark cast bars"],
              tooltip = L["Dark cast bars for player, target, focus, bosses and arena opponents. Keep spell colors, timers and interrupt shields."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkBagBar", group = L["Bars & menus"], label = L["Dark bag bar"],
              tooltip = L["Give bag slots a dark background and rounded edges."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkMicroMenu", group = L["Bars & menus"], label = L["Dark micro menu"],
              tooltip = L["Use dark, rounded buttons for the micro menu."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkProgressBars", group = L["Bars & menus"], label = L["Dark XP and reputation bars"],
              tooltip = L["Use a dark, rounded frame without dividers. Keep the bar colors, rested XP and Edit Mode positions."],
              -- The manager can load after login. Its absence must not clear the saved skin.
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkQuestTracker", group = L["Tracking & icons"], label = L["Dark quest tracker"],
              tooltip = L["Give the objective tracker a dark background, warm headings and colored quest titles."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkDamageMeter", group = L["Tracking & icons"], label = L["Dark damage meter"],
              tooltip = L["Give Blizzard's damage meter a dark background and silver bars."],
              isAvailable = function() return not SQOL.IsClassic end },
            { key = "DarkMinimapHeader", group = L["Tracking & icons"], label = L["Dark minimap header"],
              tooltip = L["Give the zone name and clock a dark, rounded background on both round and square minimaps."],
              isAvailable = function() return SQOL.IsSquareMinimapSupported() end },
            { key = "DarkBuffs", group = L["Tracking & icons"], label = L["Dark buff borders"],
              tooltip = L["Give your buff icons dark, rounded borders without moving them."],
              isAvailable = function() return not SQOL.IsClassic end },
        },
    },
    {
        id = "advanced", title = L["Advanced"], icon = 6,
        options = {
            { key = "DebugTrack", group = L["Diagnostics"], label = L["Debug tracking"],
              tooltip = L["Print verbose debug information (for troubleshooting)."] },
        },
    },
}

-- Calls func(section, option) for every option available in this client.
function SQOL.ForEachOption(func)
    for _, section in ipairs(SQOL.OptionSections) do
        for _, option in ipairs(section.options) do
            if not option.isAvailable or option.isAvailable() then
                func(section, option)
            end
        end
    end
end

-- Returns the option entry for a DB key, available in this client or not.
function SQOL.GetOption(key)
    for _, section in ipairs(SQOL.OptionSections) do
        for _, option in ipairs(section.options) do
            if option.key == key then
                return option
            end
        end
    end
end

-- Returns the display label of a dropdown value.
function SQOL.GetOptionValueLabel(option, value)
    for _, entry in ipairs(option.values or {}) do
        if entry.value == value then
            return entry.label
        end
    end
    return tostring(value)
end

-- Colored ON/OFF text, or the value label for a dropdown.
function SQOL.GetOptionStateText(option)
    local value = SQOL.DB and SQOL.DB[option.key]
    if option.kind == "dropdown" then
        return "|cffffff00" .. SQOL.GetOptionValueLabel(option, value) .. "|r"
    end
    return value and ("|cff00ff00" .. L["ON"] .. "|r") or ("|cffff0000" .. L["OFF"] .. "|r")
end

------------------------------------------------------------
-- Settings category
------------------------------------------------------------
-- The AddOns page holds only a button that opens the options window, so
-- every route ends up in the same place.

local function SQOL_CreateSettingsCategory()
    if not (Settings and type(Settings.RegisterCanvasLayoutCategory) == "function") then
        return
    end

    -- Avoid double-registering.
    if SQOL._settingsCategoryCreated then
        return
    end
    SQOL._settingsCategoryCreated = true

    local panel = CreateFrame("Frame")

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    title:SetText("SMoRG's QoL")

    local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    button:SetSize(240, 26)
    button:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -16)
    button:SetText(L["Open the options window"])
    button:SetScript("OnClick", function()
        local settingsPanel = rawget(_G, "SettingsPanel")
        if settingsPanel and settingsPanel:IsShown() then
            HideUIPanel(settingsPanel)
        end
        SQOL.OptionsPopup_Open()
    end)

    local category = Settings.RegisterCanvasLayoutCategory(panel, "SMoRG's QoL")
    Settings.RegisterAddOnCategory(category)
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(_, event, addonName)
    if event == "PLAYER_LOGIN" then
        SQOL_CreateSettingsCategory()
    end
end)

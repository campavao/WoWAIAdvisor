-- WoWAIAdvisor Core
-- Event handling, slash commands, and SavedVariables initialization

local addonName, addon = ...
addon.version = 1

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
frame:RegisterEvent("PLAYER_LEVEL_UP")
frame:RegisterEvent("QUEST_ACCEPTED")
frame:RegisterEvent("QUEST_TURNED_IN")
frame:RegisterEvent("QUEST_LOG_UPDATE")
frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
frame:RegisterEvent("CHARACTER_POINTS_CHANGED")

local function PrintMsg(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ccffAI Advisor:|r " .. tostring(msg))
end

addon.PrintMsg = PrintMsg

local lastRefresh = 0
local THROTTLE_SECONDS = 2

local function RefreshContext(silent)
    if not addon.CollectAll then
        PrintMsg("ERROR: CollectAll not found - Context.lua may have failed to load.")
        return
    end

    -- Throttle frequent events
    local now = GetTime()
    if now - lastRefresh < THROTTLE_SECONDS then return end
    lastRefresh = now

    local ok, err = pcall(addon.CollectAll)
    if ok then
        if not silent then
            PrintMsg("Character data exported. Use Claude Code to ask questions!")
        end
    else
        PrintMsg("ERROR during data collection: " .. tostring(err))
    end
end

local function PrintStatus()
    if not WoWAIAdvisorDB or not WoWAIAdvisorDB.character then
        PrintMsg("No character data saved yet.")
        return
    end
    local c = WoWAIAdvisorDB.character
    PrintMsg("--- Saved Data ---")
    PrintMsg("Name: " .. tostring(c.name) .. " | Level: " .. tostring(c.level) .. " | " .. tostring(c.race) .. " " .. tostring(c.class))
    PrintMsg("Zone: " .. tostring(c.zone) .. " - " .. tostring(c.subzone))
    PrintMsg("Gold: " .. string.format("%.0f", c.gold or 0))
    PrintMsg("Equipment slots filled: " .. (c.equipment and addon.TableCount(c.equipment) or 0))
    PrintMsg("Talents: " .. (c.talents and c.talents.points or "none"))
    PrintMsg("Quests: " .. (c.quests and #c.quests or 0))
    PrintMsg("Professions: " .. (c.professions and #c.professions or 0))
    PrintMsg("Reputations: " .. (c.reputations and #c.reputations or 0))
    PrintMsg("Spells: " .. (c.spells and #c.spells or 0))
    PrintMsg("Last updated: " .. (WoWAIAdvisorDB.lastUpdated or "never"))
end

function addon.TableCount(t)
    local count = 0
    for _ in pairs(t) do count = count + 1 end
    return count
end

frame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        if not WoWAIAdvisorDB then
            WoWAIAdvisorDB = {}
        end
        PrintMsg("Addon loaded successfully.")
    elseif event == "PLAYER_LOGIN" then
        -- Delay to ensure all APIs are ready
        if C_Timer and C_Timer.After then
            C_Timer.After(2, RefreshContext)
        else
            RefreshContext()
        end
    elseif event == "PLAYER_LOGOUT" then
        RefreshContext(true)
    elseif event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_LEVEL_UP" then
        RefreshContext()
    elseif event == "QUEST_ACCEPTED" or event == "QUEST_TURNED_IN"
        or event == "QUEST_LOG_UPDATE"
        or event == "PLAYER_EQUIPMENT_CHANGED"
        or event == "CHARACTER_POINTS_CHANGED" then
        RefreshContext(true)
    end
end)

-- Slash commands
SLASH_WOWAI1 = "/ai"
SlashCmdList["WOWAI"] = function(msg)
    msg = strtrim(msg):lower()
    if msg == "status" then
        PrintStatus()
    elseif msg == "debug" then
        PrintMsg("CollectAll exists: " .. tostring(addon.CollectAll ~= nil))
        PrintMsg("C_Timer exists: " .. tostring(C_Timer ~= nil))
        PrintMsg("GetNumGroupMembers: " .. tostring(GetNumGroupMembers ~= nil))
        PrintMsg("GetNumPartyMembers: " .. tostring(GetNumPartyMembers ~= nil))
        PrintMsg("GetNumSkillLines: " .. tostring(GetNumSkillLines ~= nil))
        PrintMsg("GetSpellBookItemName: " .. tostring(GetSpellBookItemName ~= nil))
        PrintMsg("BOOKTYPE_SPELL: " .. tostring(BOOKTYPE_SPELL))
        PrintMsg("GetNumTalentTabs: " .. tostring(GetNumTalentTabs ~= nil))
        PrintMsg("GetNumQuestLogEntries: " .. tostring(GetNumQuestLogEntries ~= nil))
        PrintMsg("C_QuestLog: " .. tostring(C_QuestLog ~= nil))
    else
        RefreshContext()
    end
end

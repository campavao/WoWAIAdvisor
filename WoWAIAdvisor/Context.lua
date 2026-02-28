-- WoWAIAdvisor Context
-- All WoW API calls for collecting character data
-- Compatible with TBC Anniversary Edition (20505)

local _, addon = ...

local SLOT_NAMES = {
    [0] = "Ammo",
    [1] = "Head",
    [2] = "Neck",
    [3] = "Shoulder",
    [4] = "Shirt",
    [5] = "Chest",
    [6] = "Waist",
    [7] = "Legs",
    [8] = "Feet",
    [9] = "Wrist",
    [10] = "Hands",
    [11] = "Finger1",
    [12] = "Finger2",
    [13] = "Trinket1",
    [14] = "Trinket2",
    [15] = "Back",
    [16] = "MainHand",
    [17] = "OffHand",
    [18] = "Ranged",
}

local STANDING_LABELS = {
    [1] = "Hated",
    [2] = "Hostile",
    [3] = "Unfriendly",
    [4] = "Neutral",
    [5] = "Friendly",
    [6] = "Honored",
    [7] = "Revered",
    [8] = "Exalted",
}

local POWER_TYPE_LABELS = {
    [0] = "Mana",
    [1] = "Rage",
    [2] = "Focus",
    [3] = "Energy",
}

local PROFESSION_NAMES = {
    ["Alchemy"] = true,
    ["Blacksmithing"] = true,
    ["Cooking"] = true,
    ["Enchanting"] = true,
    ["Engineering"] = true,
    ["First Aid"] = true,
    ["Fishing"] = true,
    ["Herbalism"] = true,
    ["Jewelcrafting"] = true,
    ["Leatherworking"] = true,
    ["Mining"] = true,
    ["Skinning"] = true,
    ["Tailoring"] = true,
}

-- Extract item name from an item link string
local function ParseItemName(link)
    if not link then return nil end
    local name = link:match("%[(.-)%]")
    return name
end

local function CollectBasicInfo()
    return {
        name = UnitName("player"),
        level = UnitLevel("player"),
        race = UnitRace("player"),
        class = UnitClass("player"),
        zone = GetRealZoneText(),
        subzone = GetSubZoneText(),
        gold = math.floor(GetMoney() / 10000 * 100) / 100,
        healthMax = (UnitHealthMax or UnitHealth)("player"),
        powerType = POWER_TYPE_LABELS[UnitPowerType("player")] or "Mana",
        powerMax = UnitPowerMax("player") or 0,
    }
end

local function CollectEquipment()
    local equipment = {}
    for slotId = 0, 18 do
        local link = GetInventoryItemLink("player", slotId)
        local itemName = ParseItemName(link)
        if itemName then
            equipment[SLOT_NAMES[slotId]] = itemName
        end
    end
    return equipment
end

local function CollectTalents()
    if not GetNumTalentTabs then return nil end
    local numTabs = GetNumTalentTabs()
    if not numTabs or numTabs == 0 then return nil end

    local tabPoints = {}
    local tabNames = {}
    local details = {}

    for tab = 1, numTabs do
        local id, tabName, _, _, pointsSpent = GetTalentTabInfo(tab)
        tabNames[tab] = tabName
        tabPoints[tab] = pointsSpent or 0

        local numTalents = GetNumTalents(tab)
        for i = 1, numTalents do
            local name, _, _, _, rank, maxRank = GetTalentInfo(tab, i)
            if name and rank and rank > 0 then
                table.insert(details, {
                    name = name,
                    rank = rank,
                    maxRank = maxRank,
                })
            end
        end
    end

    -- Determine primary spec (tab with most points)
    local primaryTab = 1
    for tab = 2, numTabs do
        if (tabPoints[tab] or 0) > (tabPoints[primaryTab] or 0) then
            primaryTab = tab
        end
    end

    local pointsStr = (tabPoints[1] or 0) .. "/" .. (tabPoints[2] or 0) .. "/" .. (tabPoints[3] or 0)

    return {
        spec = tabNames[primaryTab] or "Unknown",
        points = pointsStr,
        details = details,
    }
end

local function CollectQuests()
    local quests = {}

    if not GetNumQuestLogEntries then return quests end
    local numEntries = GetNumQuestLogEntries()

    for i = 1, numEntries do
        local title, level, _, isHeader, _, isComplete = GetQuestLogTitle(i)
        if not isHeader and title then
            SelectQuestLogEntry(i)
            local objectives = {}
            local numObjectives = GetNumQuestLeaderBoards(i)
            for j = 1, numObjectives do
                local text = GetQuestLogLeaderBoard(j, i)
                if text then
                    table.insert(objectives, text)
                end
            end

            table.insert(quests, {
                title = title,
                level = level,
                isComplete = isComplete and true or false,
                objectives = objectives,
            })
        end
    end

    return quests
end

local function CollectProfessions()
    local professions = {}

    -- Try the classic GetSkillLineInfo API first
    if GetNumSkillLines then
        local numSkills = GetNumSkillLines()
        for i = 1, numSkills do
            local name, isHeader, _, rank, _, _, maxRank = GetSkillLineInfo(i)
            if not isHeader and name and PROFESSION_NAMES[name] then
                table.insert(professions, {
                    name = name,
                    rank = rank,
                    maxRank = maxRank,
                })
            end
        end
    end

    -- If we got nothing, try the retail/modern GetProfessions API
    if #professions == 0 and GetProfessions then
        local prof1, prof2, cooking, fishing, firstAid = GetProfessions()
        local profIndices = {prof1, prof2, cooking, fishing, firstAid}
        for _, idx in ipairs(profIndices) do
            if idx then
                local name, _, rank, maxRank = GetProfessionInfo(idx)
                if name then
                    table.insert(professions, {
                        name = name,
                        rank = rank,
                        maxRank = maxRank,
                    })
                end
            end
        end
    end

    return professions
end

local function CollectReputations()
    local reps = {}
    if not GetNumFactions then return reps end
    local numFactions = GetNumFactions()

    for i = 1, numFactions do
        local name, _, standingId, barMin, barMax, barValue, _, _, isHeader = GetFactionInfo(i)
        if not isHeader and name then
            local currentValue = barValue - barMin
            local maxValue = barMax - barMin
            table.insert(reps, {
                name = name,
                standing = STANDING_LABELS[standingId] or "Unknown",
                value = currentValue,
                max = maxValue,
            })
        end
    end

    return reps
end

local function CollectParty()
    local party = {}
    -- GetNumPartyMembers was removed; use GetNumGroupMembers or GetNumSubgroupMembers
    local numMembers = 0
    if GetNumPartyMembers then
        numMembers = GetNumPartyMembers() or 0
    elseif GetNumGroupMembers then
        numMembers = GetNumGroupMembers() or 0
        -- GetNumGroupMembers includes the player, and caps at 5 for party
        if numMembers > 0 then numMembers = numMembers - 1 end
    end

    -- Cap at 4 (party only, not raid)
    if numMembers > 4 then numMembers = 4 end

    for i = 1, numMembers do
        local unit = "party" .. i
        if UnitExists(unit) then
            table.insert(party, {
                name = UnitName(unit),
                level = UnitLevel(unit),
                class = UnitClass(unit),
            })
        end
    end

    return party
end

local function CollectSpells()
    local spellMap = {}
    if not GetNumSpellTabs then return {} end
    local numTabs = GetNumSpellTabs()

    -- Use BOOKTYPE_SPELL if it exists, otherwise fall back to the string "spell"
    local bookType = BOOKTYPE_SPELL or "spell"

    for tab = 1, numTabs do
        local _, _, offset, numSpells = GetSpellTabInfo(tab)
        for i = offset + 1, offset + numSpells do
            local name, rank = GetSpellBookItemName(i, bookType)
            if name then
                local entry = name
                if rank and rank ~= "" then
                    entry = name .. "(" .. rank .. ")"
                end
                spellMap[name] = entry
            end
        end
    end

    local spells = {}
    for _, entry in pairs(spellMap) do
        table.insert(spells, entry)
    end
    table.sort(spells)

    return spells
end

function addon.CollectAll()
    local char = CollectBasicInfo()
    char.equipment = CollectEquipment()
    char.talents = CollectTalents()
    char.quests = CollectQuests()
    char.professions = CollectProfessions()
    char.reputations = CollectReputations()
    char.party = CollectParty()
    char.spells = CollectSpells()

    WoWAIAdvisorDB = {
        version = addon.version,
        lastUpdated = date("%Y-%m-%d %H:%M:%S"),
        character = char,
    }
end

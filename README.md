# WoWAIAdvisor

A WoW TBC Anniversary Edition addon that exports your character data so [Claude Code](https://docs.anthropic.com/en/docs/claude-code) can give you AI-powered advice with full character context.

No companion app, no web service — Claude Code reads your SavedVariables file directly and understands your character.

## How It Works

1. Install the addon
2. Log in — the addon snapshots all your character data to `WoWAIAdvisorDB`
3. Alt-tab to Claude Code and ask anything about your character
4. Claude reads your SavedVariables file and gives advice with full context

## What Gets Exported

- Name, level, race, class, zone
- Gold, health, power
- All equipped gear (item names)
- Talent spec, point distribution, and per-talent details
- Quest log with objective progress
- Professions and skill levels
- All faction reputations
- Party members
- Spellbook (highest rank of each spell)

Data auto-updates in memory on login, zone changes, level ups, quest changes, gear swaps, and talent changes. Use `/reload` to flush to disk before asking Claude Code.

## Installation

### 1. Install the Addon

Copy the `WoWAIAdvisor/` folder to your WoW AddOns directory:

```
<WoW>/_anniversary_/Interface/AddOns/WoWAIAdvisor/
```

### 2. Install the Claude Code Skill (Optional)

Copy the `skill/` folder to your Claude Code skills directory:

```
~/.claude/skills/wow/
```

This gives you the `/wow` slash command in Claude Code with built-in subcommands.

### 3. Configure the Skill

Edit `~/.claude/skills/wow/SKILL.md` and update the SavedVariables path to match your setup:

```
<WoW>/_anniversary_/WTF/Account/<YOUR_ACCOUNT>/SavedVariables/WoWAIAdvisor.lua
```

## In-Game Commands

| Command       | Description                          |
|---------------|--------------------------------------|
| `/ai`         | Force refresh character data         |
| `/ai status`  | Print summary of saved data in chat  |
| `/ai debug`   | Show which WoW APIs are available    |

## Claude Code Skill Commands

If you installed the `/wow` skill:

| Command             | Description                                        |
|---------------------|----------------------------------------------------|
| `/wow`              | Quick status summary and top recommendations       |
| `/wow assess`       | Full gear assessment with upgrade recommendations  |
| `/wow quests`       | Quest log advisor — priorities, chains, turn-ins    |
| `/wow talents`      | Talent build analysis and next-point suggestions   |
| `/wow professions`  | Profession leveling advice                         |
| `/wow rep`          | Reputation priorities and rewards to target        |
| `/wow dungeons`     | Dungeon recommendations based on level and gear    |
| `/wow build`        | Full build guide — talents, BiS, rotation          |
| `/wow spells`       | Rotation advice and missing spell ranks            |

Or just ask anything: `/wow what should I do after finishing Nagrand?`

## Without the Skill

You can also just point Claude Code at the file directly:

```
Read my WoW character data from <path>/WoWAIAdvisor.lua and tell me what dungeon I should run
```

## SavedVariables Format

The addon writes a Lua table that looks like this:

```lua
WoWAIAdvisorDB = {
    ["version"] = 1,
    ["lastUpdated"] = "2024-03-01 14:30:00",
    ["character"] = {
        ["name"] = "Darkfire",
        ["level"] = 63,
        ["race"] = "Undead",
        ["class"] = "Warlock",
        ["zone"] = "Zangarmarsh",
        ["subzone"] = "Cenarion Refuge",
        ["gold"] = 234.56,
        ["healthMax"] = 5200,
        ["powerType"] = "Mana",
        ["powerMax"] = 6800,
        ["equipment"] = {
            ["Head"] = "Incanter's Cowl",
            ["Chest"] = "Frozen Shadoweave Robe",
            -- all 19 slots
        },
        ["talents"] = {
            ["spec"] = "Affliction",
            ["points"] = "40/0/21",
            ["details"] = {
                { ["name"] = "Improved Corruption", ["rank"] = 5, ["maxRank"] = 5 },
            },
        },
        ["quests"] = {
            {
                ["title"] = "The Dying Balance",
                ["level"] = 63,
                ["isComplete"] = false,
                ["objectives"] = { "Umbrafen Eel: 4/8" },
            },
        },
        ["professions"] = {
            { ["name"] = "Tailoring", ["rank"] = 350, ["maxRank"] = 375 },
        },
        ["reputations"] = {
            { ["name"] = "Cenarion Expedition", ["standing"] = "Honored", ["value"] = 8500, ["max"] = 12000 },
        },
        ["party"] = {
            { ["name"] = "Healbot", ["level"] = 64, ["class"] = "Priest" },
        },
        ["spells"] = {
            "Shadow Bolt(Rank 10)", "Corruption(Rank 7)",
        },
    },
}
```

## Compatibility

Built for **WoW TBC Anniversary Edition** (Interface: 20505). Uses API fallbacks to handle differences from original TBC Classic:

- `UnitPowerMax` instead of `UnitManaMax`
- `GetNumGroupMembers` fallback for `GetNumPartyMembers`
- `GetProfessions` fallback for `GetSkillLineInfo`
- Extended `GetTalentTabInfo` return values
- `BOOKTYPE_SPELL` constant fallback

## License

MIT

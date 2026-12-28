# GuildCraft bridge API v1

The API is available as `GuildCraftAPI` after GuildCraft's Lua files load. Read data at `PLAYER_LOGIN` or later. A personal addon should declare `## RequiredDeps: GuildCraft` in its TOC.

## Functions

| Function | Result |
| --- | --- |
| `GuildCraftAPI.version` | API version number, currently `1` |
| `GuildCraftAPI.GetSnapshot()` | Detached table; `nil, error` before login |
| `GuildCraftAPI.GetJSON()` | JSON string of that snapshot; `nil, error` before login |
| `GuildCraftAPI.RegisterListener(callback)` | Registers a function, returns a boolean |
| `GuildCraftAPI.UnregisterListener(callback)` | Removes that function |
| `GuildCraftAPI.EnableExport(boolean)` | Enables/disables local SavedVariables JSON export, returns a boolean |

Listeners receive the string `GUILDCRAFT_UPDATED`, coalesced to at most one notification every two seconds. Call `GetSnapshot()` or `GetJSON()` when notified. Callback errors are isolated. Export is disabled by default and is a local account setting; it is never shared over the guild channel.

Minimal example for a future bridge addon, installed only on your computer:

```lua
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function()
    if not GuildCraftAPI or GuildCraftAPI.version ~= 1 then return end
    GuildCraftAPI.EnableExport(true)
    GuildCraftAPI.RegisterListener(function(event)
        -- A private addon can update its own UI or SavedVariables here.
        -- GuildCraftExportJSON is already maintained by EnableExport(true).
    end)
end)
```

## Snapshot schema

```json
{
  "schemaVersion": 1,
  "addonVersion": "0.3.0",
  "generatedAt": 1800000000,
  "realm": "Epoch",
  "guild": "Example Guild",
  "collector": "YourCharacter",
  "members": [{
    "name": "Crafter",
    "online": false,
    "professions": [{
      "key": "2259",
      "name": "Alchemy",
      "rank": 300,
      "maxRank": 300,
      "observedAt": 1799999900,
      "recipes": [{
        "key": "s2330",
        "name": "Minor Healing Potion",
        "spellID": 2330,
        "itemID": 118,
        "minMade": 1,
        "maxMade": 1,
        "category": "Potions",
        "description": "",
        "observedAt": 1799999900,
        "source": "link",
        "observer": "CollectorCharacter",
        "reagents": [{"itemID": 2447, "name": "Peacebloom", "count": 1}]
      }]
    }]
  }]
}
```

`source` is `self` (the crafter's own scan), `link` (a collector read a profession link), or `legacy` (migrated old cache). IDs may be Epoch-specific. Enchantments can have `itemID = 0` and a valid `spellID`. Empty collections are JSON arrays. Times are Unix seconds from collector clocks. `online` is a local roster snapshot, not a live availability guarantee.

From 0.4.0, snapshots follow the visible directory: locally hidden, inactive and currently unverified guild characters are excluded. Your own character remains available. Only the eight supported professions are exported. Pins do not override these filters. Archived observations stay in SavedVariables but are not part of this public directory snapshot. On login, membership verification may temporarily produce a smaller export until roster data arrives; consumers should treat an absent member as absent from this snapshot, not as a request to destroy history.

Scope exports by `(realm, guild)` and crafters by their names within that scope. Treat guild changes as a different directory. Ignore `generatedAt` when deciding whether meaningful content changed. An external publisher should update a single directory message or a small set of messages rather than post duplicates on every export.

## Reading the file outside WoW

After `/gc export` and `/reload`, run:

```text
python tools/export_savedvariables.py "C:\Games\Epoch Reborn\World of Warcraft 3.3.5\WTF\Account\YOUR_ACCOUNT\SavedVariables\GuildCraft.lua" --output guildcraft.json
```

The converter extracts only the quoted `GuildCraftExportJSON` value and validates its JSON/schema. It never evaluates Lua from the file. It requires Python but no extra packages.

The future Discord component can read `guildcraft.json` or call the converter's `read_export(path)` function. Keep webhook/bot credentials in that external component, outside the shared addon data. No network publisher, scheduled task or background service is installed by GuildCraft 0.3.0.

## Profession display labels (0.11.0+)

Profession entries also contain `displayName`, for example `Leatherworking (Tribal)`, and an optional `specialization`, for example `Tribal`. The original `name` stays `Leatherworking` and `key` stays `2108`. Missing specialization metadata is omitted, not inferred. These are additive fields; API and schema version 1 remain unchanged.

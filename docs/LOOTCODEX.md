# Optional recipe catalogue

GuildCraft's missing-recipe views read the player's installed **TMPZ-LootCodex by Thempz** and its Data addon. GuildCraft does not distribute LootCodex files, change them, or copy its catalogue into saved or shared profession observations. Install the original addons separately.

The adapter calls the exposed `LootCodex.EnsureData` function on first use, then reads the loaded item and crafting tables. The current integration supports the data layout shipped with TMPZ-LootCodex 2.0. It can be used without opening LootCodex's window. Loading is deferred during combat. If the addon or its data is unavailable, the ordinary guild directory and All recipes search remain available.

Only GuildCraft's eight supported professions are included. Entries whose output item is marked hidden are excluded. Material names, icons and recipe-item links are used when present. A positive learn-rank value supplies required skill; a yellow or grey difficulty threshold is not substituted for an unknown learn requirement. Unknown requirements are sorted last.

Crafted items are compared by profession and output item ID because the catalogue does not identify every crafting-spell variant. Enchants are compared by spell ID. Multiple crafting recipes producing the same item are grouped; the view cannot identify missing variants individually. Recipe items with no associated craft or enchant in the catalogue are not included.

Missing for me uses only professions scanned for the current character. Missing for guild uses recorded knowledge from verified guild members, including offline or locally hidden members; hidden crafters stay hidden in result details. Former and unverified members do not establish current guild coverage. Both views describe entries not recorded in the available scans, which may be incomplete or outdated.

The normalized view is held in memory until reload. It is never inserted into `GuildCraftDB` as learned recipes, relayed to guild members, or included in profession exports. Existing saved observations and the recipe wire format are unchanged. Integration checks use synthetic fixtures rather than redistributing catalogue data.

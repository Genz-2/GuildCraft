GuildCraft is a guild profession directory for WoW 3.3.5 / Epoch Reborn.

Download **GuildCraft-0.9.1.zip** and extract the **GuildCraft** folder into **Interface/AddOns**. Restart WoW for a first installation; use `/reload` for an update.

**Missing is faster to reopen, search and scroll.** Completed comparisons and sorted results are reused until saved recipe knowledge or guild membership changes. First-time loading reads the needed LootCodex data without building its full item-search index. Recipe preparation and large comparisons run in small batches.

**A yellow progress bar and clear status show what is happening:** loading the catalogue, comparing saved recipes, receiving guild data or sharing a list. A ready list remains usable during background sync. Progress updates no longer rebuild the whole list for every received chunk.

Shared lists resolve names in batches and retry only names that are still unavailable. Guild changes cancel pending comparisons, and unfinished work cannot publish an empty missing list.

The sortable, scrollable **Characters** table remains available. Saved observations and preferences are retained. Automatic profession opening stays off by default, and recipe and missing-list synchronization remains compatible with **0.9.0** and earlier supported versions. Missing-list sharing requires **0.8.0+**. Local catalogue comparisons use **TMPZ-LootCodex by Thempz** and its Data addon.

[Guide](https://github.com/Genz-2/GuildCraft#readme) | [Report a problem](https://github.com/Genz-2/GuildCraft/issues)

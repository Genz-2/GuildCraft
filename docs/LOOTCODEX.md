# Optional recipe catalogue

GuildCraft's missing-recipe views read the player's installed **TMPZ-LootCodex by Thempz** and its Data addon. GuildCraft does not distribute LootCodex files, change them, or copy its catalogue into saved or shared profession observations. Install the original addons separately.

The adapter reads loaded item and crafting tables, or loads `TMPZ-LootCodex_Data` on first use. It does not call `LootCodex.EnsureData`, which also builds the provider's full item-search indexes. Valid learned item overrides are read directly without changing provider data, saved logs or enum lists. The integration supports the layout shipped with TMPZ-LootCodex 2.0 and works without opening its window. Loading waits for combat to end and starts after the loading message can be displayed. WoW's data-addon loader itself is synchronous; normalization then yields every 32 source rows with a percentage indicator. If data is unavailable, Known remains available and Missing -> Guild can use a received report.

From 0.9.1, guild and personal comparisons share a session-local cache. Input snapshots track guild context, profession profiles, verification and local visibility; changes invalidate derived results. Comparison yields at most every 256 recipe steps, with a 1 ms profiler-clock budget checked every 32 steps when available. Ready comparisons and up to 16 filtered views reuse their sorted rows. No partial comparison can become a missing-ID report, and guild changes cancel pending work. Progress updates are separate from full UI redraws.

Shared names are prepared in batches of 128. Only unresolved names are retried, at most 32 per tick, instead of discarding the complete catalogue on a timer. Names becoming available refresh derived search results without changing the saved ID report.

Only GuildCraft's eight supported professions are included. Entries whose output item is marked hidden are excluded. Material names, icons and recipe-item links are used when present. A positive learn-rank value supplies required skill; a yellow or grey difficulty threshold is not substituted for an unknown learn requirement. Unknown requirements are sorted last.

Crafted items are compared by profession and output item ID because the catalogue does not identify every crafting-spell variant. Enchants are compared by spell ID. Multiple crafting recipes producing the same item are grouped; the view cannot identify missing variants individually. Recipe items with no associated craft or enchant in the catalogue are not included.

Missing for me uses only professions scanned for the current character. Missing for guild uses recorded knowledge from verified guild members, including offline or locally hidden members; hidden crafters stay hidden in result details. Former and unverified members do not establish current guild coverage. Both views describe entries not recorded in the available scans, which may be incomplete or outdated.

The normalized full catalogue is held in memory until reload. It is never inserted into `GuildCraftDB` as learned recipes or included in profession exports. Existing saved observations and the recipe wire format are unchanged. Integration checks use synthetic fixtures rather than redistributing catalogue data.

## Shared missing reports (0.8.0+)

A collector with a loaded local catalogue and a verified full roster computes a separate missing-ID snapshot. The report contains only profession IDs and crafted item IDs or enchant spell IDs, with collector, timestamp, count and a transfer checksum. Provider names, descriptions, materials, skill requirements and the full catalogue are not transmitted. The report is stored separately as `store.missingReport` within its realm/guild collection; it is not recipe-ownership evidence.

`MH` advertises a report, `MW` requests it, and `MB`/`MD` transfer the bounded payload through GuildCraft's paced sender. Only verified guild senders and verified original collectors are accepted. Parts are checked and committed atomically. An empty complete report replaces an old list; partial or invalid data does not. Interrupted transfers expire and a later periodic sync retries. Guild changes cancel all pending report packets. Older clients ignore these commands and continue using the existing recipe protocol.

The latest complete report can be relayed with its original collector and timestamp. Clients without LootCodex resolve display names/icons through the game cache and remove entries already known in their own verified guild collection. Such a report is a dated subset of catalogue entries, not a replacement for the catalogue: a receiver cannot infer newly missing entries or a complete personal missing list. The local catalogue takes precedence when available. Shared-report source/date and limited coverage are visible in the interface.

From 0.8.1, unchanged IDs retain their revision; elapsed time alone does not publish or recompute a report. Recipe evidence and verification changes mark the comparison dirty. A newer announcement with the same checksum, size and entry count reuses the complete local payload. Cached reports can be relayed without loading LootCodex at login; the local catalogue is requested when Missing is selected.

## Recipe acquisition sources (0.10.0+)

The optional source adapter resolves teaching-item IDs from matching profession/output craft entries or exact enchant spell IDs. It retains all matching teaching-item alternatives and calls the installed `LootCodex.GetSources` and, when available, `LootCodex.DescribeSource` APIs for those IDs. It does not query the crafted output's drop table. A recorded `LootCodex.TrainerReq` can establish a trainer learning method; a zero or absent recipe-item field alone cannot. Provider source notes and standard-WoW quest markers are preserved.

The adapter requests only the selected recipe, defers work until its loading message can be shown, yields between recipe items and every 32 source rows, and caches at most 64 results for 30 seconds. Hidden windows and Summary do no source work. Ready information stays visible during refresh. It reads existing source tables without loading the complete item catalogue or opening a profession window. API failures and missing data have explicit states.

Acquisition information appears in both Known and Missing details, including personal missing entries using another crafter's recorded recipe. It remains session-local: no source rows, provider text or locations are inserted into learned observations, missing reports or guild packets. No provider code or data files are copied or modified.

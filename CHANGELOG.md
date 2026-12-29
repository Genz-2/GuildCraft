# Changelog

## 0.12.0

- Add a compact Import (N) button beside the existing top filters, with instructions on hover.
- Show a live import overview with overall processed/remaining counts, four step indicators and actual recipe-read percentages; animate server waits without inventing progress.
- List every queued character and profession with scrolling, owner verification, per-link results and failure details on hover.
- Retain completed results, include new links arriving during a pass, and clear the overview when changing guilds.
- Keep progress local to the session, preserve saved data and the existing sync protocol, and leave automatic-opening preferences unchanged.

## 0.11.1

- Remove the Automatic sharing / Manual link opening text from the window header.
- Show /gc import in the unread profession links status so saved links are easier to read in one pass.
- Retain saved data, automatic recipe sharing and existing link-opening preferences.

## 0.11.0

- Show character-specific profession specializations, such as Leatherworking (Tribal), in Characters, crafter details/tooltips, personal views and search.
- Detect learned specialization spells automatically at login and after spell/skill changes; handle learning, switching and unlearning without reopening professions.
- Add compact, guild-scoped specialization reports with offline relay and the existing message-rate limit; preserve the recipe observation format for older clients.
- Keep guild category names generic, retain archived character details, and extend the bridge snapshot with displayName and optional specialization fields.

## 0.10.0

- Add a Recipe Sources section to Known and Missing recipe details using the installed TMPZ-LootCodex by Thempz.
- Resolve the teaching recipe/formula item before requesting drops, vendors, quests and other sources; preserve zones, drop chances and provider notes.
- Include all matching recipe-item alternatives for a grouped crafted output, and show trainer availability only when recorded by LootCodex.
- Query only the selected recipe in small steps and cache results; retain materials, crafter details and detail scrolling.
- Keep source metadata local. Saved observations, missing-list sharing and the guild sync protocol are unchanged.

## 0.9.1

- Load only LootCodex data needed by Missing, avoiding the full item-search index while retaining valid learned item overrides read-only.
- Cache guild/personal comparisons, searches and sorted rows; reuse them when reopening, scrolling or updating status.
- Compare saved recipes in bounded steps and cancel old work on guild changes. Never publish an unfinished comparison as an empty report.
- Show a yellow progress bar and clear loading, comparison, receiving, sharing and ready states. Keep ready lists usable during background sync.
- Resolve shared-list names in batches and retry only uncached names; avoid full-list redraws for intermediate sync packets.
- Retain the Characters table, saved observations, preferences, manual profession opening and existing synchronization protocol.

## 0.9.0

- Organize Characters into aligned columns for name, status, professions, addon version, roster check and actions.
- Sort each data column in both directions, including numeric version sorting; remember sorting and optional Pins first grouping.
- Add mouse-wheel scrolling, a draggable scrollbar and arrow controls, reusing seven rows for long lists.
- Preserve full profession lists, verification status/dates, cached version reports and report dates in row tooltips; refresh the hovered character after scrolling.
- Retain search, Verify guild, Pin / Unpin, confirmed Hide locally and Restore. Confirmation remains tied to the selected character across sorting and scrolling.
- Keep observations, guild separation, manual profession opening and synchronization unchanged.

## 0.8.3

- Disable automatic profession-link opening by default for new and existing installations, while keeping recipe and missing-list synchronization enabled.
- Continue recording professions and guild links that the player opens manually; mark successfully read saved links as scanned.
- Explain manual opening in the status, empty views and guide, without presenting it as paused synchronization.
- Retain explicit `/gc import` and `/gc autolinks on` options for users who choose to open queued links. Later explicit choices persist.
- Preserve existing observations, guild separation, browsing preferences and synchronization compatibility.

## 0.8.2

- Close the exact ItemRefTooltip created by automatic profession-link reading, including failed opening attempts.
- Preserve pre-existing item tooltips and later manual item or profession links.
- Prevent the scanner's own tooltip from triggering 0.8.1's interaction pause and cancelling its import.
- Keep original rank links such as Artisan Enchanting (13920), while storing recipes under the base profession (7411).

## 0.8.1

- Keep link reading in the background, but wait for movement, typing, mouse interaction, bags and other game windows, followed by three quiet seconds.
- Cancel only GuildCraft's own imported view if the player starts moving or opens another window; leave manually selected professions open.
- Stop timer-based recalculation and republication of unchanged missing lists; compare again after recipe or membership changes.
- Reuse a complete missing-list payload when a 0.8.0 collector advertises the same content with a newer timestamp.
- Load the optional full catalogue on a Missing visit, not merely because a saved report exists at login.
- Preserve existing synchronization, including 0.6.1 recipe collectors and 0.8.0 missing-list sharing.

## 0.8.0

- Add Known / Missing tabs above Summary and a visible Guild / Me choice for missing recipes.
- Show loading, preparation and transfer progress; build the local catalogue in small batches.
- Show Summary totals for the selected view and preserve category and sort preferences.
- Automatically share separate guild missing-list snapshots, including recipients without LootCodex; retain collector/date and allow later relaying.
- Recheck shared entries against locally recorded guild knowledge without adding them to learned recipes or exports.
- Retain ordinary recipe synchronization with 0.5.3, 0.6.0, 0.6.1 and 0.7.0.

## 0.7.0

- Add All recipes to browse and search across the eight professions, with profession-aware results and categories.
- Add Missing for me and Missing for guild to recipe options, using the installed TMPZ-LootCodex by Thempz catalogue.
- Keep catalogue entries separate from learned recipes, exports and synchronization; missing means not recorded in the available scans.
- Preserve existing categories, sort settings, character-version reporting and compatibility with older collectors.

## 0.6.1

- Show reported addon versions in small grey text in Characters, marking cached and unknown versions.
- Exchange installed-version reports separately from release notices, without changing recipe synchronization.
- Retain last-known versions per realm and guild, including the report date on hover.

## 0.6.0

- Group recipes under collapsible category headings.
- Add a tiny sliders icon with a checkbox popup: Categories, A-Z / Skill, Asc / Desc.
- Default to Categories + Skill + Desc and remember later choices across logins.
- Sort by name or required profession skill in either direction, with unknown skill requirements last.
- Show the installed version, yellow update notices, release summaries on hover and a copyable download link.
- Rename the filters to Hide offline and Show my recipes.
- Refresh recipe tooltips when the list moves under a stationary mouse.
- Preserve two-way recipe synchronization with 0.5.3.

## 0.5.3

- Clarify installation instructions and user documentation.
- Update the release description and packaged guide.

## 0.5.2

- Scan guild professions on characters without their own professions, even when the client's generated profession link is invalid or missing.
- Keep the original clicked link and verify its crafter against the guild roster.
- Preserve and automatically scan a profession the player selects while a queued scan is running.
- Add GitHub installation instructions and automatic release packaging.

## 0.5.1

- Recognize higher-rank profession spell IDs and store them under the base profession.
- Improve empty-directory guidance and status diagnostics.

## 0.5.0

- Collect links and synchronize observations automatically.
- Retry failed links and periodically recover missed synchronization.
- Simplify the main toolbar; retain troubleshooting commands.

## 0.4.x

- Verify guild membership, archive departed characters, and keep each guild's collection separate.
- Add Characters, pinning and local hide/restore controls.
- Fix link queue stalls caused by an idle crafting repeat count or cached window state.

## 0.3.x

- Add a minimap button, guide, and improved classic profession layout.
- Show eight supported professions, with Cooking and First Aid last.
- Relay independently collected profession observations.

# GuildCraft

A guild profession directory for **World of Warcraft 3.3.5 / Epoch Reborn**. Browse professions, recipes, items, materials and the guild members who can craft them in a classic WoW interface.

**[Download GuildCraft](https://github.com/Genz-2/GuildCraft/releases/latest)** | [Report a problem](https://github.com/Genz-2/GuildCraft/issues) | [Changelog](CHANGELOG.md)

- Capture profession links posted in guild chat, including links from players without this addon.
- Share recorded recipes and missing lists automatically without opening profession windows.
- Keep separate collections for each realm and guild, including characters on the same account in different guilds.
- Verify guild membership, retain archived observations, and manage crafters through the Characters list.
- Open from the minimap book; click **?** for the guide. Your character does not need its own professions.

Supported professions: **Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Cooking and First Aid**. Poisons and gathering professions are excluded.

## Install or update

### Download a ZIP

1. Open [Releases](https://github.com/Genz-2/GuildCraft/releases/latest) and download the attached **GuildCraft-x.y.z.zip**.
2. Extract its **GuildCraft** folder into your game's **Interface/AddOns** folder.
3. Check that the resulting path is **Interface/AddOns/GuildCraft/GuildCraft.toc**.
4. Restart WoW after installing or updating the addon. Saved recipes live separately in WTF and are retained.
5. Click the minimap book or type **`/gc`**. The **?** button explains the features and commands.

If you use GitHub's **Code > Download ZIP** instead, rename the extracted **GuildCraft-main** folder to **GuildCraft** before placing it in AddOns. Do not nest a second GuildCraft folder inside it. No Python, Git, SSH keys or other addons are required to play.

### Install with Git

From your game's **Interface/AddOns** directory, when no GuildCraft folder exists yet:

```sh
git clone https://github.com/Genz-2/GuildCraft.git GuildCraft
```

To update that clone:

```sh
git -C GuildCraft pull --ff-only
```

Then restart WoW to load all updated addon files. The public HTTPS clone does not require a GitHub account or SSH keys.

## Compatibility

For **WoW 3.3.5 / Epoch Reborn**, Interface **30300**. Version **0.12.0** keeps the existing recipe protocol and exchanges recipes with older collectors, including **0.5.3, 0.6.0, 0.6.1, 0.7.0, 0.8.x, 0.9.x, 0.10.x and 0.11.x**. Shared missing lists require **0.8.0 or later** at both ends. The 0.3.x/0.4.x observation format is retained. Your character can receive shared recipes and read guild members' profession links without having any professions of its own.

A character in a different guild starts with that guild's own collection. Data is collected from visible professions, guild-chat links and other online collectors; it is not copied from another guild.

## Getting started

1. **Left-click the minimap book** to open GuildCraft, or type **`/gc`** or **`/guildcraft`**. Right-click the book or click **?** for the guide. If you use a minimap button drawer (such as EpochTools), the book can appear inside it. Otherwise drag it around the minimap; its position is saved.
2. Open each of your own professions. Clear filters and expand categories so all recipes are visible. They are scanned automatically. Reopen a profession after learning recipes; no scan button is required.
3. Guildies can **link their professions in guild chat even without GuildCraft**. Links seen while you are online are saved automatically. Click a link yourself to record its visible recipes; expand categories and clear filters to include everything.
4. **Profession links no longer open automatically by default**, including after upgrading from an earlier release. A saved link alone does not populate all recipes: somebody must open it, or another collector must share recipes already recorded. Your manually opened profession window stays open.
5. GuildCraft automatically exchanges saved collections with other online GuildCraft users at login and after changes. A background check every 5-6 minutes recovers missed updates, deferring while transfers are busy. Collections remain available after their original crafters go offline. No sync button is required.

The addon listens to **guild chat**, not officer chat, whispers or public channels. It cannot retrieve messages sent while no collector was online. An ordinary item link does not establish that its poster can craft the item. Forwarded profession links are attributed to the owner reported by the game, not automatically to the person who posted them.

Rank IDs in profession links are valid: for example, an Artisan Enchanting link can use 13920 while GuildCraft stores Enchanting under its base ID 7411. A reader does not need to learn that profession rank.

### Optional automatic link opening

Sharing does not require automatic opening. If you explicitly want GuildCraft to open saved links, use **`/gc autolinks on`**. This opt-in persists across later logins; **`/gc autolinks off`** returns to the default and leaves synchronization enabled. **`/gc import`** requests a single pass through unread links and will also open profession windows.

The **unread profession links** count refers to saved links whose recipes have not yet been read. It is not a count of unique characters. Click **Import (N)** at the top to read that saved queue once, or use **`/gc import`**. Hover the button for instructions. This single pass does not enable permanent automatic opening.

The **Profession import** overview shows the current/next character and profession, overall processed and remaining links, and four steps: **Open link, Prepare, Read recipes, Save**. Recipe percentages count visible rows whose materials are ready. Server waits use an animated indicator; combat, movement and other pauses show their reason. The scrollable queue lists every link and result. Unknown owners are identified by WoW before being named; the person who shared a forwarded link is shown separately on hover. Failed links remain unread even when the pass reaches 100% processed. Closing the overview keeps reading; click Import to reopen it, or to try unread links again after a finished pass. Progress is local to this session and resets on guild changes.

When enabled, opening waits during combat, casting, crafting, movement, typing, held mouse/modifier buttons and other game windows, followed by three quiet seconds. It opens links one at a time and closes only its own imported views and tooltips. Failed automatic attempts retry after **30 seconds, 2 minutes, 10 minutes, then every 30 minutes** while online. Your manual profession windows and item links are preserved. A link may remain unread if the server cannot resolve it, its owner cannot be identified as a guild member, or the client does not expose the necessary data.

## Characters and verified guild membership

Open **Characters** at the bottom of the left menu, or use `/gc characters`. Search saved crafters by name or profession, including inactive and hidden records.

The table separates **Character**, **Status**, **Professions**, **Version**, **Roster check** and actions. Click any of the five data headings to sort; click again to reverse. Version sorting compares version numbers numerically. Unknown versions and missing dates stay last within each pin group. **Pins first** is enabled by default and can be turned off to sort everyone together. Sorting and this choice are remembered across logins.

Use the **mouse wheel**, drag the **scrollbar**, or use its **arrow buttons** to browse the list. Only seven rows are created and reused as you scroll. The summary shows saved, online, inactive and hidden counts; the footer shows the current range and search results. Profession names wrap within their column. Hover a row for the full profession list, status, roster-check date, addon version and report date. The tooltip follows the character under the mouse when scrolling or sorting. **Pin / Unpin**, confirmed **Hide locally**, **Restore** and **Verify guild** remain available.

Character professions include reported specializations, for example **Leatherworking (Tribal)** or **Engineering (Gnomish)**. These labels appear in Characters, crafter details/tooltips, personal profession views and search. Generic guild categories retain their base profession name because different guild members can have different specializations.

GuildCraft automatically checks the current character's learned specialization spells at login and after spell/skill changes. The character needs **GuildCraft 0.11.0+** to report a specialization. New collectors retain and relay the report while the character is offline. Older clients still exchange recipes normally. An unreported specialization is not guessed from recipe knowledge or a profession link. [Supported specializations and sync](docs/SPECIALIZATIONS.md).

Small grey text shows each character's reported GuildCraft version. **(cached)** marks a last-known version from an offline character or an earlier session. Hover the row for the report date. **Version unknown** means no direct version report has been received; it does not mean the addon is missing. This reporting requires **0.6.1 or later** on the reporting character. Versions are remembered separately for each realm and guild. Update announcements are never treated as proof of the sender's installed version.

- Recipe results, Summary totals and local exports include only guild members verified by this client's guild roster during the current session (plus your own character). Unverified records remain in Characters, labelled **Awaiting verification**.
- GuildCraft checks automatically after login or a guild change. **Verify guild** (`/gc verify`) repeats the check. It requests the full roster, temporarily enabling offline members if needed. The previous offline filter is restored after 24 seconds, on logout or on guild change. An empty, incomplete or online-only response never establishes that someone left.
- A missing character must be absent in two complete roster responses at least five seconds apart before becoming **Inactive - not in guild**. A partial response interrupts that check. The first absence hides the unverified character from recipe results but does not yet mark them inactive. Saved recipes and observations are never deleted by membership checks.
- Returning guild members are shown again when present in the roster. **Hide locally** asks for confirmation and stays in effect until **Restore**, even after a return. Restore does not bypass membership verification.
- **Pin** bookmarks a character and places it first when **Pins first** is checked. It does not show a non-member in recipe results. Pins and manual hiding are local to this installation and scoped to the current realm/guild; they are not relayed as deletions.
- Membership is checked against the guild roster, not `/who`. No `/who` result can mean offline, and does not prove a character is guildless. Inactive here means confirmed absent from your guild, not necessarily guildless.

Older releases could delete departed members' local observations. This update preserves remaining data but cannot reconstruct observations already deleted unless another collector shares them again.

## Browsing

- Use **Known / Missing** above **Summary** to switch views. Summary shows profession cards and totals for the selected view. Choose **All recipes** to browse and search across professions, or pick one profession to narrow the list. Global results identify their profession and retain the correct crafters.
- Hover items and materials for game tooltips. Click to inspect them. Shift-click inserts a link into an open chat edit box.
- The **Known tab** shows recorded guild recipes. A **Known badge on a recipe row** means your current character has recorded it. Guild counts do not represent every recipe in the game.
- Material counts compare requirements with **your bags**, not the crafter's inventory.
- Search by recipe, category, profession or crafter. **Hide offline** and **Show my recipes** narrow the recorded recipe list. A highlighted button means its filter is active.
- The tiny **sliders icon** above the recipe list opens a compact options popup. **Categories** toggles category headings. Click a heading in the list to collapse or expand it.
- Choose **A-Z** or **Skill**, then **Asc** or **Desc**. Each pair allows exactly one selection. **Skill + Desc** puts the highest required profession skill first; **A-Z + Desc** reverses alphabetical order. Sorting applies within categories; turn Categories off to sort the whole list. Unknown skill requirements appear last in either skill direction. [Skill data](docs/RECIPE_SKILLS.md).
- The default is **Categories + Skill + Desc**: categories with the highest required skill first. Your later choices are saved across logins and updates. Close the popup by clicking outside it, its close button, or the sliders icon again.
- Recipe tooltips follow the row under your mouse when you scroll, sort, filter or collapse categories.
- The crafter list shows **Self scan**, **Link** or **Cache** and a date. Hover a crafter to see who recorded the observation. Click to prepare a whisper; you send it yourself.
- **Online** and **Offline** use the guild roster. **Cached** means current roster status is unavailable.
- Scroll long lists, drag the frame to move it, and press Escape to close it.

Knowing a recipe does not guarantee materials, an available cooldown or a crafter willing to craft it. Observations from old links can be outdated; their dates remain visible. Reopen your own profession after learning new recipes.

## Where recipes are obtained

Select a recipe in **Known** or **Missing** to see **RECIPE SOURCES** above its materials. With **TMPZ-LootCodex by Thempz** installed, GuildCraft shows the recipe item's recorded drops, vendors, quest rewards and other sources, including locations and drop chances when available. Coverage depends on LootCodex's installed data, optional pfQuest data and recorded observations.

These are sources for the **recipe or formula that teaches the craft**, not drop locations for the crafted output. If several recipe items make the same grouped output, their sources are listed separately. A trainer is shown only when LootCodex has recorded that learning method. Missing mappings or source data are labelled as unrecorded; they are not treated as proof of trainer availability. Provider notes, including standard-WoW quest data markers, remain visible.

Only the selected recipe is queried, after a visible loading message, and results are cached and refreshed locally. No full catalogue load is needed for a Known recipe's source lookup. Sources are not added to saved profession observations or guild-sync packets. Materials, guild crafters and detail scrolling remain available. **View recipe** links to a matched teaching item when one is available.

## Missing recipes with TMPZ-LootCodex

Use the **Known / Missing** tabs above Summary. Install and enable **TMPZ-LootCodex by Thempz** and **TMPZ-LootCodex_Data** for local catalogue comparisons. In Missing, choose **Guild** or **Me** above the content:

- **Known**: the usual recipes recorded by GuildCraft. This tab and global search work without LootCodex.
- **Missing → Me**: catalogue entries absent from your current character's saved profession scans. Open your own profession window first; professions you have not scanned are not treated as missing everything.
- **Missing → Guild**: catalogue entries absent from the saved recipes of verified guild members. Offline members' recorded knowledge counts. Hiding a member locally does not make their known recipes missing.

These lists mean **not recorded**, rather than proof that nobody knows a recipe. Partial or old scans and incomplete guild collections affect the result. LootCodex's catalogue also determines coverage. Ordinary crafts are compared by profession and created item; alternative recipes for the same item are grouped. Enchants are compared by spell ID. [Integration details](docs/LOOTCODEX.md).

Search and sorting work in all views. The online and own-recipe filters are disabled in Missing so they cannot make known recipes appear missing. Return to Known to use those filters again. The sliders icon contains only categories and sorting; your saved choices are retained.

The first local comparison shows **Loading**, **Preparing recipe catalogue... %** and **Comparing saved recipes**, with a yellow progress bar. Recipe preparation and comparison run in small batches. GuildCraft reads the data it needs without building LootCodex's full item-search index. Loading waits for combat to end, and Known remains available while it runs. GuildCraft loads this optional catalogue only when Missing is selected; relaying a cached missing report at login does not load it. A failed load shows an explanation; click Missing to retry after fixing the addon dependency.

Completed comparisons, searches and sorting are cached for responsive reopening and scrolling. Changes to saved recipes or guild membership refresh the comparison. The line below the content distinguishes loading, comparing, receiving, sharing and **Ready**; sync progress updates without rebuilding the list. An already prepared list stays usable during background sync.

### Sharing the guild missing list

Open Missing on a character with LootCodex installed to prepare the catalogue. GuildCraft then automatically shares a separate guild missing-list snapshot with **0.8.0+** users. Recipients do **not** need LootCodex to view **Missing → Guild**. A progress indicator appears while a list is received. The source label shows the original collector and date; hover for details. Reports are saved per realm/guild and can be relayed later while the original collector is offline.

Each recipient removes entries already known in their own verified guild collection. A shared report is a dated snapshot, not a complete catalogue: it cannot discover additional missing recipes by itself. A collector with LootCodex refreshes it as saved guild knowledge changes. Shared entries carry only profession and item/spell IDs, so names and icons come from the game cache; uncached items temporarily show their ID. Materials, catalogue skill requirements and a full personal comparison require LootCodex on that client. Missing reports never become learned recipes or appear in learned-profession exports.

## Version and updates

The bottom-right corner displays your version. When another GuildCraft collector announces a newer live release, it adds **Update available** in yellow. Hover to read a short description of that release; click to select the official download link and press **Ctrl+C**. `/gc update` opens the same link.

An available update produces one local chat message per newer version per login. A known update is remembered and shown once on the next login. GuildCraft learns about releases from other collectors in the guild; it does not contact GitHub from inside WoW.

Versions older than 0.6.0 continue to share recipes; they do not have the new version-notice interface.

## Sharing observations collected at different times

GuildCraft sends at most one addon message every **0.4 seconds**, with at most **254 bytes** including its prefix (about **0.6 KiB/s per sender**, before transport overhead). This limit is shared by ordinary recipes, version reports and missing lists. It is not a guild-wide or all-addons limit; simultaneous senders add up.

Login, changes and a check every 5-6 minutes exchange compact revision lists. Clients request observations they lack or have an older version of. A requested observation contains that recorded profession, split into 200-byte data chunks; it is not the whole guild database on every periodic check. Missing-ID reports use 180-byte chunks. Unchanged missing reports retain their revision and are not recomputed on a timer. New recipe evidence or membership changes trigger comparison again. A report announced by 0.8.0 with only a newer timestamp reuses the already-received payload.

Alice can record one guildie's recipes on Monday while Bob is offline. Bob can record another guildie's recipes on Tuesday while Alice is offline. When Alice and Bob next log in together, they exchange both collections. A third collector can later receive the combined data from either of them, without the original crafters being online.

Each observation retains the crafter, profession, collector, source and observation time. Collectors advertise revisions and request missing or newer observations; they do not need to have witnessed the same chat messages. The merge is deterministic, and a retransmitted observation retains its original observation date.

Partial scans add recipe evidence without treating hidden recipes as removed. Complete automatic link scans can supersede earlier observations. Per-recipe observation dates prevent a later partial scan from making older evidence look new. Explicit removals recorded by a crafter's own addon are also relayed, so an older collection cannot bring an unlearned profession back. Records are scoped to a realm and guild, and unsent messages are cancelled when the current guild changes.

Transfers are paced and checked for completeness before being applied. Very large collections take several minutes. This is a cooperative guild cache, not cryptographic proof of recipe ownership; collector clocks should be correct because observation dates order independent observations.

## Preparing a private Discord bridge

Only the player running a future bridge needs to enable export. Guild members can keep using the normal addon, and crafters whose links are observed need no addon at all.

Type **`/gc export`**, then **`/reload`** or log out normally. WoW writes the JSON string `GuildCraftExportJSON` to:

```text
WTF\Account\<ACCOUNT>\SavedVariables\GuildCraft.lua
```

The export contains the **current realm and guild's visible directory**, recipe/item IDs, reagents and observation sources. It does not contain chat history, account names, webhook URLs or credentials. `/gc exportoff` disables export on this installation.

A separate local program can read that saved JSON and publish it to Discord using a webhook or bot. WoW addons cannot make arbitrary HTTP requests, and SavedVariables are written on UI reload/logout rather than continuously. This release prepares the data/API; **it does not connect to Discord or send any Discord messages**.

[docs/BRIDGE_API.md](docs/BRIDGE_API.md) describes the versioned API for your future personal addon. [tools/export_savedvariables.py](tools/export_savedvariables.py) converts the saved Lua string to a JSON file without executing Lua. No Discord token should be placed in GuildCraft's shared records.

## Commands

| Command | Action |
| --- | --- |
| `/gc` or `/guildcraft` | Open or close the directory |
| `/gc help` or `/gc ?` | Open the guide, features and command reference |
| `/gc characters` | Open saved characters, pins and local hide/restore controls |
| `/gc verify` | Verify guild membership with full roster checks |
| `/gc status` | Show version, unread/retry counts and the current pause reason |
| `/gc update` or `/gc version` | Open the copyable update link |
| `/gc scan` | Scan the visible recipes in your own or a linked guild profession |
| `/gc sync` | Request shared observations; limited to once every 30 seconds |
| `/gc import` | Queue a pass through eligible unread saved profession links |
| `/gc autolinks on` / `/gc autolinks off` | Explicitly enable automatic profession windows, or disable them (default); synchronization continues |
| `/gc export` | Enable/update local JSON export; reload/logout writes it to disk |
| `/gc exportoff` | Disable local export |
| `/gc resetmine` | Clear this character's saved recipes and relay removal records |

After unlearning a profession, expand the Skills categories so the addon can verify the removal, or use `/gc resetmine` and reopen current professions.

## Support

Open the **?** guide in game for features and commands. To report a problem, [open an issue](https://github.com/Genz-2/GuildCraft/issues) with your `/gc status` output and a short description of what happened.

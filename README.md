# GuildCraft

A guild profession directory for **World of Warcraft 3.3.5 / Epoch Reborn**. Browse professions, recipes, items, materials and the guild members who can craft them in a classic WoW interface.

**[Download the latest release](https://github.com/Genz-2/GuildCraft/releases/latest)** ? [Report a problem](https://github.com/Genz-2/GuildCraft/issues) ? [Changelog](CHANGELOG.md)

- Capture profession links posted in guild chat, including links from players without this addon.
- Read queued links automatically and share observations with other online GuildCraft users.
- Keep separate collections for each realm and guild, including characters on the same account in different guilds.
- Verify guild membership, retain archived observations, and manage crafters through the Characters list.
- Open from the minimap book; click **?** for the guide. Your character does not need its own professions.

Supported professions: **Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Cooking and First Aid**. Poisons and gathering professions are excluded.

## Install or update

### Download a ZIP

1. Open [Releases](https://github.com/Genz-2/GuildCraft/releases/latest) and download the attached **GuildCraft-x.y.z.zip**.
2. Extract its **GuildCraft** folder into your game's **Interface/AddOns** folder.
3. Check that the resulting path is **Interface/AddOns/GuildCraft/GuildCraft.toc**.
4. Restart WoW after the first installation. For updates, replace the addon files and use **`/reload`**. Saved recipes live separately in WTF and are retained.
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

Then use `/reload` in game. The public HTTPS clone does not require a GitHub account or SSH keys.

## Compatibility

Interface **30300**, using the original 3.3.5 profession APIs. Version **0.5.2** exchanges observations with collectors running 0.3.0 or newer; updating all collectors is recommended. It fixes linked-profession reading when the client returns an invalid generated link, including on characters without professions. The original clicked link and the game's reported crafter are used instead.

A character in a different guild starts with that guild's own collection. Data is collected from visible professions, guild-chat links and other online collectors; it is not copied from another guild.

## Getting started

1. **Left-click the minimap book** to open GuildCraft, or type **`/gc`** or **`/guildcraft`**. Right-click the book or click **?** for the guide. If you use a minimap button drawer (such as EpochTools), the book can appear inside it. Otherwise drag it around the minimap; its position is saved.
2. Open each of your own professions. Clear filters and expand categories so all recipes are visible. They are scanned automatically. Reopen a profession after learning recipes; no scan button is required.
3. Guildies can **link their professions in guild chat even without GuildCraft**. Links seen while you are online are saved automatically.
4. Link reading is enabled automatically. GuildCraft reads links while its own directory stays open. It waits during combat, casting, a repeat crafting queue, held Shift/Ctrl/Alt keys or use of WoW's normal crafting window. It opens saved links one at a time, clears the linked view's filters, expands its categories, reads the recipes, restores filters where the client exposes them, and closes the imported window itself. You may briefly see the normal profession window during this process. This does not provide simultaneous use of your own crafting window and a linked profession; the game exposes a single active profession view.
5. GuildCraft automatically exchanges saved collections with other online GuildCraft users at login and after changes. A background check every 5-6 minutes recovers missed updates, deferring while transfers are busy. Collections remain available after their original crafters go offline. No sync button is required.

The addon listens to **guild chat**, not officer chat, whispers or public channels. It cannot retrieve messages sent while no collector was online. An ordinary item link does not establish that its poster can craft the item. Forwarded profession links are attributed to the owner reported by the game, not automatically to the person who posted them.

Failed links are retried automatically after increasing delays: **30 seconds, 2 minutes, 10 minutes, then every 30 minutes** while online. Untried links take priority so a failed link does not hold up the others. The footer shows any pause or retry delay. Automatically opened views are closed after scanning; a profession you switch to yourself is left open. `/gc import` optionally queues an immediate retry pass, while `/gc autolinks off` pauses reading and `/gc autolinks on` resumes it. These commands are only needed for troubleshooting. A link may remain unread if the server cannot resolve it, its owner cannot be identified as a guild member, or the client does not expose the necessary data.

## Characters and verified guild membership

Open **Characters** at the bottom of the left menu, or use `/gc characters`. Search saved crafters by name or profession, including inactive and hidden records.

- Recipe results, Summary totals and local exports include only guild members verified by this client's guild roster during the current session (plus your own character). Unverified records remain in Characters, labelled **Awaiting verification**.
- GuildCraft checks automatically after login or a guild change. **Verify guild** (`/gc verify`) repeats the check. It requests the full roster, temporarily enabling offline members if needed. The previous offline filter is restored after 24 seconds, on logout or on guild change. An empty, incomplete or online-only response never establishes that someone left.
- A missing character must be absent in two complete roster responses at least five seconds apart before becoming **Inactive - not in guild**. A partial response interrupts that check. The first absence hides the unverified character from recipe results but does not yet mark them inactive. Saved recipes and observations are never deleted by membership checks.
- Returning guild members are shown again when present in the roster. **Hide locally** asks for confirmation and stays in effect until **Restore**, even after a return. Restore does not bypass membership verification.
- **Pin** bookmarks a character at the top of the saved list. It does not show a non-member in recipe results. Pins and manual hiding are local to this installation and scoped to the current realm/guild; they are not relayed as deletions.
- Membership is checked against the guild roster, not `/who`. No `/who` result can mean offline, and does not prove a character is guildless. Inactive here means confirmed absent from your guild, not necessarily guildless.

Older releases could delete departed members' local observations. This update preserves remaining data but cannot reconstruct observations already deleted unless another collector shares them again.

## Browsing

- Start on **Summary** for profession cards and totals. Pick a profession and then a recipe.
- Hover items and materials for game tooltips. Click to inspect them. Shift-click inserts a link into an open chat edit box.
- **Known** means your current character has recorded the recipe. Counts refer to recipes shared by the guild, not all recipes in the game.
- Material counts compare requirements with **your bags**, not the crafter's inventory.
- Search by recipe, category or crafter. **Online only** and **My recipes** narrow the selected profession.
- The crafter list shows **Self scan**, **Link** or **Cache** and a date. Hover a crafter to see who recorded the observation. Click to prepare a whisper; you send it yourself.
- **Online** and **Offline** use the guild roster. **Cached** means current roster status is unavailable.
- Scroll long lists, drag the frame to move it, and press Escape to close it.

Knowing a recipe does not guarantee materials, an available cooldown or a crafter willing to craft it. Observations from old links can be outdated; their dates remain visible. Reopen your own profession after learning new recipes.

## Sharing observations collected at different times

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
| `/gc scan` | Scan the visible recipes in your own or a linked guild profession |
| `/gc sync` | Request shared observations; limited to once every 30 seconds |
| `/gc import` | Queue a pass through eligible unread saved profession links |
| `/gc autolinks on` / `/gc autolinks off` | Enable or disable automatic opening/scanning; chat links are still saved |
| `/gc export` | Enable/update local JSON export; reload/logout writes it to disk |
| `/gc exportoff` | Disable local export |
| `/gc resetmine` | Clear this character's saved recipes and relay removal records |

After unlearning a profession, expand the Skills categories so the addon can verify the removal, or use `/gc resetmine` and reopen current professions.

## Validation and live check

Tests run the addon under **Lua 5.1** with mocked WoW APIs. Install the test-only Python dependency `lupa`, then run `python tests/test_guildcraft.py`. The export converter tests use Python's standard library: `python tests/test_export_reader.py`.

The actual Epoch client still needs a live check, especially automatic link opening and custom profession links:

1. Reload and find the minimap book (also check your button drawer). Left-click to open the directory, select a profession and check sidebar text and the aligned toolbar. Right-click the book or click **?**, visit all four guide pages and scroll to the final command.
2. A guildie without GuildCraft posts their real profession link in guild chat. Close your own profession window and leave combat. Verify their recipes appear under their name, with the **Link** source.
3. Have two collectors gather different observations, log out, and later log in together. Check both collections appear on both installations. Check a third collector can receive them later.
4. Confirm an Epoch-specific recipe's item and reagents against the game's profession window.
5. Enable export, reload, run the converter, and check its guild and recipe counts.

Implementation references: [3.3.5 hyperlink handling](https://github.com/wowgaming/3.3.5-interface-files/blob/main/ItemRef.lua), [linked profession owner API](https://warcraft.wiki.gg/wiki/API:IsTradeSkillLinked), [profession-link API](https://warcraft.wiki.gg/wiki/API:GetTradeSkillListLink), and [3.3.5 SavedVariables lifecycle](https://github.com/NeticSoul/wow-335a-addon-wiki/blob/main/concepts/saved-variables.md).

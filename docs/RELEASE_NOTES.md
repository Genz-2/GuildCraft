GuildCraft is a guild profession directory for WoW 3.3.5 / Epoch Reborn.

Download **GuildCraft-0.8.1.zip** and extract the **GuildCraft** folder into **Interface/AddOns**. Restart WoW for a first installation; use `/reload` for an update. Open the minimap book or type `/gc`.

**Background profession-link reading now waits while you move, type, use mouse buttons, or have other game windows open**, including bags, loot, quests, mail and the map. It waits three seconds after those activities stop. Combat, casting and manual profession use remain protected. If you start moving during an import, GuildCraft closes its own imported view and retries later. A profession you selected yourself stays open.

Ordinary recipe synchronization continues while link reading is paused. `/gc autolinks off` pauses automatic link reading completely; `/gc autolinks on` resumes it.

**Unchanged missing lists no longer get recalculated or republished just because time passes.** New recipe evidence or membership changes trigger a fresh comparison. A 0.8.0 report with only a new timestamp reuses the already-received data. The optional LootCodex catalogue loads when you select Missing, not merely at login.

Known / Missing tabs, Guild / Me comparisons, All recipes search, categories, sorting, character versions and automatic sharing are retained. The send queue remains limited to one message every 0.4 seconds per user.

Recipe synchronization remains compatible with **0.5.3, 0.6.0, 0.6.1, 0.7.0 and 0.8.0**. Shared missing lists require **0.8.0+**. Existing collections and preferences are retained.

[Guide](https://github.com/Genz-2/GuildCraft#readme) | [Report a problem](https://github.com/Genz-2/GuildCraft/issues)

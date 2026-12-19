GuildCraft is a guild profession directory for WoW 3.3.5 / Epoch Reborn.

Download **GuildCraft-0.8.2.zip** and extract the **GuildCraft** folder into **Interface/AddOns**. Restart WoW for a first installation; use `/reload` for an update.

**Automatic profession scanning now closes the profession tooltip it creates.** WoW's link handler can display ItemRefTooltip while opening a profession link. Earlier releases could leave that tooltip visible; in 0.8.1 it could also be mistaken for a player-opened window and interrupt the scan.

The cleanup applies only to the exact link opened by GuildCraft. Existing item tooltips and later manual item or profession links stay open. Failed automatic opening attempts also clean up their own tooltip.

Profession rank links remain intact. For example, Artisan Enchanting uses spell ID 13920 in a profession link, while its recipes are stored under the base Enchanting ID 7411. GuildCraft does not require the reader to learn that rank.

Background reading still waits during movement and other game interactions, and 0.8.1's reduced missing-list work and traffic are retained. Known / Missing tabs, global search, categories, sorting and automatic synchronization remain available.

Existing collections and preferences are retained. Ordinary recipe synchronization remains compatible with older collectors, including **0.6.1**; missing-list sharing requires **0.8.0+**.

[Guide](https://github.com/Genz-2/GuildCraft#readme) | [Report a problem](https://github.com/Genz-2/GuildCraft/issues)

GuildCraft is a guild profession directory for WoW 3.3.5 / Epoch Reborn.

Download **GuildCraft-0.5.2.zip** from the release assets and extract the **GuildCraft** folder into **Interface/AddOns**. Restart WoW for a first installation; use `/reload` for an update. Open the minimap book or type `/gc`.

This release fixes reading linked professions on characters without their own professions. It includes automatic guild synchronization, queued profession-link scanning, verified guild members, separate collections for different guilds, and an in-game guide.

Existing saved collections are retained during updates. Your own professions are optional. Guild members can share profession links without installing the addon.

The 40 automated checks run against Lua 5.1 with mocked WoW APIs and the export reader. Live behavior on custom servers still requires in-game verification. Please include `/gc status` and reproduction steps when reporting a problem.

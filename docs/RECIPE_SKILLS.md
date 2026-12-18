# Recipe skill requirements

Skill sorting uses the profession rank needed to learn a recipe. It does not use item level, character level, or a crafter's current profession rank. The list shows `Skill ?` when a requirement is unknown and places those recipes last in either skill sort direction.

`RecipeSkills.lua` includes 1,404 numeric spell-ID/skill-requirement pairs from the Epoch crafting catalogue distributed with [Epoch AtlasLoot](https://github.com/reneas/AtlaslootProjectEpoch), `AtlasLoot_Crafting/crafting.lua`, version 1.13.6. It includes Epoch recipes. No AtlasLoot installation is needed to use GuildCraft. Only numeric recipe facts are included; the catalogue's code, descriptions and UI are not copied.

The source catalogue SHA-256 is `d3a5f3a69a47f0ef6ee2586c74a6ac07f5889c6c83d757f0642c46a770df8b95`. IDs were restricted to the eight supported professions using the local Epoch client's `SkillLineAbility.dbc` from `patch-W.MPQ`. The DBC rank field itself is not used as a recipe requirement: it contains placeholder values in this client. Conflicting catalogue values are omitted, including spell 9954.

These requirements are display data. They are looked up locally by recipe spell ID, so recipes received from older GuildCraft versions can be sorted without changing the synchronization format. New or changed server recipes can be added to the catalogue in a subsequent addon update.

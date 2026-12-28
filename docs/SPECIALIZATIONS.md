# Profession specializations

GuildCraft 0.11.0 reads the logged-in character's learned specialization spells. It uses `IsSpellKnown` where available, with a spellbook-name fallback for compatible 3.3.5 clients. Reading a linked profession never assigns the collector's specialization to its owner. No recipe-based guess is made.

Supported spell IDs follow the [AzerothCore 3.3.5a profession specialization definitions](https://www.azerothcore.org/doxygen/d3/da1/npc__professions_8cpp.html). A specialization appears only when learned on the actual character; listing an ID here does not assert that every specialization is offered by the server.

| Profession | Labels and learned spell IDs |
| --- | --- |
| Leatherworking | Dragonscale 10656, Elemental 10658, Tribal 10660 |
| Blacksmithing | Armorsmith 9788, Weaponsmith 9787, Master Axesmith 17041, Master Hammersmith 17040, Master Swordsmith 17039 |
| Engineering | Gnomish 20219, Goblin 20222 |
| Alchemy | Transmutation 28672, Potion 28675, Elixir 28677 |
| Tailoring | Spellfire 26797, Mooncloth 26798, Shadoweave 26801 |

A learned weapon branch replaces the generic Weaponsmith suffix in the display. Multiple learned specialties can be shown if the client reports them. Base profession names and keys remain unchanged in learned observations, so skill pruning, grouping, recipe sources and old clients continue to work.

## Sharing

`SH` batches compact owner/timestamp/hash metadata. Receivers request newer reports with `SW`; `SP` carries one character's short list of learned specialization spell IDs. Each message uses the existing sender and its 254-byte packet and 0.4-second interval limits. There is no full profession retransmission for a specialization change. Unknown commands are ignored by older GuildCraft clients.

Reports are saved separately in each guild collection, validated against the supported spell list and verified guild membership, and ordered by timestamp/hash. Empty reports clear a previously reported specialization. Complete cached reports can be relayed later when the original character is offline. Guild changes cancel pending advertisements/requests and switch stores. Archived character rows retain their last stored label, but unverified owners' reports are not relayed or used to show them as guild crafters.

The current character's report is refreshed automatically after login or spell/skill changes. Characters without the new addon can still contribute recipes through links; their specialization remains unreported. Recipe counts and Missing comparisons remain based on recorded recipes, not on specialization assumptions.

The bridge API retains canonical `name` and adds `displayName` plus an optional `specialization` on each profession. Existing API/schema version 1 consumers can continue reading the original fields.

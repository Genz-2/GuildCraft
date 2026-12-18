# Changelog

## 0.6.0-test.4

- Replace the browsing buttons with a tiny sliders icon and a checkbox popup: Categories, A-Z / Skill, Asc / Desc.
- Support both alphabetical directions as well as both required-skill directions.
- Apply Categories + Skill + Desc once on installation, then remember subsequent choices.
- Add `/gc updatepreview` to demonstrate the update label, release tooltip and local chat notice without saving or sharing a fake release.

## 0.6.0-test.3

- Shorten the category button to Cat and sorting labels to A-Z and Skill for both skill directions.
- Keep the sort button at the same size in every mode; show the current category setting and sort direction on hover.
- Retain saved browsing choices and the existing defaults.

## 0.6.0-test.2

- Label the browsing controls Cat: on/off, Name A-Z, Skill low and Skill high.
- Start with categories and highest required skill first, applying these defaults once for existing installations too.
- Remember subsequent category and sorting choices across logins.

## 0.6.0-test.1

- Add a discreet bottom-right version display, live-release notices, short release summaries and a copyable download link.
- Separate development and live releases; development builds do not advertise updates to guild members.
- Group recipes under collapsible categories and add compact name/required-skill sorting controls.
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

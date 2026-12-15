# Changelog

## 1.3.0 — Compact Matcha-native navigation

- Replaced the crowded nested page tabs with a single native category dropdown.
- Reworked labels and information into shorter, sentence-case readouts.
- Kept a persistent compact overview panel on the right.
- Retained one top-level AUREX tab and left Matcha's native Server Browser untouched.

## 1.2.0 — Single-tab Matcha-native redesign

- Consolidated all AUREX utilities into one top-level Matcha tab.
- Reorganized features into native tabbed pages inside a single section.
- Replaced multiple top-level tabs with a compact live-status card.
- Reworked page content to use Matcha-native controls and cleaner label/value presentation.

## 1.1.0 — Universal utility expansion

- Added live FPS, frame-time, player-count, and session-uptime monitoring.
- Expanded the local player dashboard and read-only server roster.
- Added local camera diagnostics and environment brightness/time controls.
- Added persistent waypoint coordinate bookmarks (save/list/delete; no teleportation).
- Added a read-only workspace object inspector with console output.
- Added session join/leave logging and session snapshots.
- Added named configuration profiles.
- Added an in-session notification/event center.
- Expanded the module manager and documented the source-controlled module contract.
- Added native Matcha keybind widgets to utility controls.
- Added clean unload and restore handling.
- Explicitly left Server Browser functionality to Matcha.

## 1.0.1 — Matcha compatibility update

- Changed the remote loader to use Matcha's documented `httpget(url)` global instead of unsupported `game:HttpGet()`.
- Removed the undocumented `Lighting.ExposureCompensation` property from the local environment preset.
- Added links to the official Matcha documentation in the README.

## 1.0.0 — Initial release

- Added universal game/session identification.
- Added local player and character diagnostics.
- Added local camera FOV controls and reset.
- Added local environment/night-mode controls and restore.
- Added JSON configuration persistence.
- Added optional Place ID-based module registry.
- Added Matcha UI tabs and unload action.
- Added GitHub remote loader.

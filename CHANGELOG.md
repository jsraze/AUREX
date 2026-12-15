# Changelog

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

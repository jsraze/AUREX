# AUREX

**AUREX Universal Hub v1.3.0** is a Matcha-oriented Lua utility framework: universal local utilities plus optional source-controlled game integrations.

## Loader

Run this in Matcha:

```lua
loadstring(httpget("https://raw.githubusercontent.com/jsraze/AUREX/refs/heads/main/loader.lua"))()
```

The loader uses Matcha's documented `httpget(url)` global to fetch `AUREX.lua` from this repository's `main` branch, then reports download and runtime errors in the Matcha console. Matcha documents `game:HttpGet()` as unsupported in its external LuaVM.

## v1.3.0 features

- **Single-tab layout:** all utilities live inside one AUREX tab, organized into Matcha-native pages within a single tabbed section, with a compact live-status card.
- **Overview:** experience identifiers, local session readouts, FPS, and frame time.
- **Player dashboard:** local character health, position, movement values, and a read-only server roster.
- **Camera tools:** local FOV control, camera diagnostics, and restore.
- **Environment tools:** local Lighting time, brightness, night preset, and restore.
- **Performance monitor:** FPS/frame-time sampling, player count, uptime, and diagnostic snapshots.
- **Waypoint bookmarks:** save, list, and delete coordinate bookmarks. These are reference points only; no teleport action is included.
- **Read-only object inspector:** search workspace descendants by name and print matching object names/classes/parents to the Matcha console.
- **Module manager:** Place ID matching and status for registered, source-controlled integrations.
- **Session center:** player join/leave event log, session uptime, and saved session snapshots.
- **Configuration profiles:** save/load named JSON profiles in the Matcha workspace.
- **Notifications:** in-session event feed and optional Matcha notifications.
- **Settings:** persistent preferences, reset, and clean unload.
- **Compact navigation:** one category dropdown inside the single AUREX tab, with a persistent overview panel. Uses Matcha's native Combo widget rather than narrow nested page tabs.
- **Keybind support:** utility toggles can use Matcha's native keybind widget.

## Matcha features intentionally not duplicated

AUREX does **not** implement a Server Browser. Use Matcha's built-in Server Browser for that functionality. AUREX also avoids replicating Matcha's native menu styling and navigation controls; it uses the documented Matcha UI binding system. Its UI customization is limited to AUREX display options such as compact readouts. A one-click rejoin action is not included because I could not verify a supported teleport method in the current Matcha API documentation.

## Optional game modules

Register a module with the core's `AUREX.RegisterModule` function:

```lua
AUREX.RegisterModule({
    Name = "MyGameModule",
    Description = "A local utility integration for my experience",
    PlaceIds = { 123456789 },
    Init = function()
        print("My game module initialized")
    end
})

AUREX.ReloadModules()
```

See [modules/README.md](modules/README.md) for the module contract.

## Repository layout

- `loader.lua` — remote loader
- `AUREX.lua` — universal core and Matcha interface
- `modules/` — module contract and examples

## Official Matcha references

- [Getting started](https://huoadf.github.io/matcha-docs/)
- [UI Binding](https://huoadf.github.io/matcha-docs/ui-binding/)
- [VM limitations](https://huoadf.github.io/matcha-docs/limitations/)
- [File system](https://huoadf.github.io/matcha-docs/filesystem/)

The UI uses one `UI.AddTab` and Matcha's documented tabbed-section API (`tab:Section(name, side, pages, max_height)`) to keep all AUREX utilities inside a single top-level tab. The page index is zero-based and each tab callback is a render definition. Controls use Matcha-native widgets including `Toggle`, `Keybind`, `SliderInt`, `InputText`, and `Button`.

## Compatibility and safety

AUREX targets the Matcha API surface used by this project. Matcha is an external LuaVM with API differences from standard Roblox Luau; see the official limitations page. Executor/runtime APIs and game updates can change, so actual in-game compatibility still needs to be verified in Matcha.

Built-in features are observational or local-client presentation/configuration tools. The inspector is read-only. Waypoints are coordinate bookmarks, not teleport commands. AUREX does not include player targeting, combat automation, remote manipulation, server-authority bypasses, or arbitrary remote module downloads.

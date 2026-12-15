# AUREX

**AUREX Universal Hub** is a Matcha-oriented Lua utility framework with a universal core and optional game-specific integrations.

## Loader

Run this in Matcha:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/jsraze/AUREX/refs/heads/main/loader.lua"))()
```

The loader fetches `AUREX.lua` from this repository's `main` branch and reports download, compilation, or startup errors in the executor output.

## Current features

- Session and game identification (name, Place ID, Game ID, Job ID)
- Local player and character information
- Local camera field-of-view control
- Local Lighting/night-mode customization with restore
- Persistent settings in `AUREX/config.json`
- Optional integrations matched by Place ID
- Matcha UI tabs for overview, player, camera, visuals, modules, and settings

## Optional game modules

The core exposes a small module registry. A module can be registered before calling `AUREX.ReloadModules()`:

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

- `loader.lua` — small remote loader
- `AUREX.lua` — universal core and Matcha interface
- `modules/` — documentation and examples for optional integrations

## Compatibility notes

AUREX targets the Matcha API surface used by this project. Executor APIs and game updates can change; if startup fails, check the Matcha console for the reported error. The current module registry is designed for integrations added to the core before its module scan runs; it does not automatically download arbitrary third-party module files.

AUREX's built-in camera and lighting options are local client-side presentation settings. It is not a server-authority bypass or a tool for interfering with other players.

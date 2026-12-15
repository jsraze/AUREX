# Optional game modules

This folder is the home for source-controlled examples and documentation for game-specific integrations.

## Module contract

Register modules with the core's `AUREX.RegisterModule` function. Each module must provide:

- `Name`: unique string identifier
- `Init`: function called when a configured Place ID matches
- `PlaceIds`: optional array of numeric Place IDs
- `Description`: optional UI description

Example:

```lua
AUREX.RegisterModule({
    Name = "ExampleIntegration",
    Description = "Example local integration",
    PlaceIds = { 123456789 },
    Init = function()
        print("Example integration ready")
    end
})

AUREX.ReloadModules()
```

The current core does not automatically discover or download files from this folder. To use a module in this version, include its registration code in the core before the initial module scan, or extend the loader/core with an explicit module-loading mechanism.

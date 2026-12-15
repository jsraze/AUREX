# Optional game modules

This folder is the home for source-controlled examples and documentation for game-specific integrations.

## Module contract

Register modules with the core's `AUREX.RegisterModule` function. Each module must provide:

- `Name`: unique string identifier
- `Init`: function called when the configured Place ID matches
- `PlaceIds`: optional array of numeric Place IDs; omitted means universal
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

The current core does not automatically discover or download files from this folder. Modules must be included in the source before the initial scan. This is intentional: AUREX does not execute arbitrary third-party remote scripts.

## Module design guidance

Keep integrations specific to experiences you own or are authorized to develop for. Prefer read-only diagnostics, local UI, accessibility/presentation settings, training utilities, and development helpers. Do not use modules to interfere with other players, bypass server authority, or automate combat.

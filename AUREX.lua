--[[
    AUREX UNIVERSAL HUB
    Version: 1.0.0
    Runtime: Matcha
    Architecture: Universal Core + Optional Game Modules

    Local utilities and authorized development integrations.
]]

--==================================================
-- 01. INITIALIZATION
--==================================================

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local VERSION = "1.0.0"
local CONFIG_PATH = "AUREX/config.json"

local OriginalFOV = nil
local OriginalLighting = {
    Ambient = Lighting.Ambient,
    ClockTime = Lighting.ClockTime,
    Exposure = Lighting.ExposureCompensation
}

local ModuleRegistry = {}
local ModuleStatus = {}
local Config = {}

--==================================================
-- 02. CONFIGURATION
--==================================================

local Defaults = {
    CameraEnabled = false,
    FOV = 70,
    NightMode = false,
    Notifications = true
}

for key, value in pairs(Defaults) do
    Config[key] = value
end

local function LoadConfig()
    pcall(function()
        if not isfolder("AUREX") then
            makefolder("AUREX")
        end

        if isfile(CONFIG_PATH) then
            local data = HttpService:JSONDecode(readfile(CONFIG_PATH))

            for key, default in pairs(Defaults) do
                if type(data[key]) == type(default) then
                    Config[key] = data[key]
                end
            end
        end
    end)
end

local function SaveConfig()
    local success, err = pcall(function()
        if not isfolder("AUREX") then
            makefolder("AUREX")
        end

        writefile(CONFIG_PATH, HttpService:JSONEncode(Config))
    end)

    if not success then
        warn("[AUREX] Configuration save failed:", err)
    end

    return success
end

LoadConfig()

--==================================================
-- 03. UTILITIES
--==================================================

local function Notify(message)
    if Config.Notifications then
        notify(message, "AUREX", 3)
    end
end

local function GetCharacter()
    return LocalPlayer.Character
end

local function GetHumanoid()
    local character = GetCharacter()
    if not character then return nil end
    return character:FindFirstChildOfClass("Humanoid")
end

local function GetRoot()
    local character = GetCharacter()
    if not character then return nil end
    return character:FindFirstChild("HumanoidRootPart")
end

local function GetCamera()
    return workspace.CurrentCamera
end

local function GetGameInformation()
    local name = "Unknown"
    pcall(function()
        name = getgamename()
    end)

    return {
        Name = name,
        PlaceId = game.PlaceId,
        GameId = game.GameId,
        JobId = game.JobId
    }
end

--==================================================
-- 04. CAMERA MODULE (LOCAL CAMERA ONLY)
--==================================================

local function SetFOV(value)
    local camera = GetCamera()
    if camera then
        camera.FieldOfView = value
    end
end

local function ToggleCamera(state)
    local camera = GetCamera()
    if not camera then return end

    if state then
        if not OriginalFOV then
            OriginalFOV = camera.FieldOfView
        end
        SetFOV(Config.FOV)
    elseif OriginalFOV then
        camera.FieldOfView = OriginalFOV
        OriginalFOV = nil
    end
end

--==================================================
-- 05. VISUAL MODULE (LOCAL LIGHTING ONLY)
--==================================================

local function ToggleNightMode(state)
    if state then
        Lighting.Ambient = Color3.fromRGB(100, 100, 115)
        Lighting.ClockTime = 0
        Lighting.ExposureCompensation = 0.2
    else
        Lighting.Ambient = OriginalLighting.Ambient
        Lighting.ClockTime = OriginalLighting.ClockTime
        Lighting.ExposureCompensation = OriginalLighting.Exposure
    end
end

--==================================================
-- 06. UNIVERSAL MODULE REGISTRY
--==================================================

local function RegisterModule(module)
    assert(type(module) == "table", "Module must be a table")
    assert(type(module.Name) == "string", "Module needs a name")
    assert(type(module.Init) == "function", "Module needs Init")
    table.insert(ModuleRegistry, module)
end

local function LoadGameModules()
    local gameInfo = GetGameInformation()

    for _, module in ipairs(ModuleRegistry) do
        if module.PlaceIds then
            for _, placeId in ipairs(module.PlaceIds) do
                if placeId == gameInfo.PlaceId then
                    local success, result = pcall(module.Init)
                    ModuleStatus[module.Name] = success

                    if success then
                        print("[AUREX] Loaded module:", module.Name)
                    else
                        warn("[AUREX] Module error:", module.Name, result)
                    end
                    break
                end
            end
        end
    end
end

AUREX = {
    Version = VERSION,
    Modules = ModuleRegistry,
    RegisterModule = RegisterModule,
    ReloadModules = LoadGameModules,
    GetGameInformation = GetGameInformation,
    SaveConfig = SaveConfig
}

--==================================================
-- 07. MATCHA INTERFACE
--==================================================

assert(UI, "Matcha UI library unavailable")

UI.AddTab("AUREX", function(tab)
    local info = tab:Section("Session Information", "Left")
    local gameInfo = GetGameInformation()

    info:Text("AUREX Universal Hub")
    info:Text("Version: " .. VERSION)
    info:Text("Game: " .. gameInfo.Name)
    info:Text("Place ID: " .. tostring(gameInfo.PlaceId))
    info:Text("Game ID: " .. tostring(gameInfo.GameId))
    info:Text("Player: " .. LocalPlayer.Name)

    local status = tab:Section("Runtime", "Right")
    local executorName, executorVersion = "Unknown", "Unknown"
    pcall(function()
        executorName, executorVersion = identifyexecutor()
    end)

    status:Text("Executor: " .. executorName)
    status:Text("Executor version: " .. executorVersion)

    local ping = "Unknown"
    pcall(function()
        ping = tostring(GetPingValue()) .. " ms"
    end)
    status:Text("Ping: " .. ping)

    status:Button("Refresh Module Detection", function()
        LoadGameModules()
        Notify("Module detection refreshed")
    end)
end)

UI.AddTab("Player", function(tab)
    local section = tab:Section("Local Character", "Left")
    local humanoid = GetHumanoid()
    local root = GetRoot()

    section:Text("Username: " .. LocalPlayer.Name)
    section:Text("Display Name: " .. LocalPlayer.DisplayName)
    section:Text("User ID: " .. tostring(LocalPlayer.UserId))

    if humanoid then
        section:Text("Health: " .. tostring(math.floor(humanoid.Health)))
        section:Text("Max Health: " .. tostring(humanoid.MaxHealth))
    else
        section:Text("Character unavailable")
    end

    if root then
        local position = root.Position
        section:Text(string.format("Position: %.1f, %.1f, %.1f", position.X, position.Y, position.Z))
    end

    local players = tab:Section("Server Players", "Right")
    local count = 0
    for _, player in ipairs(Players:GetPlayers()) do
        count = count + 1
        players:Text(player.Name)
    end
    players:Text("Total players: " .. tostring(count))
end)

UI.AddTab("Camera", function(tab)
    local section = tab:Section("Camera Configuration", "Left")

    section:Toggle("camera_enabled", "Enable Custom FOV", Config.CameraEnabled, function(state)
        Config.CameraEnabled = state
        ToggleCamera(state)
        SaveConfig()
    end)

    section:SliderInt("camera_fov", "Field of View", 40, 120, Config.FOV, function(value)
        Config.FOV = value
        if Config.CameraEnabled then
            SetFOV(value)
        end
        SaveConfig()
    end)

    section:Button("Reset Camera", function()
        Config.CameraEnabled = false
        ToggleCamera(false)
        Config.FOV = 70
        UI.SetValue("camera_enabled", false)
        UI.SetValue("camera_fov", 70)
        SaveConfig()
        Notify("Camera settings restored")
    end)
end)

UI.AddTab("Visuals", function(tab)
    local section = tab:Section("Environment", "Left")

    section:Toggle("visual_night", "Local Night Mode", Config.NightMode, function(state)
        Config.NightMode = state
        ToggleNightMode(state)
        SaveConfig()
    end)

    section:Text("Changes are local environment settings.")

    section:Button("Restore Environment", function()
        Config.NightMode = false
        ToggleNightMode(false)
        UI.SetValue("visual_night", false)
        SaveConfig()
        Notify("Environment restored")
    end)
end)

UI.AddTab("Modules", function(tab)
    local section = tab:Section("Game Integrations", "Left")
    local gameInfo = GetGameInformation()

    section:Text("Current Game: " .. gameInfo.Name)
    section:Text("Place ID: " .. tostring(gameInfo.PlaceId))

    if #ModuleRegistry == 0 then
        section:Text("No optional modules registered.")
    end

    for _, module in ipairs(ModuleRegistry) do
        local state = ModuleStatus[module.Name]
        local label = state == true and "Loaded" or (state == false and "Failed" or "Not matched")
        section:Text(module.Name .. " - " .. label)
        if module.Description then
            section:Text(module.Description)
        end
    end

    section:Button("Rescan Current Game", function()
        ModuleStatus = {}
        LoadGameModules()
        Notify("Game modules rescanned")
    end)
end)

UI.AddTab("Settings", function(tab)
    local section = tab:Section("Configuration", "Left")

    section:Toggle("settings_notifications", "Notifications", Config.Notifications, function(state)
        Config.Notifications = state
        SaveConfig()
    end)

    section:Button("Save Configuration", function()
        if SaveConfig() then
            Notify("Configuration saved")
        end
    end)

    section:Button("Restore Defaults", function()
        for key, value in pairs(Defaults) do
            Config[key] = value
        end

        ToggleCamera(false)
        ToggleNightMode(false)
        UI.SetValue("camera_enabled", false)
        UI.SetValue("camera_fov", Defaults.FOV)
        UI.SetValue("visual_night", false)
        UI.SetValue("settings_notifications", true)
        SaveConfig()
        Notify("Default configuration restored")
    end)

    section:Button("Unload AUREX", function()
        ToggleCamera(false)
        ToggleNightMode(false)

        UI.RemoveTab("AUREX")
        UI.RemoveTab("Player")
        UI.RemoveTab("Camera")
        UI.RemoveTab("Visuals")
        UI.RemoveTab("Modules")
        UI.RemoveTab("Settings")

        Notify("AUREX unloaded")
    end)
end)

--==================================================
-- 08. STARTUP
--==================================================

LoadGameModules()

-- Apply persisted local settings after widgets are created.
if Config.CameraEnabled then
    ToggleCamera(true)
end

if Config.NightMode then
    ToggleNightMode(true)
end

Notify("AUREX v" .. VERSION .. " initialized")

print("--------------------------------")
print(" AUREX UNIVERSAL HUB")
print(" Version: " .. VERSION)
print(" Game: " .. GetGameInformation().Name)
print(" Modules: " .. #ModuleRegistry)
print(" Status: Ready")
print("--------------------------------")

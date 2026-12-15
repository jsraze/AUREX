--[[
    AUREX UNIVERSAL HUB
    Version: 1.1.0
    Runtime: Matcha
    Universal, client-side utilities and optional authorized integrations.

    This script intentionally does not duplicate Matcha's Server Browser or
    provide cheats, server-authority bypasses, or controls over other players.
]]

--==================================================
-- 01. CORE / SERVICES
--==================================================

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local VERSION = "1.1.0"
local ROOT_PATH = "AUREX"
local CONFIG_PATH = ROOT_PATH .. "/config.json"
local WAYPOINT_PATH = ROOT_PATH .. "/waypoints.json"
local SESSION_PATH = ROOT_PATH .. "/sessions.txt"

local function EnsureFolder()
    pcall(function()
        if not isfolder(ROOT_PATH) then makefolder(ROOT_PATH) end
    end)
end
EnsureFolder()

local function ReadJSON(path, fallback)
    local ok, result = pcall(function()
        if not isfile(path) then return fallback end
        return HttpService:JSONDecode(readfile(path))
    end)
    if ok and type(result) == "table" then return result end
    return fallback
end

local function WriteJSON(path, value)
    EnsureFolder()
    local ok, err = pcall(function()
        writefile(path, HttpService:JSONEncode(value))
    end)
    if not ok then warn("[AUREX] File write failed:", err) end
    return ok
end

local function GetCamera()
    return workspace.CurrentCamera
end

local function GetCharacter(player)
    player = player or LocalPlayer
    return player and player.Character
end

local function GetHumanoid(player)
    local character = GetCharacter(player)
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function GetRoot(player)
    local character = GetCharacter(player)
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function GetPosition(player)
    local root = GetRoot(player)
    return root and root.Position
end

local function FormatVector(vector)
    return string.format("%.2f, %.2f, %.2f", vector.X, vector.Y, vector.Z)
end

local function GetGameInformation()
    local gameName = "Roblox Experience"
    pcall(function()
        if game.Name and game.Name ~= "" then gameName = game.Name end
    end)
    return {
        Name = gameName,
        PlaceId = game.PlaceId,
        GameId = game.GameId,
        JobId = game.JobId
    }
end

--==================================================
-- 02. CONFIGURATION / PROFILES
--==================================================

local Defaults = {
    CameraEnabled = false,
    FOV = 70,
    NightMode = false,
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    Notifications = true,
    ShowSessionInfo = true,
    PerformanceMonitor = true,
    CompactReadouts = false
}

local Config = {}
for key, value in pairs(Defaults) do Config[key] = value end

local savedConfig = ReadJSON(CONFIG_PATH, {})
for key, default in pairs(Defaults) do
    if type(savedConfig[key]) == type(default) then
        Config[key] = savedConfig[key]
    end
end

local function SaveConfig()
    return WriteJSON(CONFIG_PATH, Config)
end

local function SanitizeName(value)
    value = tostring(value or ""):gsub("[^%w_%-]", "_")
    return value:sub(1, 28)
end

local function SaveProfile(name)
    name = SanitizeName(name)
    if name == "" then return false end
    local payload = {
        Version = VERSION,
        SavedAt = os.time(),
        Config = Config
    }
    return WriteJSON(ROOT_PATH .. "/profile_" .. name .. ".json", payload)
end

local function LoadProfile(name)
    name = SanitizeName(name)
    if name == "" then return false end
    local data = ReadJSON(ROOT_PATH .. "/profile_" .. name .. ".json", nil)
    if not data or type(data.Config) ~= "table" then return false end
    for key, default in pairs(Defaults) do
        if type(data.Config[key]) == type(default) then
            Config[key] = data.Config[key]
        end
    end
    SaveConfig()
    return true
end

local function ListProfiles()
    local result = {}
    local ok, files = pcall(function() return listfiles(ROOT_PATH) end)
    if not ok or type(files) ~= "table" then return result end
    for _, path in ipairs(files) do
        local name = tostring(path):match("profile_(.+)%.json$")
        if name then table.insert(result, name) end
    end
    table.sort(result)
    return result
end

--==================================================
-- 03. NOTIFICATIONS / EVENT LOG
--==================================================

local NotificationLog = {}
local MAX_NOTIFICATIONS = 40

local function LogEvent(message)
    table.insert(NotificationLog, 1, {
        Time = os.date("%H:%M:%S"),
        Message = tostring(message)
    })
    while #NotificationLog > MAX_NOTIFICATIONS do
        table.remove(NotificationLog)
    end
end

local function Notify(message)
    LogEvent(message)
    if Config.Notifications then
        pcall(function()
            notify(tostring(message), "AUREX", 3)
        end)
    end
end

--==================================================
-- 04. LOCAL CAMERA / ENVIRONMENT
--==================================================

local OriginalFOV = nil
local OriginalLighting = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime
}

local function SetFOV(value)
    local camera = GetCamera()
    if camera then camera.FieldOfView = math.clamp(value, 40, 120) end
end

local function ToggleCamera(state)
    local camera = GetCamera()
    if not camera then return end
    if state then
        if OriginalFOV == nil then OriginalFOV = camera.FieldOfView end
        SetFOV(Config.FOV)
    elseif OriginalFOV ~= nil then
        camera.FieldOfView = OriginalFOV
        OriginalFOV = nil
    end
end

local function ApplyEnvironment()
    if Config.NightMode then
        Lighting.Ambient = Color3.fromRGB(105, 105, 120)
        Lighting.OutdoorAmbient = Color3.fromRGB(75, 75, 90)
        Lighting.ClockTime = 0
    else
        Lighting.Ambient = OriginalLighting.Ambient
        Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient
        Lighting.ClockTime = Config.ClockTime
    end
    Lighting.Brightness = Config.Brightness
end

local function RestoreEnvironment()
    Lighting.Ambient = OriginalLighting.Ambient
    Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient
    Lighting.Brightness = OriginalLighting.Brightness
    Lighting.ClockTime = OriginalLighting.ClockTime
    Config.NightMode = false
end

--==================================================
-- 05. PERFORMANCE MONITOR
--==================================================

local FrameCount = 0
local FrameWindowStart = os.clock()
local CurrentFPS = 0
local LastDelta = 0
local PerformanceConnection = nil

PerformanceConnection = RunService.RenderStepped:Connect(function(deltaTime)
    FrameCount = FrameCount + 1
    LastDelta = deltaTime or 0
    local now = os.clock()
    local elapsed = now - FrameWindowStart
    if elapsed >= 1 then
        CurrentFPS = math.floor((FrameCount / elapsed) + 0.5)
        FrameCount = 0
        FrameWindowStart = now
    end
end)

local function GetPing()
    local ok, value = pcall(function()
        return LocalPlayer:GetNetworkPing() * 1000
    end)
    if ok then return math.floor(value + 0.5) end
    return nil
end

--==================================================
-- 06. WAYPOINTS (BOOKMARKS ONLY)
--==================================================

local Waypoints = ReadJSON(WAYPOINT_PATH, {})
if type(Waypoints) ~= "table" then Waypoints = {} end
local WaypointInputName = "My Waypoint"
local WaypointDeleteName = ""
local InspectorQuery = ""
local ProfileInputName = "default"

local function SaveWaypoint(name)
    name = tostring(name or ""):sub(1, 32)
    if name == "" then return false end
    local position = GetPosition()
    if not position then return false end
    Waypoints[name] = {
        X = position.X,
        Y = position.Y,
        Z = position.Z,
        PlaceId = game.PlaceId,
        CreatedAt = os.time()
    }
    return WriteJSON(WAYPOINT_PATH, Waypoints)
end

local function DeleteWaypoint(name)
    if Waypoints[name] == nil then return false end
    Waypoints[name] = nil
    return WriteJSON(WAYPOINT_PATH, Waypoints)
end

local function ListWaypointNames()
    local names = {}
    for name in pairs(Waypoints) do table.insert(names, name) end
    table.sort(names)
    return names
end

--==================================================
-- 07. SESSION LOGGER / PLAYER DASHBOARD
--==================================================

local SessionStarted = os.time()
local SessionConnections = {}

local function AppendSessionLine(message)
    pcall(function()
        EnsureFolder()
        appendfile(SESSION_PATH, "[" .. os.date("%Y-%m-%d %H:%M:%S") .. "] " .. tostring(message) .. "\n")
    end)
end

table.insert(SessionConnections, Players.PlayerAdded:Connect(function(player)
    LogEvent(player.Name .. " joined")
    AppendSessionLine(player.Name .. " joined")
end))

table.insert(SessionConnections, Players.PlayerRemoving:Connect(function(player)
    LogEvent(player.Name .. " left")
    AppendSessionLine(player.Name .. " left")
end))

AppendSessionLine("Session started | PlaceId=" .. tostring(game.PlaceId) .. " | JobId=" .. tostring(game.JobId))

local function GetPlayerSummary()
    local rows = {}
    for _, player in ipairs(Players:GetPlayers()) do
        local humanoid = GetHumanoid(player)
        local position = GetPosition(player)
        local distance = nil
        local localPosition = GetPosition(LocalPlayer)
        if position and localPosition then
            distance = (position - localPosition).Magnitude
        end
        table.insert(rows, {
            Name = player.Name,
            DisplayName = player.DisplayName,
            Health = humanoid and math.floor(humanoid.Health) or nil,
            MaxHealth = humanoid and math.floor(humanoid.MaxHealth) or nil,
            Distance = distance
        })
    end
    return rows
end

--==================================================
-- 08. READ-ONLY OBJECT INSPECTOR
--==================================================

local function InspectWorkspace(query, limit)
    query = string.lower(tostring(query or ""))
    limit = math.clamp(tonumber(limit) or 20, 1, 50)
    local found = {}
    local scanned = 0
    local ok, descendants = pcall(function() return workspace:GetDescendants() end)
    if not ok then return found, 0 end

    for _, object in ipairs(descendants) do
        scanned = scanned + 1
        if query == "" or string.find(string.lower(object.Name), query, 1, true) then
            table.insert(found, {
                Name = object.Name,
                ClassName = object.ClassName,
                Parent = object.Parent and object.Parent.Name or "nil"
            })
            if #found >= limit then break end
        end
    end
    return found, scanned
end

--==================================================
-- 09. OPTIONAL GAME MODULE REGISTRY
--==================================================

local ModuleRegistry = {}
local ModuleStatus = {}

local function RegisterModule(module)
    assert(type(module) == "table", "Module must be a table")
    assert(type(module.Name) == "string", "Module needs a name")
    assert(type(module.Init) == "function", "Module needs Init")
    table.insert(ModuleRegistry, module)
end

local function LoadGameModules()
    local gameInfo = GetGameInformation()
    for _, module in ipairs(ModuleRegistry) do
        local matches = module.PlaceIds == nil
        if module.PlaceIds then
            for _, placeId in ipairs(module.PlaceIds) do
                if placeId == gameInfo.PlaceId then matches = true break end
            end
        end

        if matches and not ModuleStatus[module.Name] then
            local ok, err = pcall(module.Init)
            ModuleStatus[module.Name] = ok
            if ok then
                LogEvent("Module loaded: " .. module.Name)
            else
                warn("[AUREX] Module error:", module.Name, err)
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
    SaveConfig = SaveConfig,
    SaveWaypoint = SaveWaypoint,
    GetWaypoints = function() return Waypoints end,
    Notify = Notify
}

--==================================================
-- 10. MATCHA UI
--==================================================

assert(UI, "Matcha UI library unavailable")

UI.AddTab("AUREX", function(tab)
    local info = tab:Section("Overview", "Left")
    local gameInfo = GetGameInformation()
    info:Text("AUREX Universal Hub | v" .. VERSION)
    info:Text("Experience: " .. gameInfo.Name)
    info:Text("Place ID: " .. tostring(gameInfo.PlaceId))
    info:Text("Game ID: " .. tostring(gameInfo.GameId))
    info:Text("Job ID: " .. tostring(gameInfo.JobId))
    info:Text("Local player: " .. LocalPlayer.Name)
    info:Text("Players: " .. tostring(#Players:GetPlayers()))

    local runtime = tab:Section("Live Runtime", "Right")
    if Config.ShowSessionInfo then
        runtime:Text("FPS: " .. tostring(CurrentFPS))
        runtime:Text("Frame time: " .. string.format("%.2f ms", LastDelta * 1000))
        local ping = GetPing()
        runtime:Text("Ping: " .. (ping and (tostring(ping) .. " ms") or "Unavailable"))
        runtime:Text("Session: " .. tostring(math.floor(os.time() - SessionStarted)) .. " seconds")
    else
        runtime:Text("Session readouts are hidden in Settings.")
    end
    runtime:Button("Refresh game modules", function()
        LoadGameModules()
        Notify("Game module scan completed")
    end)
end)

UI.AddTab("Player", function(tab)
    local localSection = tab:Section("Local Player", "Left")
    local humanoid = GetHumanoid()
    local position = GetPosition()
    localSection:Text("Username: " .. LocalPlayer.Name)
    if not Config.CompactReadouts then
        localSection:Text("Display name: " .. LocalPlayer.DisplayName)
        localSection:Text("User ID: " .. tostring(LocalPlayer.UserId))
    end
    localSection:Text("Health: " .. (humanoid and (tostring(math.floor(humanoid.Health)) .. " / " .. tostring(math.floor(humanoid.MaxHealth))) or "Unavailable"))
    localSection:Text("Position: " .. (position and FormatVector(position) or "Unavailable"))
    localSection:Text("WalkSpeed: " .. (humanoid and tostring(humanoid.WalkSpeed) or "Unavailable"))
    localSection:Text("JumpPower: " .. (humanoid and tostring(humanoid.JumpPower) or "Unavailable"))

    local roster = tab:Section("Player Roster", "Right")
    for _, row in ipairs(GetPlayerSummary()) do
        local label = row.Name
        if row.Health then label = label .. " | HP " .. row.Health .. "/" .. row.MaxHealth end
        if row.Distance then label = label .. " | " .. math.floor(row.Distance) .. " studs" end
        roster:Text(label)
    end
    roster:Text("Roster count: " .. tostring(#Players:GetPlayers()))
end)

UI.AddTab("Camera", function(tab)
    local camera = tab:Section("Local Camera", "Left")
    camera:Toggle("aurex_camera_enabled", "Custom FOV", Config.CameraEnabled, function(state)
        Config.CameraEnabled = state
        ToggleCamera(state)
        SaveConfig()
    end)
    local cameraKey = camera:Keybind("aurex_camera_key", 0, "toggle")
    cameraKey:AddToHotkey("Custom FOV", "aurex_camera_enabled")
    if cameraKey:IsEnabled() ~= Config.CameraEnabled then
        Config.CameraEnabled = cameraKey:IsEnabled()
        ToggleCamera(Config.CameraEnabled)
        SaveConfig()
    end
    camera:SliderInt("aurex_camera_fov", "Field of View", 40, 120, Config.FOV, function(value)
        Config.FOV = value
        if Config.CameraEnabled then SetFOV(value) end
        SaveConfig()
    end)
    camera:Button("Restore original FOV", function()
        Config.CameraEnabled = false
        ToggleCamera(false)
        UI.SetValue("aurex_camera_enabled", false)
        Notify("Camera restored")
    end)

    local view = tab:Section("Camera Information", "Right")
    local current = GetCamera()
    view:Text("Camera type: " .. (current and tostring(current.CameraType) or "Unavailable"))
    view:Text("Camera FOV: " .. (current and tostring(math.floor(current.FieldOfView)) or "Unavailable"))
    view:Text("Camera subject: " .. (current and current.CameraSubject and current.CameraSubject.Name or "Unavailable"))
    view:Text("Camera controls affect only your local view.")
end)

UI.AddTab("Visuals", function(tab)
    local env = tab:Section("Environment", "Left")
    env:Toggle("aurex_night_mode", "Local night mode", Config.NightMode, function(state)
        Config.NightMode = state
        ApplyEnvironment()
        SaveConfig()
    end)
    local nightKey = env:Keybind("aurex_night_key", 0, "toggle")
    nightKey:AddToHotkey("Night Mode", "aurex_night_mode")
    if nightKey:IsEnabled() ~= Config.NightMode then
        Config.NightMode = nightKey:IsEnabled()
        ApplyEnvironment()
        SaveConfig()
    end
    env:SliderInt("aurex_brightness", "Brightness", 0, 10, math.floor(Config.Brightness), function(value)
        Config.Brightness = value
        Lighting.Brightness = value
        SaveConfig()
    end)
    env:SliderInt("aurex_clock_time", "Time of day", 0, 24, math.floor(Config.ClockTime), function(value)
        Config.ClockTime = value
        if not Config.NightMode then Lighting.ClockTime = value end
        SaveConfig()
    end)
    env:Button("Restore original environment", function()
        RestoreEnvironment()
        UI.SetValue("aurex_night_mode", false)
        Notify("Environment restored")
    end)

    local info = tab:Section("Visual Settings", "Right")
    info:Text("These are local Lighting and camera presentation changes.")
    info:Text("No other player's character or screen is modified.")
    info:Toggle("aurex_compact_readouts", "Compact readouts", Config.CompactReadouts, function(value)
        Config.CompactReadouts = value
        SaveConfig()
    end)
end)

UI.AddTab("Performance", function(tab)
    local monitor = tab:Section("Performance Monitor", "Left")
    monitor:Toggle("aurex_performance_monitor", "Show performance readouts", Config.PerformanceMonitor, function(state)
        Config.PerformanceMonitor = state
        SaveConfig()
    end)
    if Config.PerformanceMonitor then
        monitor:Text("FPS: " .. tostring(CurrentFPS))
        monitor:Text("Frame time: " .. string.format("%.2f ms", LastDelta * 1000))
        local ping = GetPing()
        monitor:Text("Network ping: " .. (ping and (tostring(ping) .. " ms") or "Unavailable"))
        monitor:Text("Players in session: " .. tostring(#Players:GetPlayers()))
        monitor:Text("Session uptime: " .. tostring(math.floor(os.time() - SessionStarted)) .. " sec")
    else
        monitor:Text("Performance readouts hidden.")
    end
    monitor:Button("Write performance snapshot to log", function()
        AppendSessionLine("Performance | FPS=" .. CurrentFPS .. " | FrameMs=" .. string.format("%.2f", LastDelta * 1000) .. " | Ping=" .. tostring(GetPing()))
        Notify("Performance snapshot logged")
    end)

    local diagnostics = tab:Section("Diagnostics", "Right")
    diagnostics:Text("Place ID: " .. tostring(game.PlaceId))
    diagnostics:Text("Workspace descendants: " .. tostring(#workspace:GetDescendants()))
    diagnostics:Text("Lua heap: " .. (collectgarbage and tostring(math.floor(collectgarbage("count"))) .. " KB" or "Unavailable"))
    diagnostics:Text("Monitor is observational; it does not change game performance settings.")
end)

UI.AddTab("Waypoints", function(tab)
    local save = tab:Section("Waypoint Bookmarks", "Left")
    save:InputText("aurex_waypoint_name", "Waypoint name", WaypointInputName, function(value)
        WaypointInputName = value
    end)
    save:Button("Save current position", function()
        if SaveWaypoint(WaypointInputName) then
            Notify("Waypoint saved: " .. WaypointInputName)
        else
            Notify("Could not save waypoint")
        end
    end)
    save:Text("Waypoints are coordinate bookmarks only; AUREX does not teleport you.")

    local list = tab:Section("Saved Coordinates", "Right")
    local names = ListWaypointNames()
    if #names == 0 then list:Text("No waypoints saved yet.") end
    for _, name in ipairs(names) do
        local point = Waypoints[name]
        list:Text(name .. " | " .. string.format("%.1f, %.1f, %.1f", point.X, point.Y, point.Z) .. " | Place " .. tostring(point.PlaceId))
    end
    list:Button("Refresh waypoint list", function()
        Notify("Waypoint list refreshed")
    end)
    list:InputText("aurex_delete_waypoint", "Name to delete", WaypointDeleteName, function(name)
        WaypointDeleteName = name
    end)
    list:Button("Delete named waypoint", function()
        if DeleteWaypoint(WaypointDeleteName) then Notify("Deleted waypoint: " .. WaypointDeleteName) else Notify("Waypoint not found") end
    end)
end)

UI.AddTab("Inspector", function(tab)
    local search = tab:Section("Read-only Workspace Inspector", "Left")
    search:InputText("aurex_inspector_query", "Find object by name", InspectorQuery, function(value)
        InspectorQuery = value
    end)
    search:Text("Search is read-only and limited to the first 50 matches.")
    search:Button("Run inspection", function()
        local results, scanned = InspectWorkspace(InspectorQuery, 50)
        LogEvent("Inspector scanned " .. tostring(scanned) .. " objects; found " .. tostring(#results))
        for _, item in ipairs(results) do
            print("[AUREX Inspector] " .. item.Name .. " | " .. item.ClassName .. " | Parent: " .. item.Parent)
        end
        Notify("Inspector results printed to console: " .. tostring(#results))
    end)

    local details = tab:Section("Inspection Notes", "Right")
    details:Text("Results are printed in the Matcha console.")
    details:Text("No instances are modified, invoked, or deleted.")
    details:Text("Use this for learning your own experience hierarchy.")
end)

UI.AddTab("Modules", function(tab)
    local section = tab:Section("Game Integrations", "Left")
    section:Text("Current Place ID: " .. tostring(game.PlaceId))
    if #ModuleRegistry == 0 then section:Text("No optional modules registered.") end
    for _, module in ipairs(ModuleRegistry) do
        local status = ModuleStatus[module.Name]
        local label = status == true and "Loaded" or (status == false and "Failed" or "Not matched")
        section:Text(module.Name .. " | " .. label)
        if module.Description then section:Text(module.Description) end
    end
    section:Button("Rescan integrations", function()
        ModuleStatus = {}
        LoadGameModules()
        Notify("Module scan completed")
    end)

    local manager = tab:Section("Module Contract", "Right")
    manager:Text("Modules are source-controlled integrations registered before the initial scan.")
    manager:Text("Place ID matching is optional. Init runs once per scan.")
    manager:Text("AUREX does not fetch unknown scripts or run arbitrary remote modules.")
end)

UI.AddTab("Session", function(tab)
    local summary = tab:Section("Session Summary", "Left")
    summary:Text("Started: " .. os.date("%Y-%m-%d %H:%M:%S", SessionStarted))
    summary:Text("Elapsed: " .. tostring(math.floor(os.time() - SessionStarted)) .. " seconds")
    summary:Text("Players currently present: " .. tostring(#Players:GetPlayers()))
    summary:Text("Place ID: " .. tostring(game.PlaceId))
    summary:Button("Log session snapshot", function()
        AppendSessionLine("Snapshot | Players=" .. #Players:GetPlayers() .. " | Uptime=" .. (os.time() - SessionStarted) .. "s")
        Notify("Session snapshot logged")
    end)

    local events = tab:Section("Recent Events", "Right")
    if #NotificationLog == 0 then events:Text("No events recorded.") end
    for index = 1, math.min(#NotificationLog, 12) do
        local entry = NotificationLog[index]
        events:Text(entry.Time .. " | " .. entry.Message)
    end
    events:Text("Full session log: " .. SESSION_PATH)
end)

UI.AddTab("Profiles", function(tab)
    local profile = tab:Section("Configuration Profiles", "Left")
    profile:InputText("aurex_profile_name", "Profile name", ProfileInputName, function(value)
        ProfileInputName = value
    end)
    profile:Button("Save profile", function()
        if SaveProfile(ProfileInputName) then Notify("Profile saved: " .. SanitizeName(ProfileInputName)) else Notify("Profile save failed") end
    end)
    profile:Button("Load profile", function()
        if LoadProfile(ProfileInputName) then
            UI.SetValue("aurex_camera_enabled", Config.CameraEnabled)
            UI.SetValue("aurex_camera_fov", Config.FOV)
            UI.SetValue("aurex_night_mode", Config.NightMode)
            ApplyEnvironment()
            Notify("Profile loaded: " .. SanitizeName(ProfileInputName))
        else
            Notify("Profile not found")
        end
    end)
    profile:Text("Profiles store AUREX settings in the Matcha workspace.")

    local saved = tab:Section("Available Profiles", "Right")
    local profiles = ListProfiles()
    if #profiles == 0 then saved:Text("No saved profiles.") end
    for _, name in ipairs(profiles) do saved:Text(name) end
end)

UI.AddTab("Settings", function(tab)
    local general = tab:Section("General", "Left")
    general:Toggle("aurex_notifications", "Notifications", Config.Notifications, function(state)
        Config.Notifications = state
        SaveConfig()
    end)
    general:Toggle("aurex_show_session", "Session readouts", Config.ShowSessionInfo, function(state)
        Config.ShowSessionInfo = state
        SaveConfig()
    end)
    general:Toggle("aurex_compact_readouts_setting", "Compact player readouts", Config.CompactReadouts, function(state)
        Config.CompactReadouts = state
        SaveConfig()
    end)
    general:Button("Save current settings", function()
        if SaveConfig() then Notify("Settings saved") end
    end)
    general:Button("Restore defaults", function()
        for key, value in pairs(Defaults) do Config[key] = value end
        ToggleCamera(false)
        RestoreEnvironment()
        SaveConfig()
        Notify("Default settings restored; reopen tabs to refresh values")
    end)

    local interface = tab:Section("Interface / Keybinds", "Right")
    interface:Text("AUREX uses Matcha's native tab and widget styling.")
    interface:Text("Bind utility toggles with the keybind control beside each toggle.")
    interface:Text("Matcha's own menu settings and Server Browser remain native Matcha features.")
    interface:Button("Unload AUREX", function()
        ToggleCamera(false)
        RestoreEnvironment()
        for _, connection in ipairs(SessionConnections) do
            pcall(function() connection:Disconnect() end)
        end
        if PerformanceConnection then pcall(function() PerformanceConnection:Disconnect() end) end
        local tabs = {"AUREX", "Player", "Camera", "Visuals", "Performance", "Waypoints", "Inspector", "Modules", "Session", "Profiles", "Settings"}
        for _, name in ipairs(tabs) do pcall(function() UI.RemoveTab(name) end) end
        LogEvent("AUREX unloaded")
        print("[AUREX] Unloaded cleanly.")
    end)
end)

--==================================================
-- 11. STARTUP
--==================================================

LoadGameModules()
if Config.CameraEnabled then ToggleCamera(true) end
ApplyEnvironment()
Notify("AUREX v" .. VERSION .. " initialized")

print("--------------------------------")
print(" AUREX UNIVERSAL HUB")
print(" Version: " .. VERSION)
print(" Place ID: " .. tostring(game.PlaceId))
print(" Registered modules: " .. tostring(#ModuleRegistry))
print(" Server Browser: provided by Matcha")
print(" Status: Ready")
print("--------------------------------")

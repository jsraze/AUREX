--[[
    AUREX UNIVERSAL HUB
    Version: 1.2.0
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
local VERSION = "1.2.0"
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
        Lighting.ClockTime = 0
    else
        Lighting.Ambient = OriginalLighting.Ambient
        Lighting.ClockTime = Config.ClockTime
    end
end

local function RestoreEnvironment()
    Lighting.Ambient = OriginalLighting.Ambient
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

pcall(function()
    table.insert(SessionConnections, Players.PlayerAdded:Connect(function(player)
        LogEvent(player.Name .. " joined")
        AppendSessionLine(player.Name .. " joined")
    end))
end)

pcall(function()
    table.insert(SessionConnections, Players.PlayerRemoving:Connect(function(player)
        LogEvent(player.Name .. " left")
        AppendSessionLine(player.Name .. " left")
    end))
end)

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

-- One Matcha tab, with native tabbed pages inside a single section.
-- This keeps AUREX visually contained and follows Matcha's UI Binding API.
UI.AddTab("AUREX", function(tab)
    local gameInfo = GetGameInformation()
    local pages = {"Home", "Player", "Camera", "Visuals", "Performance", "Waypoints", "Inspector", "Modules", "Session", "Profiles", "Settings"}
    local panel = tab:Section("AUREX | Universal Utilities", "Left", pages, 760)

    if panel.page == 0 then
        panel:Text("AUREX  |  v" .. VERSION)
        panel:Spacing()
        panel:Text("EXPERIENCE")
        panel:Text(gameInfo.Name)
        panel:Text("PLACE ID")
        panel:Text(tostring(gameInfo.PlaceId))
        panel:Text("GAME ID")
        panel:Text(tostring(gameInfo.GameId))
        panel:Text("LOCAL PLAYER")
        panel:Text(LocalPlayer.Name)
        panel:Text("PLAYERS IN SESSION")
        panel:Text(tostring(#Players:GetPlayers()))
        panel:Spacing()
        panel:Button("Refresh game integrations", function()
            ModuleStatus = {}
            LoadGameModules()
            Notify("Game integration scan completed")
        end)
        panel:Button("Save current configuration", function()
            if SaveConfig() then Notify("Configuration saved") end
        end)

    elseif panel.page == 1 then
        local humanoid = GetHumanoid()
        local position = GetPosition()
        panel:Text("LOCAL PLAYER")
        panel:Text(LocalPlayer.Name)
        panel:Text("USER ID")
        panel:Text(tostring(LocalPlayer.UserId))
        panel:Text("HEALTH")
        panel:Text(humanoid and (tostring(math.floor(humanoid.Health)) .. " / " .. tostring(math.floor(humanoid.MaxHealth))) or "Unavailable")
        panel:Text("POSITION")
        panel:Text(position and FormatVector(position) or "Unavailable")
        panel:Spacing()
        panel:Text("PLAYER ROSTER")
        for _, row in ipairs(GetPlayerSummary()) do
            local line = row.Name
            if row.Health then line = line .. "  |  " .. row.Health .. "/" .. row.MaxHealth .. " HP" end
            if row.Distance then line = line .. "  |  " .. math.floor(row.Distance) .. " studs" end
            panel:Text(line)
        end

    elseif panel.page == 2 then
        panel:Text("LOCAL CAMERA")
        panel:Toggle("aurex_camera_enabled", "Custom FOV", Config.CameraEnabled, function(state)
            Config.CameraEnabled = state
            ToggleCamera(state)
            SaveConfig()
        end)
        local cameraKey = panel:Keybind("aurex_camera_key", 0, "toggle")
        cameraKey:AddToHotkey("Custom FOV", "aurex_camera_enabled")
        if cameraKey:GetKeyName() ~= "none" and cameraKey:IsEnabled() ~= Config.CameraEnabled then
            Config.CameraEnabled = cameraKey:IsEnabled()
            ToggleCamera(Config.CameraEnabled)
            SaveConfig()
        end
        panel:SliderInt("aurex_camera_fov", "Field of View", 40, 120, Config.FOV, function(value)
            Config.FOV = value
            if Config.CameraEnabled then SetFOV(value) end
            SaveConfig()
        end)
        panel:Button("Restore original FOV", function()
            Config.CameraEnabled = false
            ToggleCamera(false)
            UI.SetValue("aurex_camera_enabled", false)
            Notify("Camera restored")
        end)
        local camera = GetCamera()
        panel:Text("CURRENT FOV")
        panel:Text(camera and tostring(math.floor(camera.FieldOfView)) or "Unavailable")

    elseif panel.page == 3 then
        panel:Text("LOCAL ENVIRONMENT")
        panel:Toggle("aurex_night_mode", "Night mode", Config.NightMode, function(state)
            Config.NightMode = state
            ApplyEnvironment()
            SaveConfig()
        end)
        local nightKey = panel:Keybind("aurex_night_key", 0, "toggle")
        nightKey:AddToHotkey("Night Mode", "aurex_night_mode")
        if nightKey:GetKeyName() ~= "none" and nightKey:IsEnabled() ~= Config.NightMode then
            Config.NightMode = nightKey:IsEnabled()
            ApplyEnvironment()
            SaveConfig()
        end
        panel:SliderInt("aurex_clock_time", "Time of day", 0, 24, math.floor(Config.ClockTime), function(value)
            Config.ClockTime = value
            if not Config.NightMode then Lighting.ClockTime = value end
            SaveConfig()
        end)
        panel:Toggle("aurex_compact_readouts", "Compact readouts", Config.CompactReadouts, function(value)
            Config.CompactReadouts = value
            SaveConfig()
        end)
        panel:Button("Restore original environment", function()
            RestoreEnvironment()
            UI.SetValue("aurex_night_mode", false)
            Notify("Environment restored")
        end)

    elseif panel.page == 4 then
        panel:Text("PERFORMANCE MONITOR")
        panel:Toggle("aurex_performance_monitor", "Enable readouts", Config.PerformanceMonitor, function(state)
            Config.PerformanceMonitor = state
            SaveConfig()
        end)
        if Config.PerformanceMonitor then
            panel:Text("FPS")
            panel:Text(tostring(CurrentFPS))
            panel:Text("FRAME TIME")
            panel:Text(string.format("%.2f ms", LastDelta * 1000))
            panel:Text("PLAYERS")
            panel:Text(tostring(#Players:GetPlayers()))
            panel:Text("SESSION UPTIME")
            panel:Text(tostring(math.floor(os.time() - SessionStarted)) .. " seconds")
        end
        panel:Spacing()
        panel:Button("Log performance snapshot", function()
            AppendSessionLine("Performance | FPS=" .. CurrentFPS .. " | FrameMs=" .. string.format("%.2f", LastDelta * 1000))
            Notify("Performance snapshot logged")
        end)
        panel:Text("DIAGNOSTICS")
        panel:Text("Workspace objects: " .. tostring(#workspace:GetDescendants()))
        local heapText = "Unavailable"
        pcall(function() heapText = tostring(math.floor(collectgarbage("count"))) .. " KB" end)
        panel:Text("Lua heap: " .. heapText)

    elseif panel.page == 5 then
        panel:Text("WAYPOINT BOOKMARKS")
        panel:InputText("aurex_waypoint_name", "Waypoint name", WaypointInputName, function(value)
            WaypointInputName = value
        end)
        panel:Button("Save current position", function()
            if SaveWaypoint(WaypointInputName) then
                Notify("Waypoint saved: " .. WaypointInputName)
            else
                Notify("Could not save waypoint")
            end
        end)
        panel:Text("SAVED WAYPOINTS")
        local names = ListWaypointNames()
        if #names == 0 then panel:Text("No saved waypoints") end
        for _, name in ipairs(names) do
            local point = Waypoints[name]
            panel:Text(name)
            panel:Text(string.format("%.1f, %.1f, %.1f  |  Place %s", point.X, point.Y, point.Z, tostring(point.PlaceId)))
        end
        panel:InputText("aurex_delete_waypoint", "Waypoint to delete", WaypointDeleteName, function(value)
            WaypointDeleteName = value
        end)
        panel:Button("Delete selected name", function()
            if DeleteWaypoint(WaypointDeleteName) then
                Notify("Waypoint deleted")
            else
                Notify("Waypoint not found")
            end
        end)

    elseif panel.page == 6 then
        panel:Text("READ-ONLY WORKSPACE INSPECTOR")
        panel:InputText("aurex_inspector_query", "Object name contains", InspectorQuery, function(value)
            InspectorQuery = value
        end)
        panel:Button("Search workspace", function()
            local results, scanned = InspectWorkspace(InspectorQuery, 50)
            LogEvent("Inspector scanned " .. tostring(scanned) .. " objects; found " .. tostring(#results))
            for _, item in ipairs(results) do
                print("[AUREX Inspector] " .. item.Name .. " | " .. item.ClassName .. " | Parent: " .. item.Parent)
            end
            Notify("Inspector printed " .. tostring(#results) .. " matches to console")
        end)
        panel:Text("Search results are printed in the Matcha console.")
        panel:Text("The inspector does not modify, invoke, or delete instances.")

    elseif panel.page == 7 then
        panel:Text("GAME INTEGRATIONS")
        panel:Text("CURRENT PLACE ID")
        panel:Text(tostring(game.PlaceId))
        if #ModuleRegistry == 0 then panel:Text("No optional integrations registered") end
        for _, module in ipairs(ModuleRegistry) do
            local status = ModuleStatus[module.Name]
            local label = status == true and "Loaded" or (status == false and "Failed" or "Not matched")
            panel:Text(module.Name .. "  |  " .. label)
            if module.Description then panel:Text(module.Description) end
        end
        panel:Button("Rescan integrations", function()
            ModuleStatus = {}
            LoadGameModules()
            Notify("Integration scan completed")
        end)
        panel:Text("Integrations must be included in the AUREX source before startup.")

    elseif panel.page == 8 then
        panel:Text("SESSION")
        panel:Text("STARTED")
        panel:Text(os.date("%Y-%m-%d %H:%M:%S", SessionStarted))
        panel:Text("ELAPSED")
        panel:Text(tostring(math.floor(os.time() - SessionStarted)) .. " seconds")
        panel:Text("PLAYERS PRESENT")
        panel:Text(tostring(#Players:GetPlayers()))
        panel:Button("Write session snapshot", function()
            AppendSessionLine("Snapshot | Players=" .. #Players:GetPlayers() .. " | Uptime=" .. (os.time() - SessionStarted) .. "s")
            Notify("Session snapshot logged")
        end)
        panel:Text("RECENT EVENTS")
        if #NotificationLog == 0 then panel:Text("No events recorded") end
        for index = 1, math.min(#NotificationLog, 10) do
            local entry = NotificationLog[index]
            panel:Text(entry.Time .. "  |  " .. entry.Message)
        end
        panel:Text("Log file: " .. SESSION_PATH)

    elseif panel.page == 9 then
        panel:Text("CONFIGURATION PROFILES")
        panel:InputText("aurex_profile_name", "Profile name", ProfileInputName, function(value)
            ProfileInputName = value
        end)
        panel:Button("Save profile", function()
            if SaveProfile(ProfileInputName) then
                Notify("Profile saved: " .. SanitizeName(ProfileInputName))
            else
                Notify("Profile save failed")
            end
        end)
        panel:Button("Load profile", function()
            if LoadProfile(ProfileInputName) then
                UI.SetValue("aurex_camera_enabled", Config.CameraEnabled)
                UI.SetValue("aurex_camera_fov", Config.FOV)
                UI.SetValue("aurex_night_mode", Config.NightMode)
                ToggleCamera(Config.CameraEnabled)
                ApplyEnvironment()
                Notify("Profile loaded: " .. SanitizeName(ProfileInputName))
            else
                Notify("Profile not found")
            end
        end)
        panel:Text("SAVED PROFILES")
        local profiles = ListProfiles()
        if #profiles == 0 then panel:Text("No saved profiles") end
        for _, name in ipairs(profiles) do panel:Text(name) end

    elseif panel.page == 10 then
        panel:Text("GENERAL")
        panel:Toggle("aurex_notifications", "Notifications", Config.Notifications, function(state)
            Config.Notifications = state
            SaveConfig()
        end)
        panel:Toggle("aurex_show_session", "Session readouts", Config.ShowSessionInfo, function(state)
            Config.ShowSessionInfo = state
            SaveConfig()
        end)
        panel:Button("Save settings", function()
            if SaveConfig() then Notify("Settings saved") end
        end)
        panel:Button("Restore defaults", function()
            for key, value in pairs(Defaults) do Config[key] = value end
            ToggleCamera(false)
            RestoreEnvironment()
            SaveConfig()
            Notify("Default settings restored")
        end)
        panel:Spacing()
        panel:Text("MATCHA")
        panel:Text("Server Browser and native menu settings are provided by Matcha.")
        panel:Button("Unload AUREX", function()
            ToggleCamera(false)
            RestoreEnvironment()
            for _, connection in ipairs(SessionConnections) do
                pcall(function() connection:Disconnect() end)
            end
            if PerformanceConnection then pcall(function() PerformanceConnection:Disconnect() end) end
            pcall(function() UI.RemoveTab("AUREX") end)
            LogEvent("AUREX unloaded")
            print("[AUREX] Unloaded cleanly.")
        end)
    end

    local status = tab:Section("LIVE STATUS", "Right")
    status:Text("VERSION")
    status:Text("v" .. VERSION)
    status:Text("EXPERIENCE")
    status:Text(gameInfo.Name)
    status:Text("FPS")
    status:Text(tostring(CurrentFPS))
    status:Text("FRAME TIME")
    status:Text(string.format("%.2f ms", LastDelta * 1000))
    status:Text("PLAYERS")
    status:Text(tostring(#Players:GetPlayers()))
    status:Text("SESSION")
    status:Text(tostring(math.floor(os.time() - SessionStarted)) .. " sec")
    status:Spacing()
    status:Text("MATCHA INTEGRATIONS")
    status:Text("Server Browser: native Matcha feature")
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

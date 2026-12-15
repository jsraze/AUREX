-- AUREX remote loader
-- Uses Matcha's documented httpget() global.
-- Loads the main script from this repository's default branch.

local SOURCE_URL = "https://raw.githubusercontent.com/jsraze/AUREX/refs/heads/main/AUREX.lua"

local downloaded, source = pcall(function()
    return httpget(SOURCE_URL)
end)

if not downloaded then
    warn("[AUREX Loader] Download failed:", source)
    return
end

local chunk = loadstring(source)
if type(chunk) ~= "function" then
    warn("[AUREX Loader] Matcha did not return a runnable script function.")
    return
end

-- Matcha reports loadstring syntax errors in its console when the chunk runs.
local ran, err = pcall(chunk)
if not ran then
    warn("[AUREX Loader] AUREX failed to start:", err)
end

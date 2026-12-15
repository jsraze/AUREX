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

local compiled, chunk = pcall(loadstring, source)
if not compiled or type(chunk) ~= "function" then
    warn("[AUREX Loader] Compilation failed:", chunk)
    return
end

local ran, err = pcall(chunk)
if not ran then
    warn("[AUREX Loader] AUREX failed to start:", err)
end

-- GM:FM Auto Lip Sync
local base = "gmfm_lipsync/"
if SERVER then
    for _, f in ipairs({"profile", "mandarin", "acoustics", "timing", "speech", "recipe", "plan", "audio_picker", "proxy_ui", "dialogs", "menubar", "panel", "client", "draw"}) do
        AddCSLuaFile(base .. f .. ".lua")
    end
    include(base .. "server.lua")
else
    include(base .. "client.lua")
end

-- Report System Initialization
-- Loads all required files for the report system addon

-- Initialize the main table first
ReportSystem = ReportSystem or {}
ReportSystem.Version = "2.0"
ReportSystem.Author = "Report System Team"
ReportSystem.Description = "Advanced report system for Garry's Mod servers"

if SERVER then
    -- Load shared files in correct order
    include("report_system/shared/sh_enums.lua")
    include("report_system/shared/sh_config.lua")
    include("report_system/shared/sh_util.lua")
    include("report_system/shared/sh_permissions.lua")
    
    -- Load server files
    include("report_system/server/sv_core.lua")
    include("report_system/server/sv_networking.lua")
    include("report_system/server/sv_commands.lua")
    
    -- Add client files to download (in correct order)
    AddCSLuaFile("report_system/shared/sh_enums.lua")
    AddCSLuaFile("report_system/shared/sh_config.lua")
    AddCSLuaFile("report_system/shared/sh_util.lua")
    AddCSLuaFile("report_system/shared/sh_permissions.lua")
    
    AddCSLuaFile("report_system/client/cl_networking.lua")
    AddCSLuaFile("report_system/client/cl_ui.lua")
    AddCSLuaFile("report_system/client/cl_commands.lua")
    AddCSLuaFile("report_system/client/cl_notifications.lua")
    AddCSLuaFile("report_system/client/cl_admin_menu.lua") -- Add this new file
    
    print("[Report System] Initialization complete")
    print("[Report System] Tables loaded:")
    print("  ReportSystem:", ReportSystem ~= nil)
    print("  ReportSystem.UI:", ReportSystem.UI ~= nil)
    print("  ReportSystem.HasAdminAccess:", type(ReportSystem.HasAdminAccess))
    
    -- Safely detect admin mod
    timer.Simple(1, function()
        local adminMod = "none"
        if ReportSystem.DetectAdminMod then
            adminMod = ReportSystem.DetectAdminMod()
        end
        print("[Report System] Admin Mod: " .. adminMod)
    end)
end

if CLIENT then
    -- Load shared files in correct order
    include("report_system/shared/sh_enums.lua")
    include("report_system/shared/sh_config.lua")
    include("report_system/shared/sh_util.lua")
    include("report_system/shared/sh_permissions.lua")
    
    -- Load client files
    include("report_system/client/cl_networking.lua")
    include("report_system/client/cl_ui.lua")
    include("report_system/client/cl_commands.lua")
    include("report_system/client/cl_notifications.lua")
    include("report_system/client/cl_admin_menu.lua")
    
    print("[Report System] Client initialized successfully")
end

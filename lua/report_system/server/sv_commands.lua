-- Report System Server Commands
-- Console and chat commands for admins

ReportSystem = ReportSystem or {}

-- Console command to view active reports
concommand.Add("rs_reports", function(ply, cmd, args)
    if IsValid(ply) and not ReportSystem.HasAdminAccess(ply) then
        ply:ChatPrint("[Report System] Access denied.")
        return
    end
    
    local count = table.Count(ReportSystem.Reports)
    if count == 0 then
        if IsValid(ply) then
            ply:ChatPrint("[Report System] No active reports.")
        else
            print("[Report System] No active reports.")
        end
        return
    end
    
    local output = string.format("[Report System] Active Reports (%d):", count)
    if IsValid(ply) then
        ply:ChatPrint(output)
    else
        print(output)
    end
    
    for caseID, report in pairs(ReportSystem.Reports) do
        local status = report.claimed and "CLAIMED" or "OPEN"
        local claimedBy = report.claimed and (IsValid(report.claimedBy) and report.claimedBy:Nick() or "Unknown") or "None"
        local timeAgo = os.time() - report.timestamp
        
        output = string.format("  %s | %s | %s | %s ago | %s", 
            caseID, 
            status, 
            report.reporterName, 
            ReportSystem.Util.FormatTime(timeAgo),
            string.sub(report.message, 1, 50) .. (string.len(report.message) > 50 and "..." or "")
        )
        
        if IsValid(ply) then
            ply:ChatPrint(output)
        else
            print(output)
        end
    end
end)

-- Console command to close a report
concommand.Add("rs_close", function(ply, cmd, args)
    if IsValid(ply) and not ReportSystem.HasAdminAccess(ply) then
        ply:ChatPrint("[Report System] Access denied.")
        return
    end
    
    if not args[1] then
        if IsValid(ply) then
            ply:ChatPrint("[Report System] Usage: rs_close <caseID> [reason]")
        else
            print("[Report System] Usage: rs_close <caseID> [reason]")
        end
        return
    end
    
    local caseID = args[1]
    local reason = table.concat(args, " ", 2) or "Closed via console"
    
    local success = ReportSystem.CloseReport(caseID, ply, reason)
    
    if success then
        if IsValid(ply) then
            ply:ChatPrint("[Report System] Report " .. caseID .. " closed successfully.")
        else
            print("[Report System] Report " .. caseID .. " closed successfully.")
        end
    else
        if IsValid(ply) then
            ply:ChatPrint("[Report System] Failed to close report " .. caseID .. ".")
        else
            print("[Report System] Failed to close report " .. caseID .. ".")
        end
    end
end)

-- Console command to view statistics
concommand.Add("rs_stats", function(ply, cmd, args)
    if IsValid(ply) and not ReportSystem.HasAdminAccess(ply) then
        ply:ChatPrint("[Report System] Access denied.")
        return
    end
    
    local stats = ReportSystem.Statistics
    local activeCount = table.Count(ReportSystem.Reports)
    
    local output = {
        "[Report System] Statistics:",
        "  Active Reports: " .. activeCount,
        "  Total Reports: " .. stats.TotalReports,
        "  Reports Today: " .. stats.ReportsToday,
        "  Last Reset: " .. stats.LastReset
    }
    
    for _, line in ipairs(output) do
        if IsValid(ply) then
            ply:ChatPrint(line)
        else
            print(line)
        end
    end
end)

-- Console command to reload configuration
concommand.Add("rs_reload", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsSuperAdmin() then
        ply:ChatPrint("[Report System] Access denied.")
        return
    end
    
    -- Reload shared config file
    include("report_system/shared/sh_config.lua")
    
    -- Notify all clients to reload
    for _, p in ipairs(player.GetAll()) do
        p:ConCommand("lua_run include('report_system/shared/sh_config.lua')")
    end
    
    if IsValid(ply) then
        ply:ChatPrint("[Report System] Configuration reloaded.")
    else
        print("[Report System] Configuration reloaded.")
    end
end)

hook.Add("PlayerSay", "ReportSystem_TestCommand", function(ply, text)
    if text == "!rstest" and ReportSystem.HasAdminAccess(ply) then
        print("[Report System] Creating test report from chat command")
        
        -- Create test report data
        local reportData = {
            caseID = "TEST_" .. math.random(1000, 9999),
            reporter = ply,
            reporterName = ply:Nick(),
            reporterSteamID = ply:SteamID(),
            message = "This is a test report created via !rstest command",
            timestamp = os.time(),
            claimed = false,
            claimedBy = nil,
            urgent = false,
            position = ply:GetPos()
        }
        
        -- Store and send report
        ReportSystem.Reports[reportData.caseID] = reportData
        ReportSystem.SendReportToAdmins(reportData)
        
        return ""
    end
end)

-- Chat command for quick report closure
hook.Add("PlayerSay", "ReportSystem_AdminCommands", function(ply, text, teamChat)
    if not IsValid(ply) or not ReportSystem.HasAdminAccess(ply) then return end
    
    local args = string.Explode(" ", text)
    local cmd = string.lower(args[1])
    
    if cmd == "!rsclose" or cmd == "!closereport" then
        if not args[2] then
            ply:ChatPrint("[Report System] Usage: !rsclose <caseID> [reason]")
            return ""
        end
        
        local caseID = args[2]
        local reason = table.concat(args, " ", 3) or "Closed by admin"
        
        local success = ReportSystem.CloseReport(caseID, ply, reason)
        
        if success then
            ply:ChatPrint("[Report System] Report closed successfully.")
        else
            ply:ChatPrint("[Report System] Failed to close report.")
        end
        
        return ""
    elseif cmd == "!rslist" or cmd == "!reports" then
        ply:ConCommand("rs_reports")
        return ""
    elseif cmd == "!rsstats" then
        ply:ConCommand("rs_stats")
        return ""
    end
end)

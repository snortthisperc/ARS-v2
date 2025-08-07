-- Report System Server Networking
-- Handles network communication with clients

ReportSystem = ReportSystem or {}

util.AddNetworkString("ReportSystem_RequestActiveReports")
util.AddNetworkString("ReportSystem_ReceiveActiveReports")
util.AddNetworkString("ReportSystem_RequestReportDetails")
util.AddNetworkString("ReportSystem_ReceiveReportDetails")
util.AddNetworkString("ReportSystem_UnclaimReport")
util.AddNetworkString("ReportSystem_RequestMessages")
util.AddNetworkString("ReportSystem_ReceiveMessages")
util.AddNetworkString("ReportSystem_PostMessage")
util.AddNetworkString("ReportSystem_DeleteMessage")
util.AddNetworkString("ReportSystem_DismissReport")
util.AddNetworkString("ReportSystem_RequestClosedReports")
util.AddNetworkString("ReportSystem_ReceiveClosedReports")

-- Handle active reports request
net.Receive("ReportSystem_RequestActiveReports", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local activeReports = {}
    for caseID, report in pairs(ReportSystem.Reports) do
        table.insert(activeReports, report)
    end
    
    net.Start("ReportSystem_ReceiveActiveReports")
        net.WriteTable(activeReports)
    net.Send(ply)
end)

net.Receive("ReportSystem_RequestReportDetails", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local reportID = net.ReadString()
    local report = ReportSystem.Reports[reportID]
    
    if report then
        net.Start("ReportSystem_ReceiveReportDetails")
            net.WriteTable(report)
        net.Send(ply)
    else
        -- Try to find in closed reports history if implemented
        local closedReport = ReportSystem.GetClosedReport(reportID)
        if closedReport then
            net.Start("ReportSystem_ReceiveReportDetails")
                net.WriteTable(closedReport)
            net.Send(ply)
        else
            -- Send empty report with error
            net.Start("ReportSystem_ReceiveReportDetails")
                net.WriteTable({
                    caseID = reportID,
                    error = "Report not found"
                })
            net.Send(ply)
        end
    end
end)

-- Handle report dismiss requests
net.Receive("ReportSystem_DismissReport", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local caseID = net.ReadString()
    local reason = net.ReadString()
    
    local report = ReportSystem.Reports[caseID]
    if not report then return end
    
    -- Mark as dismissed but don't remove
    report.dismissed = true
    report.dismissedBy = ply
    report.dismissReason = reason
    report.dismissTime = os.time()
    
    -- Notify reporter
    if IsValid(report.reporter) then
        report.reporter:ChatPrint("[Report System] Your report has been temporarily dismissed: " .. reason)
        report.reporter:ChatPrint("[Report System] Your report remains in the system and will be handled by another staff member soon.")
    end
    
    -- Notify all admins
    for _, admin in ipairs(player.GetAll()) do
        if ReportSystem.HasAdminAccess(admin) then
            net.Start("ReportSystem_UpdateReport")
                net.WriteString(caseID)
                net.WriteString("dismissed")
                net.WriteEntity(ply)
                net.WriteString(reason)
            net.Send(admin)
        end
    end
    
    ply:ChatPrint("[Report System] Report dismissed successfully.")
end)

-- Handle unclaim report request
net.Receive("ReportSystem_UnclaimReport", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local caseID = net.ReadString()
    local report = ReportSystem.Reports[caseID]
    
    if report and report.claimed and report.claimedBy == ply then
        report.claimed = false
        report.claimedBy = nil
        
        -- Notify all admins
        for _, admin in ipairs(player.GetAll()) do
            if ReportSystem.HasAdminAccess(admin) then
                net.Start("ReportSystem_UpdateReport")
                    net.WriteString(caseID)
                    net.WriteString("unclaimed")
                    net.WriteEntity(ply)
                net.Send(admin)
            end
        end
        
        ply:ChatPrint("[Report System] Report unclaimed successfully.")
    else
        ply:ChatPrint("[Report System] Failed to unclaim report.")
    end
end)

-- Handle admin message board requests
net.Receive("ReportSystem_RequestMessages", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    -- Initialize messages table if it doesn't exist
    ReportSystem.AdminMessages = ReportSystem.AdminMessages or {}
    
    net.Start("ReportSystem_ReceiveMessages")
        net.WriteTable(ReportSystem.AdminMessages)
    net.Send(ply)
end)

-- Handle posting new messages
net.Receive("ReportSystem_PostMessage", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local title = net.ReadString()
    local priority = net.ReadString()
    local content = net.ReadString()
    
    -- Initialize messages table if it doesn't exist
    ReportSystem.AdminMessages = ReportSystem.AdminMessages or {}
    
    -- Create message
    local message = {
        id = "msg_" .. os.time() .. "_" .. math.random(1000, 9999),
        title = title,
        priority = priority,
        content = content,
        authorName = ply:Nick(),
        authorSteamID = ply:SteamID(),
        timestamp = os.time()
    }
    
    -- Add to messages
    table.insert(ReportSystem.AdminMessages, 1, message) -- Add to beginning
    
    -- Limit number of messages to prevent excessive storage
    if #ReportSystem.AdminMessages > 100 then
        table.remove(ReportSystem.AdminMessages)
    end
    
    -- Save messages to file
    ReportSystem.SaveAdminMessages()
    
    -- Notify all admins
    for _, admin in ipairs(player.GetAll()) do
        if ReportSystem.HasAdminAccess(admin) then
            ReportSystem.SendNotification(admin, "New admin message: " .. title, "info", 5)
            
            -- Update message board if open
            net.Start("ReportSystem_ReceiveMessages")
                net.WriteTable(ReportSystem.AdminMessages)
            net.Send(admin)
        end
    end
    
    ply:ChatPrint("[Report System] Message posted successfully.")
end)

-- Handle message deletion
net.Receive("ReportSystem_DeleteMessage", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local messageID = net.ReadString()
    
    -- Initialize messages table if it doesn't exist
    ReportSystem.AdminMessages = ReportSystem.AdminMessages or {}
    
    -- Find and remove message
    for i, msg in ipairs(ReportSystem.AdminMessages) do
        if msg.id == messageID then
            -- Check if user is author or superadmin
            if msg.authorSteamID == ply:SteamID() or ply:IsSuperAdmin() then
                table.remove(ReportSystem.AdminMessages, i)
                
                -- Save messages to file
                ReportSystem.SaveAdminMessages()
                
                -- Notify all admins
                for _, admin in ipairs(player.GetAll()) do
                    if ReportSystem.HasAdminAccess(admin) then
                        -- Update message board if open
                        net.Start("ReportSystem_ReceiveMessages")
                            net.WriteTable(ReportSystem.AdminMessages)
                        net.Send(admin)
                    end
                end
                
                ply:ChatPrint("[Report System] Message deleted successfully.")
            else
                ply:ChatPrint("[Report System] You don't have permission to delete this message.")
            end
            
            break
        end
    end
end)


-- Handle report claim requests
net.Receive("ReportSystem_ClaimReport", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local caseID = net.ReadString()
    local success, message = ReportSystem.ClaimReport(caseID, ply)
    
    if not success and message then
        ply:ChatPrint("[Report System] " .. message)
    elseif success then
        ply:ChatPrint("[Report System] Report claimed successfully.")
    end
end)

-- Handle report close requests
net.Receive("ReportSystem_CloseReport", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local caseID = net.ReadString()
    local reason = net.ReadString()
    
    local success = ReportSystem.CloseReport(caseID, ply, reason)
    
    if success then
        ply:ChatPrint("[Report System] Report closed successfully.")
        
        -- Notify all admins to ensure the report is removed from everyone's screen
        for _, admin in ipairs(player.GetAll()) do
            if ReportSystem.HasAdminAccess(admin) then
                net.Start("ReportSystem_UpdateReport")
                    net.WriteString(caseID)
                    net.WriteString("closed")
                    net.WriteEntity(ply)
                    net.WriteString(reason or "Resolved")
                net.Send(admin)
            end
        end
    else
        ply:ChatPrint("[Report System] Failed to close report.")
    end
end)

-- Handle admin action requests
net.Receive("ReportSystem_AdminAction", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    local action = net.ReadString()
    local targetSteamID = net.ReadString()
    local caseID = net.ReadString()
    
    -- Find target player
    local target = nil
    for _, p in ipairs(player.GetAll()) do
        if p:SteamID() == targetSteamID then
            target = p
            break
        end
    end
    
    if not IsValid(target) then
        ply:ChatPrint("[Report System] Target player not found.")
        return
    end
    
    -- Execute admin action
    ReportSystem.ExecuteAdminAction(ply, target, action, caseID)
end)

-- Execute admin actions
function ReportSystem.ExecuteAdminAction(admin, target, action, caseID)
    local adminMod = ReportSystem.Config.AdminMod
    if adminMod == "auto" then
        adminMod = ReportSystem.DetectAdminMod()
    end
    
    -- Send action to client for execution
    net.Start("ReportSystem_AdminAction")
        net.WriteString(action)
        net.WriteEntity(target)
        net.WriteString(caseID)
        net.WriteString(adminMod)
    net.Send(admin)
    
    ReportSystem.Util.DebugPrint("Admin action executed:", action, "by", admin:Nick(), "on", target:Nick())
end

-- Send notification to specific player
function ReportSystem.SendNotification(ply, message, type, duration)
    if not IsValid(ply) then return end
    
    net.Start("ReportSystem_Notification")
        net.WriteString(message)
        net.WriteString(type or "info")
        net.WriteUInt(duration or 5, 8)
    net.Send(ply)
end

-- Broadcast notification to all admins
function ReportSystem.BroadcastToAdmins(message, type, duration)
    for _, ply in ipairs(player.GetAll()) do
        if ReportSystem.HasAdminAccess(ply) then
            ReportSystem.SendNotification(ply, message, type, duration)
        end
    end
end

net.Receive("ReportSystem_RequestClosedReports", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    net.Start("ReportSystem_ReceiveClosedReports")
        net.WriteTable(ReportSystem.ClosedReports or {})
    net.Send(ply)
end)

-- Add to client-side network handlers
net.Receive("ReportSystem_ReceiveClosedReports", function()
    local reports = net.ReadTable()
    ReportSystem.AdminMenu.ReceiveClosedReports(reports)
end)

net.Receive("ReportSystem_RequestStats", function(len, ply)
    if not ReportSystem.HasAdminAccess(ply) then return end
    
    -- Ensure statistics are initialized
    if not ReportSystem.Statistics then
        ReportSystem.Statistics = {
            TotalReports = 0,
            DailyReports = 0,
            LastResetDay = os.date("%d/%m/%Y"),
            StaffStats = {},
            StartTime = os.time()
        }
    end
    
    -- Send statistics to requesting admin
    net.Start("ReportSystem_ReceiveStats")
        net.WriteTable(ReportSystem.Statistics)
        net.WriteInt(#player.GetAll(), 16)
        
        -- Count active staff
        local activeStaff = 0
        for _, p in ipairs(player.GetAll()) do
            if ReportSystem.HasAdminAccess(p) then
                activeStaff = activeStaff + 1
            end
        end
        net.WriteInt(activeStaff, 16)
    net.Send(ply)
    
    print("[Report System] Sent statistics to " .. ply:Nick())
end)
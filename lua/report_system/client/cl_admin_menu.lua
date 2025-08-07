-- Report System Admin Menu
-- Handles statistics display and admin functionality

ReportSystem = ReportSystem or {}
ReportSystem.AdminMenu = ReportSystem.AdminMenu or {}

-- Network strings for statistics
if SERVER then
    util.AddNetworkString("ReportSystem_RequestStats")
    util.AddNetworkString("ReportSystem_ReceiveStats")
    
    -- Handle statistics requests
    net.Receive("ReportSystem_RequestStats", function(len, ply)
        if not ReportSystem.HasAdminAccess(ply) then return end
        
        -- Send statistics to requesting admin
        net.Start("ReportSystem_ReceiveStats")
            net.WriteTable(ReportSystem.Statistics or {
                TotalReports = 0,
                DailyReports = 0,
                LastResetDay = os.date("%d/%m/%Y"),
                StaffStats = {},
                StartTime = os.time()
            })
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
end

if CLIENT then
    -- Store received statistics
    ReportSystem.AdminMenu.Statistics = {
        TotalReports = 0,
        DailyReports = 0,
        LastResetDay = os.date("%d/%m/%Y"),
        StaffStats = {},
        PlayerCount = 0,
        StaffCount = 0,
        StartTime = os.time()
    }
    
    -- Receive statistics from server
    net.Receive("ReportSystem_ReceiveStats", function()
        print("[Report System] Received statistics from server")
        
        local stats = net.ReadTable()
        local playerCount = net.ReadInt(16)
        local staffCount = net.ReadInt(16)
        
        ReportSystem.AdminMenu.Statistics = stats
        ReportSystem.AdminMenu.Statistics.PlayerCount = playerCount
        ReportSystem.AdminMenu.Statistics.StaffCount = staffCount
        
        -- If the menu is open, refresh it
        if IsValid(ReportSystem.AdminMenu.Frame) then
            print("[Report System] Refreshing statistics display")
            if ReportSystem.AdminMenu.RefreshStatistics then
                ReportSystem.AdminMenu.RefreshStatistics()
            end
        end
    end)
    
    -- Request statistics from server
    function ReportSystem.AdminMenu.RequestStatistics()
        print("[Report System] Requesting statistics from server")
        
        -- Try to send the network message
        if not pcall(function()
            net.Start("ReportSystem_RequestStats")
            net.SendToServer()
        end) then
            print("[Report System] ERROR: Failed to send statistics request")
            chat.AddText(Color(255, 100, 100), "[Report System] Failed to request statistics from server.")
        end
    end

function ReportSystem.AdminMenu.BuildReportStoragePanel(panel)
    -- Create a scroll panel for content
    local scroll = vgui.Create("DScrollPanel", panel)
    scroll:Dock(FILL)
    scroll:DockMargin(10, 10, 10, 10)
    
    -- Header section
    local headerSection = vgui.Create("DPanel", scroll)
    headerSection:Dock(TOP)
    headerSection:SetHeight(60)
    headerSection:DockMargin(0, 0, 0, 10)
    headerSection.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 35, 255))
        draw.SimpleText("Report Storage", "DermaLarge", 15, h/2, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    
    -- Search and filter section
    local filterSection = vgui.Create("DPanel", scroll)
    filterSection:Dock(TOP)
    filterSection:SetHeight(50)
    filterSection:DockMargin(0, 0, 0, 10)
    filterSection.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 35, 255))
    end
    
    -- Search box
    local searchBox = vgui.Create("DTextEntry", filterSection)
    searchBox:SetPos(15, 10)
    searchBox:SetSize(200, 30)
    searchBox:SetPlaceholderText("Search reports...")
    
    -- Date filter dropdown
    local dateFilter = vgui.Create("DComboBox", filterSection)
    dateFilter:SetPos(225, 10)
    dateFilter:SetSize(150, 30)
    dateFilter:SetValue("All Time")
    dateFilter:AddChoice("Today")
    dateFilter:AddChoice("This Week")
    dateFilter:AddChoice("This Month")
    dateFilter:AddChoice("All Time")
    
    -- Search button
    local searchBtn = vgui.Create("DButton", filterSection)
    searchBtn:SetPos(385, 10)
    searchBtn:SetSize(100, 30)
    searchBtn:SetText("")
    searchBtn.Paint = function(self, w, h)
        local color = self:IsHovered() and Color(70, 130, 180, 255) or Color(60, 100, 150, 255)
        draw.RoundedBox(4, 0, 0, w, h, color)
        draw.SimpleText("Search", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    -- Refresh button
    local refreshBtn = vgui.Create("DButton", filterSection)
    refreshBtn:SetPos(495, 10)
    refreshBtn:SetSize(100, 30)
    refreshBtn:SetText("")
    refreshBtn.Paint = function(self, w, h)
        local color = self:IsHovered() and Color(70, 180, 90, 255) or Color(60, 160, 80, 255)
        draw.RoundedBox(4, 0, 0, w, h, color)
        draw.SimpleText("Refresh", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    -- Reports list
    local reportsPanel = vgui.Create("DPanel", scroll)
    reportsPanel:Dock(FILL)
    reportsPanel.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 35, 255))
    end
    
    local reportsList = vgui.Create("DListView", reportsPanel)
    reportsList:Dock(FILL)
    reportsList:DockMargin(15, 15, 15, 15)
    reportsList:SetMultiSelect(false)
    reportsList:AddColumn("ID"):SetWidth(80)
    reportsList:AddColumn("Reporter"):SetWidth(120)
    reportsList:AddColumn("Admin"):SetWidth(120)
    reportsList:AddColumn("Date"):SetWidth(150)
    reportsList:AddColumn("Message"):SetWidth(200)
    
    -- Style the list
    reportsList.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 30, 255))
    end
    
    -- Store reference
    ReportSystem.AdminMenu.ReportsList = reportsList
    
    -- Double-click to view report details
    reportsList.DoDoubleClick = function(_, _, line)
        local reportID = line:GetValue(1)
        ReportSystem.AdminMenu.OpenReportDetails(reportID)
    end
    
    -- Pagination panel
    local paginationPanel = vgui.Create("DPanel", scroll)
    paginationPanel:Dock(BOTTOM)
    paginationPanel:SetHeight(40)
    paginationPanel:DockMargin(0, 10, 0, 0)
    paginationPanel.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 35, 255))
    end
    
    -- Previous button
    local prevBtn = vgui.Create("DButton", paginationPanel)
    prevBtn:SetPos(15, 5)
    prevBtn:SetSize(100, 30)
    prevBtn:SetText("")
    prevBtn.Paint = function(self, w, h)
        local color = self:IsHovered() and Color(70, 130, 180, 255) or Color(60, 100, 150, 255)
        draw.RoundedBox(4, 0, 0, w, h, color)
        draw.SimpleText("Previous", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    -- Page indicator
    local pageLabel = vgui.Create("DLabel", paginationPanel)
    pageLabel:SetPos(0, 0)
    pageLabel:SetSize(paginationPanel:GetWide(), 40)
    pageLabel:SetText("Page 1/1")
    pageLabel:SetContentAlignment(5) -- Center
    pageLabel:SetTextColor(Color(255, 255, 255))
    
    -- Next button
    local nextBtn = vgui.Create("DButton", paginationPanel)
    nextBtn:SetPos(paginationPanel:GetWide() - 115, 5)
    nextBtn:SetSize(100, 30)
    nextBtn:SetText("")
    nextBtn.Paint = function(self, w, h)
        local color = self:IsHovered() and Color(70, 130, 180, 255) or Color(60, 100, 150, 255)
        draw.RoundedBox(4, 0, 0, w, h, color)
        draw.SimpleText("Next", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    
    -- Update button positions when panel resizes
    paginationPanel.PerformLayout = function(self)
        nextBtn:SetPos(self:GetWide() - 115, 5)
    end
    
    -- Store references
    ReportSystem.AdminMenu.ReportsList = reportsList
    ReportSystem.AdminMenu.ReportSearchBox = searchBox
    ReportSystem.AdminMenu.ReportDateFilter = dateFilter
    ReportSystem.AdminMenu.ReportPageLabel = pageLabel
    
    -- Pagination variables
    ReportSystem.AdminMenu.ReportPage = 1
    ReportSystem.AdminMenu.ReportsPerPage = 15
    ReportSystem.AdminMenu.FilteredReports = {}
    
    -- Connect search functionality
    searchBtn.DoClick = function()
        ReportSystem.AdminMenu.SearchReports(searchBox:GetValue(), dateFilter:GetValue())
    end
    
    -- Connect refresh functionality
    refreshBtn.DoClick = function()
        ReportSystem.AdminMenu.RequestClosedReports()
    end
    
    -- Connect pagination buttons
    prevBtn.DoClick = function()
        if ReportSystem.AdminMenu.ReportPage > 1 then
            ReportSystem.AdminMenu.ReportPage = ReportSystem.AdminMenu.ReportPage - 1
            ReportSystem.AdminMenu.UpdateReportsList()
        end
    end
    
    nextBtn.DoClick = function()
        local maxPages = math.ceil(#ReportSystem.AdminMenu.FilteredReports / ReportSystem.AdminMenu.ReportsPerPage)
        if ReportSystem.AdminMenu.ReportPage < maxPages then
            ReportSystem.AdminMenu.ReportPage = ReportSystem.AdminMenu.ReportPage + 1
            ReportSystem.AdminMenu.UpdateReportsList()
        end
    end
    
    -- Initial request for closed reports
    ReportSystem.AdminMenu.RequestClosedReports()
end

    function ReportSystem.AdminMenu.OpenReportDetails(reportID)
        -- Request report details from server
        net.Start("ReportSystem_RequestReportDetails")
            net.WriteString(reportID)
        net.SendToServer()
        
        -- Create dialog (will be populated when data is received)
        local frame = vgui.Create("DFrame")
        frame:SetSize(600, 400)
        frame:Center()
        frame:SetTitle("Report Details")
        frame:MakePopup()
        
        -- Store reference
        ReportSystem.AdminMenu.ReportDetailsFrame = frame
        
        -- Show loading indicator
        local loading = vgui.Create("DLabel", frame)
        loading:SetText("Loading report details...")
        loading:SetTextColor(Color(255, 255, 255))
        loading:SetFont("DermaLarge")
        loading:SizeToContents()
        loading:Center()
        
        -- Store reference to remove later
        ReportSystem.AdminMenu.LoadingDetailsLabel = loading
    end

    -- Populate report details (called when data is received)
    function ReportSystem.AdminMenu.PopulateReportDetails(report)
        local frame = ReportSystem.AdminMenu.ReportDetailsFrame
        if not IsValid(frame) then return end
        
        -- Remove loading indicator
        if IsValid(ReportSystem.AdminMenu.LoadingDetailsLabel) then
            ReportSystem.AdminMenu.LoadingDetailsLabel:Remove()
        end
        
        -- Clear frame
        frame:Clear()
        
        -- Header
        local header = vgui.Create("DPanel", frame)
        header:Dock(TOP)
        header:SetHeight(60)
        header.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(40, 40, 40))
            draw.SimpleText("Report #" .. report.caseID, "DermaLarge", 10, h/2, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        
        -- Info panel
        local infoPanel = vgui.Create("DPanel", frame)
        infoPanel:Dock(TOP)
        infoPanel:SetHeight(100)
        infoPanel.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(50, 50, 50))
            
            -- Reporter info
            draw.SimpleText("Reporter: " .. report.reporterName, "DermaDefault", 10, 10, Color(255, 255, 255))
            draw.SimpleText("SteamID: " .. report.reporterSteamID, "DermaDefault", 10, 30, Color(200, 200, 200))
            
            -- Date and time
            local dateText = os.date("%Y-%m-%d %H:%M:%S", report.timestamp)
            draw.SimpleText("Date: " .. dateText, "DermaDefault", 10, 50, Color(200, 200, 200))
            
            -- Status
            local statusText = report.closed and "CLOSED" or (report.claimed and "CLAIMED" or "OPEN")
            local statusColor = report.closed and Color(200, 50, 50) or (report.claimed and Color(255, 165, 0) or Color(70, 130, 180))
            draw.SimpleText("Status: " .. statusText, "DermaDefault", 10, 70, statusColor)
            
            -- Admin info (if claimed)
            if report.claimed and report.claimedByName then
                draw.SimpleText("Claimed by: " .. report.claimedByName, "DermaDefault", w/2, 10, Color(255, 255, 255))
                draw.SimpleText("Claim time: " .. os.date("%Y-%m-%d %H:%M:%S", report.claimTime or 0), "DermaDefault", w/2, 30, Color(200, 200, 200))
            end
            
            -- Close info (if closed)
            if report.closed and report.closedByName then
                draw.SimpleText("Closed by: " .. report.closedByName, "DermaDefault", w/2, 50, Color(255, 255, 255))
                draw.SimpleText("Close time: " .. os.date("%Y-%m-%d %H:%M:%S", report.closeTime or 0), "DermaDefault", w/2, 70, Color(200, 200, 200))
            end
        end
        
        -- Message panel
        local messageScroll = vgui.Create("DScrollPanel", frame)
        messageScroll:Dock(FILL)
        
        local messagePanel = vgui.Create("DPanel", messageScroll)
        messagePanel:Dock(FILL)
        messagePanel:DockMargin(10, 10, 10, 10)
        messagePanel.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(60, 60, 60))
            
            -- Message title
            draw.SimpleText("Report Message:", "DermaDefault", 10, 10, Color(255, 255, 255))
            
            -- Message content (with word wrap)
            local text = report.message
            local font = "DermaDefault"
            local x, y = 10, 30
            local maxWidth = w - 20
            
            -- Simple word wrap
            local words = string.Explode(" ", text)
            local line = ""
            
            for _, word in ipairs(words) do
                local testLine = line .. " " .. word
                local lineWidth = surface.GetTextSize(testLine)
                
                if lineWidth > maxWidth then
                    draw.SimpleText(line, font, x, y, Color(255, 255, 255))
                    y = y + 20
                    line = word
                else
                    line = testLine
                end
            end
            
            -- Draw the last line
            if line ~= "" then
                draw.SimpleText(line, font, x, y, Color(255, 255, 255))
            end
        end
        
        -- Button panel
        local buttonPanel = vgui.Create("DPanel", frame)
        buttonPanel:Dock(BOTTOM)
        buttonPanel:SetHeight(50)
        buttonPanel.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(40, 40, 40))
        end
        
        -- Close dialog button
        local closeBtn = vgui.Create("DButton", buttonPanel)
        closeBtn:SetPos(buttonPanel:GetWide() - 110, 10)
        closeBtn:SetSize(100, 30)
        closeBtn:SetText("Close Dialog")
        closeBtn.DoClick = function()
            frame:Close()
        end
        
        -- Update button positions when panel resizes
        buttonPanel.PerformLayout = function(self)
            closeBtn:SetPos(self:GetWide() - 110, 10)
        end
        
        -- Add action buttons if report is not closed
        if not report.closed then
            -- Claim/Unclaim button
            local claimBtn = vgui.Create("DButton", buttonPanel)
            claimBtn:SetPos(10, 10)
            claimBtn:SetSize(100, 30)
            
            if report.claimed then
                claimBtn:SetText("Unclaim")
                claimBtn.DoClick = function()
                    net.Start("ReportSystem_UnclaimReport")
                        net.WriteString(report.caseID)
                    net.SendToServer()
                    frame:Close()
                end
            else
                claimBtn:SetText("Claim")
                claimBtn.DoClick = function()
                    net.Start("ReportSystem_ClaimReport")
                        net.WriteString(report.caseID)
                    net.SendToServer()
                    frame:Close()
                end
            end
            
            -- Close report button
            local closeReportBtn = vgui.Create("DButton", buttonPanel)
            closeReportBtn:SetPos(120, 10)
            closeReportBtn:SetSize(100, 30)
            closeReportBtn:SetText("Close Report")
            closeReportBtn.DoClick = function()
                ReportSystem.AdminMenu.OpenCloseReportDialog(report.caseID)
                frame:Close()
            end
        end
    end

    -- Add these functions to handle report storage
function ReportSystem.AdminMenu.RequestClosedReports()
    net.Start("ReportSystem_RequestClosedReports")
    net.SendToServer()
    
    -- Show loading indicator
    if IsValid(ReportSystem.AdminMenu.ReportsList) then
        ReportSystem.AdminMenu.ReportsList:Clear()
        ReportSystem.AdminMenu.ReportsList:AddLine("Loading...", "", "", "", "")
    end
end

function ReportSystem.AdminMenu.ReceiveClosedReports(reports)
    ReportSystem.AdminMenu.ClosedReports = reports
    ReportSystem.AdminMenu.FilteredReports = table.Copy(reports)
    ReportSystem.AdminMenu.ReportPage = 1
    ReportSystem.AdminMenu.UpdateReportsList()
end

function ReportSystem.AdminMenu.SearchReports(searchText, dateFilter)
    local filtered = {}
    local searchLower = string.lower(searchText or "")
    local currentTime = os.time()
    local timeFilter = 0
    
    -- Set time filter
    if dateFilter == "Today" then
        timeFilter = currentTime - 86400 -- 24 hours
    elseif dateFilter == "This Week" then
        timeFilter = currentTime - 604800 -- 7 days
    elseif dateFilter == "This Month" then
        timeFilter = currentTime - 2592000 -- 30 days
    end
    
    -- Filter reports
    for _, report in ipairs(ReportSystem.AdminMenu.ClosedReports) do
        local matchesSearch = searchLower == "" or 
                             string.find(string.lower(report.reporterName or ""), searchLower) or
                             string.find(string.lower(report.closedByName or ""), searchLower) or
                             string.find(string.lower(report.message or ""), searchLower)
                             
        local matchesDate = timeFilter == 0 or (report.timestamp and report.timestamp >= timeFilter)
        
        if matchesSearch and matchesDate then
            table.insert(filtered, report)
        end
    end
    
    ReportSystem.AdminMenu.FilteredReports = filtered
    ReportSystem.AdminMenu.ReportPage = 1
    ReportSystem.AdminMenu.UpdateReportsList()
end

function ReportSystem.AdminMenu.UpdateReportsList()
    local reportsList = ReportSystem.AdminMenu.ReportsList
    if not IsValid(reportsList) then return end
    
    reportsList:Clear()
    
    local reports = ReportSystem.AdminMenu.FilteredReports
    local page = ReportSystem.AdminMenu.ReportPage
    local perPage = ReportSystem.AdminMenu.ReportsPerPage
    local startIndex = (page - 1) * perPage + 1
    local endIndex = math.min(startIndex + perPage - 1, #reports)
    
    for i = startIndex, endIndex do
        local report = reports[i]
        if report then
            local dateText = os.date("%Y-%m-%d %H:%M", report.timestamp or 0)
            local messagePreview = string.sub(report.message or "", 1, 30) .. (string.len(report.message or "") > 30 and "..." or "")
            
            reportsList:AddLine(
                report.caseID or "Unknown",
                report.reporterName or "Unknown",
                report.closedByName or "System",
                dateText,
                messagePreview
            )
        end
    end
    
    -- Update page label
    local maxPages = math.ceil(#reports / perPage)
    if IsValid(ReportSystem.AdminMenu.ReportPageLabel) then
        ReportSystem.AdminMenu.ReportPageLabel:SetText(string.format("Page %d/%d", page, maxPages))
    end
end

    -- Open close report dialog
    function ReportSystem.AdminMenu.OpenCloseReportDialog(reportID)
        local frame = vgui.Create("DFrame")
        frame:SetSize(400, 200)
        frame:Center()
        frame:SetTitle("Close Report")
        frame:MakePopup()
        
        -- Reason label
        local reasonLabel = vgui.Create("DLabel", frame)
        reasonLabel:SetPos(10, 30)
        reasonLabel:SetText("Reason for closing:")
        reasonLabel:SetTextColor(Color(255, 255, 255))
        reasonLabel:SizeToContents()
        
        -- Reason input
        local reasonInput = vgui.Create("DTextEntry", frame)
        reasonInput:SetPos(10, 50)
        reasonInput:SetSize(380, 100)
        reasonInput:SetMultiline(true)
        reasonInput:SetPlaceholderText("Enter reason for closing this report...")
        
        -- Cancel button
        local cancelBtn = vgui.Create("DButton", frame)
        cancelBtn:SetPos(10, 160)
        cancelBtn:SetSize(180, 30)
        cancelBtn:SetText("Cancel")
        cancelBtn.DoClick = function()
            frame:Close()
        end
        
        -- Submit button
        local submitBtn = vgui.Create("DButton", frame)
        submitBtn:SetPos(210, 160)
        submitBtn:SetSize(180, 30)
        submitBtn:SetText("Close Report")
        submitBtn.DoClick = function()
            local reason = reasonInput:GetValue()
            if reason == "" then
                reason = "No reason provided"
            end
            
            net.Start("ReportSystem_CloseReport")
                net.WriteString(reportID)
                net.WriteString(reason)
            net.SendToServer()
            
            frame:Close()
        end
    end

    -- Open new message dialog
    function ReportSystem.AdminMenu.OpenNewMessageDialog()
        local frame = vgui.Create("DFrame")
        frame:SetSize(600, 400)
        frame:Center()
        frame:SetTitle("New Admin Message")
        frame:MakePopup()
        
        -- Title label
        local titleLabel = vgui.Create("DLabel", frame)
        titleLabel:SetPos(10, 30)
        titleLabel:SetText("Message Title:")
        titleLabel:SetTextColor(Color(255, 255, 255))
        titleLabel:SizeToContents()
        
        -- Title input
        local titleInput = vgui.Create("DTextEntry", frame)
        titleInput:SetPos(10, 50)
        titleInput:SetSize(580, 30)
        titleInput:SetPlaceholderText("Enter message title...")
        
        -- Priority label
        local priorityLabel = vgui.Create("DLabel", frame)
        priorityLabel:SetPos(10, 90)
        priorityLabel:SetText("Priority:")
        priorityLabel:SetTextColor(Color(255, 255, 255))
        priorityLabel:SizeToContents()
        
        -- Priority dropdown
        local priorityDropdown = vgui.Create("DComboBox", frame)
        priorityDropdown:SetPos(10, 110)
        priorityDropdown:SetSize(580, 30)
        priorityDropdown:SetValue("Normal")
        priorityDropdown:AddChoice("Low")
        priorityDropdown:AddChoice("Normal")
        priorityDropdown:AddChoice("High")
        
        -- Content label
        local contentLabel = vgui.Create("DLabel", frame)
        contentLabel:SetPos(10, 150)
        contentLabel:SetText("Message Content:")
        contentLabel:SetTextColor(Color(255, 255, 255))
        contentLabel:SizeToContents()
        
        -- Content input
        local contentInput = vgui.Create("DTextEntry", frame)
        contentInput:SetPos(10, 170)
        contentInput:SetSize(580, 180)
        contentInput:SetMultiline(true)
        contentInput:SetPlaceholderText("Enter message content...")
        
        -- Cancel button
        local cancelBtn = vgui.Create("DButton", frame)
        cancelBtn:SetPos(10, 360)
        cancelBtn:SetSize(280, 30)
        cancelBtn:SetText("Cancel")
        cancelBtn.DoClick = function()
            frame:Close()
        end
        
        -- Submit button
        local submitBtn = vgui.Create("DButton", frame)
        submitBtn:SetPos(310, 360)
        submitBtn:SetSize(280, 30)
        submitBtn:SetText("Post Message")
        submitBtn.DoClick = function()
            local title = titleInput:GetValue()
            local priority = priorityDropdown:GetValue():lower()
            local content = contentInput:GetValue()
            
            if title == "" then
                chat.AddText(Color(255, 100, 100), "[Report System] Please enter a title.")
                return
            end
            
            if content == "" then
                chat.AddText(Color(255, 100, 100), "[Report System] Please enter message content.")
                return
            end
            
            net.Start("ReportSystem_PostMessage")
                net.WriteString(title)
                net.WriteString(priority)
                net.WriteString(content)
            net.SendToServer()
            
            frame:Close()
        end
    end

    -- Open message details
    function ReportSystem.AdminMenu.OpenMessageDetails(message)
        local frame = vgui.Create("DFrame")
        frame:SetSize(600, 400)
        frame:Center()
        frame:SetTitle(message.title)
        frame:MakePopup()
        
        -- Header panel
        local headerPanel = vgui.Create("DPanel", frame)
        headerPanel:Dock(TOP)
        headerPanel:SetHeight(80)
        headerPanel.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(40, 40, 40))
            
            -- Author info
            draw.SimpleText("From: " .. message.authorName, "DermaDefault", 10, 10, Color(255, 255, 255))
            draw.SimpleText("Date: " .. os.date("%Y-%m-%d %H:%M", message.timestamp), "DermaDefault", 10, 30, Color(200, 200, 200))
            
            -- Priority
            local priorityColor = message.priority == "high" and Color(220, 20, 60) or 
                                 (message.priority == "medium" and Color(255, 165, 0) or Color(70, 130, 180))
            draw.SimpleText("Priority: " .. string.upper(message.priority), "DermaDefault", 10, 50, priorityColor)
        end
        
        -- Content scroll panel
        local contentScroll = vgui.Create("DScrollPanel", frame)
        contentScroll:Dock(FILL)
        contentScroll:DockMargin(10, 10, 10, 10)
        
        -- Content text
        local contentText = vgui.Create("DLabel", contentScroll)
        contentText:Dock(TOP)
        contentText:SetText(message.content)
        contentText:SetTextColor(Color(255, 255, 255))
        contentText:SetWrap(true)
        contentText:SetAutoStretchVertical(true)
        
        -- Button panel
        local buttonPanel = vgui.Create("DPanel", frame)
        buttonPanel:Dock(BOTTOM)
        buttonPanel:SetHeight(50)
        buttonPanel.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(40, 40, 40))
        end
        
        -- Close button
        local closeBtn = vgui.Create("DButton", buttonPanel)
        closeBtn:SetPos(buttonPanel:GetWide() - 110, 10)
        closeBtn:SetSize(100, 30)
        closeBtn:SetText("Close")
        closeBtn.DoClick = function()
            frame:Close()
        end
        
        -- Update button positions when panel resizes
        buttonPanel.PerformLayout = function(self)
            closeBtn:SetPos(self:GetWide() - 110, 10)
        end
        
        -- Add delete button if user is the author or a superadmin
        if message.authorSteamID == LocalPlayer():SteamID() or LocalPlayer():IsSuperAdmin() then
            local deleteBtn = vgui.Create("DButton", buttonPanel)
            deleteBtn:SetPos(10, 10)
            deleteBtn:SetSize(100, 30)
            deleteBtn:SetText("Delete")
            deleteBtn.DoClick = function()
                -- Confirm deletion
                local confirm = vgui.Create("DFrame")
                confirm:SetSize(300, 150)
                confirm:Center()
                confirm:SetTitle("Confirm Deletion")
                confirm:MakePopup()
                
                local confirmLabel = vgui.Create("DLabel", confirm)
                confirmLabel:SetPos(20, 40)
                confirmLabel:SetText("Are you sure you want to delete this message?")
                confirmLabel:SetTextColor(Color(255, 255, 255))
                confirmLabel:SizeToContents()
                
                local cancelBtn = vgui.Create("DButton", confirm)
                cancelBtn:SetPos(20, 100)
                cancelBtn:SetSize(120, 30)
                cancelBtn:SetText("Cancel")
                cancelBtn.DoClick = function()
                    confirm:Close()
                end
                
                local confirmBtn = vgui.Create("DButton", confirm)
                confirmBtn:SetPos(160, 100)
                confirmBtn:SetSize(120, 30)
                confirmBtn:SetText("Delete")
                confirmBtn.DoClick = function()
                    net.Start("ReportSystem_DeleteMessage")
                        net.WriteString(message.id)
                    net.SendToServer()
                    
                    confirm:Close()
                    frame:Close()
                end
            end
        end
    end

    function ReportSystem.AdminMenu.BuildActiveReportsPanel(panel)
        -- Create a scroll panel for content
        local scroll = vgui.Create("DScrollPanel", panel)
        scroll:Dock(FILL)
        scroll:DockMargin(10, 10, 10, 10)
        
        -- Header section
        local headerSection = vgui.Create("DPanel", scroll)
        headerSection:Dock(TOP)
        headerSection:SetHeight(60)
        headerSection:DockMargin(0, 0, 0, 10)
        headerSection.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 35, 255))
            draw.SimpleText("Active Reports", "DermaLarge", 15, h/2, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        
        -- Refresh button
        local refreshBtn = vgui.Create("DButton", headerSection)
        refreshBtn:SetPos(headerSection:GetWide() - 115, 15)
        refreshBtn:SetSize(100, 30)
        refreshBtn:SetText("")
        refreshBtn.Paint = function(self, w, h)
            local color = self:IsHovered() and Color(70, 130, 180, 255) or Color(60, 100, 150, 255)
            draw.RoundedBox(4, 0, 0, w, h, color)
            draw.SimpleText("Refresh", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        refreshBtn.DoClick = function()
            ReportSystem.AdminMenu.RefreshActiveReports()
        end
        
        -- Update button position when panel resizes
        headerSection.PerformLayout = function(self)
            refreshBtn:SetPos(self:GetWide() - 115, 15)
        end
        
        -- Active reports container
        local reportsContainer = vgui.Create("DPanel", scroll)
        reportsContainer:Dock(FILL)
        reportsContainer:DockMargin(0, 0, 0, 0)
        reportsContainer.Paint = function() end -- Transparent
        
        -- Store reference
        ReportSystem.AdminMenu.ActiveReportsContainer = reportsContainer
        
        -- Function to refresh active reports
        function ReportSystem.AdminMenu.RefreshActiveReports()
            -- Clear existing reports
            reportsContainer:Clear()
            
            -- Request active reports from server
            net.Start("ReportSystem_RequestActiveReports")
            net.SendToServer()
            
            -- Show loading indicator
            local loading = vgui.Create("DLabel", reportsContainer)
            loading:SetText("Loading active reports...")
            loading:SetTextColor(Color(255, 255, 255))
            loading:SetFont("DermaLarge")
            loading:SizeToContents()
            loading:Center()
            
            -- Store reference to remove later
            ReportSystem.AdminMenu.LoadingLabel = loading
        end
        
function ReportSystem.AdminMenu.PopulateActiveReports(reports)
    -- Remove loading indicator
    if IsValid(ReportSystem.AdminMenu.LoadingLabel) then
        ReportSystem.AdminMenu.LoadingLabel:Remove()
    end
    
    -- Get the container reference
    local reportsContainer = ReportSystem.AdminMenu.ActiveReportsContainer
    if not IsValid(reportsContainer) then return end
    
    -- Clear container
    reportsContainer:Clear()
    
    -- Check if we have any reports
    if #reports == 0 then
        local noReports = vgui.Create("DLabel", reportsContainer)
        noReports:SetText("No active reports")
        noReports:SetTextColor(Color(200, 200, 200))
        noReports:SetFont("DermaLarge")
        noReports:SizeToContents()
        noReports:Center()
        return
    end
    
    -- Create a report card for each active report
    for i, report in ipairs(reports) do
        local reportCard = vgui.Create("DPanel", reportsContainer)
        reportCard:Dock(TOP)
        reportCard:SetHeight(120)
        reportCard:DockMargin(0, 0, 0, 10)
        reportCard.Paint = function(self, w, h)
            -- Background
            draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 35, 255))
            
            -- Status indicator (left bar)
            local statusColor = report.urgent and Color(220, 20, 60) or 
                               (report.claimed and Color(255, 165, 0) or Color(70, 130, 180))
            draw.RoundedBoxEx(4, 0, 0, 5, h, statusColor, true, false, true, false)
            
            -- Report ID
            draw.SimpleText("Report #" .. report.caseID, "DermaLarge", 15, 10, Color(255, 255, 255))
            
            -- Reporter info
            draw.SimpleText("From: " .. report.reporterName, "DermaDefault", 15, 40, Color(200, 200, 200))
            
            -- Time ago
            local timeAgo = os.time() - report.timestamp
            local timeText = ReportSystem.Util.FormatTime(timeAgo) .. " ago"
            draw.SimpleText(timeText, "DermaDefault", 15, 60, Color(150, 150, 150))
            
            -- Status text
            local statusText = report.urgent and "URGENT" or (report.claimed and "CLAIMED" or "OPEN")
            draw.SimpleText("Status: " .. statusText, "DermaDefault", 15, 80, statusColor)
            
            -- Claimed by (if applicable)
            if report.claimed and IsValid(report.claimedBy) then
                draw.SimpleText("Claimed by: " .. report.claimedBy:Nick(), "DermaDefault", 15, 100, Color(200, 200, 200))
            end
        end
        
        -- Message panel (right side)
        local messagePanel = vgui.Create("DPanel", reportCard)
        messagePanel:SetPos(200, 10)
        messagePanel:SetSize(reportCard:GetWide() - 310, 100)
        messagePanel.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(45, 45, 45, 255))
            
            -- Message text with proper word wrap
            local text = report.message
            local font = "DermaDefault"
            local x, y = 5, 5
            local maxWidth = w - 10
            
            -- Check if we have the utility function
            if ReportSystem.Util and ReportSystem.Util.WrapText then
                -- Use our custom word wrap function
                local textWrapped = ReportSystem.Util.WrapText(text, font, maxWidth)
                for _, line in ipairs(textWrapped) do
                    surface.SetFont(font)
                    surface.SetTextColor(255, 255, 255, 255)
                    surface.SetTextPos(x, y)
                    surface.DrawText(line)
                    y = y + select(2, surface.GetTextSize(line)) + 2
                end
            else
                -- Fallback to simple word wrap
                surface.SetFont(font)
                local textW, textH = surface.GetTextSize(text)
                
                if textW > w - 10 then
                    -- Word wrap needed
                    local words = string.Explode(" ", text)
                    local lines = {""}
                    local currentLine = 1
                    
                    for _, word in ipairs(words) do
                        local testLine = lines[currentLine] .. (lines[currentLine] ~= "" and " " or "") .. word
                        local lineW = surface.GetTextSize(testLine)
                        
                        if lineW > w - 10 then
                            currentLine = currentLine + 1
                            lines[currentLine] = word
                        else
                            lines[currentLine] = testLine
                        end
                    end
                    
                    -- Draw each line
                    for i, line in ipairs(lines) do
                        draw.SimpleText(line, font, 5, 5 + (i-1) * 15, Color(255, 255, 255))
                    end
                else
                    -- Single line
                    draw.SimpleText(text, font, 5, 5, Color(255, 255, 255))
                end
            end
        end
        
        -- Action buttons
        local buttonPanel = vgui.Create("DPanel", reportCard)
        buttonPanel:SetPos(reportCard:GetWide() - 100, 10)
        buttonPanel:SetSize(90, 135) -- Increased height for the new button
        buttonPanel.Paint = function() end -- Transparent
        
        -- Claim/Unclaim button
        local claimBtn = vgui.Create("DButton", buttonPanel)
        claimBtn:Dock(TOP)
        claimBtn:SetHeight(30)
        claimBtn:DockMargin(0, 0, 0, 5)
        claimBtn:SetText("")
        
        local claimText = report.claimed and "Unclaim" or "Claim"
        local claimColor = report.claimed and Color(200, 50, 50) or Color(50, 150, 50)
        
        claimBtn.Paint = function(self, w, h)
            local hoverColor = Color(
                claimColor.r + 20, 
                claimColor.g + 20, 
                claimColor.b + 20
            )
            local color = self:IsHovered() and hoverColor or claimColor
            draw.RoundedBox(4, 0, 0, w, h, color)
            draw.SimpleText(claimText, "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        
        claimBtn.DoClick = function()
            if report.claimed then
                -- Unclaim report
                net.Start("ReportSystem_UnclaimReport")
                    net.WriteString(report.caseID)
                net.SendToServer()
            else
                -- Claim report
                net.Start("ReportSystem_ClaimReport")
                    net.WriteString(report.caseID)
                net.SendToServer()
            end
        end
        
        -- Dismiss button (new)
        local dismissBtn = vgui.Create("DButton", buttonPanel)
        dismissBtn:Dock(TOP)
        dismissBtn:SetHeight(30)
        dismissBtn:DockMargin(0, 0, 0, 5)
        dismissBtn:SetText("")
        dismissBtn.Paint = function(self, w, h)
            local color = self:IsHovered() and Color(255, 185, 20) or Color(235, 165, 0)
            draw.RoundedBox(4, 0, 0, w, h, color)
            draw.SimpleText("Dismiss", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        
        dismissBtn.DoClick = function()
            ReportSystem.AdminMenu.DismissReport(report.caseID)
        end
        
        -- Goto button
        local gotoBtn = vgui.Create("DButton", buttonPanel)
        gotoBtn:Dock(TOP)
        gotoBtn:SetHeight(30)
        gotoBtn:DockMargin(0, 0, 0, 5)
        gotoBtn:SetText("")
        gotoBtn.Paint = function(self, w, h)
            local color = self:IsHovered() and Color(90, 150, 210) or Color(70, 130, 180)
            draw.RoundedBox(4, 0, 0, w, h, color)
            draw.SimpleText("Goto", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        
        gotoBtn.DoClick = function()
            -- Execute goto command
            ReportSystem.Commands.ExecuteWithValidation("goto", report.reporter, ReportSystem.Config.AdminMod)
        end
        
        -- Close button
        local closeBtn = vgui.Create("DButton", buttonPanel)
        closeBtn:Dock(TOP)
        closeBtn:SetHeight(30)
        closeBtn:DockMargin(0, 0, 0, 0)
        closeBtn:SetText("")
        closeBtn.Paint = function(self, w, h)
            local color = self:IsHovered() and Color(220, 70, 70) or Color(200, 50, 50)
            draw.RoundedBox(4, 0, 0, w, h, color)
            draw.SimpleText("Close", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        
        closeBtn.DoClick = function()
            -- Open close report dialog
            ReportSystem.AdminMenu.OpenCloseReportDialog(report.caseID)
        end
        
        -- Update layout when card is resized
        reportCard.PerformLayout = function(self, w, h)
            messagePanel:SetSize(w - 310, 100)
            buttonPanel:SetPos(w - 100, 10)
        end
    end
end


-- Add to cl_admin_menu.lua
function ReportSystem.AdminMenu.DismissReport(reportID)
    local frame = vgui.Create("DFrame")
    frame:SetSize(400, 200)
    frame:Center()
    frame:SetTitle("Dismiss Report")
    frame:MakePopup()
    
    -- Reason selection
    local reasonLabel = vgui.Create("DLabel", frame)
    reasonLabel:SetPos(10, 30)
    reasonLabel:SetText("Select dismissal reason:")
    reasonLabel:SetTextColor(Color(255, 255, 255))
    reasonLabel:SizeToContents()
    
    local reasonSelect = vgui.Create("DComboBox", frame)
    reasonSelect:SetPos(10, 50)
    reasonSelect:SetSize(380, 30)
    reasonSelect:AddChoice("Busy - Will handle later")
    reasonSelect:AddChoice("Unavailable - Please wait for another admin")
    reasonSelect:AddChoice("Looking into it - Investigating")
    reasonSelect:AddChoice("Custom reason...")
    reasonSelect:SetValue("Busy - Will handle later")
    
    -- Custom reason input (hidden by default)
    local customReasonInput = vgui.Create("DTextEntry", frame)
    customReasonInput:SetPos(10, 90)
    customReasonInput:SetSize(380, 60)
    customReasonInput:SetMultiline(true)
    customReasonInput:SetPlaceholderText("Enter custom dismissal reason...")
    customReasonInput:SetVisible(false)
    
    -- Handle reason selection change
    reasonSelect.OnSelect = function(_, _, value)
        if value == "Custom reason..." then
            customReasonInput:SetVisible(true)
        else
            customReasonInput:SetVisible(false)
        end
    end
    
    -- Cancel button
    local cancelBtn = vgui.Create("DButton", frame)
    cancelBtn:SetPos(10, 160)
    cancelBtn:SetSize(180, 30)
    cancelBtn:SetText("Cancel")
    cancelBtn.DoClick = function()
        frame:Close()
    end
    
    -- Submit button
    local submitBtn = vgui.Create("DButton", frame)
    submitBtn:SetPos(210, 160)
    submitBtn:SetSize(180, 30)
    submitBtn:SetText("Dismiss Report")
    submitBtn.DoClick = function()
        local reason = reasonSelect:GetValue()
        if reason == "Custom reason..." then
            reason = customReasonInput:GetValue()
            if reason == "" then
                chat.AddText(Color(255, 100, 100), "[Report System] Please enter a custom reason.")
                return
            end
        end
        
        net.Start("ReportSystem_DismissReport")
            net.WriteString(reportID)
            net.WriteString(reason)
        net.SendToServer()
        
        frame:Close()
    end
end

    function ReportSystem.AdminMenu.BuildMessageBoardPanel(panel)
        -- Create a scroll panel for content
        local scroll = vgui.Create("DScrollPanel", panel)
        scroll:Dock(FILL)
        scroll:DockMargin(10, 10, 10, 10)
        
        -- Header section
        local headerSection = vgui.Create("DPanel", scroll)
        headerSection:Dock(TOP)
        headerSection:SetHeight(60)
        headerSection:DockMargin(0, 0, 0, 10)
        headerSection.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 35, 255))
            draw.SimpleText("Admin Message Board", "DermaLarge", 15, h/2, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        
        -- New message button
        local newMsgBtn = vgui.Create("DButton", headerSection)
        newMsgBtn:SetPos(headerSection:GetWide() - 145, 15)
        newMsgBtn:SetSize(130, 30)
        newMsgBtn:SetText("")
        newMsgBtn.Paint = function(self, w, h)
            local color = self:IsHovered() and Color(70, 180, 90, 255) or Color(60, 160, 80, 255)
            draw.RoundedBox(4, 0, 0, w, h, color)
            draw.SimpleText("New Message", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        newMsgBtn.DoClick = function()
            ReportSystem.AdminMenu.OpenNewMessageDialog()
        end
        
        -- Update button position when panel resizes
        headerSection.PerformLayout = function(self)
            newMsgBtn:SetPos(self:GetWide() - 145, 15)
        end
        
        -- Message container
        local messageContainer = vgui.Create("DPanel", scroll)
        messageContainer:Dock(FILL)
        messageContainer:DockMargin(0, 0, 0, 0)
        messageContainer.Paint = function() end -- Transparent
        
        -- Store reference
        ReportSystem.AdminMenu.MessageContainer = messageContainer
        
        -- Function to refresh messages
        function ReportSystem.AdminMenu.RefreshMessages()
            -- Clear existing messages
            messageContainer:Clear()
            
            -- Request messages from server
            net.Start("ReportSystem_RequestMessages")
            net.SendToServer()
            
            -- Show loading indicator
            local loading = vgui.Create("DLabel", messageContainer)
            loading:SetText("Loading messages...")
            loading:SetTextColor(Color(255, 255, 255))
            loading:SetFont("DermaLarge")
            loading:SizeToContents()
            loading:Center()
            
            -- Store reference to remove later
            ReportSystem.AdminMenu.LoadingMsgLabel = loading
        end
        
        -- Function to populate messages (called when data is received)
        function ReportSystem.AdminMenu.PopulateMessages(messages)
            -- Remove loading indicator
            if IsValid(ReportSystem.AdminMenu.LoadingMsgLabel) then
                ReportSystem.AdminMenu.LoadingMsgLabel:Remove()
            end
            
            -- Clear container
            messageContainer:Clear()
            
            -- Check if we have any messages
            if #messages == 0 then
                local noMessages = vgui.Create("DLabel", messageContainer)
                noMessages:SetText("No messages")
                noMessages:SetTextColor(Color(200, 200, 200))
                noMessages:SetFont("DermaLarge")
                noMessages:SizeToContents()
                noMessages:Center()
                return
            end
            
            -- Create a message card for each message
            for i, msg in ipairs(messages) do
                local msgCard = vgui.Create("DPanel", messageContainer)
                msgCard:Dock(TOP)
                msgCard:SetHeight(150)
                msgCard:DockMargin(0, 0, 0, 10)
                msgCard.Paint = function(self, w, h)
                    -- Background
                    draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 35, 255))
                    
                    -- Priority indicator (left bar)
                    local priorityColor = msg.priority == "high" and Color(220, 20, 60) or 
                                         (msg.priority == "medium" and Color(255, 165, 0) or Color(70, 130, 180))
                    draw.RoundedBoxEx(4, 0, 0, 5, h, priorityColor, true, false, true, false)
                    
                    -- Message title
                    draw.SimpleText(msg.title, "DermaLarge", 15, 10, Color(255, 255, 255))
                    
                    -- Author info
                    draw.SimpleText("From: " .. msg.authorName, "DermaDefault", 15, 40, Color(200, 200, 200))
                    
                    -- Date
                    local dateText = os.date("%Y-%m-%d %H:%M", msg.timestamp)
                    draw.SimpleText(dateText, "DermaDefault", 15, 60, Color(150, 150, 150))
                    
                    -- Priority text
                    local priorityText = "Priority: " .. string.upper(msg.priority)
                    draw.SimpleText(priorityText, "DermaDefault", 15, 80, priorityColor)
                end
                
                -- Message content
                local contentPanel = vgui.Create("DPanel", msgCard)
                contentPanel:SetPos(15, 100)
                contentPanel:SetSize(msgCard:GetWide() - 30, 40)
                contentPanel.Paint = function(self, w, h)
                    -- Message preview (truncated)
                    local text = msg.content
                    if string.len(text) > 100 then
                        text = string.sub(text, 1, 100) .. "..."
                    end
                    
                    draw.SimpleText(text, "DermaDefault", 0, 0, Color(255, 255, 255))
                end
                
                -- View button
                local viewBtn = vgui.Create("DButton", msgCard)
                viewBtn:SetPos(msgCard:GetWide() - 100, 10)
                viewBtn:SetSize(80, 30)
                viewBtn:SetText("")
                viewBtn.Paint = function(self, w, h)
                    local color = self:IsHovered() and Color(90, 150, 210) or Color(70, 130, 180)
                    draw.RoundedBox(4, 0, 0, w, h, color)
                    draw.SimpleText("View", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
                
                viewBtn.DoClick = function()
                    ReportSystem.AdminMenu.OpenMessageDetails(msg)
                end
                
                -- Update layout when card is resized
                msgCard.PerformLayout = function(self, w, h)
                    contentPanel:SetSize(w - 30, 40)
                    viewBtn:SetPos(w - 100, 10)
                end
            end
        end
        
        -- Initial refresh
        ReportSystem.AdminMenu.RefreshMessages()
    end
    
    function ReportSystem.AdminMenu.Open()
    -- Create the main frame with a sidebar and content area
    local frame = vgui.Create("DFrame")
    frame:SetSize(900, 650)
    frame:Center()
    frame:SetTitle("")
    frame:SetDraggable(true)
    frame:SetSizable(true)
    frame:MakePopup()
    frame:ShowCloseButton(false) -- We'll add our own close button
    
    -- Custom paint function for the main frame
    frame.Paint = function(self, w, h)
        -- Main background
        draw.RoundedBox(0, 0, 0, w, h, Color(25, 25, 25, 255))
        
        -- Top bar
        draw.RoundedBox(0, 0, 0, w, 30, Color(20, 20, 20, 255))
    end
    
    -- Create sidebar
    local sidebar = vgui.Create("DPanel", frame)
    sidebar:Dock(LEFT)
    sidebar:SetWidth(200)
    sidebar.Paint = function(self, w, h)
        -- Sidebar background with gradient
        draw.RoundedBox(0, 0, 0, w, h, Color(35, 35, 35, 255))
        
        -- Gradient effect
        local gradient = Material("gui/gradient_down")
        surface.SetMaterial(gradient)
        surface.SetDrawColor(45, 45, 45, 255)
        surface.DrawTexturedRect(0, 0, w, h)
    end
    
    -- Add user info panel at top of sidebar
    local userPanel = vgui.Create("DPanel", sidebar)
    userPanel:Dock(TOP)
    userPanel:SetHeight(120) -- Increased height for additional stats
    userPanel:DockMargin(5, 5, 5, 10)
    userPanel.Paint = function(self, w, h)
    -- User panel background
    draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 30, 255))
    
    -- Username with welcome message
    local username = LocalPlayer():Nick()
    draw.SimpleText("Welcome,", "DermaDefault", 10, 10, Color(200, 200, 200))
    draw.SimpleText(username, "DermaDefaultBold", 60, 10, Color(46, 204, 113)) -- Green username
    
    -- Horizontal separator line
    surface.SetDrawColor(50, 50, 50, 255)
    surface.DrawLine(10, 30, w-10, 30)
    
    -- User rank
    local userRank = LocalPlayer():GetUserGroup() or "user"
    draw.SimpleText("Rank:", "DermaDefault", 10, 40, Color(200, 200, 200))
    draw.SimpleText(userRank, "DermaDefaultBold", 45, 40, Color(70, 130, 180))
    
    -- Weekly sit count
    local weeklyCount = ReportSystem.AdminMenu.GetWeeklySitCount(LocalPlayer()) or 0
    draw.SimpleText("Sits Count (This Week):", "DermaDefault", 10, 60, Color(200, 200, 200))
    draw.SimpleText(tostring(weeklyCount), "DermaDefaultBold", w-15, 60, Color(255, 165, 0), TEXT_ALIGN_RIGHT)
    
    -- Total sit count
    local totalCount = ReportSystem.AdminMenu.GetTotalSitCount(LocalPlayer()) or 0
    draw.SimpleText("Total Sit Count (All Time):", "DermaDefault", 10, 80, Color(200, 200, 200))
    draw.SimpleText(tostring(totalCount), "DermaDefaultBold", w-15, 80, Color(255, 165, 0), TEXT_ALIGN_RIGHT)
    
    -- Horizontal separator line
    surface.SetDrawColor(50, 50, 50, 255)
    surface.DrawLine(10, 100, w-10, 100)
end
    
    -- Create navigation buttons
    local navButtons = {
        {name = "Statistics", icon = "icon16/chart_bar.png", panel = "stats"},
        {name = "Report Storage", icon = "icon16/database.png", panel = "storage"},
        {name = "Active Reports", icon = "icon16/application_view_list.png", panel = "active"},
        {name = "Admin Message Board", icon = "icon16/comment.png", panel = "messages"}
    }
    
    -- Content area
    local contentArea = vgui.Create("DPanel", frame)
    contentArea:Dock(FILL)
    contentArea.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, Color(20, 20, 20, 255))
    end
    
    -- Content panels (one for each navigation item)
    local contentPanels = {}
    
    -- Create content panels
    for _, nav in ipairs(navButtons) do
        local panel = vgui.Create("DPanel", contentArea)
        panel:Dock(FILL)
        panel:SetVisible(false)
        panel.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(20, 20, 20, 255))
        end
        
        contentPanels[nav.panel] = panel
    end
    
    -- Build each panel's content
    ReportSystem.AdminMenu.BuildStatisticsPanel(contentPanels["stats"])
    ReportSystem.AdminMenu.BuildReportStoragePanel(contentPanels["storage"])
    ReportSystem.AdminMenu.BuildActiveReportsPanel(contentPanels["active"])
    ReportSystem.AdminMenu.BuildMessageBoardPanel(contentPanels["messages"])
    
    -- Show the first panel by default
    contentPanels["stats"]:SetVisible(true)
    local activePanel = "stats"
    
    -- Create navigation buttons
    for i, nav in ipairs(navButtons) do
        local button = vgui.Create("DButton", sidebar)
        button:Dock(TOP)
        button:SetHeight(40)
        button:DockMargin(5, 2, 5, 2)
        button:SetText("")
        
        button.Paint = function(self, w, h)
            local isActive = activePanel == nav.panel
            local isHovered = self:IsHovered()
            
            -- Background
            if isActive then
                draw.RoundedBox(4, 0, 0, w, h, Color(70, 130, 180, 255))
            elseif isHovered then
                draw.RoundedBox(4, 0, 0, w, h, Color(45, 45, 45, 255))
            else
                draw.RoundedBox(4, 0, 0, w, h, Color(35, 35, 35, 255))
            end
            
            -- Icon
            if nav.icon then
                surface.SetDrawColor(255, 255, 255, 255)
                surface.SetMaterial(Material(nav.icon))
                surface.DrawTexturedRect(10, h/2-8, 16, 16)
            end
            
            -- Text
            draw.SimpleText(nav.name, "DermaDefault", 35, h/2, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        
        button.DoClick = function()
            -- Hide all panels
            for k, panel in pairs(contentPanels) do
                panel:SetVisible(false)
            end
            
            -- Show selected panel
            contentPanels[nav.panel]:SetVisible(true)
            activePanel = nav.panel
            
            -- If it's the statistics panel, refresh data
            if nav.panel == "stats" then
                ReportSystem.AdminMenu.RequestStatistics()
            end
        end
    end
    
    -- Add close button
    local closeBtn = vgui.Create("DButton", frame)
    closeBtn:SetSize(30, 30)
    closeBtn:SetPos(frame:GetWide() - 35, 5)
    closeBtn:SetText("")
    closeBtn.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, self:IsHovered() and Color(220, 50, 50) or Color(180, 40, 40))
        draw.SimpleText("✕", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    closeBtn.DoClick = function()
        frame:Close()
    end
    
    -- Store reference to the frame
    ReportSystem.AdminMenu.Frame = frame
    
    -- Make the close button move with the frame when resized
    frame.PerformLayout = function(self, w, h)
        closeBtn:SetPos(w - 35, 5)
    end
    
    -- Request fresh statistics
    ReportSystem.AdminMenu.RequestStatistics()
end

    function ReportSystem.AdminMenu.BuildStatisticsPanel(panel)
        -- Create a scroll panel for content
        local scroll = vgui.Create("DScrollPanel", panel)
        scroll:Dock(FILL)
        scroll:DockMargin(10, 10, 10, 10)
        
        -- Server overview section
        local serverSection = vgui.Create("DPanel", scroll)
        serverSection:Dock(TOP)
        serverSection:SetHeight(120)
        serverSection:DockMargin(0, 0, 0, 10)
        serverSection.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 30, 255))
            draw.SimpleText("Server Overview", "DermaLarge", 15, 10, Color(255, 255, 255))
        end
        
        -- Create server stats in a grid layout
        local serverGrid = vgui.Create("DGrid", serverSection)
        serverGrid:SetPos(15, 45)
        serverGrid:SetCols(3)
        serverGrid:SetColWide(220)
        serverGrid:SetRowHeight(60)
        
        -- Helper function to create stat boxes
        local function CreateStatBox(title, value, color)
            local panel = vgui.Create("DPanel")
            panel:SetSize(200, 50)
            panel.Paint = function(self, w, h)
                draw.RoundedBox(4, 0, 0, w, h, Color(40, 40, 40, 255))
                draw.SimpleText(title, "DermaDefault", 10, 10, Color(200, 200, 200))
                draw.SimpleText(value, "DermaLarge", 10, 30, color or Color(255, 255, 255))
            end
            return panel
        end
        
        -- Add server stat boxes
        serverGrid:AddItem(CreateStatBox("Players Online", ReportSystem.AdminMenu.Statistics.PlayerCount, Color(255, 165, 0)))
        serverGrid:AddItem(CreateStatBox("Staff Online", ReportSystem.AdminMenu.Statistics.StaffCount, Color(255, 165, 0)))
        
        -- Calculate ratio
        local playerCount = ReportSystem.AdminMenu.Statistics.PlayerCount
        local staffCount = ReportSystem.AdminMenu.Statistics.StaffCount
        local ratioText = staffCount > 0 and string.format("1:%d", math.floor(playerCount / staffCount)) or "N/A"
        serverGrid:AddItem(CreateStatBox("Player/Staff Ratio", ratioText, Color(255, 165, 0)))
        
        -- Report statistics section
        local reportSection = vgui.Create("DPanel", scroll)
        reportSection:Dock(TOP)
        reportSection:SetHeight(120)
        reportSection:DockMargin(0, 0, 0, 10)
        reportSection.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 30, 255))
            draw.SimpleText("Report Statistics", "DermaLarge", 15, 10, Color(255, 255, 255))
        end
        
        -- Create report stats in a grid layout
        local reportGrid = vgui.Create("DGrid", reportSection)
        reportGrid:SetPos(15, 45)
        reportGrid:SetCols(3)
        reportGrid:SetColWide(220)
        reportGrid:SetRowHeight(60)
        
        -- Add report stat boxes
        reportGrid:AddItem(CreateStatBox("Reports Today", ReportSystem.AdminMenu.Statistics.DailyReports, Color(255, 165, 0)))
        reportGrid:AddItem(CreateStatBox("Total Reports", ReportSystem.AdminMenu.Statistics.TotalReports, Color(255, 165, 0)))
        reportGrid:AddItem(CreateStatBox("Last Reset", ReportSystem.AdminMenu.Statistics.LastResetDay, Color(255, 165, 0)))
        
        -- Staff performance section
        local staffSection = vgui.Create("DPanel", scroll)
        staffSection:Dock(TOP)
        staffSection:SetHeight(300)
        staffSection:DockMargin(0, 0, 0, 10)
        staffSection.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 30, 255))
            draw.SimpleText("Staff Performance", "DermaLarge", 15, 10, Color(255, 255, 255))
        end
        
        -- Refresh button with improved styling
        local refreshBtn = vgui.Create("DButton", staffSection)
        refreshBtn:SetPos(staffSection:GetWide() - 115, 15)
        refreshBtn:SetSize(100, 25)
        refreshBtn:SetText("")
        refreshBtn.Paint = function(self, w, h)
            local color = self:IsHovered() and Color(80, 140, 190, 255) or Color(70, 130, 180, 255)
            draw.RoundedBox(4, 0, 0, w, h, color)
            draw.SimpleText("Refresh", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        refreshBtn.DoClick = function()
            ReportSystem.AdminMenu.RequestStatistics()
            chat.AddText(Color(100, 255, 100), "[Report System] Refreshing statistics...")
        end
        
        -- Update button position when panel resizes
        staffSection.PerformLayout = function(self)
            refreshBtn:SetPos(self:GetWide() - 115, 15)
        end
        
        -- Staff list with enhanced styling
        local staffList = vgui.Create("DListView", staffSection)
        staffList:Dock(FILL)
        staffList:DockMargin(15, 45, 15, 15)
        staffList:SetMultiSelect(false)
        staffList:AddColumn("Admin"):SetWidth(150)
        staffList:AddColumn("First Claim"):SetWidth(150)
        staffList:AddColumn("Last Claim"):SetWidth(150)
        staffList:AddColumn("Avg. Response Time"):SetWidth(150)
        
        -- Style the list
        staffList.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(25, 25, 25, 255))
        end
        
        -- Store reference for refreshing
        ReportSystem.AdminMenu.StaffList = staffList
        
        -- Initial population of staff list
        ReportSystem.AdminMenu.RefreshStatistics()
    end

    function ReportSystem.AdminMenu.GetWeeklySitCount(ply)
        if not IsValid(ply) then return 0 end
        
        local steamID = ply:SteamID()
        local stats = ReportSystem.AdminMenu.Statistics.StaffStats or {}
        local staffStats = stats[steamID] or {}
        
        -- Get current week's claims
        local currentTime = os.time()
        local weekStart = currentTime - (os.date("%w", currentTime) * 86400) -- Beginning of week (Sunday)
        
        local weeklyClaims = 0
        if staffStats.weeklyClaims then
            weeklyClaims = staffStats.weeklyClaims
        elseif staffStats.claimHistory then
            -- Calculate from history if available
            for _, claimTime in ipairs(staffStats.claimHistory or {}) do
                if claimTime >= weekStart then
                    weeklyClaims = weeklyClaims + 1
                end
            end
        end
        
        return weeklyClaims
    end

    -- Get total sit count for a player
    function ReportSystem.AdminMenu.GetTotalSitCount(ply)
        if not IsValid(ply) then return 0 end
        
        local steamID = ply:SteamID()
        local stats = ReportSystem.AdminMenu.Statistics.StaffStats or {}
        local staffStats = stats[steamID] or {}
        
        return staffStats.totalClaims or 0
    end

    -- Add to cl_admin_menu.lua
hook.Add("OnContextMenuOpen", "ReportSystem_ContextMenuButton", function()
    -- Only show for admins
    if not ReportSystem.HasAdminAccess or not ReportSystem.HasAdminAccess(LocalPlayer()) then
        return
    end
    
    -- Create the button if it doesn't exist
    if not IsValid(ReportSystem.AdminMenu.ContextButton) then
        local contextMenu = g_ContextMenu
        
        if IsValid(contextMenu) then
            local button = vgui.Create("DButton", contextMenu)
            button:SetSize(150, 40)
            button:SetPos(ScrW() - 160, 10)
            button:SetText("")
            button.Paint = function(self, w, h)
                local color = self:IsHovered() and Color(80, 140, 190, 255) or Color(70, 130, 180, 255)
                draw.RoundedBox(4, 0, 0, w, h, color)
                draw.SimpleText("Admin Reports", "DermaDefault", w/2, h/2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            button.DoClick = function()
                ReportSystem.AdminMenu.Open()
            end
            
            ReportSystem.AdminMenu.ContextButton = button
        end
    else
        -- Update position in case screen size changed
        ReportSystem.AdminMenu.ContextButton:SetPos(ScrW() - 160, 10)
        ReportSystem.AdminMenu.ContextButton:SetVisible(true)
    end
end)

hook.Add("OnContextMenuClose", "ReportSystem_HideContextButton", function()
    if IsValid(ReportSystem.AdminMenu.ContextButton) then
        ReportSystem.AdminMenu.ContextButton:SetVisible(false)
    end
end)

    -- Build the reports panel
    function ReportSystem.AdminMenu.BuildReportsPanel(panel)
        -- Reports list
        local reportsList = vgui.Create("DListView", panel)
        reportsList:Dock(FILL)
        reportsList:DockMargin(10, 10, 10, 10)
        reportsList:SetMultiSelect(false)
        reportsList:AddColumn("Admin")
        reportsList:AddColumn("Participants")
        reportsList:AddColumn("Created")
        reportsList:AddColumn("Duration")
        
        -- Store reference
        ReportSystem.AdminMenu.ReportsList = reportsList
        
        -- Add some sample data (this would be replaced with real data)
        reportsList:AddLine("Bromine", "2", "21/06/2022 02:15", "18m 32s")
        reportsList:AddLine("Bromine", "2", "21/06/2022 02:22", "5m 12s")
        reportsList:AddLine("Bromine", "2", "21/06/2022 02:34", "2m 45s")
        
        -- Pagination panel
        local paginationPanel = vgui.Create("DPanel", panel)
        paginationPanel:Dock(BOTTOM)
        paginationPanel:SetHeight(40)
        paginationPanel:DockMargin(10, 0, 10, 10)
        paginationPanel.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(50, 50, 50, 255))
        end
        
        -- Previous button
        local prevBtn = vgui.Create("DButton", paginationPanel)
        prevBtn:SetPos(10, 5)
        prevBtn:SetSize(100, 30)
        prevBtn:SetText("Previous")
        
        -- Page indicator
        local pageLabel = vgui.Create("DLabel", paginationPanel)
        pageLabel:SetPos(0, 0)
        pageLabel:SetSize(paginationPanel:GetWide(), 40)
        pageLabel:SetText("Page 1/20")
        pageLabel:SetContentAlignment(5) -- Center
        pageLabel:SetTextColor(Color(255, 255, 255))
        
        -- Next button
        local nextBtn = vgui.Create("DButton", paginationPanel)
        nextBtn:SetPos(paginationPanel:GetWide() - 110, 5)
        nextBtn:SetSize(100, 30)
        nextBtn:SetText("Next")
        
        -- Update button positions when panel resizes
        paginationPanel.PerformLayout = function(self)
            nextBtn:SetPos(self:GetWide() - 110, 5)
        end
    end
    
    -- Build the performance panel
    function ReportSystem.AdminMenu.BuildPerformancePanel(panel)
        -- Server uptime section
        local uptimeSection = vgui.Create("DPanel", panel)
        uptimeSection:Dock(TOP)
        uptimeSection:SetHeight(100)
        uptimeSection:DockMargin(10, 10, 10, 10)
        uptimeSection.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(50, 50, 50, 255))
            draw.SimpleText("Server Performance", "DermaLarge", 10, 10, Color(255, 255, 255))
            
            -- Calculate uptime
            local uptime = os.time() - (ReportSystem.AdminMenu.Statistics.StartTime or os.time())
            local days = math.floor(uptime / 86400)
            local hours = math.floor((uptime % 86400) / 3600)
            local minutes = math.floor((uptime % 3600) / 60)
            
            local uptimeText = string.format("Server Uptime: %d days, %d hours, %d minutes", days, hours, minutes)
            draw.SimpleText(uptimeText, "DermaDefaultBold", 10, 50, Color(255, 255, 255))
            
            -- FPS display
            local fps = math.Round(1 / FrameTime())
            draw.SimpleText("Client FPS: " .. fps, "DermaDefaultBold", 10, 70, Color(255, 255, 255))
        end
        
        -- Response time graph placeholder
        local graphPanel = vgui.Create("DPanel", panel)
        graphPanel:Dock(FILL)
        graphPanel:DockMargin(10, 10, 10, 10)
        graphPanel.Paint = function(self, w, h)
            draw.RoundedBox(4, 0, 0, w, h, Color(50, 50, 50, 255))
            draw.SimpleText("Response Time Graph", "DermaLarge", 10, 10, Color(255, 255, 255))
            
            -- Draw a simple placeholder graph
            local graphX = 50
            local graphY = 50
            local graphW = w - 100
            local graphH = h - 100
            
            -- Graph background
            draw.RoundedBox(0, graphX, graphY, graphW, graphH, Color(40, 40, 40, 255))
            
            -- X and Y axis
            surface.SetDrawColor(255, 255, 255, 100)
            surface.DrawLine(graphX, graphY + graphH, graphX + graphW, graphY + graphH) -- X axis
            surface.DrawLine(graphX, graphY, graphX, graphY + graphH) -- Y axis
            
            -- Draw some sample data points
            local points = {
                {x = 0.1, y = 0.5},
                {x = 0.2, y = 0.3},
                {x = 0.3, y = 0.7},
                {x = 0.4, y = 0.4},
                {x = 0.5, y = 0.6},
                {x = 0.6, y = 0.2},
                {x = 0.7, y = 0.5},
                {x = 0.8, y = 0.8},
                {x = 0.9, y = 0.3}
            }
            
            -- Draw lines between points
            surface.SetDrawColor(70, 130, 180, 255)
            for i = 1, #points - 1 do
                local x1 = graphX + (points[i].x * graphW)
                local y1 = graphY + graphH - (points[i].y * graphH)
                local x2 = graphX + (points[i+1].x * graphW)
                local y2 = graphY + graphH - (points[i+1].y * graphH)
                
                surface.DrawLine(x1, y1, x2, y2)
            end
            
            -- Draw points
            for i = 1, #points do
                local x = graphX + (points[i].x * graphW)
                local y = graphY + graphH - (points[i].y * graphH)
                
                draw.RoundedBox(0, x - 3, y - 3, 6, 6, Color(255, 255, 255, 255))
            end
            
            -- Draw labels
            draw.SimpleText("Time", "DermaDefault", graphX + graphW / 2, graphY + graphH + 20, Color(255, 255, 255), TEXT_ALIGN_CENTER)
            draw.SimpleText("Response Time (s)", "DermaDefault", graphX - 30, graphY + graphH / 2, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            
            for i = 0, 4 do
                local y = graphY + graphH - (i * (graphH / 4))
                surface.SetDrawColor(255, 255, 255, 50)
                surface.DrawLine(graphX, y, graphX + graphW, y)
                draw.SimpleText(tostring(i * 15), "DermaDefault", graphX - 15, y, Color(255, 255, 255), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    end
    
    -- Refresh statistics display
function ReportSystem.AdminMenu.RefreshStatistics()
    if not IsValid(ReportSystem.AdminMenu.StaffList) then return end
    
    -- Clear existing items
    ReportSystem.AdminMenu.StaffList:Clear()
    
    -- Add staff statistics
    local staffStats = ReportSystem.AdminMenu.Statistics.StaffStats or {}
    
    -- Convert table to array for sorting
    local staffArray = {}
    for steamID, stats in pairs(staffStats) do
        table.insert(staffArray, {
            steamID = steamID,
            name = stats.name,
            totalClaims = stats.totalClaims or 0,
            firstClaim = stats.firstClaim or 0,
            lastClaim = stats.lastClaim or 0,
            averageResponseTime = stats.averageResponseTime or 0
        })
    end
    
    -- Sort by total claims (descending)
    table.sort(staffArray, function(a, b)
        return a.totalClaims > b.totalClaims
    end)
    
    -- Add to list
    for _, stats in ipairs(staffArray) do
        local firstClaimText = "Never"
        if stats.firstClaim and stats.firstClaim > 0 then
            firstClaimText = os.date("%d/%m/%Y %H:%M", stats.firstClaim)
        end
        
        local lastClaimText = "Never"
        if stats.lastClaim and stats.lastClaim > 0 then
            lastClaimText = os.date("%d/%m/%Y %H:%M", stats.lastClaim)
        end
        
        local avgResponseText = "N/A"
        if stats.averageResponseTime and stats.averageResponseTime > 0 then
            avgResponseText = string.format("%.1f sec", stats.averageResponseTime)
        end
        
        ReportSystem.AdminMenu.StaffList:AddLine(
            stats.name,
            firstClaimText,
            lastClaimText,
            avgResponseText
        )
    end
end

-- Make sure the menu is properly initialized
hook.Add("InitPostEntity", "ReportSystem_AdminMenuInit", function()
    print("[Report System] Initializing admin menu...")
    
    -- Create console command (register again to be safe)
    concommand.Add("rs_admin", function(ply, cmd, args)
        print("[Report System] Opening admin menu via console command")
        if CLIENT and ReportSystem.AdminMenu and ReportSystem.AdminMenu.Open then
            ReportSystem.AdminMenu.Open()
        end
    end)
    
    -- Register chat commands
    if CLIENT then
        hook.Add("OnPlayerChat", "ReportSystem_AdminMenuChatCommands", function(ply, text, teamChat, isDead)
            if ply ~= LocalPlayer() then return end
            
            local lowerText = string.lower(text)
            if lowerText == "!rsadmin" or lowerText == "!rsstat" or lowerText == "!rsstats" then
                print("[Report System] Opening admin menu via chat command:", text)
                if ReportSystem.AdminMenu and ReportSystem.AdminMenu.Open then
                    ReportSystem.AdminMenu.Open()
                end
                return true -- Suppress the chat message
            end
        end)
    end
    
    print("[Report System] Admin menu initialized")
end)
end
end
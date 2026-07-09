local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local PlotManager = {}

-- Grid Configuration
local TOTAL_PLOTS = 6
local PLOTS_PER_ROW = 3
local PLOT_SPACING = 80 -- 60 stud floor + 20 stud gap

local plotsFolder = Workspace:WaitForChild("Plots")
local plotTemplate = ServerStorage:WaitForChild("PlotTemplate")

function PlotManager.Init()
    for i = 1, TOTAL_PLOTS do
        local plot = plotTemplate:Clone()
        plot.Name = "Plot_" .. i
        
        -- Grid Math
        local index = i - 1
        local row = math.floor(index / PLOTS_PER_ROW)
        local col = index % PLOTS_PER_ROW
        
        local xOffset = col * PLOT_SPACING
        local zOffset = row * PLOT_SPACING
        
        plot:PivotTo(CFrame.new(Vector3.new(xOffset, 0, zOffset)))
        
        plot:SetAttribute("PlotNumber", i)
        plot:SetAttribute("OwnerUserId", 0) -- 0 means vacant
        
        -- AUTO-SPACING LOGIC: Distribute 7 pads across the 60-stud width
        local dropperPads = plot:FindFirstChild("DropperPads")
        if dropperPads then
            for j = 1, 7 do
                local pad = dropperPads:FindFirstChild("Pad_" .. j)
                if pad then
                    -- 60 stud floor - 10 studs of margin = 50 studs of workable space
                    -- 50 studs / 6 gaps between the 7 pads = 8.33 studs of spacing
                    local xOffset = -25 + ((j - 1) * (50 / 6))
                    
                    -- Position it relative to the floor's center. 
                    -- -20 on the Z axis pushes them to the back edge of the plot.
                    pad.CFrame = plot.PrimaryPart.CFrame * CFrame.new(xOffset, 0.5, -20)
                end
            end
        end

        plot.Parent = plotsFolder
    end
    print("[PlotManager] Grid initialized successfully!")
end

function PlotManager.AssignPlot(player)
    for _, plot in ipairs(plotsFolder:GetChildren()) do
        if plot:GetAttribute("OwnerUserId") == 0 then
            plot:SetAttribute("OwnerUserId", player.UserId)
            print("[PlotManager] Assigned " .. plot.Name .. " to " .. player.Name)
            return plot
        end
    end
    warn("[PlotManager] Server full! No plots available for " .. player.Name)
    return nil
end

function PlotManager.ReturnPlot(player)

    for _, plot in ipairs(plotsFolder:GetChildren()) do
        if plot:GetAttribute("OwnerUserId") == player.UserId then
            plot:SetAttribute("IsClaimed", false) -- Reset the claim status
            plot:SetAttribute("OwnerUserId", 0)
            
            -- 1. Wipe the Droppers
            local placedDroppers = plot:FindFirstChild("PlacedDroppers")
            if placedDroppers then
                placedDroppers:ClearAllChildren()
            end
            
            -- 2. Reset the Purchase Pads
            local dropperPads = plot:FindFirstChild("DropperPads")
            if dropperPads then
                for _, pad in ipairs(dropperPads:GetChildren()) do
                    -- If you destroyed the prompt previously, you must re-create it here.
                    -- If you only disabled it, set .Enabled = true.
                    -- Recommended: Just set .Enabled = true and don't destroy it in EconomyManager!
                    local prompt = pad:FindFirstChild("BuyPrompt")
                    if prompt then 
                        prompt.Enabled = true 
                        pad:SetAttribute("Occupied", false) -- Reset the occupied flag
                    end
                end
            end
            
            print("[PlotManager] Released Plot from " .. player.Name)
            return true
        end
    end
    return false
end

return PlotManager
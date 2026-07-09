--[[
	================================================================================
	FILE: PlotManager.lua
	DESCRIPTION: Server-side authoritative controller for Tycoon Base generation.
	             Handles the procedural grid layout of player plots, dynamic pad 
	             spacing, and the lifecycle of plot assignment/cleanup when 
	             players join or leave the server.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local PlotManager = {}

-- // CONSTANTS & GRID CONFIGURATION \\ --
local TOTAL_PLOTS = 6
local PLOTS_PER_ROW = 3
local PLOT_SPACING = 80 -- Composed of a 60-stud floor + 20-stud empty buffer zone

-- // ENVIRONMENT REFERENCES \\ --
local plotsFolder = Workspace:WaitForChild("Plots")
local plotTemplate = ServerStorage:WaitForChild("PlotTemplate")


-- // CORE LOGIC \\ --

--[[
	Instantiates the physical tycoon plots and arranges them in a perfect grid.
	Calculates local offsets to procedurally space out the purchase pads.
]]
function PlotManager.Init()
	for i = 1, TOTAL_PLOTS do
		local plot = plotTemplate:Clone()
		plot.Name = "Plot_" .. i
        
		-- ==========================================
		-- GRID MATH ALGORITHM
		-- ==========================================
		-- Converts a 1D loop index into 2D grid coordinates (Row, Col).
		local index = i - 1
		local row = math.floor(index / PLOTS_PER_ROW)
		local col = index % PLOTS_PER_ROW
        
		local xOffset = col * PLOT_SPACING
		local zOffset = row * PLOT_SPACING
        
		-- PivotTo is the most efficient way to move complex models in Roblox
		plot:PivotTo(CFrame.new(Vector3.new(xOffset, 0, zOffset)))
        
		-- Initialize state attributes. OwnerUserId = 0 represents a vacant plot.
		plot:SetAttribute("PlotNumber", i)
		plot:SetAttribute("OwnerUserId", 0) 
        
		-- ==========================================
		-- PROCEDURAL PAD SPACING
		-- ==========================================
		local dropperPads = plot:FindFirstChild("DropperPads")
		if dropperPads then
			for j = 1, 7 do
				local pad = dropperPads:FindFirstChild("Pad_" .. j)
				if pad then
					-- The plot floor is 60 studs wide. We leave a 10-stud total margin 
					-- (5 on each side), giving us 50 studs of workable space.
					-- Dividing 50 studs by the 6 gaps between 7 pads = 8.33 studs of spacing.
					local padXOffset = -25 + ((j - 1) * (50 / 6))
                    
					-- Position relative to the plot's primary part (center). 
					-- -20 on the Z-axis aligns the pads neatly against the back wall.
					pad.CFrame = plot.PrimaryPart.CFrame * CFrame.new(padXOffset, 0.5, -20)
				end
			end
		end

		plot.Parent = plotsFolder
	end
	print("[PlotManager] Grid initialized successfully!")
end

--[[
	Scans for the first available vacant plot and assigns it to a joining player.
]]
function PlotManager.AssignPlot(player)
	for _, plot in ipairs(plotsFolder:GetChildren()) do
		if plot:GetAttribute("OwnerUserId") == 0 then
			plot:SetAttribute("OwnerUserId", player.UserId)
			print("[PlotManager] Assigned " .. plot.Name .. " to " .. player.Name)
			return plot
		end
	end
    
	-- Failsafe if the server accidentally accepts more players than configured plots
	warn("[PlotManager] Server full! No plots available for " .. player.Name)
	return nil
end

--[[
	Wipes a player's plot clean when they leave, returning it to the vacant pool.
]]
function PlotManager.ReturnPlot(player)
	for _, plot in ipairs(plotsFolder:GetChildren()) do
		if plot:GetAttribute("OwnerUserId") == player.UserId then
			
			-- 1. Reset State Attributes
			plot:SetAttribute("IsClaimed", false) 
			plot:SetAttribute("OwnerUserId", 0)
            
			-- 2. Wipe the Physical Objects (Extractors)
			local placedDroppers = plot:FindFirstChild("PlacedDroppers")
			if placedDroppers then
				placedDroppers:ClearAllChildren()
			end
            
			-- 3. Reset the Purchase Pads
			local dropperPads = plot:FindFirstChild("DropperPads")
			if dropperPads then
				for _, pad in ipairs(dropperPads:GetChildren()) do
					local prompt = pad:FindFirstChild("BuyPrompt")
					if prompt then 
						-- Re-enable the interaction UI so the next owner can buy it.
						-- This is much safer/faster than destroying and recreating prompts.
						prompt.Enabled = true 
						pad:SetAttribute("Occupied", false)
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
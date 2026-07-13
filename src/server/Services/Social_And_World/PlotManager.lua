--[[
	================================================================================
	FILE: PlotManager.lua
	DESCRIPTION: Server-side authoritative controller for Tycoon Base generation.
	             Upgraded for Multi-World architecture! Procedurally generates 
	             independent grids and automatically spawns a Travel NPC at the 
	             entrance hub of every world dimension.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local PlotManager = {}

-- // CONSTANTS & GRID CONFIGURATION \\ --
local TOTAL_PLOTS = 6
local PLOTS_PER_ROW = 3
local PLOT_SPACING = 80 

-- Multi-World Generation Constants
local TOTAL_WORLDS = 3
local WORLD_DISTANCE = 10000 

-- // ENVIRONMENT REFERENCES \\ --
local plotsFolder = Workspace:WaitForChild("Plots")
local plotTemplate = ServerStorage:WaitForChild("PlotTemplate")

-- Look for the TravelNPC inside ServerStorage! 
-- (If it's inside an Assets folder, change this to ServerStorage.Assets:WaitForChild("TravelNPC"))
local npcTemplate = ServerStorage:WaitForChild("TravelNPC")


-- // CORE LOGIC \\ --

function PlotManager.Init()
	for worldId = 1, TOTAL_WORLDS do
		-- Create an organizational folder for this specific dimension
		local worldFolder = Instance.new("Folder")
		worldFolder.Name = "World" .. worldId .. "_Plots"
		worldFolder.Parent = plotsFolder
		
		-- Calculate the macro-offset for the entire world map
		local macroOffset = Vector3.new((worldId - 1) * WORLD_DISTANCE, 0, 0)
		
		-- ==========================================
		-- PROCEDURAL NPC SPAWNING
		-- ==========================================
		local worldNPC = npcTemplate:Clone()
		worldNPC.Name = "TravelNPC_World" .. worldId
		
		-- Position the NPC right next to your world spawn point!
		-- Placed at Z = -95 so he stands right next to your Z = -100 floor spawn
		local npcPosition = macroOffset + Vector3.new(0, 3, -5) 
		worldNPC:PivotTo(CFrame.new(npcPosition))
		
		worldNPC.Parent = Workspace
		
		-- ==========================================
		-- GENERATE THE TYCOON PLOTS
		-- ==========================================
		for i = 1, TOTAL_PLOTS do
			local plot = plotTemplate:Clone()
			plot.Name = "Plot_" .. i
	        
			local index = i - 1
			local row = math.floor(index / PLOTS_PER_ROW)
			local col = index % PLOTS_PER_ROW
	        
			local localXOffset = col * PLOT_SPACING
			local localZOffset = row * PLOT_SPACING
	        
			local finalPosition = macroOffset + Vector3.new(localXOffset, 0, localZOffset)
			plot:PivotTo(CFrame.new(finalPosition))
	        
			plot:SetAttribute("PlotNumber", i)
			plot:SetAttribute("OwnerUserId", 0) 
	        
			local dropperPads = plot:FindFirstChild("DropperPads")
			if dropperPads then
				for j = 1, 7 do
					local pad = dropperPads:FindFirstChild("Pad_" .. j)
					if pad then
						local padXOffset = -25 + ((j - 1) * (50 / 6))
						pad.CFrame = plot.PrimaryPart.CFrame * CFrame.new(padXOffset, 0.5, -20)
					end
				end
			end

			plot.Parent = worldFolder
		end
	end
	
	print("[PlotManager] Multi-World Grids and Travel NPCs initialized successfully!")
end

function PlotManager.AssignPlot(player)
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then return nil end
	
	local currentWorldId = profile.Data.CurrentWorld or 1
	local targetFolder = plotsFolder:FindFirstChild("World" .. currentWorldId .. "_Plots")
	
	if not targetFolder then
		warn("[PlotManager] Critical Error: Folder for World " .. currentWorldId .. " does not exist!")
		return nil
	end

	for _, plot in ipairs(targetFolder:GetChildren()) do
		if plot:GetAttribute("OwnerUserId") == 0 then
			plot:SetAttribute("OwnerUserId", player.UserId)
			print("[PlotManager] Assigned " .. plot.Name .. " in World " .. currentWorldId .. " to " .. player.Name)
			return plot
		end
	end
    
	warn("[PlotManager] World " .. currentWorldId .. " is full! No plots available for " .. player.Name)
	return nil
end

function PlotManager.ReturnPlot(player)
	for _, worldFolder in ipairs(plotsFolder:GetChildren()) do
		for _, plot in ipairs(worldFolder:GetChildren()) do
			if plot:GetAttribute("OwnerUserId") == player.UserId then
				
				plot:SetAttribute("IsClaimed", false) 
				plot:SetAttribute("OwnerUserId", 0)
	            
				local placedDroppers = plot:FindFirstChild("PlacedDroppers")
				if placedDroppers then
					placedDroppers:ClearAllChildren()
				end
	            
				local dropperPads = plot:FindFirstChild("DropperPads")
				if dropperPads then
					for _, pad in ipairs(dropperPads:GetChildren()) do
						local prompt = pad:FindFirstChild("BuyPrompt")
						if prompt then 
							prompt.Enabled = true 
							pad:SetAttribute("Occupied", false)
						end
					end
				end
	            
				print("[PlotManager] Safely released Plot from " .. player.Name)
				return true
			end
		end
	end
	return false
end

return PlotManager
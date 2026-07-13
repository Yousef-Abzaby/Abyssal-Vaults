--[[
	================================================================================
	FILE: RebirthManager.lua
	DESCRIPTION: Updated server-side authoritative controller for the Rebirth system.
	             Wipes player progress, cleans materials, updates profile data,
	             resets their current world back to World 1, and reassigns plots.
	================================================================================
]]

local Workspace = game:GetService("Workspace")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))
local PlotManager = require(Services:WaitForChild("Social_And_World"):WaitForChild("PlotManager"))
local EconomyManager = require(Services:WaitForChild("Economy"):WaitForChild("EconomyManager"))

local RebirthManager = {}

-- Balance setting for your targeted $500k milestone
local BASE_REBIRTH_COST = 500000 

function RebirthManager.Init()
	local npc = Workspace:WaitForChild("RebirthNPC")
	local prompt = npc:WaitForChild("ProximityPrompt")

	prompt.ActionText = "Rebirth"
	prompt.ObjectText = "Hard Reset Worlds for Multipliers"

	prompt.Triggered:Connect(function(player)
		local profile = PlayerDataManager.GetProfile(player)
		if not profile then return end
        
		local cost = BASE_REBIRTH_COST * (profile.Data.Rebirths + 1)
        
		-- Check validation through PlayerDataManager
		local success, earnedCrystals = PlayerDataManager.AttemptRebirth(player, cost)
        
		if success then
			print("[RebirthManager] " .. player.Name .. " completed a total reset and earned " .. earnedCrystals .. " Void Crystals!")
            
			-- ==========================================
			-- MULTI-WORLD PURGE LOGIC
			-- ==========================================
			profile.Data.Cash = 0
			profile.Data.Materials = {} -- Clear out all elements completely
			profile.Data.CurrentWorld = 1 -- Forced back to world 1
			profile.Data.MaxUnlockedWorld = 1 -- Lock the boundary gates back up!
            
			-- Clean up the 3D Tycoon space physically
			PlotManager.ReturnPlot(player)
            
			-- Hand them a clean plot
			local newPlot = PlotManager.AssignPlot(player)
			
			if newPlot then
				EconomyManager.LoadPlayerBase(player, newPlot)
			end
			
			-- Force character teleportation back to the primary starting spawn
			local firstSpawn = Workspace.WorldSpawns:FindFirstChild("World1")
			if firstSpawn and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
				player.Character.HumanoidRootPart.CFrame = firstSpawn.CFrame + Vector3.new(0, 3, 0)
			end
		else
			warn("[RebirthManager] " .. player.Name .. " requires $" .. cost .. " to execute a rebirth reset.")
		end
	end)
end

return RebirthManager
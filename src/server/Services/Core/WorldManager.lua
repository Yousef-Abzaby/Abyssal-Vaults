local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))
local WorldConfig = require(script.Parent:WaitForChild("WorldConfig"))
local PlotManager = require(Services:WaitForChild("Social_And_World"):WaitForChild("PlotManager"))
local EconomyManager = require(Services:WaitForChild("Economy"):WaitForChild("EconomyManager"))

local WorldManager = {}

function WorldManager.Init()
	local travelAction = Instance.new("RemoteFunction")
	travelAction.Name = "TravelWorldAction"
	travelAction.Parent = ReplicatedStorage

	travelAction.OnServerInvoke = function(player, action, targetWorldId)
		local profile = PlayerDataManager.GetProfile(player)
		if not profile then return false, "Loading data..." end
		
		-- Ensure default values exist
		profile.Data.MaxUnlockedWorld = profile.Data.MaxUnlockedWorld or 1
		profile.Data.CurrentWorld = profile.Data.CurrentWorld or 1
		
		-- ACTION 1: Tell the UI what the player owns
		if action == "GetInfo" then
			return true, {
				MaxWorld = profile.Data.MaxUnlockedWorld,
				CurrentWorld = profile.Data.CurrentWorld
			}
			
		-- ACTION 2: Pay the fee and wipe pockets for a fresh start
		elseif action == "Unlock" then
			local targetConfig = WorldConfig[targetWorldId]
			if not targetConfig then return false, "Invalid dimension!" end
			
			if targetWorldId <= profile.Data.MaxUnlockedWorld then
				return false, "You already unlocked this world!"
			end
			
			if profile.Data.Cash < targetConfig.RequiredCash then
				return false, "You need $" .. targetConfig.RequiredCash .. " to unlock!"
			end
			
			-- The "Fresh Start" Wipe (We keep Void Crystals safe!)
			profile.Data.Cash = 0
			profile.Data.Materials = {}
			profile.Data.MaxUnlockedWorld = targetWorldId
			
			return true, targetConfig.Name .. " UNLOCKED!"
			
		-- ACTION 3: Teleport and regenerate their Tycoon Base
		elseif action == "Travel" then
			local targetConfig = WorldConfig[targetWorldId]
			if not targetConfig then return false, "Invalid dimension!" end
			
			if targetWorldId > profile.Data.MaxUnlockedWorld then
				return false, "You must unlock this world first!"
			end
			
			profile.Data.CurrentWorld = targetWorldId
			
			-- 1. Wipe their old base from the map
			PlotManager.ReturnPlot(player)
			
			-- 2. Teleport their character to the new world
			local spawnLocation = Workspace.WorldSpawns:FindFirstChild("World" .. targetWorldId)
			if spawnLocation and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
				player.Character.HumanoidRootPart.CFrame = spawnLocation.CFrame + Vector3.new(0, 3, 0)
			end
			
			-- 3. Assign a new plot in the new world and load it with the new costs!
			local newPlot = PlotManager.AssignPlot(player)
			if newPlot then
				EconomyManager.LoadPlayerBase(player, newPlot)
			end
			
			return true, "Traveled to " .. targetConfig.Name
		end
	end
end

return WorldManager
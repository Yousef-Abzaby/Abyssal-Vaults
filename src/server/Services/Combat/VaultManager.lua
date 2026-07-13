--[[
	================================================================================
	FILE: VaultManager.lua
	DESCRIPTION: Server-side authoritative controller for the global PvP Vault event.
	             Manages the spawn timer, calculates zone occupants using spatial 
	             math, handles the capture/decay state machine, and awards premium 
	             currency to the winner.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")

-- Relative path to the data manager for issuing the premium currency reward
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))
local QuestManager = require(Services:WaitForChild("Progression"):WaitForChild("QuestManager"))

local VaultManager = {}

-- // CONSTANTS & BALANCING \\ --
local SPAWN_INTERVAL = 300 -- 5 minutes between vault spawns
local CAPTURE_TIME = 30    -- Seconds of uncontested control required to win
local VAULT_REWARD = 10    -- Void Crystals awarded to the winner

-- // STATE & ENVIRONMENT \\ --
local vaultActive = false
local currentController = nil
local captureProgress = 0

-- Physical workspace references
local vaultZone = Workspace:WaitForChild("VaultZone")
local vaultVisual = Workspace:WaitForChild("VaultVisual")

-- Instantiate the RemoteEvent programmatically for UI communication
local vaultEvent = Instance.new("RemoteEvent")
vaultEvent.Name = "VaultEvent"
vaultEvent.Parent = ReplicatedStorage


-- // CORE LOGIC \\ --

--[[
	Calculates exactly who is standing inside the capture zone.
	@return (table) - An array of all valid, living player objects inside the zone.
]]
local function GetPlayersInZone()
	local playersInZone = {}
	local zonePosition = vaultZone.Position
	
	-- Calculates the radius based on the physical size of the zone part.
	-- Assumes the vaultZone is a Cylinder or Sphere.
	local captureRadius = vaultZone.Size.X / 2 

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character and character:FindFirstChild("HumanoidRootPart") then
			local root = character.HumanoidRootPart
			
			-- ==========================================
			-- SPATIAL QUERY (MAGNITUDE)
			-- ==========================================
			-- We use Vector3.Magnitude here instead of a .Touched event because 
			-- .Touched is notoriously unreliable if a player stands perfectly still. 
			-- Magnitude mathematically guarantees we know exactly how far away they are.
			local distance = (root.Position - zonePosition).Magnitude
            
			-- Validate the player is physically close enough AND currently alive
			local humanoid = character:FindFirstChild("Humanoid")
			if distance <= captureRadius and humanoid and humanoid.Health > 0 then
				table.insert(playersInZone, player)
			end
		end
	end
    
	return playersInZone
end

--[[
	The master loop that dictates the lifecycle of the Vault event.
	Runs perpetually on a background thread.
]]
local function StartVaultLoop()
	-- Wrap in task.spawn so the infinite while-loop doesn't freeze the server
	task.spawn(function()
		while true do
			-- ==========================================
			-- PHASE 1: IDLE / COUNTDOWN
			-- ==========================================
			vaultEvent:FireAllClients("Status", "Vault spawns in " .. (SPAWN_INTERVAL / 60) .. " minutes!")
			task.wait(SPAWN_INTERVAL)
            
			-- ==========================================
			-- PHASE 2: EVENT ACTIVATION
			-- ==========================================
			vaultActive = true
			captureProgress = 0
			currentController = nil
			vaultVisual.Transparency = 0 -- Reveal the physical vault model
			
			vaultEvent:FireAllClients("Status", "THE VAULT IS ACTIVE! Get to the center!")
			print("[VaultManager] The Vault has spawned!")
            
			-- ==========================================
			-- PHASE 3: CAPTURE STATE MACHINE
			-- ==========================================
			-- Ticks exactly once per second while the event is live
			while vaultActive do
				task.wait(1)
                
				local occupants = GetPlayersInZone()
                
				if #occupants == 1 then
					-- STATE: SECURE CAPTURE
					-- Exactly one player is inside. Advance the progress bar.
					local player = occupants[1]
                    
					if currentController ~= player then
						currentController = player
						captureProgress = 0 -- Instantly reset progress if the hill is stolen
					end
                    
					captureProgress += 1
					vaultEvent:FireAllClients("Progress", player.Name, captureProgress, CAPTURE_TIME)
                    
					-- Check for Win Condition
					-- Check for Win Condition
					if captureProgress >= CAPTURE_TIME then
						vaultActive = false
						
						-- Developer Note: Passing a negative number to "Spend" is a clever 
						-- shortcut to add premium currency without writing a separate function!
						PlayerDataManager.SpendVoidCrystals(player, -VAULT_REWARD) 
						
						QuestManager.AddProgress(player, "CaptureVault", 1)
						
						vaultEvent:FireAllClients("Winner", player.Name, VAULT_REWARD)
						print("[VaultManager] " .. player.Name .. " captured the Vault!")
					end
                    
				elseif #occupants > 1 then
					-- STATE: CONTESTED
					-- Multiple players from different factions are inside. Halt progress.
					vaultEvent:FireAllClients("Contested")
                    
				else
					-- STATE: DECAYING
					-- The zone is empty. Slowly revert progress so players can't 
					-- touch the point and run away to hide.
					if captureProgress > 0 then
						captureProgress -= 1
						vaultEvent:FireAllClients("Decaying", currentController.Name, captureProgress, CAPTURE_TIME)
					end
				end
			end
            
			-- ==========================================
			-- PHASE 4: CLEANUP & RESET
			-- ==========================================
			-- Hide the visual model and pause briefly before restarting the 5-minute timer
			vaultVisual.Transparency = 1 
			task.wait(10) 
		end
	end)
end


-- // INITIALIZATION \\ --

--[[
	Boots the Vault system and starts the global timer.
]]
function VaultManager.Init()
	-- Ensure the vault isn't visible when the server first starts up
	vaultVisual.Transparency = 1 
    
	StartVaultLoop()
	print("[VaultManager] PvP Vault System Initialized.")
end

return VaultManager
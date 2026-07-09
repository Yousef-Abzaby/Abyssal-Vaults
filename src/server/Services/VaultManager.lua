local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerDataManager = require(script.Parent.PlayerDataManager)

local VaultManager = {}

-- ==========================================
-- CONFIGURATION
-- ==========================================
local SPAWN_INTERVAL = 300 -- Spawns every 5 minutes (300 seconds)
local CAPTURE_TIME = 30    -- Takes 30 seconds of uncontested control to capture
local VAULT_REWARD = 10    -- Awards 10 Void Crystals to the winner

-- State variables
local vaultActive = false
local currentController = nil
local captureProgress = 0

-- Workspace references
local vaultZone = Workspace:WaitForChild("VaultZone")
local vaultVisual = Workspace:WaitForChild("VaultVisual")

-- Event for UI updates
local vaultEvent = Instance.new("RemoteEvent")
vaultEvent.Name = "VaultEvent"
vaultEvent.Parent = ReplicatedStorage

-- ==========================================
-- CORE LOGIC
-- ==========================================

-- Helper function: Find all players currently standing inside the VaultZone
local function GetPlayersInZone()
    local playersInZone = {}
    local zonePosition = vaultZone.Position
    -- Use the size of the zone to determine the radius (assuming it's a cylinder/square)
    local captureRadius = vaultZone.Size.X / 2 

    for _, player in ipairs(Players:GetPlayers()) do
        local character = player.Character
        if character and character:FindFirstChild("HumanoidRootPart") then
            local root = character.HumanoidRootPart
            -- Check the distance from the player to the center of the zone
            local distance = (root.Position - zonePosition).Magnitude
            
            -- Make sure they are alive and inside the radius
            local humanoid = character:FindFirstChild("Humanoid")
            if distance <= captureRadius and humanoid and humanoid.Health > 0 then
                table.insert(playersInZone, player)
            end
        end
    end
    
    return playersInZone
end

local function StartVaultLoop()
    task.spawn(function()
        while true do
            -- 1. Wait for the spawn interval
            vaultEvent:FireAllClients("Status", "Vault spawns in " .. (SPAWN_INTERVAL / 60) .. " minutes!")
            task.wait(SPAWN_INTERVAL)
            
            -- 2. Activate the Vault
            vaultActive = true
            captureProgress = 0
            currentController = nil
            vaultVisual.Transparency = 0 -- Make the vault visible
            vaultEvent:FireAllClients("Status", "THE VAULT IS ACTIVE! Get to the center!")
            print("[VaultManager] The Vault has spawned!")
            
            -- 3. Capture Loop (Runs every 1 second while the vault is active)
            while vaultActive do
                task.wait(1)
                
                local occupants = GetPlayersInZone()
                
                if #occupants == 1 then
                    -- Exactly one player is inside: Capture progress goes up
                    local player = occupants[1]
                    
                    if currentController ~= player then
                        currentController = player
                        captureProgress = 0 -- Reset if someone new takes over
                    end
                    
                    captureProgress += 1
                    vaultEvent:FireAllClients("Progress", player.Name, captureProgress, CAPTURE_TIME)
                    
                    -- Check for Win Condition
                    if captureProgress >= CAPTURE_TIME then
                        vaultActive = false
                        PlayerDataManager.SpendVoidCrystals(player, -VAULT_REWARD) -- Negative spend adds crystals
                        vaultEvent:FireAllClients("Winner", player.Name, VAULT_REWARD)
                        print("[VaultManager] " .. player.Name .. " captured the Vault!")
                    end
                    
                elseif #occupants > 1 then
                    -- Multiple players: Contested!
                    vaultEvent:FireAllClients("Contested")
                    
                else
                    -- Empty zone: Progress decays slowly so players can't just run away
                    if captureProgress > 0 then
                        captureProgress -= 1
                        vaultEvent:FireAllClients("Decaying", currentController.Name, captureProgress, CAPTURE_TIME)
                    end
                end
            end
            
            -- 4. Vault Captured/Ended - Hide it and reset for the next loop
            vaultVisual.Transparency = 1 
            task.wait(10) -- Brief pause before the main timer starts again
        end
    end)
end

function VaultManager.Init()
    -- Hide the vault visual on startup
    vaultVisual.Transparency = 1 
    
    StartVaultLoop()
    print("[VaultManager] PvP Vault System Initialized.")
end

return VaultManager
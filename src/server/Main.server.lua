local ServerScriptService = game:GetService("ServerScriptService")

print("Starting Server Boot Sequence...")

-- Grab the Services folder sitting right next to this script
local Services = script.Parent:WaitForChild("Services")

-- 1. REQUIRE all modules first (do NOT call .Init() yet)
local PlayerDataManager = require(Services:WaitForChild("PlayerDataManager"))
local PlotManager = require(Services:WaitForChild("PlotManager"))
local EconomyManager = require(Services:WaitForChild("EconomyManager"))
local RebirthManager = require(Services:WaitForChild("RebirthManager"))
local PetManager = require(Services:WaitForChild("PetManager"))
local VaultManager = require(Services:WaitForChild("VaultManager"))
local CraftingManager = require(Services:WaitForChild("CraftingManager"))

-- 2. NOW Initialize everything in order
PlotManager.Init()
EconomyManager.Init()
RebirthManager.Init()
PetManager.Init()
PlayerDataManager.Init()
VaultManager.Init()
CraftingManager.Init()

-- 3. Wire the dynamic load event
PlayerDataManager.OnDataLoaded.Event:Connect(function(player, plot)
	EconomyManager.LoadPlayerBase(player, plot)
end)

print("Server Boot Complete!")
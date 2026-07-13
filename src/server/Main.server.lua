-- [[
-- 	================================================================================
-- 	FILE: Main.server.lua
-- 	DESCRIPTION: Automated server bootloader for modular, nested directory layers.
-- 	             Indexes managers dynamically and runs initialization strictly.
-- 	================================================================================
-- ]]

print("[Server Boot] Initiating startup sequence...")

local serverDirectory = script.Parent

-- Direct dictionary lookups to find scripts nested anywhere inside server sub-folders
local managers = {}

local function scanDirectory(folder)
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("ModuleScript") then
			managers[child.Name] = child
		elseif child:IsA("Folder") then
			scanDirectory(child) -- Recurse into nested sub-folders (Core, Combat, AI, etc.)
		end
	end
end
scanDirectory(serverDirectory)

-- Helper function to safely load a module dynamically by its file name
local function fetchManager(name)
	local moduleScript = managers[name]
	if not moduleScript then
		error("[Server Boot] CRITICAL ERROR: Could not locate manager module: " .. tostring(name))
	end
	return require(moduleScript)
end

-- ==========================================
-- PHASE 1: DYNAMIC REQUIREMENT
-- ==========================================
local PlotManager          = fetchManager("PlotManager")
local EconomyManager       = fetchManager("EconomyManager")
local RebirthManager       = fetchManager("RebirthManager")
local PetManager           = fetchManager("PetManager")
local PlayerDataManager    = fetchManager("PlayerDataManager")
local VaultManager         = fetchManager("VaultManager")
local CraftingManager      = fetchManager("CraftingManager")
local TeleportManager      = fetchManager("TeleportManager")
local ForgeManager         = fetchManager("ForgeManager")
local RaceManager          = fetchManager("RaceManager")
local DailyRewardManager   = fetchManager("DailyRewardManager")
local QuestManager         = fetchManager("QuestManager")
local WorldManager         = fetchManager("WorldManager")
local ClassManager         = fetchManager("ClassManager")
local ArenaManager         = fetchManager("ArenaManager")
local TradeManager		   = fetchManager("TradeManager")

-- ==========================================
-- PHASE 2: SYSTEM INITIALIZATION
-- ==========================================
PlotManager.Init()
EconomyManager.Init()
RebirthManager.Init()
PetManager.Init()
PlayerDataManager.Init()
VaultManager.Init()
CraftingManager.Init()
TeleportManager.Init()
ForgeManager.Init()
RaceManager.Init()
DailyRewardManager.Init()
QuestManager.Init()
WorldManager.Init()
ClassManager.Init()
ArenaManager.Init()
TradeManager.Init()

-- ==========================================
-- PHASE 3: GLOBAL EVENT ROUTING
-- ==========================================
PlayerDataManager.OnDataLoaded.Event:Connect(function(player, plot)
	EconomyManager.LoadPlayerBase(player, plot)
end)

print("[Server Boot] All core systems online and operational!")
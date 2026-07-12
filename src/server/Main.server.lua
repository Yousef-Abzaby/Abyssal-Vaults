--[[
	================================================================================
	FILE: Main.server.lua
	DESCRIPTION: The primary server bootloader. Orchestrates the startup sequence 
	             by pre-loading all core manager modules to resolve dependencies, 
	             and then initializing them in a strict, safe execution order.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ServerScriptService = game:GetService("ServerScriptService")

print("[Server Boot] Initiating startup sequence...")

-- Establish a clean reference to the centralized Services directory
local Services = script.Parent:WaitForChild("Services")

-- ==========================================
-- PHASE 1: MODULE REQUIREMENT
-- ==========================================
-- We require all modules into memory BEFORE calling any .Init() functions. 
-- This guarantees that if Module A needs to reference Module B during startup, 
-- Module B is already compiled and available, preventing circular dependency crashes.
local PlayerDataManager        = require(Services:WaitForChild("PlayerDataManager"))
local PlotManager              = require(Services:WaitForChild("PlotManager"))
local EconomyManager   	  	   = require(Services:WaitForChild("EconomyManager"))
local RebirthManager   		   = require(Services:WaitForChild("RebirthManager"))
local PetManager       		   = require(Services:WaitForChild("PetManager"))
local VaultManager     		   = require(Services:WaitForChild("VaultManager"))
local CraftingManager  		   = require(Services:WaitForChild("CraftingManager"))
local TeleportManager		   = require(Services:WaitForChild("TeleportManager"))
local ForgeManager     		   = require(Services:WaitForChild("ForgeManager"))
local RaceManager       	   = require(Services:WaitForChild("RaceManager"))
local DailyRewardManager       = require(Services:WaitForChild("DailyRewardManager"))
local QuestManager             = require(Services:WaitForChild("QuestManager"))
local WorldManager             = require(Services:WaitForChild("WorldManager"))
local ClassManager 			   = require(Services:WaitForChild("ClassManager"))
local ArenaManager 			   = require(Services:WaitForChild("ArenaManager"))

-- ==========================================
-- PHASE 2: SYSTEM INITIALIZATION
-- ==========================================
-- The execution order here is deliberate. Foundational world systems (Plots, Economy) 
-- must boot before the data systems that will attempt to populate them.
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

-- ==========================================
-- PHASE 3: GLOBAL EVENT ROUTING
-- ==========================================
-- Listens for the broadcast from PlayerDataManager confirming a player's save file 
-- has securely loaded and a physical plot has been successfully assigned to them.
PlayerDataManager.OnDataLoaded.Event:Connect(function(player, plot)
	-- Triggers the procedural generation of their saved tycoon base on the assigned plot
	EconomyManager.LoadPlayerBase(player, plot)
end)

print("[Server Boot] All core systems online and operational!")
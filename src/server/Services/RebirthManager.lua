--[[
	================================================================================
	FILE: RebirthManager.lua
	DESCRIPTION: Server-side authoritative controller for the Rebirth system.
	             Handles the ProximityPrompt interactions, validates scaling 
	             costs, and physically wipes/reassigns the player's 3D base 
	             upon a successful prestige.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Workspace = game:GetService("Workspace")
local ServerScriptService = game:GetService("ServerScriptService")

-- Relative paths to access the other core Tycoon managers
local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))
local PlotManager = require(script.Parent:WaitForChild("PlotManager"))
local EconomyManager = require(script.Parent:WaitForChild("EconomyManager"))

local RebirthManager = {}

-- // CONSTANTS & BALANCING \\ --
-- Determines the base requirement for prestiging. 
-- Cost scales dynamically: BaseCost * (CurrentRebirths + 1).
local BASE_REBIRTH_COST = 0 -- (Developer Note: Update this value to balance your targeted $500k intent)


-- // INITIALIZATION & CORE LOGIC \\ --

--[[
	Binds the Rebirth logic to the physical NPC in the workspace.
]]
function RebirthManager.Init()
	-- 1. Locate World Interactables
	local npc = Workspace:WaitForChild("RebirthNPC")
	local prompt = npc:WaitForChild("ProximityPrompt")

	-- 2. Format UI Elements
	prompt.ActionText = "Rebirth"
	prompt.ObjectText = "Reset Base for Multiplier"

	-- 3. Bind Event Listener
	prompt.Triggered:Connect(function(player)
		local profile = PlayerDataManager.GetProfile(player)
		if not profile then return end
        
		-- ==========================================
		-- COST CALCULATION
		-- ==========================================
		-- Scaling Math: 
		-- If they have 0 rebirths: 5 * 1 = 5 cost.
		-- If they have 1 rebirth: 5 * 2 = 10 cost.
		local cost = BASE_REBIRTH_COST * (profile.Data.Rebirths + 1)
        
		-- ==========================================
		-- TRANSACTION & BASE RESET
		-- ==========================================
		-- The PlayerDataManager handles the data wipe and calculates the Void Crystal yield.
		local success, earnedCrystals = PlayerDataManager.AttemptRebirth(player, cost)
        
		if success then
			print("[RebirthManager] " .. player.Name .. " rebirthed and earned " .. earnedCrystals .. " Void Crystals!")
            
			-- PHASE 1: Memory & World Cleanup
			-- Returning the plot physically destroys all extractors and resets the purchase pads.
			PlotManager.ReturnPlot(player)
            
			-- PHASE 2: Re-Assignment
			-- Grab a fresh, vacant plot from the grid.
			local newPlot = PlotManager.AssignPlot(player)
			
			-- PHASE 3: World Loading
			-- Because their save data was just wiped, this simply loads an empty 
			-- plot, preparing them for a brand new playthrough with their new multiplier!
			if newPlot then
				EconomyManager.LoadPlayerBase(player, newPlot)
			end
		else
			-- Console feedback for insufficient funds (you can link this to a client UI alert later!)
			warn("[RebirthManager] " .. player.Name .. " needs $" .. cost .. " to rebirth!")
		end
	end)
end

return RebirthManager
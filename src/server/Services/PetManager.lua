--[[
	================================================================================
	FILE: PetManager.lua
	DESCRIPTION: Server-side authoritative controller for the Pet & Gacha system.
	             Dynamically generates the pet database, handles weighted RNG 
	             for gacha rolls, calculates economy multipliers, and routes 
	             client UI requests securely.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- Relative path to the data manager for inventory writing and currency deductions
local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))

local PetManager = {}

-- // CONSTANTS & CONFIGURATION \\ --
local ROLL_COST = 0 -- Set to 0 for testing; normally 1 Void Crystal per roll

-- Maps the visual material names to their respective backend Pad IDs
local PAD_NAMES = {"Coal", "Iron", "Gold", "Emerald", "Ruby", "Sapphire", "Diamond"}
local PAD_IDS = {"Pad_1", "Pad_2", "Pad_3", "Pad_4", "Pad_5", "Pad_6", "Pad_7"}

-- Defines the exact drop rates and economic power of each rarity tier
local RARITIES = {
	{ Name = "Common", Multiplier = 1.2, Weight = 65 }, -- 65% drop chance
	{ Name = "Rare",   Multiplier = 1.7, Weight = 25 }, -- 25% drop chance
	{ Name = "Epic",   Multiplier = 2.5, Weight = 10 }  -- 10% drop chance
}

-- // DATABASE INITIALIZATION \\ --
PetManager.Pets = {}
local totalWeight = 0
local lootTable = {}

--[[
	Procedurally generates the 21 unique pets (7 materials * 3 rarities).
	Instead of hardcoding every single pet, we use nested loops to build the 
	database mathematically at server startup.
]]
for i, padId in ipairs(PAD_IDS) do
	for _, rarity in ipairs(RARITIES) do
		-- Construct a unique identifier (e.g., "Coal_Epic")
		local petId = PAD_NAMES[i] .. "_" .. rarity.Name
        
		-- Store the authoritative stats in the master dictionary
		PetManager.Pets[petId] = {
			Id = petId,
			DisplayName = rarity.Name .. " " .. PAD_NAMES[i] .. " Pet",
			TargetPad = padId,
			Multiplier = rarity.Multiplier,
			Rarity = rarity.Name
		}
        
		-- ==========================================
		-- ACCUMULATED WEIGHT ALGORITHM
		-- ==========================================
		-- We add the current rarity's weight to the running total, creating a 
		-- threshold. Example: Common (1-65), Rare (66-90), Epic (91-100).
		totalWeight += rarity.Weight
		table.insert(lootTable, { PetId = petId, AccumWeight = totalWeight })
	end
end


-- // CORE LOGIC \\ --

--[[
	Processes a Gacha roll transaction and mathematically determines the prize.
	@param player (Player) - The player attempting the roll.
	@return (boolean, table/string) - Success state and either the Pet Data or an error.
]]
function PetManager.RollPet(player)
	-- 1. Validate transaction
	if PlayerDataManager.SpendVoidCrystals(player, ROLL_COST) then
		
		-- 2. Execute RNG (Random Number Generation)
		local roll = math.random(1, totalWeight)
		local wonPetId = nil
        
		-- 3. Resolve Prize
		-- Iterate through the thresholds until we find the one that catches our roll
		for _, entry in ipairs(lootTable) do
			if roll <= entry.AccumWeight then
				wonPetId = entry.PetId
				break
			end
		end
        
		-- 4. Finalize & Award
		if wonPetId then
			PlayerDataManager.UnlockPet(player, wonPetId)
			return true, PetManager.Pets[wonPetId]
		end
	end
	
	-- Fallback if the transaction fails
	return false, "Not enough Void Crystals!"
end

--[[
	Calculates the total multiplier a player should receive on a specific extractor pad.
	@param player (Player) - The player receiving the cash.
	@param padName (string) - The ID of the pad generating the cash (e.g., "Pad_1").
	@return (number) - The final calculated multiplier.
]]
function PetManager.GetPetMultiplier(player, padName)
	local profile = PlayerDataManager.GetProfile(player)
	local finalMultiplier = 1
    
	if profile then
		-- Iterate through their active equipment
		for _, petId in ipairs(profile.Data.EquippedPets) do
			local petData = PetManager.Pets[petId]
            
			-- Security/Logic Check: Only apply the boost if the equipped pet is 
			-- explicitly designed to boost THIS specific pad type.
			if petData and petData.TargetPad == padName then
				
				-- Compound the multipliers (e.g., two 1.2x pets = 1.44x total boost)
				finalMultiplier = finalMultiplier * petData.Multiplier
			end
		end
	end
    
	return finalMultiplier
end


-- // INITIALIZATION & ROUTING \\ --

--[[
	Boots the manager and establishes the secure communication bridge for the UI.
]]
function PetManager.Init()
	local petAction = Instance.new("RemoteFunction")
	petAction.Name = "PetAction"
	petAction.Parent = ReplicatedStorage
    
	-- Route incoming client requests to their appropriate functions
	petAction.OnServerInvoke = function(player, action, petId)
		if action == "Roll" then
			local success, result = PetManager.RollPet(player)
			return success, result
			
		elseif action == "Equip" then
			return PlayerDataManager.EquipPet(player, petId)
			
		elseif action == "Unequip" then
			PlayerDataManager.UnequipPet(player, petId)
			return true, "Unequipped"
        
		elseif action == "GetData" then
			-- The client cannot directly read server memory, so we must package 
			-- their profile data and send it over the network to render the UI.
			local profile = PlayerDataManager.GetProfile(player)
			if profile then
				return true, {
					Crystals = profile.Data.VoidCrystals,
					Unlocked = profile.Data.UnlockedPets,
					Equipped = profile.Data.EquippedPets
				}
			end
			return false, nil
		end
	end
    
	print("[PetManager] 21 Pets and Gacha System Initialized.")
end

return PetManager
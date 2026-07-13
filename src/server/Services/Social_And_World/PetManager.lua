--[[
	================================================================================
	FILE: PetManager.lua
	DESCRIPTION: Server-side authoritative controller for the Pet & Gacha system.
	             Upgraded to Universal Pets! Pets are now bound to Extractor Tiers
	             rather than specific materials, allowing them to scale seamlessly 
	             across all dimensions without bloating the database.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))


local PetManager = {}

-- // CONSTANTS & CONFIGURATION \\ --
local ROLL_COST = 0 -- Set to 0 for testing; normally 1 Void Crystal per roll

-- REMOVED: Specific material names (Coal, Iron). 
-- ADDED: Universal Tier identifiers to support multi-world scaling.
local TIER_NAMES = {"Tier 1", "Tier 2", "Tier 3", "Tier 4", "Tier 5", "Tier 6", "Tier 7"}
local PAD_IDS = {"Pad_1", "Pad_2", "Pad_3", "Pad_4", "Pad_5", "Pad_6", "Pad_7"}

local RARITIES = {
	{ Name = "Common", Multiplier = 1.2, Weight = 65 }, 
	{ Name = "Rare",   Multiplier = 1.7, Weight = 25 }, 
	{ Name = "Epic",   Multiplier = 2.5, Weight = 10 }  
}

-- // DATABASE INITIALIZATION \\ --
PetManager.Pets = {}
local totalWeight = 0
local lootTable = {}

-- Generates the 21 universal pets mathematically
for i, padId in ipairs(PAD_IDS) do
	for _, rarity in ipairs(RARITIES) do
		-- Construct a universal identifier (e.g., "Pad_1_Epic")
		local petId = padId .. "_" .. rarity.Name
        
		PetManager.Pets[petId] = {
			Id = petId,
			DisplayName = rarity.Name .. " " .. TIER_NAMES[i] .. " Pet",
			TargetPad = padId,
			Multiplier = rarity.Multiplier,
			Rarity = rarity.Name
		}
        
		totalWeight += rarity.Weight
		table.insert(lootTable, { PetId = petId, AccumWeight = totalWeight })
	end
end


-- // CORE LOGIC \\ --

function PetManager.RollPet(player)
	if PlayerDataManager.SpendVoidCrystals(player, ROLL_COST) then
		
		local roll = math.random(1, totalWeight)
		local wonPetId = nil
        
		for _, entry in ipairs(lootTable) do
			if roll <= entry.AccumWeight then
				wonPetId = entry.PetId
				break
			end
		end
        
		if wonPetId then
			PlayerDataManager.UnlockPet(player, wonPetId)
			return true, PetManager.Pets[wonPetId]
		end
	end
	
	return false, "Not enough Void Crystals!"
end

function PetManager.GetPetMultiplier(player, padName)
	local profile = PlayerDataManager.GetProfile(player)
	local finalMultiplier = 1
    
	if profile then
		for _, petId in ipairs(profile.Data.EquippedPets) do
			local petData = PetManager.Pets[petId]
            
			-- Because the EconomyManager passes the raw "Pad_1" ID even in World 3, 
			-- this check automatically works across all dimensions!
			if petData and petData.TargetPad == padName then
				finalMultiplier = finalMultiplier * petData.Multiplier
			end
		end
	end
    
	return finalMultiplier
end


-- // INITIALIZATION & ROUTING \\ --

function PetManager.Init()
	local petAction = Instance.new("RemoteFunction")
	petAction.Name = "PetAction"
	petAction.Parent = ReplicatedStorage
    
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
    
	print("[PetManager] 21 Universal Pets and Gacha System Initialized.")
end

return PetManager
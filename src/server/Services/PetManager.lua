local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerDataManager = require(script.Parent.PlayerDataManager)

local PetManager = {}

-- 1. Configuration
local ROLL_COST = 0 -- 1 Void Crystal per roll
local PAD_NAMES = {"Coal", "Iron", "Gold", "Emerald", "Ruby", "Sapphire", "Diamond"}
local PAD_IDS = {"Pad_1", "Pad_2", "Pad_3", "Pad_4", "Pad_5", "Pad_6", "Pad_7"}

local RARITIES = {
    { Name = "Common", Multiplier = 1.2, Weight = 65 }, -- 65% chance
    { Name = "Rare", Multiplier = 1.7, Weight = 25 },   -- 25% chance
    { Name = "Epic", Multiplier = 2.5, Weight = 10 }    -- 10% chance
}

PetManager.Pets = {}
local totalWeight = 0
local lootTable = {}

-- 2. Dynamically Generate all 21 Pets
for i, padId in ipairs(PAD_IDS) do
    for _, rarity in ipairs(RARITIES) do
        local petId = PAD_NAMES[i] .. "_" .. rarity.Name
        
        -- Store the pet stats
        PetManager.Pets[petId] = {
            Id = petId,
            DisplayName = rarity.Name .. " " .. PAD_NAMES[i] .. " Pet",
            TargetPad = padId,
            Multiplier = rarity.Multiplier,
            Rarity = rarity.Name
        }
        
        -- Build the weighted gacha pool
        totalWeight += rarity.Weight
        table.insert(lootTable, { PetId = petId, AccumWeight = totalWeight })
    end
end

-- 3. Gacha System
function PetManager.RollPet(player)
    if PlayerDataManager.SpendVoidCrystals(player, ROLL_COST) then
        local roll = math.random(1, totalWeight)
        local wonPetId = nil
        
        -- Check which pet they landed on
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

-- 4. Calculate the specific multiplier for the Economy script
function PetManager.GetPetMultiplier(player, padName)
    local profile = PlayerDataManager.GetProfile(player)
    local finalMultiplier = 1
    
    if profile then
        for _, petId in ipairs(profile.Data.EquippedPets) do
            local petData = PetManager.Pets[petId]
            
            -- Only apply the boost if the pet's target matches the extractor's pad!
            if petData and petData.TargetPad == padName then
                -- Multiplies them together if they equip two pets for the same pad
                finalMultiplier = finalMultiplier * petData.Multiplier
            end
        end
    end
    
    return finalMultiplier
end

-- 5. Client Communications (So your future UI can talk to the server)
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
        
        -- NEW: Allow the UI to read the player's database!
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
    
    print("[PetManager] 21 Pets and Gacha System Initialized.")
end

return PetManager
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local PlayerDataManager = require(script.Parent.PlayerDataManager)

local CraftingManager = {}

-- 1. Configuration
local ARMOR_COSTS = {
    Helmet = 5,
    Chestplate = 8,
    Leggings = 7,
    Boots = 4
}

-- How much extra Max Health each tier provides per piece
local ARMOR_STATS = {
    Coal = 10,
    Iron = 25,
    Gold = 50,
    Emerald = 100,
    Ruby = 250,
    Sapphire = 500,
    Diamond = 1000
}

local ARMOR_STAMINA_STATS = {
    Coal = 0,
    Iron = -5,      -- Heavy armor drains stamina
    Gold = 10,      -- Light armor gives a boost
    Emerald = 15,
    Ruby = -10,     -- Very heavy armor
    Sapphire = 25,
    Diamond = 40
}

-- 2. Crafting Logic
function CraftingManager.AttemptCraftArmor(player, materialName, pieceName)
    local profile = PlayerDataManager.GetProfile(player)
    if not profile then return false, "Data loading..." end
    
    local cost = ARMOR_COSTS[pieceName]
    if not cost then return false, "Invalid armor piece!" end
    
    local armorId = materialName .. "_" .. pieceName
    if profile.Data.UnlockedArmor[armorId] then return false, "Already owned!" end
    
    -- Check if they have enough of that specific material
    if profile.Data.Materials[materialName] >= cost then
        -- Deduct the material and unlock the armor
        profile.Data.Materials[materialName] -= cost
        PlayerDataManager.UnlockArmor(player, materialName, pieceName)
        return true, "Crafted " .. materialName .. " " .. pieceName .. "!"
    else
        return false, "Need " .. cost .. " " .. materialName .. "!"
    end
end

-- 3. Apply Stats
-- 3. Apply Stats
function CraftingManager.ApplyGearStats(player)
    local profile = PlayerDataManager.GetProfile(player)
    local character = player.Character
    if not profile or not character then return end
    
    local humanoid = character:FindFirstChild("Humanoid")
    if humanoid then
        local totalBonusHealth = 0
        local totalBonusStamina = 0
        
        -- Loop through the 4 slots and add up BOTH stats
        for piece, equippedMaterial in pairs(profile.Data.EquippedArmor) do
            if equippedMaterial then
                -- Add Health
                if ARMOR_STATS[equippedMaterial] then
                    totalBonusHealth += ARMOR_STATS[equippedMaterial]
                end
                
                -- Add Stamina (This was the missing piece!)
                if ARMOR_STAMINA_STATS[equippedMaterial] then
                    totalBonusStamina += ARMOR_STAMINA_STATS[equippedMaterial]
                end
            end
        end
        
        humanoid.MaxHealth = 100 + totalBonusHealth
        humanoid.Health = humanoid.MaxHealth
        
        local finalMaxStamina = math.max(20, 100 + totalBonusStamina)
        character:SetAttribute("MaxStamina", finalMaxStamina)
        character:SetAttribute("CurrentStamina", finalMaxStamina)
    end
    
    -- (Keep your existing Sword logic here)
    local swordLevel = profile.Data.SwordLevel
    local sword = player.Backpack:FindFirstChild("VoidSword") or character:FindFirstChild("VoidSword")
    if sword then
        sword:SetAttribute("DamageLevel", swordLevel)
    end
end

-- 4. Initialization
function CraftingManager.Init()
    local craftAction = Instance.new("RemoteFunction")
    craftAction.Name = "CraftAction"
    craftAction.Parent = ReplicatedStorage
    
    craftAction.OnServerInvoke = function(player, action, arg1, arg2)
        if action == "CraftArmor" then
            return CraftingManager.AttemptCraftArmor(player, arg1, arg2) -- arg1 = material, arg2 = piece
        elseif action == "EquipArmor" then
            local success, msg = PlayerDataManager.EquipArmor(player, arg1, arg2)
            if success then CraftingManager.ApplyGearStats(player) end
            return success, msg
        elseif action == "UnequipArmor" then
            -- arg2 is the pieceName (e.g., "Helmet")
            local success, msg = PlayerDataManager.UnequipArmor(player, arg2)
            if success then 
                -- Recalculate health without the armor bonus
                CraftingManager.ApplyGearStats(player) 
            end
            return success, msg
        end
    end
    
    Players.PlayerAdded:Connect(function(player)
        player.CharacterAdded:Connect(function(character)
            task.wait(0.5) 
            CraftingManager.ApplyGearStats(player)
        end)
    end)
    
    print("[CraftingManager] Advanced Armor Forge Initialized.")
end

return CraftingManager
--[[
	================================================================================
	FILE: CraftingManager.lua
	DESCRIPTION: Server-side authoritative controller for the Blacksmith Forge.
	             Validates material costs, processes crafting transactions, and 
	             recalculates player stats (Health/Stamina) dynamically whenever 
	             gear is equipped or unequipped.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- Relative path to the data manager for reading/writing inventory states
local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))

local CraftingManager = {}

-- // CONFIGURATION & ECONOMY BALANCING \\ --

-- Universal cost mapping for specific armor pieces regardless of material
local ARMOR_COSTS = {
	Helmet = 5,
	Chestplate = 8,
	Leggings = 7,
	Boots = 4
}

-- Maximum Health scaling bonuses per armor tier
local ARMOR_STATS = {
	Coal = 10,
	Iron = 25,
	Gold = 50,
	Emerald = 100,
	Ruby = 250,
	Sapphire = 500,
	Diamond = 1000
}

-- Stamina scaling modifiers. Note the negative values: Heavy armor (Iron/Ruby) 
-- provides massive health but drains stamina capacity, forcing players to balance their build.
local ARMOR_STAMINA_STATS = {
	Coal = 0,
	Iron = -5,      
	Gold = 10,      -- Light armor gives a boost
	Emerald = 15,
	Ruby = -10,     -- Very heavy armor
	Sapphire = 25,
	Diamond = 40
}


-- // CORE LOGIC \\ --

--[[
	Verifies funds and attempts to craft a specific piece of gear.
	@param player (Player) - The player attempting the craft.
	@param materialName (string) - The ore tier (e.g., "Iron").
	@param pieceName (string) - The armor slot (e.g., "Helmet").
	@return (boolean, string) - Success state and UI feedback message.
]]
function CraftingManager.AttemptCraftArmor(player, materialName, pieceName)
	-- 1. Profile & Cost Validation
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then return false, "Data loading..." end
    
	local cost = ARMOR_COSTS[pieceName]
	if not cost then return false, "Invalid armor piece!" end
    
	-- 2. Duplicate Protection
	local armorId = materialName .. "_" .. pieceName
	if profile.Data.UnlockedArmor[armorId] then return false, "Already owned!" end
    
	-- 3. Economy Transaction
	if profile.Data.Materials[materialName] >= cost then
		-- Deduct the exact cost and unlock the item in the database
		profile.Data.Materials[materialName] -= cost
		PlayerDataManager.UnlockArmor(player, materialName, pieceName)
		return true, "Crafted " .. materialName .. " " .. pieceName .. "!"
	else
		-- Insufficient funds
		return false, "Need " .. cost .. " " .. materialName .. "!"
	end
end

--[[
	Iterates through the player's currently equipped gear, calculates total 
	stat modifiers, and applies them directly to the character.
]]
function CraftingManager.ApplyGearStats(player)
	local profile = PlayerDataManager.GetProfile(player)
	local character = player.Character
	if not profile or not character then return end
    
	local humanoid = character:FindFirstChild("Humanoid")
	if humanoid then
		local totalBonusHealth = 0
		local totalBonusStamina = 0
        
		-- Iterate through all 4 active armor slots
		for piece, equippedMaterial in pairs(profile.Data.EquippedArmor) do
			if equippedMaterial then
				-- Tally Health Modifiers
				if ARMOR_STATS[equippedMaterial] then
					totalBonusHealth += ARMOR_STATS[equippedMaterial]
				end
                
				-- Tally Stamina Modifiers
				if ARMOR_STAMINA_STATS[equippedMaterial] then
					totalBonusStamina += ARMOR_STAMINA_STATS[equippedMaterial]
				end
			end
		end
        
		-- Apply total health. We immediately fill the health bar to match the new max capacity.
		humanoid.MaxHealth = 100 + totalBonusHealth
		humanoid.Health = humanoid.MaxHealth
        
		-- Apply total stamina. math.max(20, ...) is a crucial safety net ensuring 
		-- that equipping full heavy armor never drops maximum stamina below 20.
		local finalMaxStamina = math.max(20, 100 + totalBonusStamina)
		character:SetAttribute("MaxStamina", finalMaxStamina)
		character:SetAttribute("CurrentStamina", finalMaxStamina)
	end
    
	-- Sync the player's global sword damage level to the physical weapon model
	local swordLevel = profile.Data.SwordLevel
	local sword = player.Backpack:FindFirstChild("VoidSword") or character:FindFirstChild("VoidSword")
	if sword then
		sword:SetAttribute("DamageLevel", swordLevel)
	end
end


-- // INITIALIZATION & EVENT ROUTING \\ --

--[[
	Boots up the manager, establishes the RemoteFunction for UI communication, 
	and binds the stat application logic to the player spawn sequence.
]]
function CraftingManager.Init()
	-- Instantiate the communication bridge programmatically 
	local craftAction = Instance.new("RemoteFunction")
	craftAction.Name = "CraftAction"
	craftAction.Parent = ReplicatedStorage
    
	-- Route incoming client requests to their appropriate functions
	craftAction.OnServerInvoke = function(player, action, arg1, arg2)
		if action == "CraftArmor" then
			return CraftingManager.AttemptCraftArmor(player, arg1, arg2) 
			
		elseif action == "EquipArmor" then
			local success, msg = PlayerDataManager.EquipArmor(player, arg1, arg2)
			-- If the database update succeeds, physically apply the stats to the character
			if success then CraftingManager.ApplyGearStats(player) end
			return success, msg
			
		elseif action == "UnequipArmor" then
			local success, msg = PlayerDataManager.UnequipArmor(player, arg2)
			-- If unequipped successfully, recalculate and strip the lost stat bonuses
			if success then CraftingManager.ApplyGearStats(player) end
			return success, msg
		end
	end
    
	-- Bind stat calculations to respawning characters
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			-- Yield briefly to ensure the server has fully assembled the character 
			-- model and humanoid before attempting to overwrite their maximum health.
			task.wait(0.5) 
			CraftingManager.ApplyGearStats(player)
		end)
	end)
    
	print("[CraftingManager] Advanced Armor Forge Initialized.")
end

return CraftingManager
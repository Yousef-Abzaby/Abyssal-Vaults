local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))

local CraftingManager = {}

-- Applies the custom RNG stats of equipped gear directly to the character
function CraftingManager.ApplyGearStats(player)
	local profile = PlayerDataManager.GetProfile(player)
	local character = player.Character
	if not profile or not character then return end
    
	local humanoid = character:FindFirstChild("Humanoid")
	if humanoid then
		local totalBonusHealth = 0
		local totalBonusStamina = 0
		local totalIncomeBoost = 0 -- NEW: Track economy buffs from advanced materials
        
		-- 1. TALLY ARMOR STATS
		for piece, uniqueId in pairs(profile.Data.EquippedArmor) do
			if uniqueId then
				local itemData = profile.Data.UnlockedArmor[uniqueId]
				if itemData then
					totalBonusHealth += (itemData.HealthBoost or 0)
					totalBonusStamina += (itemData.StaminaBoost or 0)
					totalIncomeBoost += (itemData.IncomeBoost or 0)
				end
			end
		end
        
		-- 2. TALLY WEAPON STATS
		local equippedWeaponId = profile.Data.EquippedWeapon
		local weaponData = nil
		
		if equippedWeaponId then
			weaponData = profile.Data.UnlockedWeapons[equippedWeaponId]
			if weaponData then
				totalBonusHealth += (weaponData.HealthBoost or 0)
				totalBonusStamina += (weaponData.StaminaBoost or 0)
				totalIncomeBoost += (weaponData.IncomeBoost or 0)
			end
		end
        
		-- 3. APPLY HEALTH, STAMINA, AND INCOME TO PLAYER
		humanoid.MaxHealth = 100 + totalBonusHealth
		humanoid.Health = humanoid.MaxHealth
        
		local finalMaxStamina = math.max(20, 100 + totalBonusStamina)
		character:SetAttribute("MaxStamina", finalMaxStamina)
		character:SetAttribute("CurrentStamina", finalMaxStamina)
		
		-- Tag the player with their gear multiplier so EconomyManager can read it!
		player:SetAttribute("GearIncomeBoost", totalIncomeBoost)
		
		-- 4. MANAGE THE PHYSICAL WEAPON (THE TOOL)
		local oldSwordBackpack = player.Backpack:FindFirstChild("VoidSword")
		local oldSwordChar = character:FindFirstChild("VoidSword")
		if oldSwordBackpack then oldSwordBackpack:Destroy() end
		if oldSwordChar then oldSwordChar:Destroy() end
		
		if weaponData then
			local swordTemplate = game:GetService("ReplicatedStorage"):FindFirstChild("VoidSword")
			
			if swordTemplate then
				local newSword = swordTemplate:Clone()
				newSword:SetAttribute("DamageLevel", weaponData.DamageBoost)
				newSword.Parent = player.Backpack
			else
				warn("[CraftingManager] Missing 'VoidSword' Tool in ReplicatedStorage!")
			end
		end
	end
end

function CraftingManager.Init()
	local craftAction = ReplicatedStorage:FindFirstChild("CraftAction")
	if not craftAction then
		craftAction = Instance.new("RemoteFunction")
		craftAction.Name = "CraftAction"
		craftAction.Parent = ReplicatedStorage
	end
    
	craftAction.OnServerInvoke = function(player, action, arg1, arg2)
		if action == "EquipArmor" then
			local success, msg = PlayerDataManager.EquipArmor(player, arg1, arg2)
			if success then CraftingManager.ApplyGearStats(player) end
			return success, msg
			
		elseif action == "UnequipArmor" then
			local success, msg = PlayerDataManager.UnequipArmor(player, arg2)
			if success then CraftingManager.ApplyGearStats(player) end
			return success, msg
			
		-- NEW: Added routing for Weapons!
		elseif action == "EquipWeapon" then
			local success, msg = PlayerDataManager.EquipWeapon(player, arg1)
			if success then CraftingManager.ApplyGearStats(player) end
			return success, msg
			
		elseif action == "UnequipWeapon" then
			local success, msg = PlayerDataManager.UnequipWeapon(player)
			if success then CraftingManager.ApplyGearStats(player) end
			return success, msg
		end
	end
    
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			task.wait(0.5) 
			CraftingManager.ApplyGearStats(player)
		end)
	end)
end

return CraftingManager
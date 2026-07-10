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
        
		-- 1. TALLY ARMOR STATS
		for piece, uniqueId in pairs(profile.Data.EquippedArmor) do
			if uniqueId then
				local itemData = profile.Data.UnlockedArmor[uniqueId]
				if itemData then
					totalBonusHealth += (itemData.HealthBoost or 0)
					totalBonusStamina += (itemData.StaminaBoost or 0)
				end
			end
		end
        
		-- 2. TALLY WEAPON STATS
		local equippedWeaponId = profile.Data.EquippedWeapon
		local weaponData = nil
		
		if equippedWeaponId then
			weaponData = profile.Data.UnlockedWeapons[equippedWeaponId]
			if weaponData then
				-- We now add the weapon's HP and Stamina to the total!
				totalBonusHealth += (weaponData.HealthBoost or 0)
				totalBonusStamina += (weaponData.StaminaBoost or 0)
			end
		end
        
		-- 3. APPLY HEALTH AND STAMINA TO PLAYER
		humanoid.MaxHealth = 100 + totalBonusHealth
		humanoid.Health = humanoid.MaxHealth
        
		local finalMaxStamina = math.max(20, 100 + totalBonusStamina)
		character:SetAttribute("MaxStamina", finalMaxStamina)
		character:SetAttribute("CurrentStamina", finalMaxStamina)
		
		-- 4. MANAGE THE PHYSICAL WEAPON (THE TOOL)
		-- First, clear any existing swords out of their hands/inventory so they don't duplicate
		local oldSwordBackpack = player.Backpack:FindFirstChild("VoidSword")
		local oldSwordChar = character:FindFirstChild("VoidSword")
		if oldSwordBackpack then oldSwordBackpack:Destroy() end
		if oldSwordChar then oldSwordChar:Destroy() end
		
		-- If they actually have a weapon equipped in the database, give them the physical Tool!
		if weaponData then
			-- Look for the template sword in ReplicatedStorage
			local swordTemplate = game:GetService("ReplicatedStorage"):FindFirstChild("VoidSword")
			
			if swordTemplate then
				local newSword = swordTemplate:Clone()
				-- Apply the forged damage directly to the tool so your combat script can read it
				newSword:SetAttribute("DamageLevel", weaponData.DamageBoost)
				-- Give it to the player so it appears in the hotbar!
				newSword.Parent = player.Backpack
			else
				warn("Missing 'VoidSword' Tool in ReplicatedStorage! Please place your sword template there.")
			end
		end
	end
end

function CraftingManager.Init()
	-- The actual forging is handled by ForgeManager now, but we still handle Equipping here!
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
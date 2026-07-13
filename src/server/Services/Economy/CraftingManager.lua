local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))


local CraftingManager = {}

-- Maps the player's class to the specific Tool name stored in ReplicatedStorage
local CLASS_WEAPONS = {
	["Warrior"] = "VoidSword",
	["Mage"]    = "VoidStaff",
	["Paladin"] = "VoidShield",
	["Archer"]  = "VoidBow",
	["Healer"]  = "HolyBook",
	["None"]    = "VoidSword" -- Default fallback
}

-- Applies the custom RNG stats of equipped gear directly to the character
function CraftingManager.ApplyGearStats(player)
	local profile = PlayerDataManager.GetProfile(player)
	local character = player.Character
	if not profile or not character then return end
    
	local humanoid = character:FindFirstChild("Humanoid")
	if humanoid then
		local totalBonusHealth = 0
		local totalBonusStamina = 0
		local totalIncomeBoost = 0 
        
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
		local classHealthMult = character:GetAttribute("ClassHealthMultiplier") or 1.0
		local classStaminaBoost = character:GetAttribute("ClassStaminaBoost") or 0
		
		humanoid.MaxHealth = math.floor((100 + totalBonusHealth) * classHealthMult)
		humanoid.Health = humanoid.MaxHealth
        
		local finalMaxStamina = math.max(20, 100 + totalBonusStamina + classStaminaBoost)
		character:SetAttribute("MaxStamina", finalMaxStamina)
		character:SetAttribute("CurrentStamina", finalMaxStamina)
		
		player:SetAttribute("GearIncomeBoost", totalIncomeBoost)
		
		-- 4. MANAGE THE PHYSICAL WEAPON (THE TOOL)
		-- Loop through all possible class weapons and destroy them so they don't duplicate when switching classes
		for _, toolName in pairs(CLASS_WEAPONS) do
			local oldBackpackTool = player.Backpack:FindFirstChild(toolName)
			local oldCharTool = character:FindFirstChild(toolName)
			if oldBackpackTool then oldBackpackTool:Destroy() end
			if oldCharTool then oldCharTool:Destroy() end
		end
		
		if weaponData then
			-- Read the current class, and find the corresponding weapon name
			local currentClass = character:GetAttribute("PlayerClass") or "None"
			local targetToolName = CLASS_WEAPONS[currentClass]
			
			local weaponTemplate = game:GetService("ReplicatedStorage"):FindFirstChild(targetToolName)
			
			-- Fallback to VoidSword if you haven't built the specific class weapon yet
			if not weaponTemplate then
				warn("[CraftingManager] Missing '" .. targetToolName .. "' in ReplicatedStorage! Falling back to VoidSword.")
				weaponTemplate = game:GetService("ReplicatedStorage"):FindFirstChild("VoidSword")
			end
			
			if weaponTemplate then
				local newWeapon = weaponTemplate:Clone()
				-- Apply the forged damage directly to the tool so your combat script can read it
				newWeapon:SetAttribute("DamageLevel", weaponData.DamageBoost)
				newWeapon.Parent = player.Backpack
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
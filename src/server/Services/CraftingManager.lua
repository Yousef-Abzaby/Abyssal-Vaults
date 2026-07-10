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
        
		-- Iterate through equipped gear (These are now Unique IDs, not material names)
		for piece, uniqueId in pairs(profile.Data.EquippedArmor) do
			if uniqueId then
				-- Look up the actual custom item in their database
				local itemData = profile.Data.UnlockedArmor[uniqueId]
				if itemData then
					totalBonusHealth += (itemData.HealthBoost or 0)
					totalBonusStamina += (itemData.StaminaBoost or 0)
				end
			end
		end
        
		humanoid.MaxHealth = 100 + totalBonusHealth
		humanoid.Health = humanoid.MaxHealth
        
		local finalMaxStamina = math.max(20, 100 + totalBonusStamina)
		character:SetAttribute("MaxStamina", finalMaxStamina)
		character:SetAttribute("CurrentStamina", finalMaxStamina)
	end
    
	-- Apply Weapon Stats
	local equippedWeaponId = profile.Data.EquippedWeapon
	if equippedWeaponId then
		local weaponData = profile.Data.UnlockedWeapons[equippedWeaponId]
		local sword = player.Backpack:FindFirstChild("VoidSword") or character:FindFirstChild("VoidSword")
		if sword and weaponData then
			sword:SetAttribute("DamageLevel", weaponData.DamageBoost)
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
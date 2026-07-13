-- [[
-- 	================================================================================
-- 	FILE: ClassManager.lua
-- 	DESCRIPTION: Authoritative server manager for character classes and combat roles.
-- 	             Now utilizes Multiplicative Scaling for late-game gear balancing!
-- 	================================================================================
-- ]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))
local CraftingManager = require(Services:WaitForChild("Economy"):WaitForChild("CraftingManager"))

local ClassManager = {}

local classAction = ReplicatedStorage:FindFirstChild("ClassAction")
if not classAction then
	classAction = Instance.new("RemoteFunction")
	classAction.Name = "ClassAction"
	classAction.Parent = ReplicatedStorage
end

-- // CLASS CONFIGURATION CONFIG \\ --
-- Health is now a Multiplier (e.g., 1.5 = 50% Bonus Health, 0.85 = 15% Health Penalty)
ClassManager.Archetypes = {
	["Warrior"] = {
		Description = "Frontline Bruiser. Specialized in heavy physical damage and crowd control.",
		StatModifiers = { HealthMultiplier = 1.2, DamageMultiplier = 1.3, StaminaBoost = 20, GuardRate = 0, HealPower = 1.0 }
	},
	["Mage"] = {
		Description = "Ranged DPS. Master of elemental attacks, high area-of-effect capabilities.",
		StatModifiers = { HealthMultiplier = 0.9, DamageMultiplier = 1.6, StaminaBoost = 40, GuardRate = 0, HealPower = 1.0 }
	},
	["Paladin"] = {
		Description = "Team Guardian. Absorbs incoming raid damage and provides active shields.",
		StatModifiers = { HealthMultiplier = 1.5, DamageMultiplier = 0.9, StaminaBoost = -10, GuardRate = 0.25, HealPower = 1.2 }
	},
	["Archer"] = {
		Description = "Agile Marksman. Excels at dealing high physical damage from a distance with unmatched mobility.",
		StatModifiers = { HealthMultiplier = 0.85, DamageMultiplier = 1.5, StaminaBoost = 60, GuardRate = 0, HealPower = 1.0 }
	},
	["Healer"] = {
		Description = "Dedicated Support. Vital for team survival, specializing in restoring health and buffing allies.",
		StatModifiers = { HealthMultiplier = 1.1, DamageMultiplier = 0.6, StaminaBoost = 30, GuardRate = 0.1, HealPower = 2.0 } 
	}
}

-- [[ Updates the player's active attributes based on class scaling values ]]
function ClassManager.ApplyClassStats(player)
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then return end

	local currentClass = profile.Data.CurrentClass or "None"
	local classData = ClassManager.Archetypes[currentClass]
	local character = player.Character
	
	if character then
		if classData then
			local mods = classData.StatModifiers
			local masteryLvl = profile.Data.ClassMastery[currentClass] or 0
			
			-- Mastery grants a compounding 5% power bonus per level
			local masteryBuff = 1 + (masteryLvl * 0.05) 
			
			-- Only apply the buff to POSITIVE traits (We don't want to buff a weakness!)
			local finalHealthMult = (mods.HealthMultiplier > 1) and (mods.HealthMultiplier * masteryBuff) or mods.HealthMultiplier
			local finalDamageMult = (mods.DamageMultiplier > 1) and (mods.DamageMultiplier * masteryBuff) or mods.DamageMultiplier
			local finalStamina = (mods.StaminaBoost > 0) and (mods.StaminaBoost * masteryBuff) or mods.StaminaBoost
			local finalGuard = (mods.GuardRate > 0) and (mods.GuardRate * masteryBuff) or mods.GuardRate
			local finalHeal = (mods.HealPower > 1) and (mods.HealPower * masteryBuff) or mods.HealPower

			character:SetAttribute("ClassHealthMultiplier", finalHealthMult)
			character:SetAttribute("ClassStaminaBoost", finalStamina)
			character:SetAttribute("ClassDamageMultiplier", finalDamageMult)
			character:SetAttribute("PassiveGuardRate", finalGuard)
			character:SetAttribute("HealPower", finalHeal)
			character:SetAttribute("PlayerClass", currentClass)
		else
			-- Default fallbacks
			character:SetAttribute("ClassHealthMultiplier", 1.0)
			character:SetAttribute("ClassStaminaBoost", 0)
			character:SetAttribute("ClassDamageMultiplier", 1.0)
			character:SetAttribute("PassiveGuardRate", 0.0)
			character:SetAttribute("HealPower", 1.0)
			character:SetAttribute("PlayerClass", "None")
		end
	end
	
	CraftingManager.ApplyGearStats(player)
end

function ClassManager.Init()
	classAction.OnServerInvoke = function(player, actionType, requestedClass)
		local profile = PlayerDataManager.GetProfile(player)
		if not profile then return false, "Data loading..." end

		if actionType == "GetConfig" then
			return true, {
				CurrentClass = profile.Data.CurrentClass,
				Level = profile.Data.ClassLevel,
				Archetypes = ClassManager.Archetypes,
				UnlockedClasses = profile.Data.UnlockedClasses,
				ClassMastery = profile.Data.ClassMastery 
			}

		elseif actionType == "SelectClass" then
			if not ClassManager.Archetypes[requestedClass] then 
				return false, "Invalid selection!" 
			end
			
			-- NEW: Security check to ensure they passed the arena trial!
			if not profile.Data.UnlockedClasses[requestedClass] then
				return false, "You must complete the Arena Trial to unlock this class!"
			end
			
			profile.Data.CurrentClass = requestedClass
			ClassManager.ApplyClassStats(player)
			
			return true, "Successfully embraced the path of the " .. requestedClass .. "!"
		end
	end

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function(character)
			task.wait(0.6) 
			ClassManager.ApplyClassStats(player)
		end)
	end)
end

return ClassManager
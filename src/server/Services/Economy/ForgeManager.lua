--[[
	================================================================================
	FILE: ForgeManager.lua
	DESCRIPTION: Handles the complex math for combining multiple materials.
	             Upgraded to support Class-Specific RPG Weapons! (Staffs, Bows, etc.)
	             Applies unique stat multipliers based on the specific weapon forged.
	================================================================================
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CraftingDictionary = require(ReplicatedStorage.Shared:WaitForChild("CraftingDictionary"))

local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))
local ForgeManager = {}

-- // CORE MATH LOGIC \\ --

local function calculateForgeOutcome(materialsUsed, itemCategory)
	local baseStats = { Health = 0, Damage = 0, Stamina = 0, Income = 0 }
	local totalItems = 0
	local totalStability = 0

	-- 1. TALLY THE BASE STATS & STABILITY
	for matName, amount in pairs(materialsUsed) do
		local state, coreMaterial = string.match(matName, "([%a%s]+)_([%a%s]+)")
		if not coreMaterial then coreMaterial = matName end
		
		if string.find(coreMaterial, "_W") then
			coreMaterial = string.split(coreMaterial, "_W")[1]
		end
		
		local matData = CraftingDictionary.Materials[coreMaterial]
		
		if matData and type(amount) == "number" then
			local statMult = (state == "Refined") and CraftingDictionary.REFINED_MULTIPLIER.StatBoost or 1
			local stabMult = (state == "Refined") and CraftingDictionary.REFINED_MULTIPLIER.StabilityBoost or 1
			
			for statName, value in pairs(matData.Stats) do
				baseStats[statName] += (value * amount * statMult)
			end
			
			totalStability += (matData.Stability * stabMult * amount)
			totalItems += amount
		end
	end

	-- 2. CALCULATE THE RNG GAMBLE
	local averageStability = totalStability / math.max(totalItems, 1)
	local minRoll = math.clamp(averageStability * 0.5, 0.1, 1.2)
	local maxRoll = math.clamp(1.0 + (1.0 - averageStability), 1.1, 2.5)
	local randomFactor = minRoll + math.random() * (maxRoll - minRoll)
	
	-- 3. APPLY CATEGORY & CLASS-WEAPON PENALTIES
	local wepMod = 0.5
	local armMod = 0.5
	local healthMod = 1.0
	local stamMod = 1.0

	if itemCategory == "Armor" then
		armMod = 1.5
	elseif itemCategory == "Weapon" then
		local wType = materialsUsed._TargetSlot
		
		-- RPG Weapon Scaling Profiles!
		if wType == "Shield" then
			armMod = 1.5  -- Shields give bonus health like armor
			wepMod = 0.8  -- Lower damage output
		elseif wType == "Bow" then
			stamMod = 1.5 -- Bows give high mobility (Stamina)
			wepMod = 1.2
		elseif wType == "Staff" then
			wepMod = 1.7  -- Massive magic damage
			armMod = 0.2  -- Very squishy (Glass Cannon)
		elseif wType == "Book" then
			stamMod = 1.3
			healthMod = 1.2 -- Support buffs
			wepMod = 0.9
		else -- Default Sword
			wepMod = 1.5
		end
	end

	-- 4. FINALIZE THE ITEM
	local finalItem = {
		Category = itemCategory,
		Slot = materialsUsed._TargetSlot or "Chestplate", 
		HealthBoost = math.floor(baseStats.Health * randomFactor * armMod * healthMod),
		DamageBoost = math.floor(baseStats.Damage * randomFactor * wepMod),
		StaminaBoost = math.floor(baseStats.Stamina * randomFactor * stamMod),
		IncomeBoost = math.floor(baseStats.Income * randomFactor),
		QualityRoll = string.format("%.2fx", randomFactor) 
	}
	
	materialsUsed._TargetSlot = nil 
	
	return finalItem
end

-- // NETWORKING \\ --

function ForgeManager.Init()
	local craftAction = Instance.new("RemoteFunction")
	craftAction.Name = "AdvancedCraftAction"
	craftAction.Parent = ReplicatedStorage

	craftAction.OnServerInvoke = function(player, actionType, payload)
		if actionType == "Refine" then
			local amountToRefine = payload.Amount
			local unrefinedMat = payload.Material
			local refinedMat = "Refined_" .. unrefinedMat

			if amountToRefine >= CraftingDictionary.REFINE_RATIO then
				local spendTable = { [unrefinedMat] = amountToRefine }
				if PlayerDataManager.SpendMaterials(player, spendTable) then
					local refinedYield = math.floor(amountToRefine / CraftingDictionary.REFINE_RATIO)
					PlayerDataManager.AddMaterial(player, refinedMat, refinedYield)
					return true, "Successfully refined materials!"
				end
			end
			return false, "Not enough materials to refine."
			
		elseif actionType == "Forge" then
			local totalMats = 0
			for matName, amount in pairs(payload.Materials) do
				if type(amount) == "number" then totalMats += amount end
			end
			
			local minReq = CraftingDictionary.MINIMUM_FORGE_AMOUNT or 20
			if totalMats < minReq then
				return false, "Requires " .. minReq .. "+ materials!"
			end
			
			local success = PlayerDataManager.SpendMaterials(player, payload.Materials)
			if not success then return false, "Not enough materials!" end
			
			payload.Materials._TargetSlot = payload.Slot
			
			local newItem = calculateForgeOutcome(payload.Materials, payload.Category)
			local newId = PlayerDataManager.SaveForgedItem(player, newItem)
			
			return true, newItem
		end
	end
end

return ForgeManager
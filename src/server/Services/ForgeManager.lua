--[[
	================================================================================
	FILE: ForgeManager.lua
	DESCRIPTION: Handles the complex math for combining multiple materials, calculating 
	             weighted RNG based on material stability, and returning custom gear.
	             Upgraded to safely handle multi-word advanced world materials.
	================================================================================
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CraftingDictionary = require(ReplicatedStorage.Shared:WaitForChild("CraftingDictionary"))

local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))
local ForgeManager = {}

-- // CORE MATH LOGIC \\ --

local function calculateForgeOutcome(materialsUsed, itemCategory)
	local baseStats = { Health = 0, Damage = 0, Stamina = 0, Income = 0 }
	local totalItems = 0
	local totalStability = 0

	-- 1. TALLY THE BASE STATS & STABILITY
	for matName, amount in pairs(materialsUsed) do
		-- FIXED: Pattern updated from (%a+) to ([%a%s]+) to support materials with spaces!
		local state, coreMaterial = string.match(matName, "([%a%s]+)_([%a%s]+)")
		if not coreMaterial then coreMaterial = matName end
		
		-- NAMESPACING FILTER: Strip out secret multi-world storage tags (e.g., "Iron_W2" -> "Iron")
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
	
	-- 3. APPLY CATEGORY PENALTIES
	local wepMod = (itemCategory == "Weapon") and 1.5 or 0.5
	local armMod = (itemCategory == "Armor") and 1.5 or 0.5

	-- 4. FINALIZE THE ITEM
	local finalItem = {
		Category = itemCategory,
		Slot = materialsUsed._TargetSlot or "Chestplate", 
		HealthBoost = math.floor(baseStats.Health * randomFactor * armMod),
		DamageBoost = math.floor(baseStats.Damage * randomFactor * wepMod),
		StaminaBoost = math.floor(baseStats.Stamina * randomFactor),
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
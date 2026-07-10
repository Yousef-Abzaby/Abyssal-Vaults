--[[
	================================================================================
	FILE: CraftingDictionary.lua
	DESCRIPTION: Defines every material in the game, its specific stat contributions, 
	             and its RNG "Stability" rating.
	================================================================================
]]

local CraftingDictionary = {}

-- Refinery Conversion Rate (e.g., 10 Unrefined = 1 Refined)
CraftingDictionary.REFINE_RATIO = 10 
CraftingDictionary.MINIMUM_FORGE_AMOUNT = 20

CraftingDictionary.Materials = {
	["Coal"] = {
		Tier = 1,
		Stability = 0.2, -- Very low stability (High RNG variance)
		Stats = { Health = 5, Damage = 1, Stamina = 0, Income = 0 }
	},
	["Iron"] = {
		Tier = 2,
		Stability = 0.5, 
		Stats = { Health = 20, Damage = 5, Stamina = 0, Income = 0 }
	},
	["Gold"] = {
		Tier = 3,
		Stability = 0.7, 
		Stats = { Health = 10, Damage = 2, Stamina = 0, Income = 15 } -- High Income
	},
	["Emerald"] = {
		Tier = 4,
		Stability = 0.8, 
		Stats = { Health = 25, Damage = 5, Stamina = 20, Income = 0 } -- High Stamina for Dashing
	},
	["Ruby"] = {
		Tier = 5,
		Stability = 0.85, 
		Stats = { Health = 60, Damage = 15, Stamina = -5, Income = 0 } -- Heavy Bruiser: High HP/DMG, but drains Stamina
	},
	["Sapphire"] = {
		Tier = 6,
		Stability = 0.9, 
		Stats = { Health = 75, Damage = 18, Stamina = 25, Income = 0 } -- Agile Fighter: Massive Stamina boost
	},
	["Diamond"] = {
		Tier = 7,
		Stability = 0.95, -- High stability (Guarantees good rolls)
		Stats = { Health = 100, Damage = 25, Stamina = 10, Income = 0 } -- Huge Combat Stats
	}
}

-- Multiplier applied when a material is "Refined"
CraftingDictionary.REFINED_MULTIPLIER = {
	StatBoost = 2.5,     -- Refined items give 2.5x more base stats
	StabilityBoost = 1.5 -- Refined items drastically reduce RNG gambling
}

return CraftingDictionary
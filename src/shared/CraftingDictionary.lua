--[[
	================================================================================
	FILE: CraftingDictionary.lua
	DESCRIPTION: Defines every material across all Dimensions, specific stat 
	             contributions, and RNG "Stability" ratings.
	================================================================================
]]

local CraftingDictionary = {}

-- Refinery Conversion Rate (e.g., 10 Unrefined = 1 Refined)
CraftingDictionary.REFINE_RATIO = 10 
CraftingDictionary.MINIMUM_FORGE_AMOUNT = 20

CraftingDictionary.Materials = {
	-- ==========================================
	-- WORLD 1: EARTH (Tiers 1 - 7)
	-- ==========================================
	["Coal"] = { Tier = 1, Stability = 0.2, Stats = { Health = 5, Damage = 1, Stamina = 0, Income = 0 } },
	["Iron"] = { Tier = 2, Stability = 0.5, Stats = { Health = 20, Damage = 5, Stamina = 0, Income = 0 } },
	["Gold"] = { Tier = 3, Stability = 0.7, Stats = { Health = 10, Damage = 2, Stamina = 0, Income = 15 } },
	["Emerald"] = { Tier = 4, Stability = 0.8, Stats = { Health = 25, Damage = 5, Stamina = 20, Income = 0 } },
	["Ruby"] = { Tier = 5, Stability = 0.85, Stats = { Health = 60, Damage = 15, Stamina = -5, Income = 0 } },
	["Sapphire"] = { Tier = 6, Stability = 0.9, Stats = { Health = 75, Damage = 18, Stamina = 25, Income = 0 } },
	["Diamond"] = { Tier = 7, Stability = 0.95, Stats = { Health = 100, Damage = 25, Stamina = 10, Income = 0 } },

	-- ==========================================
	-- WORLD 2: THE UNDERWORLD (Tiers 8 - 14)
	-- ==========================================
	["Brimstone"] = { 
		Tier = 8, Stability = 0.3, 
		Stats = { Health = 25, Damage = 10, Stamina = 0, Income = 0 } 
	},
	["Obsidian"] = { 
		Tier = 9, Stability = 0.6, 
		Stats = { Health = 80, Damage = 25, Stamina = 10, Income = 0 } 
	},
	["Hellfire Alloy"] = { 
		Tier = 10, Stability = 0.8, 
		Stats = { Health = 50, Damage = 15, Stamina = 0, Income = 75 } -- 5x Gold Income
	},
	["Cursed Topaz"] = { 
		Tier = 11, Stability = 0.9, 
		Stats = { Health = 100, Damage = 30, Stamina = 75, Income = 0 } -- High Agility
	},
	["Bloodstone"] = { 
		Tier = 12, Stability = 1.0, 
		Stats = { Health = 250, Damage = 75, Stamina = -20, Income = 0 } -- Berserker: Huge HP/DMG, Stamina penalty
	},
	["Soul Quartz"] = { 
		Tier = 13, Stability = 1.1, 
		Stats = { Health = 300, Damage = 60, Stamina = 100, Income = 0 } -- Flurry Fighter
	},
	["Infernal Core"] = { 
		Tier = 14, Stability = 1.2, -- Over 1.0 means guaranteed solid rolls!
		Stats = { Health = 450, Damage = 120, Stamina = 40, Income = 0 } -- The World 2 God-Tier
	},

	-- ==========================================
	-- WORLD 3: THE VOID STATION (Tiers 15 - 21)
	-- ==========================================
	["Meteor Scrap"] = { 
		Tier = 15, Stability = 0.5, 
		Stats = { Health = 150, Damage = 50, Stamina = 0, Income = 0 } 
	},
	["Titanium"] = { 
		Tier = 16, Stability = 0.8, 
		Stats = { Health = 400, Damage = 120, Stamina = 50, Income = 0 } 
	},
	["Dark Matter"] = { 
		Tier = 17, Stability = 1.0, 
		Stats = { Health = 250, Damage = 80, Stamina = 0, Income = 400 } -- Massive Economy Boost
	},
	["Plasma Emerald"] = { 
		Tier = 18, Stability = 1.1, 
		Stats = { Health = 600, Damage = 150, Stamina = 250, Income = 0 } 
	},
	["Quantum Ruby"] = { 
		Tier = 19, Stability = 1.2, 
		Stats = { Health = 1500, Damage = 400, Stamina = -50, Income = 0 } -- The Juggernaut
	},
	["Nebula Crystal"] = { 
		Tier = 20, Stability = 1.3, 
		Stats = { Health = 1800, Damage = 300, Stamina = 400, Income = 0 } 
	},
	["Nova Core"] = { 
		Tier = 21, Stability = 1.5, -- Unprecedented stability, practically ignores bad RNG
		Stats = { Health = 3000, Damage = 750, Stamina = 200, Income = 0 } -- End-Game Absolute Power
	}
}

-- Multiplier applied when a material is "Refined"
CraftingDictionary.REFINED_MULTIPLIER = {
	StatBoost = 2.5,     -- Refined items give 2.5x more base stats
	StabilityBoost = 1.5 -- Refined items drastically reduce RNG gambling
}

return CraftingDictionary
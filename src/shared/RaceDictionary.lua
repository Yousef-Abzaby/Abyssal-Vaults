local RaceDictionary = {}

-- Determines the visual color in UI and the total pool percentage
RaceDictionary.Rarities = {
	["Common"]    = { Chance = 45.0, Color = Color3.fromRGB(200, 200, 200) },
	["Uncommon"]  = { Chance = 30.0, Color = Color3.fromRGB(100, 255, 100) },
	["Rare"]      = { Chance = 15.0, Color = Color3.fromRGB(50, 150, 255) },
	["Epic"]      = { Chance = 7.0,  Color = Color3.fromRGB(150, 50, 255) },
	["Legendary"] = { Chance = 2.5,  Color = Color3.fromRGB(255, 150, 50) },
	["Mythic"]    = { Chance = 0.5,  Color = Color3.fromRGB(255, 50, 50) }
}

-- Multipliers: 1.0 = normal, 1.10 = +10%, 0.90 = -10%
RaceDictionary.Races = {
	-- COMMON
	["Human"]     = { Rarity = "Common", Mults = { Health = 1.05, Damage = 1.00, Stamina = 1.05, Cash = 1.00 } },
	["Orc"]       = { Rarity = "Common", Mults = { Health = 1.00, Damage = 1.10, Stamina = 0.95, Cash = 1.00 } },
	["Goblin"]    = { Rarity = "Common", Mults = { Health = 0.95, Damage = 1.00, Stamina = 1.00, Cash = 1.10 } },
	["Dwarf"]     = { Rarity = "Common", Mults = { Health = 1.10, Damage = 1.00, Stamina = 0.95, Cash = 1.00 } },
	["Elf"]       = { Rarity = "Common", Mults = { Health = 1.00, Damage = 0.95, Stamina = 1.10, Cash = 1.00 } },
	
	-- UNCOMMON
	["Lizardman"] = { Rarity = "Uncommon", Mults = { Health = 1.15, Damage = 1.00, Stamina = 1.05, Cash = 1.00 } },
	["Beastman"]  = { Rarity = "Uncommon", Mults = { Health = 1.00, Damage = 1.15, Stamina = 1.05, Cash = 1.00 } },
	["Gnome"]     = { Rarity = "Uncommon", Mults = { Health = 1.00, Damage = 1.00, Stamina = 1.05, Cash = 1.15 } },
	["Undead"]    = { Rarity = "Uncommon", Mults = { Health = 1.20, Damage = 1.00, Stamina = 0.90, Cash = 1.00 } },
	["Troll"]     = { Rarity = "Uncommon", Mults = { Health = 1.10, Damage = 1.15, Stamina = 1.00, Cash = 0.90 } },
	
	-- RARE
	["Vampire"]   = { Rarity = "Rare", Mults = { Health = 0.90, Damage = 1.20, Stamina = 1.15, Cash = 1.00 } },
	["Golem"]     = { Rarity = "Rare", Mults = { Health = 1.30, Damage = 1.00, Stamina = 0.85, Cash = 1.00 } },
	["Siren"]     = { Rarity = "Rare", Mults = { Health = 1.00, Damage = 1.00, Stamina = 1.20, Cash = 1.15 } },
	["Minotaur"]  = { Rarity = "Rare", Mults = { Health = 1.15, Damage = 1.25, Stamina = 0.90, Cash = 1.00 } },
	
	-- EPIC
	["Demon"]     = { Rarity = "Epic", Mults = { Health = 0.90, Damage = 1.35, Stamina = 1.20, Cash = 1.00 } },
	["Angel"]     = { Rarity = "Epic", Mults = { Health = 1.35, Damage = 1.00, Stamina = 1.20, Cash = 1.10 } },
	["Cyborg"]    = { Rarity = "Epic", Mults = { Health = 1.25, Damage = 1.25, Stamina = 1.00, Cash = 1.15 } },
	
	-- LEGENDARY
	["Dragonborn"]= { Rarity = "Legendary", Mults = { Health = 1.40, Damage = 1.50, Stamina = 1.20, Cash = 1.00 } },
	["Nephilim"]  = { Rarity = "Legendary", Mults = { Health = 1.45, Damage = 1.00, Stamina = 1.40, Cash = 1.30 } },
	
	-- MYTHIC
	["Voidwalker"]= { Rarity = "Mythic", Mults = { Health = 1.75, Damage = 1.75, Stamina = 1.75, Cash = 1.75 } }
}

return RaceDictionary
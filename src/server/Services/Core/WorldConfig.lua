local WorldConfig = {
	[1] = {
		Name = "Earth",
		RequiredCash = 0, -- Starter world
		-- Exactly matches your current EconomyManager TIERS
		Tiers = {
			Pad_1 = { Name = "Coal", Cost = 0, BaseValue = 5, BaseSpeed = 5.0 },
			Pad_2 = { Name = "Iron", Cost = 500, BaseValue = 25, BaseSpeed = 5.0 },
			Pad_3 = { Name = "Gold", Cost = 2500, BaseValue = 150, BaseSpeed = 5.0 },
			Pad_4 = { Name = "Emerald", Cost = 12000, BaseValue = 800, BaseSpeed = 5.0 },
			Pad_5 = { Name = "Ruby", Cost = 65000, BaseValue = 4000, BaseSpeed = 5.0 },
			Pad_6 = { Name = "Sapphire", Cost = 300000, BaseValue = 25000, BaseSpeed = 5.0 },
			Pad_7 = { Name = "Diamond", Cost = 1500000, BaseValue = 100000, BaseSpeed = 5.0 },
		}
	},
	[2] = {
		Name = "The Underworld",
		-- Must hit $5,000,000 cash to pass the boundary into World 2
		RequiredCash = 5000000, 
		Tiers = {
			Pad_1 = { Name = "Brimstone", Cost = 0, BaseValue = 50, BaseSpeed = 5.0 },
			Pad_2 = { Name = "Obsidian", Cost = 5000, BaseValue = 250, BaseSpeed = 5.0 },
			Pad_3 = { Name = "Hellfire Alloy", Cost = 25000, BaseValue = 1500, BaseSpeed = 5.0 },
			Pad_4 = { Name = "Cursed Topaz", Cost = 120000, BaseValue = 8000, BaseSpeed = 5.0 },
			Pad_5 = { Name = "Bloodstone", Cost = 650000, BaseValue = 40000, BaseSpeed = 5.0 },
			Pad_6 = { Name = "Soul Quartz", Cost = 3000000, BaseValue = 250000, BaseSpeed = 5.0 },
			Pad_7 = { Name = "Infernal Core", Cost = 15000000, BaseValue = 1000000, BaseSpeed = 5.0 },
		}
	},
	[3] = {
		Name = "The Void Station",
		-- Must hit $50,000,000 cash to pass the boundary into World 3
		RequiredCash = 50000000,
		Tiers = {
			Pad_1 = { Name = "Meteor Scrap", Cost = 0, BaseValue = 500, BaseSpeed = 5.0 },
			Pad_2 = { Name = "Titanium", Cost = 50000, BaseValue = 2500, BaseSpeed = 5.0 },
			Pad_3 = { Name = "Dark Matter", Cost = 250000, BaseValue = 15000, BaseSpeed = 5.0 },
			Pad_4 = { Name = "Plasma Emerald", Cost = 1200000, BaseValue = 80000, BaseSpeed = 5.0 },
			Pad_5 = { Name = "Quantum Ruby", Cost = 6500000, BaseValue = 400000, BaseSpeed = 5.0 },
			Pad_6 = { Name = "Nebula Crystal", Cost = 30000000, BaseValue = 2500000, BaseSpeed = 5.0 },
			Pad_7 = { Name = "Nova Core", Cost = 150000000, BaseValue = 10000000, BaseSpeed = 5.0 },
		}
	}
}

return WorldConfig
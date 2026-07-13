local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))
local RaceDictionary = require(ReplicatedStorage.Shared:WaitForChild("RaceDictionary"))

local RaceManager = {}

local ROLL_COST = 5000 -- Adjust this cost to fit your Tycoon economy!

local function RollRace()
	local rng = math.random(1, 10000) / 100 
	local selectedRarity = "Common"
	local cumulativeChance = 0
	
	local rarityOrder = {"Mythic", "Legendary", "Epic", "Rare", "Uncommon", "Common"}
	
	for _, rarity in ipairs(rarityOrder) do
		cumulativeChance += RaceDictionary.Rarities[rarity].Chance
		if rng <= cumulativeChance then
			selectedRarity = rarity
			break
		end
	end
	
	local availableRaces = {}
	for raceName, raceData in pairs(RaceDictionary.Races) do
		if raceData.Rarity == selectedRarity then
			table.insert(availableRaces, raceName)
		end
	end
	
	return availableRaces[math.random(1, #availableRaces)]
end

function RaceManager.Init()
	local rollAction = Instance.new("RemoteFunction")
	rollAction.Name = "RollRaceAction"
	rollAction.Parent = ReplicatedStorage

	rollAction.OnServerInvoke = function(player, action)
		local profile = PlayerDataManager.GetProfile(player)
		if not profile then return false, "Data loading..." end

		if action == "GetRace" then
			-- UI asking for the current race when the player joins
			return profile.Data.Race 
			
		elseif action == "Roll" then
			-- Attempt to buy a new race
			if PlayerDataManager.SpendCash(player, ROLL_COST) then
				local newRace = RollRace()
				profile.Data.Race = newRace
				
				local rarity = RaceDictionary.Races[newRace].Rarity
				local color = RaceDictionary.Rarities[rarity].Color
				
				return true, newRace, color
			else
				return false, "Need $" .. ROLL_COST .. "!"
			end
		end
	end
end

return RaceManager
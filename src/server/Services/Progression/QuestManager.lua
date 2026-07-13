local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))

local QuestManager = {}

-- The Master Dictionary of possible daily quests
local QUEST_POOL = {
	ForgeWeapons = { Title = "Forge 3 Weapons", Goal = 3, RewardAmount = 1000, RewardType = "Cash" },
	RefineMats = { Title = "Refine 10 Materials", Goal = 10, RewardAmount = 1, RewardType = "Crystals" },
	CaptureVault = { Title = "Capture the Vault", Goal = 1, RewardAmount = 5000, RewardType = "Cash" },
    MineSpecialOres = { Title = "Mine 15 Special Ores", Goal = 15, RewardAmount = 1500, RewardType = "Cash" },
	DefeatBoss = { Title = "Defeat the Titan Boss", Goal = 1, RewardAmount = 3, RewardType = "Crystals" },
}

-- Helper function to generate 3 random quests for a new day
local function generateDailyQuests()
	local assigned = {}
	local keys = {}
	for k, _ in pairs(QUEST_POOL) do table.insert(keys, k) end
	
	-- Shuffle and pick top 3
	for i = #keys, 2, -1 do
		local j = math.random(i)
		keys[i], keys[j] = keys[j], keys[i]
	end
	
	for i = 1, 3 do
		local questId = keys[i]
		assigned[questId] = {
			Progress = 0,
			Completed = false,
			Claimed = false
		}
	end
	
	return assigned
end

function QuestManager.Init()
	local questAction = Instance.new("RemoteFunction")
	questAction.Name = "QuestAction"
	questAction.Parent = ReplicatedStorage

	questAction.OnServerInvoke = function(player, action, questId)
		local profile = PlayerDataManager.GetProfile(player)
		if not profile then return false, "Data loading..." end
		
		local currentDay = math.floor(os.time() / 86400)
		
		-- If it is a brand new day, wipe the old quests and give them 3 new ones
		if profile.Data.QuestDay ~= currentDay then
			profile.Data.QuestDay = currentDay
			profile.Data.DailyQuests = generateDailyQuests()
		end

		if action == "GetData" then
			-- Send the UI the player's progress and the quest dictionary data
			local compiledData = {}
			for qId, saveState in pairs(profile.Data.DailyQuests) do
				compiledData[qId] = {
					Title = QUEST_POOL[qId].Title,
					Goal = QUEST_POOL[qId].Goal,
					RewardAmount = QUEST_POOL[qId].RewardAmount,
					RewardType = QUEST_POOL[qId].RewardType,
					Progress = saveState.Progress,
					Claimed = saveState.Claimed
				}
			end
			return true, compiledData
			
		elseif action == "Claim" and questId then
			local qData = profile.Data.DailyQuests[questId]
			local qTemplate = QUEST_POOL[questId]
			
			if qData and qData.Progress >= qTemplate.Goal and not qData.Claimed then
				-- GIVE REWARDS
				if qTemplate.RewardType == "Cash" then
					profile.Data.Cash = (profile.Data.Cash or 0) + qTemplate.RewardAmount
				elseif qTemplate.RewardType == "Crystals" then
					profile.Data.VoidCrystals = (profile.Data.VoidCrystals or 0) + qTemplate.RewardAmount
				end
				
				qData.Claimed = true
				return true, "Quest Complete!"
			end
			return false, "Not finished yet!"
		end
	end
end

-- Call this function from your other scripts whenever a player does something!
function QuestManager.AddProgress(player, questId, amount)
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then return end
	
	local qData = profile.Data.DailyQuests[questId]
	local qTemplate = QUEST_POOL[questId]
	
	if qData and not qData.Claimed then
		qData.Progress = math.min(qData.Progress + amount, qTemplate.Goal)
	end
end

return QuestManager
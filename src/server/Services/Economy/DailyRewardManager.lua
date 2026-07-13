local ReplicatedStorage = game:GetService("ReplicatedStorage")
-- We uncommented this so the script can access your real player data!
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))

local DailyRewardManager = {}

-- A 7-Day loop of escalating rewards
local REWARDS = {
	[1] = { Type = "Cash", Amount = 1000, Display = "$1,000" },
	[2] = { Type = "Crystals", Amount = 1, Display = "1 Crystal" },
	[3] = { Type = "Cash", Amount = 5000, Display = "$5,000" },
	[4] = { Type = "Crystals", Amount = 2, Display = "2 Crystals" },
	[5] = { Type = "Materials", Mat = "Iron", Amount = 50, Display = "50 Iron" },
	[6] = { Type = "Cash", Amount = 15000, Display = "$15,000" },
	[7] = { Type = "Crystals", Amount = 5, Display = "5 Crystals", IsEpic = true }
}

function DailyRewardManager.Init()
	local rewardAction = Instance.new("RemoteFunction")
	rewardAction.Name = "DailyRewardAction"
	rewardAction.Parent = ReplicatedStorage

	-- A temporary memory bank just for testing in Studio!
	local mockDatabase = {}

	rewardAction.OnServerInvoke = function(player, action)
		-- Create a temporary profile for the player if they don't have one
		if not mockDatabase[player.UserId] then
			mockDatabase[player.UserId] = { DailyStreak = 1, LastClaimTime = 0 }
		end
		
		local pData = mockDatabase[player.UserId]
		
		local currentTime = os.time()
		local timeSinceLastClaim = currentTime - pData.LastClaimTime
		local oneDay = 86400 
		
		-- If they missed a day (48+ hours), reset their streak to Day 1
		if timeSinceLastClaim > (86400 * 2) and pData.LastClaimTime ~= 0 then
			pData.DailyStreak = 1
		end

		if action == "GetData" then
			local canClaim = (timeSinceLastClaim >= oneDay) or (pData.LastClaimTime == 0)
			
			return true, {
				Streak = pData.DailyStreak,
				CanClaim = canClaim,
				Rewards = REWARDS
			}
			
		elseif action == "Claim" then
			if timeSinceLastClaim >= oneDay or pData.LastClaimTime == 0 then
				local currentReward = REWARDS[pData.DailyStreak]
				
				-- // REAL REWARD LOGIC INJECTED HERE \\ --
				-- We grab the REAL profile to give the items, but use the MOCK profile for the 0-second timer!
				local profile = PlayerDataManager.GetProfile(player)
				if profile then
					if currentReward.Type == "Cash" then
						profile.Data.Cash = (profile.Data.Cash or 0) + currentReward.Amount
						
						-- Instantly update the visual leaderstats if you use them
						local leaderstats = player:FindFirstChild("leaderstats")
						if leaderstats and leaderstats:FindFirstChild("Cash") then
							leaderstats.Cash.Value = profile.Data.Cash
						end
						
					elseif currentReward.Type == "Crystals" then
						profile.Data.VoidCrystals = (profile.Data.VoidCrystals or 0) + currentReward.Amount
						
						local leaderstats = player:FindFirstChild("leaderstats")
						if leaderstats then
							local crystalStat = leaderstats:FindFirstChild("Void Crystals") 
							if crystalStat then
								crystalStat.Value = profile.Data.VoidCrystals
							end
						end
						
					elseif currentReward.Type == "Materials" then
						-- Ensure the Materials table exists in the save data
						if type(profile.Data.Materials) ~= "table" then profile.Data.Materials = {} end
						-- Add the specific material amount
						profile.Data.Materials[currentReward.Mat] = (profile.Data.Materials[currentReward.Mat] or 0) + currentReward.Amount
					end
				end
				-------------------------------------------
				
				-- Save the new time to the mock database
				pData.LastClaimTime = os.time()
				
				-- Increment streak (or loop back to 1)
				if pData.DailyStreak >= 7 then
					pData.DailyStreak = 1
				else
					pData.DailyStreak += 1
				end
				
				return true, "CLAIMED!"
			else
				return false, "NOT READY!"
			end
		end
	end
end

return DailyRewardManager
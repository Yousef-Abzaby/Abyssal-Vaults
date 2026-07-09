--[[
	================================================================================
	FILE: AchievementManager.lua
	DESCRIPTION: Server-side authoritative controller for the Achievement system. 
	             Houses the master configuration dictionary, validates unlock 
	             requirements, writes to player save data, and dispatches remote 
	             signals to trigger client-side UI animations.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- Relative path requires to access other Server Services
local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))
-- local EconomyManager = require(script.Parent:WaitForChild("EconomyManager"))

-- // NETWORKING \\ --
local achievementEvent = ReplicatedStorage:WaitForChild("AchievementEvent")
local getAchievementsData = ReplicatedStorage:WaitForChild("GetAchievementsData")

local AchievementManager = {}

-- // CONFIGURATION: MASTER LIST \\ --
-- Centralized dictionary for all achievements. Storing this on the server prevents 
-- exploiters from altering reward values or spoofing descriptions.
AchievementManager.List = {
	-- ==========================================
	-- ⚔️ COMBAT & VAULT ACHIEVEMENTS
	-- ==========================================
	["FirstBlood"] = {
		Title = "First Blood",
		Desc = "Defeat another player inside the PvP Vault.",
		RewardCoins = 500
	},
	["Untouchable"] = {
		Title = "Untouchable",
		Desc = "Successfully execute a Perfect Parry.",
		RewardCoins = 250
	},
	["BountyHunter"] = {
		Title = "Bounty Hunter",
		Desc = "Defeat 10 players inside the PvP Vault.",
		RewardCoins = 2500
	},
	["CloseCall"] = {
		Title = "Close Call",
		Desc = "Defeat an enemy player while you have less than 15% Health.",
		RewardCoins = 1000
	},
	["SpeedDemon"] = {
		Title = "Speed Demon",
		Desc = "Use your Dash ability for the first time.",
		RewardCoins = 100
	},

	-- ==========================================
	-- 💰 ECONOMY & TYCOON ACHIEVEMENTS
	-- ==========================================
	["PocketChange"] = {
		Title = "Pocket Change",
		Desc = "Hold 10,000 Coins in your bank at once.",
		RewardCoins = 1000
	},
	["Millionaire"] = {
		Title = "Millionaire's Club",
		Desc = "Hold 1,000,000 Coins in your bank. You made it!",
		RewardCoins = 50000
	},
	["FirstUpgrade"] = {
		Title = "Under Construction",
		Desc = "Purchase your first plot upgrade for your base.",
		RewardCoins = 300
	},

	-- ==========================================
	-- 🐾 PETS & GACHA ACHIEVEMENTS
	-- ==========================================
	["GachaAddict"] = {
		Title = "Gacha Addict",
		Desc = "Roll the Pet Gacha for the first time.",
		RewardCoins = 150
	},
	["AnimalWhisperer"] = {
		Title = "Animal Whisperer",
		Desc = "Hatch 50 total pets from the Gacha.",
		RewardCoins = 3000
	},
	["Jackpot"] = {
		Title = "JACKPOT!",
		Desc = "Hatch your first Legendary rarity pet.",
		RewardCoins = 10000
	},

	-- ==========================================
	-- ⚒️ CRAFTING & FORGING ACHIEVEMENTS
	-- ==========================================
	["ForgedInFire"] = {
		Title = "Forged in Fire",
		Desc = "Craft your very first piece of armor at the forge.",
		RewardCoins = 100
	},
	["MasterBlacksmith"] = {
		Title = "Master Blacksmith",
		Desc = "Craft a Max-Tier weapon or armor piece.",
		RewardCoins = 5000
	},
	["FailedExperiment"] = {
		Title = "Failed Experiment",
		Desc = "Fail a high-tier crafting attempt. Better luck next time...",
		RewardCoins = 500
	}
}


-- // CORE LOGIC \\ --

--[[
	Validates and safely awards an achievement to a specific player.
	@param player (Player) - The target player object.
	@param achievementId (string) - The dictionary key of the target achievement.
]]
function AchievementManager.Award(player, achievementId)
	-- 1. Profile Validation
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then 
		warn("[AchievementManager] Aborted: Profile not loaded for " .. player.Name)
		return 
	end

	-- 2. Dictionary Validation
	local achievementData = AchievementManager.List[achievementId]
	if not achievementData then 
		warn("[AchievementManager] Aborted: Invalid ID '" .. tostring(achievementId) .. "'")
		return 
	end

	-- 3. Data Schema Failsafe
	-- Protects against errors if a player joins with an older save file generated 
	-- before the Achievements system was added to the game.
	if not profile.Data.Achievements then
		profile.Data.Achievements = {}
	end

	-- 4. State Verification
	-- Ensure we don't grant the reward or play the popup more than once.
	if profile.Data.Achievements[achievementId] then
		return
	end

	-- 5. Write to Database
	profile.Data.Achievements[achievementId] = true

	-- 6. Issue Payout
	-- TODO: Uncomment and use this line when you are ready to integrate Economy!
	-- EconomyManager.AddCoins(player, achievementData.RewardCoins)

	-- 7. Trigger Client Visuals
	-- Dispatch the specific achievement data to the client so it can animate the popup.
	achievementEvent:FireClient(player, achievementData)
end


-- // EVENT CONNECTIONS \\ --

--[[
	Listens for client UI requests to populate the Achievement Menu.
	Uses an Invoke callback so the client yields until the server securely packages 
	and returns both the master configuration and the player's personal progress.
]]
getAchievementsData.OnServerInvoke = function(player)
	local profile = PlayerDataManager.GetProfile(player)
    
	-- Fallback: If data hasn't loaded, return empty tables rather than crashing the client UI
	if not profile or not profile.Data then
		return {MasterList = {}, Unlocked = {}}
	end

	-- Returns a compiled dictionary containing everything the UI needs to render
	return {
		MasterList = AchievementManager.List,
		Unlocked = profile.Data.Achievements or {}
	}
end

return AchievementManager
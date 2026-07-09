local AchievementManager = {}
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- Assuming you have these! Adjust the paths if needed.
local PlayerDataManager = require(script.Parent.PlayerDataManager)
-- local EconomyManager = require(script.Parent.EconomyManager)

local achievementEvent = ReplicatedStorage:WaitForChild("AchievementEvent")

-- ==========================================
-- THE MASTER ACHIEVEMENT LIST
-- ==========================================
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

-- ==========================================
-- CORE FUNCTION: AWARD ACHIEVEMENT
-- ==========================================
-- ==========================================
-- CORE FUNCTION: AWARD ACHIEVEMENT
-- ==========================================
function AchievementManager.Award(player, achievementId)
    print("STEP 1: Trying to award", achievementId, "to", player.Name)

    local profile = PlayerDataManager.GetProfile(player)
    if not profile then 
        warn("STOPPED: Player profile hasn't loaded yet!")
        return 
    end

    local achievementData = AchievementManager.List[achievementId]
    if not achievementData then 
        warn("STOPPED: Achievement ID '" .. tostring(achievementId) .. "' does not exist in the Master List!")
        return 
    end

    -- FAILSAFE: If the player's old save file doesn't have the new Achievements table, make it!
    if not profile.Data.Achievements then
        print("Notice: Creating missing Achievements table for older save file.")
        profile.Data.Achievements = {}
    end

    -- 1. Check if they already unlocked it
    if profile.Data.Achievements[achievementId] then
        warn("STOPPED: Player already owns this achievement!")
        return
    end

    -- 2. Save it to their profile
    profile.Data.Achievements[achievementId] = true

    print("STEP 2: SUCCESS! Server is sending popup to client.")

    -- 3. Tell the client to play the popup animation
    achievementEvent:FireClient(player, achievementData)
end

-- ==========================================
-- UI DATA FETCHING
-- ==========================================
local getAchievementsData = ReplicatedStorage:WaitForChild("GetAchievementsData")

getAchievementsData.OnServerInvoke = function(player)
    local profile = PlayerDataManager.GetProfile(player)
    
    -- If their data hasn't loaded yet, send back empty tables to prevent errors
    if not profile or not profile.Data then
        return {MasterList = {}, Unlocked = {}}
    end

    -- Send the complete master list AND the player's personal save data to their screen
    return {
        MasterList = AchievementManager.List,
        Unlocked = profile.Data.Achievements or {}
    }
end

return AchievementManager
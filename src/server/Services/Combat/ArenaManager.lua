-- [[
-- 	================================================================================
-- 	FILE: ArenaManager.lua
-- 	DESCRIPTION: Manages Class Trials. Upgraded to route players between initial
-- 	             Unlock Trials and infinitely scaling Mastery Trials!
-- 	================================================================================
-- ]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local PlayerDataManager = require(Services:WaitForChild("Core"):WaitForChild("PlayerDataManager"))
local CraftingManager = require(Services:WaitForChild("Economy"):WaitForChild("CraftingManager"))
local BotAI = require(script.Parent:WaitForChild("AI"):WaitForChild("BotAI"))

local ArenaManager = {}

local TRIAL_WEAPONS = {
	["Warrior"] = "VoidSword",
	["Mage"]    = "VoidStaff",
	["Paladin"] = "VoidShield",
	["Archer"]  = "VoidBow",
	["Healer"]  = "HolyBook"
}

local ActiveTrials = {}

function ArenaManager.StartTrial(player, trialClass)
	if ActiveTrials[player] then return false, "You are already in a trial!" end
	if not TRIAL_WEAPONS[trialClass] then return false, "No trial exists for this class." end
	
	local profile = PlayerDataManager.GetProfile(player)
	if not profile then return false, "Data loading..." end

	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then return false, "Character not found!" end

	-- Determine Trial Type
	local isMasteryTrial = profile.Data.UnlockedClasses[trialClass] == true
	local currentMastery = profile.Data.ClassMastery[trialClass] or 0

	ActiveTrials[player] = true
	local originalPosition = character.HumanoidRootPart.CFrame
	local arenaSpawn = Workspace:FindFirstChild("ArenaSpawn", true)
	
	if arenaSpawn then
		character.HumanoidRootPart.CFrame = arenaSpawn.CFrame + Vector3.new(0, 5, 0)
	else
		warn("[ArenaManager] Missing 'ArenaSpawn' part in Workspace!")
	end

	-- Strip and Equip Trial Weapon
	local targetToolName = TRIAL_WEAPONS[trialClass]
	for _, tool in ipairs(player.Backpack:GetChildren()) do tool:Destroy() end
	local equippedTool = character:FindFirstChildOfClass("Tool")
	if equippedTool then equippedTool:Destroy() end

	local weaponTemplate = ReplicatedStorage:FindFirstChild(targetToolName)
	if weaponTemplate then
		local trialWeapon = weaponTemplate:Clone()
		trialWeapon.Parent = player.Backpack
	end

	-- Execute the Combat Spawner
	ArenaManager.SpawnTrialBots(player, trialClass, originalPosition, isMasteryTrial, currentMastery)
	
	if isMasteryTrial then
		return true, "Mastery Trial Level " .. (currentMastery + 1) .. " Started!"
	else
		return true, "Unlock Trial Started! Defeat the bots!"
	end
end

function ArenaManager.SpawnTrialBots(player, trialClass, originalPosition, isMasteryTrial, currentMastery)
	-- DYNAMIC SCALING MATH
	local botsToKill = 5
	local botStats = { Health = 80, Damage = 5, Speed = 12 }
	
	if isMasteryTrial then
		-- Every level adds +2 bots, +40 Health, and +2 Damage per tick!
		botsToKill = 5 + (currentMastery * 2)
		botStats.Health = 80 + (currentMastery * 40)
		botStats.Damage = 5 + (currentMastery * 2)
		botStats.Speed = math.clamp(12 + (currentMastery * 0.5), 12, 22) -- Caps speed so they don't break physics
	end
	
	local botsKilled = 0
	local arenaSpawn = Workspace:FindFirstChild("ArenaSpawn", true)
	local centerPosition = arenaSpawn and arenaSpawn.Position or Vector3.new(0, 0, 0)
	
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local playerDeathConnection
	local activeBotsList = {}
	
	local function cleanupTrialConnections(completedSuccessfully)
		if playerDeathConnection then playerDeathConnection:Disconnect() end
		for _, bot in ipairs(activeBotsList) do
			if bot and bot.Parent then bot:Destroy() end
		end
		if not completedSuccessfully then
			ArenaManager.EndTrial(player, trialClass, false, originalPosition, isMasteryTrial)
		end
	end
	
	if humanoid then
		playerDeathConnection = humanoid.Died:Connect(function()
			cleanupTrialConnections(false)
		end)
	end

	for i = 1, botsToKill do
		local angle = (i / botsToKill) * math.pi * 2
		local spawnOffset = Vector3.new(math.cos(angle) * 35, 2, math.sin(angle) * 35)
		local botCFrame = CFrame.new(centerPosition + spawnOffset)
		
		local bot = BotAI.SpawnBot(botCFrame, player, botStats, function()
			botsKilled += 1
			if botsKilled >= botsToKill then
				if playerDeathConnection then playerDeathConnection:Disconnect() end
				ArenaManager.EndTrial(player, trialClass, true, originalPosition, isMasteryTrial)
			end
		end)
		
		if bot then table.insert(activeBotsList, bot) end
	end
end

function ArenaManager.EndTrial(player, trialClass, isVictory, originalPosition, isMasteryTrial)
	ActiveTrials[player] = nil
	
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		character.HumanoidRootPart.CFrame = originalPosition
	end
	
	if isVictory then
		if isMasteryTrial then
			local _, newLevel = PlayerDataManager.LevelUpMastery(player, trialClass)
			print(player.Name .. " reached Mastery Level " .. newLevel .. " for " .. trialClass .. "!")
		else
			PlayerDataManager.UnlockClass(player, trialClass)
			print(player.Name .. " successfully unlocked " .. trialClass .. "!")
		end
	else
		print(player.Name .. " failed the trial.")
	end
	
	CraftingManager.ApplyGearStats(player)
end

function ArenaManager.Init()
	local arenaAction = Instance.new("RemoteFunction")
	arenaAction.Name = "ArenaAction"
	arenaAction.Parent = ReplicatedStorage
	
	arenaAction.OnServerInvoke = function(player, action, targetClass)
		if action == "StartTrial" then
			return ArenaManager.StartTrial(player, targetClass)
		end
	end
end

return ArenaManager
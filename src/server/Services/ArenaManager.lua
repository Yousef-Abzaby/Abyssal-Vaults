-- [[
-- 	================================================================================
-- 	FILE: ArenaManager.lua
-- 	DESCRIPTION: Manages Class Trials. Handles teleporting players to the arena,
-- 	             equipping temporary trial weapons, spawning bots, and unlocking
-- 	             classes upon victory.
-- 	================================================================================
-- ]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))
local CraftingManager = require(script.Parent:WaitForChild("CraftingManager"))
local BotAI = require(script.Parent:WaitForChild("BotAI"))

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
	if profile.Data.UnlockedClasses[trialClass] then return false, "You have already unlocked this class!" end

	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then return false, "Character not found!" end

	ActiveTrials[player] = true
	local originalPosition = character.HumanoidRootPart.CFrame

	-- FIXED: Added ', true' to recursively search inside your ClassArena model!
	local arenaSpawn = Workspace:FindFirstChild("ArenaSpawn", true)
	
	if arenaSpawn then
		character.HumanoidRootPart.CFrame = arenaSpawn.CFrame + Vector3.new(0, 5, 0)
	else
		warn("[ArenaManager] Missing 'ArenaSpawn' part in Workspace! Check your spelling.")
	end

	local targetToolName = TRIAL_WEAPONS[trialClass]
	for _, tool in ipairs(player.Backpack:GetChildren()) do tool:Destroy() end
	local equippedTool = character:FindFirstChildOfClass("Tool")
	if equippedTool then equippedTool:Destroy() end

	local weaponTemplate = ReplicatedStorage:FindFirstChild(targetToolName)
	if weaponTemplate then
		local trialWeapon = weaponTemplate:Clone()
		trialWeapon.Parent = player.Backpack
	end

	ArenaManager.SpawnTrialBots(player, trialClass, originalPosition)
	
	return true, "Trial Started! Defeat the bots using your new weapon!"
end

function ArenaManager.SpawnTrialBots(player, trialClass, originalPosition)
	local botsToKill = 5
	local botsKilled = 0
	
	-- FIXED: Added ', true' here as well so the bots know where to spawn!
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
			ArenaManager.EndTrial(player, trialClass, false, originalPosition)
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
		
		local bot = BotAI.SpawnBot(botCFrame, player, function()
			botsKilled += 1
			if botsKilled >= botsToKill then
				if playerDeathConnection then playerDeathConnection:Disconnect() end
				ArenaManager.EndTrial(player, trialClass, true, originalPosition)
			end
		end)
		
		if bot then table.insert(activeBotsList, bot) end
	end
end

function ArenaManager.EndTrial(player, trialClass, isVictory, originalPosition)
	ActiveTrials[player] = nil
	
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		character.HumanoidRootPart.CFrame = originalPosition
	end
	
	if isVictory then
		PlayerDataManager.UnlockClass(player, trialClass)
		CraftingManager.ApplyGearStats(player)
		print(player.Name .. " successfully unlocked the " .. trialClass .. " class!")
	else
		CraftingManager.ApplyGearStats(player)
		print(player.Name .. " failed the trial.")
	end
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
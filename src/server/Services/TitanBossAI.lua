--[[
	================================================================================
	FILE: TitanBossAI.lua
	DESCRIPTION: Server-side logic for the Titan Boss. 
	             Features an MMO-style Threat/Aggro system, dynamic target 
	             switching, attack telegraphing, and integration with the 
	             player blocking/parrying mechanics.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local AchievementManager = require(script.Parent:WaitForChild("AchievementManager"))

local TitanBossAI = {}

-- // CONSTANTS & BALANCING \\ --
local BASE_DAMAGE = 40
local ATTACK_RANGE = 12
local ATTACK_COOLDOWN = 2.5
local PARRY_WINDOW = 0.3

local COLOR_TELEGRAPH = Color3.fromRGB(255, 50, 50) -- Aggro Red
local COLOR_IDLE = Color3.fromRGB(163, 162, 165) -- Default Grey


-- // CORE LOGIC \\ --

--[[
	Initializes the artificial intelligence loop for the boss.
	@param boss (Model) - The physical 3D model of the Titan in the workspace.
]]
function TitanBossAI.StartBrain(boss)
	local humanoid = boss:WaitForChild("Humanoid")
	local rootPart = boss:WaitForChild("HumanoidRootPart")

	-- ==========================================
	-- THREAT (AGGRO) SYSTEM
	-- ==========================================
	-- Tracks which players are dealing the most damage to the boss.
	local threatTable = {}

	-- Listen for damage taken to update the threat table dynamically
	humanoid.HealthChanged:Connect(function(newHealth)
		local tag = humanoid:FindFirstChild("creator")
		if tag and tag.Value then
			local attacker = tag.Value
			
			-- Initialize the player in the table if they aren't there yet
			if not threatTable[attacker] then
				threatTable[attacker] = 0
			end
			
			-- Every time a player damages the boss, their threat increases.
			-- This forces the boss to attack the highest DPS players first!
			threatTable[attacker] += 10 
		end
	end)

	-- Evaluates the threat table to find the most dangerous player
	local function getHighestThreatTarget()
		local highestThreat = 0
		local bestTarget = nil

		for player, threat in pairs(threatTable) do
			-- Ensure the player is still in the game and currently alive
			if player and player.Character and player.Character:FindFirstChild("Humanoid") then
				local targetHum = player.Character.Humanoid
				
				if targetHum.Health > 0 then
					if threat > highestThreat then
						highestThreat = threat
						bestTarget = player.Character
					end
				else
					-- Remove dead players from the threat table so the boss stops camping their corpse
					threatTable[player] = nil 
				end
			end
		end

		return bestTarget
	end

	-- ==========================================
	-- BOSS COMBAT LOOP
	-- ==========================================
	-- CRITICAL FIX: Wrapped in task.spawn so it doesn't freeze the script that spawns the boss!
	task.spawn(function()
		while task.wait(0.5) do
			-- Terminate the loop if the boss dies
			if humanoid.Health <= 0 then break end

			-- PHASE 1: TARGET SELECTION
			local target = getHighestThreatTarget()

			-- Fallback: If no one has aggro (e.g., boss just spawned), find the nearest player
			if not target then
				local closestDist = math.huge
				
				for _, player in ipairs(game.Players:GetPlayers()) do
					local char = player.Character
					if char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChild("Humanoid").Health > 0 then
						local dist = (char.HumanoidRootPart.Position - rootPart.Position).Magnitude
						
						-- 100-stud maximum aggro radius
						if dist < closestDist and dist < 100 then 
							closestDist = dist
							target = char
						end
					end
				end
			end

			-- PHASE 2: PATHFINDING & COMBAT
			if target then
				humanoid:MoveTo(target.HumanoidRootPart.Position)
				local dist = (target.HumanoidRootPart.Position - rootPart.Position).Magnitude

				if dist <= ATTACK_RANGE then
					
					-- TELEGRAPH: Warn players of incoming heavy attack
					for _, part in ipairs(boss:GetChildren()) do
						if part:IsA("BasePart") then part.Color = COLOR_TELEGRAPH end
					end

					-- Wind-up time gives players a chance to block or dodge
					task.wait(0.5) 

					-- PHASE 3: DAMAGE RESOLUTION
					local newDist = (target.HumanoidRootPart.Position - rootPart.Position).Magnitude
					
					-- Ensure target didn't escape and boss is still alive before striking
					if newDist <= ATTACK_RANGE and humanoid.Health > 0 then
						local targetHumanoid = target:FindFirstChild("Humanoid")
						local isBlocking = target:GetAttribute("IsBlocking")
						local blockStartTime = target:GetAttribute("BlockStartTime") or 0
						local timeSinceBlock = os.clock() - blockStartTime

						if isBlocking then
							if timeSinceBlock <= PARRY_WINDOW then
								-- STATE: PERFECT PARRY
								print("BOSS PARRIED BY", target.Name)
								
								-- Boss takes recoil damage for being parried
								humanoid:TakeDamage(BASE_DAMAGE * 0.5)

								local targetPlayer = game.Players:GetPlayerFromCharacter(target)
								if targetPlayer then
									AchievementManager.Award(targetPlayer, "Untouchable")
								end

								-- Stun the boss for 2 seconds after being parried
								task.wait(2) 
							else
								-- STATE: NORMAL BLOCK (50% Damage)
								targetHumanoid:TakeDamage(BASE_DAMAGE * 0.5)
							end
						else
							-- STATE: CLEAN HIT (100% Damage)
							targetHumanoid:TakeDamage(BASE_DAMAGE)
						end
					end

					-- Reset visual state to idle
					for _, part in ipairs(boss:GetChildren()) do
						if part:IsA("BasePart") then part.Color = COLOR_IDLE end
					end

					task.wait(ATTACK_COOLDOWN)
				end
			end
		end

		-- ==========================================
		-- BOSS DEATH & LOOT DISTRIBUTION
		-- ==========================================
		print("BOSS DEFEATED!")
		
		-- Distribute rewards to everyone who contributed to the kill
		for player, threat in pairs(threatTable) do
			if player then
				print(player.Name .. " helped kill the boss! Giving them rewards...")
				
				-- TODO: Hook up your PlayerDataManager or EconomyManager here!
				-- Example: PlayerDataManager.AddVoidCrystals(player, 5)
				-- Example: PlayerDataManager.AddCash(player, 50000)
			end
		end
		
		-- Allow time for a death animation or particle effect before deleting the model
		task.wait(3)
		boss:Destroy()
	end)
end

return TitanBossAI
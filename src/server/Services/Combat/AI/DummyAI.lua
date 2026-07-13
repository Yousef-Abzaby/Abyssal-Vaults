--[[
	================================================================================
	FILE: DummyAI.lua
	DESCRIPTION: Server-side logic for the Training Dummy NPC. 
	             Handles target acquisition, pathfinding, attack telegraphing, 
	             and interaction with the player's blocking/parrying system.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local AchievementManager = require(Services:WaitForChild("Progression"):WaitForChild("AchievementManager"))

local DummyAI = {}

-- // CONSTANTS & BALANCING \\ --
local DAMAGE = 20
local ATTACK_RANGE = 6 
local ATTACK_COOLDOWN = 3 
local PARRY_WINDOW = 0.3 

local COLOR_TELEGRAPH = Color3.fromRGB(255, 50, 50) -- Aggro Red
local COLOR_IDLE = Color3.fromRGB(163, 162, 165) -- Default Grey
local COLOR_SPARK = Color3.fromRGB(50, 200, 255) -- Parry Blue


-- // CORE LOGIC \\ --

--[[
	Initializes the artificial intelligence loop for a specific physical dummy.
	@param dummy (Model) - The physical 3D model of the dummy in the workspace.
]]
function DummyAI.StartBrain(dummy)
	local humanoid = dummy:WaitForChild("Humanoid")
	local rootPart = dummy:WaitForChild("HumanoidRootPart")

	-- ==========================================
	-- MAIN AI LOOP
	-- ==========================================
	-- Wrapping this in task.spawn creates a separate thread. If we didn't do this, 
	-- the 'while' loop would permanently freeze whatever server script called StartBrain()!
	task.spawn(function()
		
		-- Polling interval: Evaluates the environment twice a second
		while task.wait(0.5) do 
			local target = nil
			local closestDist = math.huge

			-- ------------------------------------------
			-- PHASE 1: TARGET ACQUISITION
			-- ------------------------------------------
			-- Iterate through all actual players (ignoring other NPCs) to find the nearest valid target.
			for _, player in ipairs(game.Players:GetPlayers()) do
				local char = player.Character
				if char and char:FindFirstChild("HumanoidRootPart") then
					local enemyHumanoid = char:FindFirstChild("Humanoid")
					
					-- Ensure the target is actually alive
					if enemyHumanoid and enemyHumanoid.Health > 0 then
						-- Calculate spatial distance using vector Magnitude
						local dist = (char.HumanoidRootPart.Position - rootPart.Position).Magnitude
						if dist < closestDist then
							closestDist = dist
							target = char
						end
					end
				end
			end

			-- ------------------------------------------
			-- PHASE 2: PATHFINDING & COMBAT
			-- ------------------------------------------
			if target then
				-- Command the dummy to walk towards the target
				humanoid:MoveTo(target.HumanoidRootPart.Position)

				if closestDist <= ATTACK_RANGE then
					
					-- TELEGRAPH: Visually warn the player that an attack is coming
					for _, part in ipairs(dummy:GetChildren()) do
						if part:IsA("BasePart") then
							part.Color = COLOR_TELEGRAPH 
						end
					end

					-- Wind-up delay gives the player a brief window to react and raise their shield
					task.wait(0.4) 

					-- Re-evaluate distance: The player might have dashed away during the wind-up
					local newDist = (target.HumanoidRootPart.Position - rootPart.Position).Magnitude
					
					if newDist <= ATTACK_RANGE then
						local targetHumanoid = target:FindFirstChild("Humanoid")

						-- Read the player's defensive state attributes
						local isBlocking = target:GetAttribute("IsBlocking")
						local blockStartTime = target:GetAttribute("BlockStartTime") or 0
						
						-- Compare current server time against the exact millisecond the block started
						local timeSinceBlock = os.clock() - blockStartTime

						-- ------------------------------------------
						-- PHASE 3: DAMAGE RESOLUTION
						-- ------------------------------------------
						if isBlocking then
							if timeSinceBlock <= PARRY_WINDOW then
								-- STATE: PERFECT PARRY
								print("DUMMY: Player Parried! Attempting to find player data...")
								
								-- The dummy takes recoil damage for being parried
								humanoid:TakeDamage(DAMAGE * 0.25) 

								local targetPlayer = game.Players:GetPlayerFromCharacter(target)
								
								if targetPlayer then
									print("DUMMY: Awarding achievement to", targetPlayer.Name)
									AchievementManager.Award(targetPlayer, "Untouchable")
								else
									warn("DUMMY ERROR: Could not link the parrying model to a real player!")
								end

								-- Visual Feedback: Parry Spark
								local spark = Instance.new("Part")
								spark.Size = Vector3.new(3, 3, 3)
								spark.Color = COLOR_SPARK
								spark.Material = Enum.Material.Neon
								spark.Anchored = true
								spark.CanCollide = false
								spark.Position = target.HumanoidRootPart.Position
								spark.Parent = workspace
								
								task.delay(0.1, function() spark:Destroy() end)
							else
								-- STATE: NORMAL BLOCK (50% Damage)
								print("DUMMY: Player Blocked!")
								targetHumanoid:TakeDamage(DAMAGE * 0.5)
							end
						else
							-- STATE: CLEAN HIT (100% Damage)
							print("DUMMY: Clean Hit!")
							targetHumanoid:TakeDamage(DAMAGE)
						end
					end

					-- Reset dummy visual state back to idle
					for _, part in ipairs(dummy:GetChildren()) do
						if part:IsA("BasePart") then
							part.Color = COLOR_IDLE
						end
					end

					-- Enforce the attack cooldown before allowing the next strike
					task.wait(ATTACK_COOLDOWN)
				end
			end
		end
	end)
end

return DummyAI
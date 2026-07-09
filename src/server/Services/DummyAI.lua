-- DummyAI.lua
local DummyAI = {}

function DummyAI.StartBrain(dummy)
	local humanoid = dummy:WaitForChild("Humanoid")
	local rootPart = dummy:WaitForChild("HumanoidRootPart")

	-- Updated to relative path so it finds it in the Services folder!
	local AchievementManager = require(script.Parent:WaitForChild("AchievementManager"))

	local DAMAGE = 20
	local ATTACK_RANGE = 6 
	local ATTACK_COOLDOWN = 3 
	local PARRY_WINDOW = 0.3 

	-- ==========================================
	-- DUMMY AI LOOP
	-- ==========================================
	-- We put it in a coroutine/spawn so it doesn't yield other server scripts!
	task.spawn(function()
		while task.wait(0.5) do 
			local target = nil
			local closestDist = math.huge

			-- 1. Find the nearest living player
			for _, player in ipairs(game.Players:GetPlayers()) do
				local char = player.Character
				if char and char:FindFirstChild("HumanoidRootPart") then
					local enemyHumanoid = char:FindFirstChild("Humanoid")
					if enemyHumanoid and enemyHumanoid.Health > 0 then
						local dist = (char.HumanoidRootPart.Position - rootPart.Position).Magnitude
						if dist < closestDist then
							closestDist = dist
							target = char
						end
					end
				end
			end

			-- 2. Move to target and attack if close enough
			if target then
				humanoid:MoveTo(target.HumanoidRootPart.Position)

				if closestDist <= ATTACK_RANGE then
					-- TELEGRAPH THE ATTACK! 
					for _, part in ipairs(dummy:GetChildren()) do
						if part:IsA("BasePart") then
							part.Color = Color3.fromRGB(255, 50, 50) 
						end
					end

					task.wait(0.4) 

					-- Re-check distance
					local newDist = (target.HumanoidRootPart.Position - rootPart.Position).Magnitude
					if newDist <= ATTACK_RANGE then
						local targetHumanoid = target:FindFirstChild("Humanoid")

						local isBlocking = target:GetAttribute("IsBlocking")
						local blockStartTime = target:GetAttribute("BlockStartTime") or 0
						local timeSinceBlock = os.clock() - blockStartTime

						if isBlocking then
							if timeSinceBlock <= PARRY_WINDOW then
								-- PERFECT PARRY
								print("DUMMY: Player Parried! Attempting to find player data...")
								humanoid:TakeDamage(DAMAGE * 0.25) 

								local targetPlayer = game.Players:GetPlayerFromCharacter(target)
								
								if targetPlayer then
									print("DUMMY: Awarding achievement to", targetPlayer.Name)
									AchievementManager.Award(targetPlayer, "Untouchable")
								else
									warn("DUMMY ERROR: Could not link the parrying model to a real player!")
								end

								-- Blue Spark
								local spark = Instance.new("Part")
								spark.Size = Vector3.new(3, 3, 3)
								spark.Color = Color3.fromRGB(50, 200, 255)
								spark.Material = Enum.Material.Neon
								spark.Anchored = true
								spark.CanCollide = false
								spark.Position = target.HumanoidRootPart.Position
								spark.Parent = workspace
								task.delay(0.1, function() spark:Destroy() end)
							else
								-- NORMAL BLOCK
								print("DUMMY: Player Blocked!")
								targetHumanoid:TakeDamage(DAMAGE * 0.5)
							end
						else
							-- CLEAN HIT
							print("DUMMY: Clean Hit!")
							targetHumanoid:TakeDamage(DAMAGE)
						end
					end

					-- Reset Dummy Color to grey
					for _, part in ipairs(dummy:GetChildren()) do
						if part:IsA("BasePart") then
							part.Color = Color3.fromRGB(163, 162, 165)
						end
					end

					task.wait(ATTACK_COOLDOWN)
				end
			end
		end
	end)
end

return DummyAI
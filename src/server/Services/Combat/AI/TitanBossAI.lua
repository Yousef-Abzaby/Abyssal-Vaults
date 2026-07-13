--[[
	================================================================================
	FILE: TitanBossAI.lua
	DESCRIPTION: Server-side logic for the Titan Boss.
	             Now features a Minion Summoning ability in Phase 2 that utilizes 
	             the Training Dummy AI we built previously!
	================================================================================
]]

-- // DEPENDENCIES \\ --
local TweenService = game:GetService("TweenService")
local ServerStorage = game:GetService("ServerStorage")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local AchievementManager = require(game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services"):WaitForChild("Progression"):WaitForChild("AchievementManager"))
local DummyAI = require(script.Parent:WaitForChild("DummyAI")) -- Imports the Dummy Brain!
local TeleportManager = require(Services:WaitForChild("Core"):WaitForChild("TeleportManager"))

-- // CLASS DEFINITION \\ --
local TitanBoss = {}
TitanBoss.__index = TitanBoss

function TitanBoss.new(bossModel)
	local self = setmetatable({}, TitanBoss)
	
	-- Physical References
	self.Model = bossModel
	self.Humanoid = bossModel:WaitForChild("Humanoid")
	self.RootPart = bossModel:WaitForChild("HumanoidRootPart")
	
	-- Basic Combat Stats
	self.BaseDamage = 40
	self.AttackRange = 12
	self.AttackCooldown = 2.5
	self.ParryWindow = 0.3
	
	-- Special Attack 1: Ground Slam 
	self.SlamDamage = 60
	self.SlamRadius = 25
	self.SlamCooldown = 10 
	self.LastSlamTime = 0
	
	-- Special Attack 2: Cataclysm 
	self.UltimateDamage = 120 
	self.UltimateRadius = 200 
	self.UltimateCooldown = 20
	self.LastUltimateTime = 0
	
	-- Special Attack 3: Minion Summon (Phase 2 Only)
	self.SummonCooldown = 25
	self.LastSummonTime = 0
	self.MinionsToSpawn = 3
	
	-- AI State & Phases
	self.ThreatTable = {}
	self.IsDead = false
	self.Phase2Active = false
	
	-- Visual Themes
	self.ColorTelegraph = Color3.fromRGB(255, 50, 50)  -- Red (Melee)
	self.ColorSlam = Color3.fromRGB(255, 125, 0)       -- Orange (Slam)
	self.ColorUltimate = Color3.fromRGB(150, 0, 255)   -- Purple (Cataclysm)
	self.ColorSummon = Color3.fromRGB(50, 255, 50)     -- Green (Summoning)
	self.ColorIdle = Color3.fromRGB(163, 162, 165)     -- Grey
	
	-- Initialize Listeners
	self:BindDamageListener()
	
	return self
end


-- // CLASS METHODS \\ --

function TitanBoss:BindDamageListener()
	self.Humanoid.HealthChanged:Connect(function(newHealth)
		local tag = self.Humanoid:FindFirstChild("creator")
		if tag and tag.Value then
			local attacker = tag.Value
			if not self.ThreatTable[attacker] then
				self.ThreatTable[attacker] = 0
			end
			self.ThreatTable[attacker] += 10 
		end
	end)
end

function TitanBoss:GetTarget()
	local highestThreat = 0
	local bestTarget = nil

	for player, threat in pairs(self.ThreatTable) do
		if player and player.Character and player.Character:FindFirstChild("Humanoid") then
			local targetHum = player.Character.Humanoid
			if targetHum.Health > 0 then
				if threat > highestThreat then
					highestThreat = threat
					bestTarget = player.Character
				end
			else
				self.ThreatTable[player] = nil 
			end
		end
	end

	if bestTarget then return bestTarget end

	local closestDist = 200
	for _, player in ipairs(game.Players:GetPlayers()) do
		local char = player.Character
		if char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChild("Humanoid").Health > 0 then
			local dist = (char.HumanoidRootPart.Position - self.RootPart.Position).Magnitude
			if dist < closestDist then 
				closestDist = dist
				bestTarget = char
			end
		end
	end

	return bestTarget
end

function TitanBoss:SetColor(targetColor)
	for _, part in ipairs(self.Model:GetChildren()) do
		if part:IsA("BasePart") then part.Color = targetColor end
	end
end

--[[
	PHASE 2 ENRAGE
]]
function TitanBoss:EnterPhase2()
	self.Phase2Active = true
	print("TITAN HAS ENTERED PHASE 2!")
	
	self:SetColor(self.ColorUltimate)
	task.wait(2)
	
	self.Humanoid.WalkSpeed = 22 
	self.AttackCooldown = 1.5 
	
	self.ColorIdle = Color3.fromRGB(80, 80, 80)
	self:SetColor(self.ColorIdle)
end

--[[
	ATTACK 1: The Standard Melee Strike
]]
function TitanBoss:BasicAttack(target)
	self.Humanoid:MoveTo(self.RootPart.Position)
	self:SetColor(self.ColorTelegraph)
	task.wait(0.5) 
	
	local newDist = (target.HumanoidRootPart.Position - self.RootPart.Position).Magnitude
	if newDist > self.AttackRange or self.Humanoid.Health <= 0 then
		self:SetColor(self.ColorIdle)
		return
	end

	local targetHumanoid = target:FindFirstChild("Humanoid")
	local isBlocking = target:GetAttribute("IsBlocking")
	local blockStartTime = target:GetAttribute("BlockStartTime") or 0
	local timeSinceBlock = os.clock() - blockStartTime

	if isBlocking then
		if timeSinceBlock <= self.ParryWindow then
			self.Humanoid:TakeDamage(self.BaseDamage * 0.5) 
			local targetPlayer = game.Players:GetPlayerFromCharacter(target)
			if targetPlayer then AchievementManager.Award(targetPlayer, "Untouchable") end
			task.wait(2) 
		else
			targetHumanoid:TakeDamage(self.BaseDamage * 0.5)
		end
	else
		targetHumanoid:TakeDamage(self.BaseDamage)
	end

	self:SetColor(self.ColorIdle)
	task.wait(self.AttackCooldown)
end

--[[
	ATTACK 2: The Ground Slam (Mid-Range Un-parryable AoE)
]]
function TitanBoss:GroundSlam()
	self.Humanoid:MoveTo(self.RootPart.Position)
	self.LastSlamTime = os.clock()
	self:SetColor(self.ColorSlam)
	task.wait(1.2) 
	
	if self.Humanoid.Health <= 0 then return end

	-- 1. MATH: Find the exact position of the floor (Boss's Feet)
	local hipOffset = self.Humanoid.HipHeight > 0 and self.Humanoid.HipHeight or 3
	local distanceToFloor = (self.RootPart.Size.Y / 2) + hipOffset
	local floorY = self.RootPart.Position.Y - distanceToFloor
	
	-- 2. Set wave thickness and position it perfectly on the ground
	local waveThickness = 2 -- 2 studs thick
	local spawnPosition = Vector3.new(self.RootPart.Position.X, floorY + (waveThickness / 2), self.RootPart.Position.Z)

	local shockwave = Instance.new("Part")
	shockwave.Position = spawnPosition
	shockwave.Anchored = true
	shockwave.CanCollide = false
	shockwave.Material = Enum.Material.Neon
	shockwave.Color = self.ColorSlam
	shockwave.Shape = Enum.PartType.Cylinder
	
	-- X is the thickness because the cylinder is rotated 90 degrees
	shockwave.Size = Vector3.new(waveThickness, 1, 1) 
	shockwave.Orientation = Vector3.new(0, 0, 90) 
	shockwave.Parent = workspace

	local tweenInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	
	-- Expand the radius (Y and Z) while keeping the thickness (X) at 2 studs
	local tween = TweenService:Create(shockwave, tweenInfo, {
		Size = Vector3.new(waveThickness, self.SlamRadius * 2, self.SlamRadius * 2),
		Transparency = 1
	})
	tween:Play()
	game.Debris:AddItem(shockwave, 0.5) 

	for _, player in ipairs(game.Players:GetPlayers()) do
		local char = player.Character
		if char and char:FindFirstChild("HumanoidRootPart") then
			local enemyHum = char:FindFirstChild("Humanoid")
			if enemyHum and enemyHum.Health > 0 then
				local dist = (char.HumanoidRootPart.Position - self.RootPart.Position).Magnitude
				if dist <= self.SlamRadius then
					enemyHum:TakeDamage(self.SlamDamage)
				end
			end
		end
	end

	self:SetColor(self.ColorIdle)
	task.wait(self.AttackCooldown)
end

--[[
	ATTACK 3: Cataclysm (Arena-Wide Ultimate)
	Players MUST jump over the ground wave to avoid this damage!
]]
function TitanBoss:ArenaSlam()
	self.Humanoid:MoveTo(self.RootPart.Position)
	self.LastUltimateTime = os.clock()
	self:SetColor(self.ColorUltimate)
	task.wait(3.0) 
	
	if self.Humanoid.Health <= 0 then return end

	-- 1. MATH: Find the exact position of the floor (Boss's Feet)
	local hipOffset = self.Humanoid.HipHeight > 0 and self.Humanoid.HipHeight or 3
	local distanceToFloor = (self.RootPart.Size.Y / 2) + hipOffset
	local floorY = self.RootPart.Position.Y - distanceToFloor
	
	-- 2. Set wave thickness and position it perfectly on the ground
	local waveThickness = 2 -- 2 studs thick
	local spawnPosition = Vector3.new(self.RootPart.Position.X, floorY + (waveThickness / 2), self.RootPart.Position.Z)

	local shockwave = Instance.new("Part")
	shockwave.Position = spawnPosition
	shockwave.Anchored = true
	shockwave.CanCollide = false
	shockwave.Material = Enum.Material.Neon
	shockwave.Color = self.ColorUltimate
	shockwave.Shape = Enum.PartType.Cylinder
	
	shockwave.Size = Vector3.new(waveThickness, 1, 1) 
	shockwave.Orientation = Vector3.new(0, 0, 90) 
	shockwave.Parent = workspace

	local tweenInfo = TweenInfo.new(0.6, Enum.EasingStyle.Linear)
	local tween = TweenService:Create(shockwave, tweenInfo, {
		Size = Vector3.new(waveThickness, self.UltimateRadius * 2, self.UltimateRadius * 2),
		Transparency = 1
	})
	tween:Play()
	game.Debris:AddItem(shockwave, 0.6) 

	for _, player in ipairs(game.Players:GetPlayers()) do
		local char = player.Character
		if char and char:FindFirstChild("HumanoidRootPart") then
			local enemyHum = char:FindFirstChild("Humanoid")
			if enemyHum and enemyHum.Health > 0 then
				local hrp = char.HumanoidRootPart
				local dist = (hrp.Position - self.RootPart.Position).Magnitude
				
				if dist <= self.UltimateRadius then
					-- HITBOX UPDATE: Check if the player actually jumped!
					-- If the player's root part (hips) is less than 5 studs above the floor, they get hit.
					if hrp.Position.Y < (floorY + 5) then
						enemyHum:TakeDamage(self.UltimateDamage)
					else
						print(player.Name .. " successfully jumped over the Cataclysm!")
					end
				end
			end
		end
	end

	self:SetColor(self.ColorIdle)
	task.wait(self.AttackCooldown)
end

--[[
	ATTACK 4: Summon Minions (Phase 2 Only)
]]
function TitanBoss:SummonMinions()
	self.Humanoid:MoveTo(self.RootPart.Position)
	self.LastSummonTime = os.clock()
	self:SetColor(self.ColorSummon)
	
	-- Brief wind-up so players know what is happening
	task.wait(1.5) 
	
	if self.Humanoid.Health <= 0 then return end
	
	print("TITAN SUMMONS MINIONS!")
	
	-- Look for the Dummy Template in ServerStorage
	local dummyTemplate = ServerStorage:FindFirstChild("TrainingDummy")
	
	if not dummyTemplate then
		warn("[TitanBossAI] Could not find 'TrainingDummy' in ServerStorage! Summon failed.")
		self:SetColor(self.ColorIdle)
		return
	end
	
	-- Radial math to spawn the minions in a perfect circle around the boss
	for i = 1, self.MinionsToSpawn do
		local minion = dummyTemplate:Clone()
		
		-- Calculate 360 degree spacing
		local angle = (math.pi * 2 / self.MinionsToSpawn) * i
		
		-- Place them exactly 12 studs away from the boss's center
		local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * 12 
		
		minion:PivotTo(self.RootPart.CFrame * CFrame.new(offset))
		minion.Parent = workspace
		
		-- Jump-start the AI for each individual minion!
		-- Wrapped in task.spawn so if one errors, it doesn't break the others or the boss.
		task.spawn(function()
			DummyAI.StartBrain(minion)
		end)
	end
	
	self:SetColor(self.ColorIdle)
	task.wait(self.AttackCooldown)
end

--[[
	AI Decision Logic
]]
function TitanBoss:ChooseAttack(target)
	local currentTime = os.clock()
	
	-- Calculate the distance once at the start so all attacks can read it
	local dist = (target.HumanoidRootPart.Position - self.RootPart.Position).Magnitude
	
	-- PHASE 2 PRIORITY LIST
	if self.Phase2Active then
		-- 1. Ultimate
		if (currentTime - self.LastUltimateTime) >= self.UltimateCooldown then
			self:ArenaSlam()
			return
		end
		
		-- 2. Minion Summon
		if (currentTime - self.LastSummonTime) >= self.SummonCooldown then
			self:SummonMinions()
			return
		end
	end
	
	-- 3. Mid-Range AoE
	if (currentTime - self.LastSlamTime) >= self.SlamCooldown then
		-- INTELLIGENCE CHECK: Only slam if the player is within 35 studs!
		-- (Since the slam radius is 25, this gives a little bit of leeway to catch them running)
		if dist <= (self.SlamRadius + 10) then
			self:GroundSlam()
			return
		end
	end
	
	-- 4. Basic Melee
	if dist <= self.AttackRange then
		self:BasicAttack(target)
	end
end

function TitanBoss:Die()
	self.IsDead = true
	print("BOSS DEFEATED!")
	
	for player, threat in pairs(self.ThreatTable) do
		if player then
			print(player.Name .. " helped kill the boss! Giving them rewards...")
		end
	end
	
	TeleportManager.ShowExitPortal()

	task.wait(3)
	self.Model:Destroy()
end

function TitanBoss:Start()
	task.spawn(function()
		while task.wait(0.5) do
			if self.Humanoid.Health <= 0 then
				self:Die()
				break
			end
			
			if not self.Phase2Active and self.Humanoid.Health <= (self.Humanoid.MaxHealth * 0.5) then
				self:EnterPhase2()
			end

			local target = self:GetTarget()

			if target then
				self.Humanoid:MoveTo(target.HumanoidRootPart.Position)
				self:ChooseAttack(target)
			end
		end
	end)
end

-- // MODULE EXPORT \\ --
local TitanBossAI = {}

function TitanBossAI.StartBrain(bossModel)
	local titanInstance = TitanBoss.new(bossModel)
	titanInstance:Start()
end

return TitanBossAI
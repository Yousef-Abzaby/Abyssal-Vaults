--[[
	================================================================================
	FILE: DPSCalculator.server.lua
	DESCRIPTION: Turns a standard NPC into an indestructible Sparring Dummy. 
	             Calculates total damage and DPS, displaying it on a procedural UI.
	================================================================================
]]

-- // DEPENDENCIES & REFERENCES \\ --
local dummy = workspace:WaitForChild("SparringDummy")
local humanoid = dummy:WaitForChild("Humanoid")
local head = dummy:WaitForChild("Head")

-- // CONFIGURATION \\ --
local RESET_TIMER = 4.0 
local MAX_HEALTH = 10000000

humanoid.MaxHealth = MAX_HEALTH
humanoid.Health = MAX_HEALTH

-- // STATE TRACKING \\ --
local totalDamage = 0
local sessionStartTime = 0
local lastHitTime = 0
local inCombat = false

-- // PROCEDURAL UI SETUP \\ --
local statsGui = Instance.new("BillboardGui")
statsGui.Name = "StatsGui"
statsGui.Size = UDim2.new(0, 200, 0, 75)
statsGui.StudsOffset = Vector3.new(0, 3, 0)
statsGui.AlwaysOnTop = true
statsGui.Parent = head

local dpsLabel = Instance.new("TextLabel")
dpsLabel.Size = UDim2.new(1, 0, 0.5, 0)
dpsLabel.BackgroundTransparency = 1
dpsLabel.Text = "DPS: 0"
dpsLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
dpsLabel.Font = Enum.Font.GothamBlack
dpsLabel.TextScaled = true
dpsLabel.Parent = statsGui

local damageLabel = Instance.new("TextLabel")
damageLabel.Size = UDim2.new(1, 0, 0.5, 0)
damageLabel.Position = UDim2.new(0, 0, 0.5, 0)
damageLabel.BackgroundTransparency = 1
damageLabel.Text = "Total DMG: 0"
damageLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
damageLabel.Font = Enum.Font.GothamBold
damageLabel.TextScaled = true
damageLabel.Parent = statsGui

-- // CORE LOGIC \\ --
local function resetSession()
	inCombat = false
	totalDamage = 0
	sessionStartTime = 0
	
	dpsLabel.Text = "DPS: 0"
	damageLabel.Text = "Total DMG: 0"
	humanoid.Health = MAX_HEALTH
end

humanoid.HealthChanged:Connect(function(currentHealth)
	if currentHealth >= MAX_HEALTH then return end
	
	local damageTaken = MAX_HEALTH - currentHealth
	humanoid.Health = MAX_HEALTH
	
	if damageTaken > 0 then
		local currentTime = os.clock()
		lastHitTime = currentTime
		
		if not inCombat then
			inCombat = true
			sessionStartTime = currentTime
			totalDamage = damageTaken
		else
			totalDamage += damageTaken
		end
		
		local elapsedTime = currentTime - sessionStartTime
		local dps = 0
		
		if elapsedTime > 0 then
			dps = math.floor(totalDamage / elapsedTime)
		else
			dps = math.floor(totalDamage)
		end
		
		damageLabel.Text = "Total DMG: " .. math.floor(totalDamage)
		dpsLabel.Text = "DPS: " .. dps
	end
end)

task.spawn(function()
	while task.wait(0.5) do
		if inCombat then
			if (os.clock() - lastHitTime) >= RESET_TIMER then
				resetSession()
			end
		end
	end
end)
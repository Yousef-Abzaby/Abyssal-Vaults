--[[
	================================================================================
	FILE: BossHealthController.client.lua
	DESCRIPTION: Manages the dynamic Boss Health Bar UI. Constantly polls the 
	             workspace for the active boss entity and smoothly updates the 
	             visual representation of its health in real-time.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // UI REFERENCES \\ --
-- Connect to the physical GUI instantiated on the player's screen
local gui = playerGui:WaitForChild("BossHealthGui")
local mainFrame = gui:WaitForChild("MainFrame")
local fillBar = mainFrame:WaitForChild("FillBar")
local healthText = mainFrame:WaitForChild("HealthText")

-- Initialize UI State: Hide the overlay until the boss is actually detected
mainFrame.Visible = false

-- // CONSTANTS & CONFIGURATION \\ --
-- Defines the easing style for the health bar shrinking. Quad/Out creates a fast 
-- initial drop that smoothly decelerates, making hits feel impactful.
local SMOOTH_DROP_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- PERFORMANCE SAFEGUARD: Tracks the last recorded health value. 
-- Firing a new Tween every single frame will cause severe client lag. This ensures 
-- we only instantiate a Tween when the boss actually takes damage.
local lastKnownHealth = -1 

-- // CORE LOGIC \\ --

--[[
	RenderStepped fires every single frame, right before the screen is drawn.
	This is the optimal connection for UI tracking, as it guarantees the health bar 
	is perfectly synced with the player's monitor refresh rate without stuttering.
]]
RunService.RenderStepped:Connect(function()
	-- Attempt to locate the boss in the global workspace
	local boss = workspace:FindFirstChild("TitanBoss")

	if boss then
		local humanoid = boss:FindFirstChild("Humanoid")

		-- Ensure the boss is fully loaded and currently alive
		if humanoid and humanoid.Health > 0 then
			
			-- Reveal the UI if it isn't already visible
			if not mainFrame.Visible then
				mainFrame.Visible = true
			end

			-- Floor the values to prevent ugly decimals (e.g., 99.453 / 100) on the UI
			local currentHp = math.floor(humanoid.Health)
			local maxHp = math.floor(humanoid.MaxHealth)

			healthText.Text = currentHp .. " / " .. maxHp

			-- CACHE CHECK: Only trigger the animation logic if the health mathematically changed
			if currentHp ~= lastKnownHealth then
				lastKnownHealth = currentHp

				-- Calculate the percentage (0.0 to 1.0) for the UI Scale
				local healthPercent = currentHp / maxHp

				-- Tween the X Scale to the new percentage while leaving the Y Scale at 1 (100%)
				local shrinkAnimation = TweenService:Create(fillBar, SMOOTH_DROP_INFO, {
					Size = UDim2.new(healthPercent, 0, 1, 0)
				})
				
				shrinkAnimation:Play()
			end

		else
			-- Boss is dead: hide the UI
			mainFrame.Visible = false
		end
	else
		-- Boss does not exist in the workspace: hide the UI and reset the cache tracker
		mainFrame.Visible = false
		lastKnownHealth = -1
	end
end)

-- // ARENA VISIBILITY LOGIC \\ --
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local player = Players.LocalPlayer

-- Locate the center of the arena using the spawn node we created earlier
local teleportNodes = Workspace:WaitForChild("TeleportNodes")
local arenaCenter = teleportNodes:WaitForChild("ArenaSpawnLocation")

-- Since your arena is 400x400 studs, a radius of 250 safely covers the entire floor
local ARENA_RADIUS = 250 

-- A RenderStepped loop runs every single frame to check the player's location
RunService.RenderStepped:Connect(function()
	local character = player.Character
	
	if character and character:FindFirstChild("HumanoidRootPart") then
		local rootPart = character.HumanoidRootPart
		
		-- Calculate the distance between the player and the Arena Spawn
		local distance = (rootPart.Position - arenaCenter.Position).Magnitude
		
		-- Assuming your main UI reference is named 'gui' or 'bossGui'
		if distance <= ARENA_RADIUS then
			gui.Enabled = true
		else
			gui.Enabled = false
		end
	end
end)
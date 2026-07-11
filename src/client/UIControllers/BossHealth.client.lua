--[[
	================================================================================
	FILE: BossHealthController.client.lua
	DESCRIPTION: Manages the dynamic Boss Health Bar UI. Constantly polls the 
	             workspace for the active boss entity and smoothly updates the 
	             visual representation of its health in real-time. Also manages 
	             UI visibility based on player proximity to the arena.
	================================================================================
]]

-- // DEPENDENCIES & ENVIRONMENT \\ --
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Arena Setup
local teleportNodes = Workspace:WaitForChild("TeleportNodes")
local arenaCenter = teleportNodes:WaitForChild("ArenaSpawnLocation")
local ARENA_RADIUS = 250 

-- Animation & Tracking
local SMOOTH_DROP_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local lastKnownHealth = -1 

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("BossHealthGui")
if oldUI then 
    oldUI:Destroy() 
end

-- // PROCEDURAL UI SETUP \\ --
local gui = Instance.new("ScreenGui")
gui.Name = "BossHealthGui"
gui.ResetOnSpawn = false
gui.Enabled = false -- Starts hidden until they enter the arena
gui.Parent = playerGui

-- The dark container for the health bar
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0.5, 0, 0, 40) -- Takes up 50% of the top of the screen
mainFrame.AnchorPoint = Vector2.new(0.5, 0)
mainFrame.Position = UDim2.new(0.5, 0, 0.05, 0) -- Placed slightly down from the top edge
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.Visible = false
mainFrame.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 8)
mainCorner.Parent = mainFrame

local uiStroke = Instance.new("UIStroke")
uiStroke.Color = Color3.fromRGB(0, 0, 0)
uiStroke.Thickness = 3
uiStroke.Parent = mainFrame

-- The actual red health that shrinks
local fillBar = Instance.new("Frame")
fillBar.Name = "FillBar"
fillBar.Size = UDim2.new(1, 0, 1, 0)
fillBar.BackgroundColor3 = Color3.fromRGB(200, 50, 50) -- Aggressive Boss Red
fillBar.BorderSizePixel = 0
fillBar.Parent = mainFrame

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 8)
fillCorner.Parent = fillBar

-- The text displaying HP numbers
local healthText = Instance.new("TextLabel")
healthText.Name = "HealthText"
healthText.Size = UDim2.new(1, 0, 1, 0)
healthText.BackgroundTransparency = 1
healthText.Text = "0 / 0"
healthText.TextColor3 = Color3.fromRGB(255, 255, 255)
healthText.Font = Enum.Font.GothamBlack
healthText.TextScaled = true
healthText.Parent = mainFrame

local textStroke = Instance.new("UIStroke")
textStroke.Color = Color3.fromRGB(0, 0, 0)
textStroke.Thickness = 2
textStroke.Parent = healthText

-- Optional: A menacing title above the health bar
local titleText = Instance.new("TextLabel")
titleText.Name = "TitleText"
titleText.Size = UDim2.new(1, 0, 0.8, 0)
titleText.Position = UDim2.new(0, 0, -1, 0) -- Hovers directly above the bar
titleText.BackgroundTransparency = 1
titleText.Text = "TITAN BOSS"
titleText.TextColor3 = Color3.fromRGB(255, 100, 100)
titleText.Font = Enum.Font.GothamBlack
titleText.TextScaled = true
titleText.Parent = mainFrame

local titleStroke = Instance.new("UIStroke")
titleStroke.Color = Color3.fromRGB(0, 0, 0)
titleStroke.Thickness = 2
titleStroke.Parent = titleText


-- // CORE LOGIC \\ --

-- Unified RenderStepped loop for both Proximity and Health tracking
RunService.RenderStepped:Connect(function()
	-- 1. ARENA VISIBILITY LOGIC
	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		local rootPart = character.HumanoidRootPart
		local distance = (rootPart.Position - arenaCenter.Position).Magnitude
		
		if distance <= ARENA_RADIUS then
			gui.Enabled = true
		else
			gui.Enabled = false
			-- If they leave the arena, we skip the health math entirely for performance
			return 
		end
	end

	-- 2. BOSS HEALTH TRACKING LOGIC
	local boss = Workspace:FindFirstChild("TitanBoss")

	if boss then
		local humanoid = boss:FindFirstChild("Humanoid")

		if humanoid and humanoid.Health > 0 then
			if not mainFrame.Visible then
				mainFrame.Visible = true
			end

			local currentHp = math.floor(humanoid.Health)
			local maxHp = math.floor(humanoid.MaxHealth)

			healthText.Text = currentHp .. " / " .. maxHp

			if currentHp ~= lastKnownHealth then
				lastKnownHealth = currentHp

				-- Calculate percentage and Tween
				local healthPercent = currentHp / maxHp
				local shrinkAnimation = TweenService:Create(fillBar, SMOOTH_DROP_INFO, {
					Size = UDim2.new(healthPercent, 0, 1, 0)
				})
				
				shrinkAnimation:Play()
			end
		else
			mainFrame.Visible = false
		end
	else
		mainFrame.Visible = false
		lastKnownHealth = -1
	end
end)
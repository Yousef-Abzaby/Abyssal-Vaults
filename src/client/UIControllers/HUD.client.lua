--[[
	================================================================================
	FILE: HUD.client.lua
	DESCRIPTION: A unified, procedurally generated Heads-Up Display controller. 
	             Manages both Health and Stamina visuals, tracking character 
	             damage, healing, ability usage, and blacksmith armor upgrades.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // CONSTANTS & THEMES \\ --
local TWEEN_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Health Colors
local COLOR_HEALTHY = Color3.fromRGB(50, 200, 50) 
local COLOR_CRITICAL = Color3.fromRGB(200, 50, 50) 
local CRITICAL_HP_THRESHOLD = 0.25 

-- Stamina Colors
local COLOR_ACTIVE = Color3.fromRGB(50, 150, 255) 
local COLOR_EXHAUSTED = Color3.fromRGB(255, 120, 50) 
local EXHAUSTION_THRESHOLD = 0.25 

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("HUDGui")
if oldUI then 
    oldUI:Destroy() 
end

-- // PROCEDURAL UI SETUP \\ --

local gui = Instance.new("ScreenGui")
gui.Name = "HUDGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

-- 1. Health Bar Container (Thick, bottom center)
local healthBg = Instance.new("Frame")
healthBg.Name = "HealthBarBG"
healthBg.Size = UDim2.new(0, 350, 0, 35)
healthBg.AnchorPoint = Vector2.new(0.5, 0.5)
healthBg.Position = UDim2.new(0.5, 0, 0.85, 0)
healthBg.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
healthBg.BorderSizePixel = 0
healthBg.Parent = gui

-- Health Fill
local healthFill = Instance.new("Frame")
healthFill.Name = "HealthFill"
healthFill.Size = UDim2.new(1, 0, 1, 0)
healthFill.BackgroundColor3 = COLOR_HEALTHY
healthFill.BorderSizePixel = 0
healthFill.Parent = healthBg

-- Health Text
local healthText = Instance.new("TextLabel")
healthText.Name = "HealthText"
healthText.Size = UDim2.new(1, 0, 0.8, 0)
healthText.Position = UDim2.new(0, 0, 0.1, 0)
healthText.BackgroundTransparency = 1
healthText.Text = "100 / 100 HP"
healthText.TextColor3 = Color3.fromRGB(255, 255, 255)
healthText.Font = Enum.Font.GothamMedium
healthText.TextScaled = true
healthText.Parent = healthBg

local textStroke1 = Instance.new("UIStroke")
textStroke1.Color = Color3.fromRGB(0, 0, 0)
textStroke1.Thickness = 1
textStroke1.Parent = healthText

-- 2. Stamina Bar Container (Thinner, directly below Health)
local staminaBg = Instance.new("Frame")
staminaBg.Name = "StaminaBarBG"
staminaBg.Size = UDim2.new(0, 200, 0, 20)
staminaBg.AnchorPoint = Vector2.new(0.5, 0.5)
staminaBg.Position = UDim2.new(0.5, 0, 0.89, 0)
staminaBg.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
staminaBg.BorderSizePixel = 0
staminaBg.Parent = gui

-- Stamina Fill
local staminaFill = Instance.new("Frame")
staminaFill.Name = "StaminaFill"
staminaFill.Size = UDim2.new(1, 0, 1, 0)
staminaFill.BackgroundColor3 = COLOR_ACTIVE
staminaFill.BorderSizePixel = 0
staminaFill.Parent = staminaBg

-- Stamina Text (Optional, keeping it clean like your screenshot)
local staminaText = Instance.new("TextLabel")
staminaText.Name = "StaminaText"
staminaText.Size = UDim2.new(1, 0, 0.8, 0)
staminaText.Position = UDim2.new(0, 0, 0.1, 0)
staminaText.BackgroundTransparency = 1
staminaText.Text = "DASH [Q]"
staminaText.TextColor3 = Color3.fromRGB(255, 255, 255)
staminaText.Font = Enum.Font.GothamMedium
staminaText.TextScaled = true
staminaText.Parent = staminaBg

local textStroke2 = Instance.new("UIStroke")
textStroke2.Color = Color3.fromRGB(0, 0, 0)
textStroke2.Thickness = 1
textStroke2.Parent = staminaText


-- // CORE LOGIC \\ --

local function updateHealth(humanoid)
	local currentHealth = math.max(0, math.floor(humanoid.Health))
	local maxHealth = math.max(1, math.floor(humanoid.MaxHealth)) -- Prevent division by 0

	healthText.Text = currentHealth .. " / " .. maxHealth .. " HP"
	local percentage = math.clamp(currentHealth / maxHealth, 0, 1)

	local targetColor = (percentage <= CRITICAL_HP_THRESHOLD) and COLOR_CRITICAL or COLOR_HEALTHY

	TweenService:Create(healthFill, TWEEN_INFO, {
		Size = UDim2.new(percentage, 0, 1, 0),
		BackgroundColor3 = targetColor
	}):Play()
end

local function updateStamina(character)
	local maxStamina = character:GetAttribute("MaxStamina") or 100
	local currentStamina = character:GetAttribute("CurrentStamina") or maxStamina

	local percentage = math.clamp(currentStamina / maxStamina, 0, 1)
	local targetColor = (percentage <= EXHAUSTION_THRESHOLD) and COLOR_EXHAUSTED or COLOR_ACTIVE

	-- Optional: If you want stamina text to show numbers instead of "DASH [Q]"
	-- staminaText.Text = math.floor(currentStamina) .. " / " .. math.floor(maxStamina)

	TweenService:Create(staminaFill, TWEEN_INFO, {
		Size = UDim2.new(percentage, 0, 1, 0),
		BackgroundColor3 = targetColor
	}):Play()
end


-- // EVENT CONNECTIONS \\ --

local function onCharacterAdded(character)
	-- Wait for the Humanoid to load
	local humanoid = character:WaitForChild("Humanoid")
	
	-- Yield briefly to allow server-sided armor stats (MaxHealth/Stamina) to apply
	task.wait(0.1)

	-- Force initial UI sizing
	updateHealth(humanoid)
	updateStamina(character)

	-- 1. Bind Health Tracking
	humanoid.HealthChanged:Connect(function() updateHealth(humanoid) end)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function() updateHealth(humanoid) end)

	-- 2. Bind Stamina Tracking
	character:GetAttributeChangedSignal("CurrentStamina"):Connect(function() updateStamina(character) end)
	character:GetAttributeChangedSignal("MaxStamina"):Connect(function() updateStamina(character) end)
end

-- Initialization Check (if script loads late)
if player.Character then
	onCharacterAdded(player.Character)
end

-- Bind to future respawns
player.CharacterAdded:Connect(onCharacterAdded)
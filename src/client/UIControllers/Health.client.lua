--[[
	================================================================================
	FILE: HUDController.client.lua
	DESCRIPTION: Manages the player's core Heads-Up Display (HUD). 
	             Specifically handles the dynamic local health bar, animating 
	             size and color state changes in response to damage, healing, 
	             and maximum health upgrades (e.g., equipping new armor).
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // UI REFERENCES \\ --
-- Establishes connections to the physical HUD instantiated in the player's screen
local gui = playerGui:WaitForChild("HUDGui")
local bgFrame = gui:WaitForChild("HealthBarBG")
local fillFrame = bgFrame:WaitForChild("HealthFill")
local healthText = bgFrame:WaitForChild("HealthText")

-- // CONSTANTS & THEMES \\ --
local COLOR_HEALTHY = Color3.fromRGB(50, 200, 50) -- Standard Green
local COLOR_CRITICAL = Color3.fromRGB(200, 50, 50) -- Danger Red
local CRITICAL_THRESHOLD = 0.25 -- Triggers warning color at 25% health

-- Configures the easing animation. Quad/Out provides a responsive, snappy 
-- feel that settles smoothly into the final value.
local TWEEN_INFO = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- // CORE LOGIC \\ --

--[[
	Calculates the current health state and triggers the visual UI updates.
	Abstracted into a separate function so it can be called by multiple different 
	event listeners (taking damage, healing, equipping gear).
]]
local function updateHealth(humanoid)
	-- 1. Data Sanitization
	-- Floor the numbers to prevent UI jittering from decimal health values (e.g., 99.4 HP).
	-- math.max ensures the UI never displays negative health if extreme damage is taken.
	local currentHealth = math.max(0, math.floor(humanoid.Health))
	local maxHealth = math.floor(humanoid.MaxHealth)

	-- 2. Text Update
	healthText.Text = currentHealth .. " / " .. maxHealth .. " HP"

	-- 3. Ratio Calculation
	-- math.clamp strictly bounds the percentage between 0 and 1. 
	-- This prevents the UI fill bar from stretching out of bounds if health somehow exceeds MaxHealth.
	local percentage = math.clamp(currentHealth / maxHealth, 0, 1)

	-- 4. State Styling
	local targetColor = COLOR_HEALTHY
	if percentage <= CRITICAL_THRESHOLD then
		targetColor = COLOR_CRITICAL
	end

	-- 5. Visual Animation
	-- We tween both the scale of the bar and its color simultaneously for a polished transition.
	local tween = TweenService:Create(fillFrame, TWEEN_INFO, {
		Size = UDim2.new(percentage, 0, 1, 0),
		BackgroundColor3 = targetColor
	})

	tween:Play()
end

-- // EVENT CONNECTIONS \\ --

--[[
	Binds the health tracking logic to a newly spawned character.
]]
local function onCharacterAdded(character)
	local humanoid = character:WaitForChild("Humanoid")

	-- Force an immediate update so the UI isn't stale before the first hit is taken
	updateHealth(humanoid)

	-- Listen for standard combat events (taking damage or healing)
	humanoid.HealthChanged:Connect(function()
		updateHealth(humanoid)
	end)

	-- Listen for maximum capacity changes. 
	-- This is critical for RPGs; when the player equips Blacksmith armor that boosts 
	-- their MaxHealth, the UI must recalculate the ratio and text immediately.
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function()
		updateHealth(humanoid)
	end)
end

-- 1. Check if the character already exists (in case the script loaded slightly late after spawn)
if player.Character then
	onCharacterAdded(player.Character)
end

-- 2. Bind the function to fire every time the player respawns
player.CharacterAdded:Connect(onCharacterAdded)
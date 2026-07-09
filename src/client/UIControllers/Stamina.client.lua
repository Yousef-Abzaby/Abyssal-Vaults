--[[
	================================================================================
	FILE: StaminaController.client.lua
	DESCRIPTION: Manages the dynamic Stamina Bar UI. Listens for attribute changes 
	             on the player's character to smoothly animate stamina depletion 
	             (dashing) and capacity upgrades (equipping armor).
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // UI REFERENCES \\ --
local gui = playerGui:WaitForChild("HUDGui")
local bgFrame = gui:WaitForChild("StaminaBarBG")
local fillFrame = bgFrame:WaitForChild("StaminaFill")

-- FindFirstChild is used here instead of WaitForChild so the script won't 
-- infinitely yield or crash if the text label is missing or removed later.
local staminaText = bgFrame:FindFirstChild("StaminaText")

-- // CONSTANTS & THEMES \\ --
local COLOR_ACTIVE = Color3.fromRGB(50, 150, 255) -- Stamina Blue
local COLOR_EXHAUSTED = Color3.fromRGB(255, 120, 50) -- Exhausted Orange
local EXHAUSTION_THRESHOLD = 0.25 -- Triggers warning color at 25% stamina

local TWEEN_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)


-- // CORE LOGIC \\ --

--[[
	Calculates the current stamina state and triggers the visual UI updates.
	Abstracted into a separate function to handle both capacity upgrades and usage.
]]
local function updateStamina(character)
	-- 1. Data Retrieval & Sanitization
	-- Defaults to 100 if the attributes haven't replicated from the server yet.
	local maxStamina = character:GetAttribute("MaxStamina") or 100
	local currentStamina = character:GetAttribute("CurrentStamina") or maxStamina

	-- 2. Text Update (Optional fallback)
	if staminaText then
		staminaText.Text = math.floor(currentStamina) .. " / " .. math.floor(maxStamina)
	end

	-- 3. Ratio Calculation
	-- math.clamp strictly bounds the percentage between 0 and 1 to prevent UI over-scaling.
	local percentage = math.clamp(currentStamina / maxStamina, 0, 1)

	-- 4. State Styling
	local targetColor = COLOR_ACTIVE
	if percentage <= EXHAUSTION_THRESHOLD then
		targetColor = COLOR_EXHAUSTED
	end

	-- 5. Visual Animation
	local tween = TweenService:Create(fillFrame, TWEEN_INFO, {
		Size = UDim2.new(percentage, 0, 1, 0),
		BackgroundColor3 = targetColor
	})

	tween:Play()
end


-- // EVENT CONNECTIONS \\ --

--[[
	Binds the stamina tracking logic to a newly spawned character.
]]
local function onCharacterAdded(character)
	-- Yield briefly to allow server-sided armor stats to apply to the character.
	-- Without this, the UI might calculate based on the default 100 stamina.
	task.wait(0.1)

	-- Force an initial update so the UI sizes correctly upon spawning
	updateStamina(character)

	-- Bind to depletion events (e.g., using a dash ability)
	character:GetAttributeChangedSignal("CurrentStamina"):Connect(function()
		updateStamina(character)
	end)

	-- Bind to capacity upgrades (e.g., equipping new blacksmith gear)
	character:GetAttributeChangedSignal("MaxStamina"):Connect(function()
		updateStamina(character)
	end)
end

-- Initialization check in case the script loads after the player's initial spawn
if player.Character then
	onCharacterAdded(player.Character)
end

-- Bind to future respawns
player.CharacterAdded:Connect(onCharacterAdded)
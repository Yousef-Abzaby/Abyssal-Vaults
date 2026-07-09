local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local TweenService = game:GetService("TweenService")

local gui = playerGui:WaitForChild("HUDGui")

-- Wait for the UI elements to load
local bgFrame = gui:WaitForChild("StaminaBarBG")
local fillFrame = bgFrame:WaitForChild("StaminaFill")
-- If you have a text label for stamina, it will find it. If not, it safely ignores it!
local staminaText = bgFrame:FindFirstChild("StaminaText") 

local function updateStamina(character)
	-- Read the attributes from the character. If they don't exist yet, default to 100.
	local maxStamina = character:GetAttribute("MaxStamina") or 100
	local currentStamina = character:GetAttribute("CurrentStamina") or maxStamina

	-- 1. Update the text (if you have a text label)
	if staminaText then
		staminaText.Text = math.floor(currentStamina) .. " / " .. math.floor(maxStamina)
	end

	-- 2. Calculate the percentage of stamina remaining
	local percentage = math.clamp(currentStamina / maxStamina, 0, 1)

	-- 3. Color change logic (Bright Blue normally, Orange when almost empty)
	local targetColor = Color3.fromRGB(50, 150, 255) -- Stamina Blue
	if percentage <= 0.25 then
		targetColor = Color3.fromRGB(255, 120, 50) -- Exhausted Orange
	end

	-- 4. Smoothly animate the fill bar
	local tweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(fillFrame, tweenInfo, {
		Size = UDim2.new(percentage, 0, 1, 0),
		BackgroundColor3 = targetColor
	})

	tween:Play()
end

local function onCharacterAdded(character)
	-- Give the server a tiny fraction of a second to apply the armor stats
	task.wait(0.1) 

	-- Do an initial update so the bar is the correct size when you spawn
	updateStamina(character)

	-- Listen for when the player dashes (CurrentStamina goes down)
	character:GetAttributeChangedSignal("CurrentStamina"):Connect(function()
		updateStamina(character)
	end)

	-- Listen for when the player equips Blacksmith armor (MaxStamina goes up)
	character:GetAttributeChangedSignal("MaxStamina"):Connect(function()
		updateStamina(character)
	end)
end

-- Connect to the existing character, or wait for the next one to spawn
if player.Character then
	onCharacterAdded(player.Character)
end
player.CharacterAdded:Connect(onCharacterAdded)
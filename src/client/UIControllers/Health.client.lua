local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local TweenService = game:GetService("TweenService")
local gui = playerGui:WaitForChild("HUDGui")
local bgFrame = gui:WaitForChild("HealthBarBG")
local fillFrame = bgFrame:WaitForChild("HealthFill")
local healthText = bgFrame:WaitForChild("HealthText")

-- The function that calculates and animates the health bar
local function updateHealth(humanoid)
	-- Floor the numbers so we don't get messy decimals like "99.4 HP"
	local currentHealth = math.max(0, math.floor(humanoid.Health))
	local maxHealth = math.floor(humanoid.MaxHealth)

	-- 1. Update the text
	healthText.Text = currentHealth .. " / " .. maxHealth .. " HP"

	-- 2. Calculate the percentage of health remaining (from 0 to 1)
	local percentage = math.clamp(currentHealth / maxHealth, 0, 1)

	-- 3. Color change logic (Green normally, Red if below 25%)
	local targetColor = Color3.fromRGB(50, 200, 50) -- Green
	if percentage <= 0.25 then
		targetColor = Color3.fromRGB(200, 50, 50) -- Red
	end

	-- 4. Smoothly animate the size and color of the fill bar
	local tweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(fillFrame, tweenInfo, {
		Size = UDim2.new(percentage, 0, 1, 0),
		BackgroundColor3 = targetColor
	})

	tween:Play()
end

-- This runs every time the player spawns or respawns
local function onCharacterAdded(character)
	local humanoid = character:WaitForChild("Humanoid")

	-- Do an initial update immediately
	updateHealth(humanoid)

	-- Listen for when they take damage or heal
	humanoid.HealthChanged:Connect(function()
		updateHealth(humanoid)
	end)

	-- Listen for when they equip new armor from the Blacksmith!
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function()
		updateHealth(humanoid)
	end)
end

-- Connect to the existing character, or wait for the next one to spawn
if player.Character then
	onCharacterAdded(player.Character)
end
player.CharacterAdded:Connect(onCharacterAdded)
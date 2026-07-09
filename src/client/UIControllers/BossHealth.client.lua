-- BossHealthController.client.lua

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- 1. Grab the physical GUI from the player's screen
-- IMPORTANT: Change "BossHealthGui" to the exact name of your Boss ScreenGui!
local gui = playerGui:WaitForChild("BossHealthGui")
local mainFrame = gui:WaitForChild("MainFrame")
local fillBar = mainFrame:WaitForChild("FillBar")
local healthText = mainFrame:WaitForChild("HealthText")

-- Force the UI to hide when the player first joins
mainFrame.Visible = false

-- Set up the smooth animation rules
local smoothDrop = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- A variable to track if we actually need to animate
local lastKnownHealth = -1 

-- 2. The Logic (Unchanged!)
RunService.RenderStepped:Connect(function()
	local boss = workspace:FindFirstChild("TitanBoss")

	if boss then
		local humanoid = boss:FindFirstChild("Humanoid")

		if humanoid and humanoid.Health > 0 then
			if not mainFrame.Visible then
				mainFrame.Visible = true
			end

			local currentHp = math.floor(humanoid.Health)
			local maxHp = math.floor(humanoid.MaxHealth)

			healthText.Text = currentHp .. " / " .. maxHp

			-- Only trigger the tween if the health number actually changed!
			if currentHp ~= lastKnownHealth then
				lastKnownHealth = currentHp

				local healthPercent = currentHp / maxHp

				local shrinkAnimation = TweenService:Create(fillBar, smoothDrop, {
					Size = UDim2.new(healthPercent, 0, 1, 0)
				})
				shrinkAnimation:Play()
			end

		else
			mainFrame.Visible = false
		end
	else
		mainFrame.Visible = false
		lastKnownHealth = -1 -- Reset the tracker if the boss despawns!
	end
end)
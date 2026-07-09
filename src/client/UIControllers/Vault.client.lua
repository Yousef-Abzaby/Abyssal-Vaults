local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local vaultEvent = ReplicatedStorage:WaitForChild("VaultEvent")

-- Wait for the UI
local playerGui = player:WaitForChild("PlayerGui")
local hudGui = playerGui:WaitForChild("HUDGui")
local vaultFrame = hudGui:WaitForChild("VaultFrame")
local statusText = vaultFrame:WaitForChild("StatusText")
local captureBg = vaultFrame:WaitForChild("CaptureBG")
local captureFill = captureBg:WaitForChild("CaptureFill")

-- Hide UI initially
vaultFrame.Visible = false
captureBg.Visible = false

local function updateProgressBar(current, max, color)
	captureBg.Visible = true

	local percentage = math.clamp(current / max, 0, 1)

	local tween = TweenService:Create(captureFill, TweenInfo.new(0.5, Enum.EasingStyle.Linear), {
		Size = UDim2.new(percentage, 0, 1, 0),
		BackgroundColor3 = color
	})
	tween:Play()
end

-- ==========================================
-- LISTEN TO THE SERVER
-- ==========================================
vaultEvent.OnClientEvent:Connect(function(action, arg1, arg2, arg3)
	vaultFrame.Visible = true

	if action == "Status" then
		-- arg1 = The message string (e.g. "Vault spawns in 5 minutes!")
		statusText.Text = arg1
		statusText.TextColor3 = Color3.fromRGB(255, 215, 0) -- Yellow
		captureBg.Visible = false 

	elseif action == "Progress" then
		-- arg1 = Player Name, arg2 = Progress, arg3 = Max Time
		statusText.Text = "Capturing: " .. arg1
		statusText.TextColor3 = Color3.fromRGB(50, 200, 50) -- Green

		updateProgressBar(arg2, arg3, Color3.fromRGB(50, 200, 50))

	elseif action == "Contested" then
		statusText.Text = "VAULT CONTESTED!"
		statusText.TextColor3 = Color3.fromRGB(200, 50, 50) -- Red

		-- Turn the bar red so they know progress is paused
		captureFill.BackgroundColor3 = Color3.fromRGB(200, 50, 50)

	elseif action == "Decaying" then
		-- arg1 = Last Player Name, arg2 = Progress, arg3 = Max Time
		statusText.Text = "Vault Decaying..."
		statusText.TextColor3 = Color3.fromRGB(200, 200, 200) -- Gray

		updateProgressBar(arg2, arg3, Color3.fromRGB(200, 200, 200))

	elseif action == "Winner" then
		-- arg1 = Player Name, arg2 = Reward Amount
		statusText.Text = arg1 .. " CAPTURED THE VAULT! (+" .. arg2 .. " Crystals)"
		statusText.TextColor3 = Color3.fromRGB(150, 50, 255) -- Purple
		captureBg.Visible = false

		-- Hide the entire UI after 5 seconds
		task.delay(5, function()
			vaultFrame.Visible = false
		end)
	end
end)
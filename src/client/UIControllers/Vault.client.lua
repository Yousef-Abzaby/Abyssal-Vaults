--[[
	================================================================================
	FILE: VaultController.client.lua
	DESCRIPTION: Manages the client-side UI for the global PvP Vault event. 
	             Listens for state changes broadcasted by the server and provides 
	             real-time visual feedback (progress bars, status warnings) to 
	             all players in the server simultaneously.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer

-- // NETWORKING \\ --
-- RemoteEvent is used because the server broadcasts the vault status to ALL 
-- clients simultaneously. The client does not need to send anything back.
local vaultEvent = ReplicatedStorage:WaitForChild("VaultEvent")

-- // UI REFERENCES \\ --
local playerGui = player:WaitForChild("PlayerGui")
local hudGui = playerGui:WaitForChild("HUDGui")

local vaultFrame = hudGui:WaitForChild("VaultFrame")
local statusText = vaultFrame:WaitForChild("StatusText")
local captureBg = vaultFrame:WaitForChild("CaptureBG")
local captureFill = captureBg:WaitForChild("CaptureFill")

-- // UI INITIALIZATION \\ --
-- Ensure the UI is hidden when the player first joins, as the vault event 
-- might not be currently active.
vaultFrame.Visible = false
captureBg.Visible = false


-- // CORE LOGIC \\ --

--[[
	Smoothly animates the capture progress bar.
	@param current (number) - The current capture time elapsed.
	@param max (number) - The total time required to capture the vault.
	@param color (Color3) - The contextual color based on the vault's current state.
]]
local function updateProgressBar(current, max, color)
	captureBg.Visible = true

	-- math.clamp ensures the UI fill never stretches out of bounds (below 0% or above 100%)
	-- even if the server lags and sends a value slightly higher than the max time.
	local percentage = math.clamp(current / max, 0, 1)

	-- Enum.EasingStyle.Linear is used here instead of Quad/Cubic so the progress 
	-- bar moves at a constant, predictable speed, which is crucial for PvP timing.
	local tween = TweenService:Create(captureFill, TweenInfo.new(0.5, Enum.EasingStyle.Linear), {
		Size = UDim2.new(percentage, 0, 1, 0),
		BackgroundColor3 = color
	})
	
	tween:Play()
end


-- // EVENT CONNECTIONS \\ --

--[[
	The master router for all Vault-related server broadcasts.
	Updates text, colors, and progress based on the specific action state.
]]
vaultEvent.OnClientEvent:Connect(function(action, arg1, arg2, arg3)
	-- Always ensure the frame is visible if a broadcast is actively happening
	vaultFrame.Visible = true

	if action == "Status" then
		-- STATE: Idle / Countdown Announcement
		-- arg1 = The message string (e.g., "Vault spawns in 5 minutes!")
		statusText.Text = arg1
		statusText.TextColor3 = Color3.fromRGB(255, 215, 0) -- Gold/Attention
		captureBg.Visible = false 

	elseif action == "Progress" then
		-- STATE: Active Capture
		-- arg1 = Player Name, arg2 = Current Progress, arg3 = Max Time required
		statusText.Text = "Capturing: " .. arg1
		statusText.TextColor3 = Color3.fromRGB(50, 200, 50) -- Success Green

		updateProgressBar(arg2, arg3, Color3.fromRGB(50, 200, 50))

	elseif action == "Contested" then
		-- STATE: Multiple players in the zone
		-- UX Choice: Instantly snap the bar to red so players know progress is paused
		statusText.Text = "VAULT CONTESTED!"
		statusText.TextColor3 = Color3.fromRGB(200, 50, 50) -- Danger Red
		captureFill.BackgroundColor3 = Color3.fromRGB(200, 50, 50)

	elseif action == "Decaying" then
		-- STATE: Zone is empty, progress is slowly reverting
		-- arg1 = Last Player Name, arg2 = Current Progress, arg3 = Max Time
		statusText.Text = "Vault Decaying..."
		statusText.TextColor3 = Color3.fromRGB(200, 200, 200) -- Inactive Gray

		updateProgressBar(arg2, arg3, Color3.fromRGB(200, 200, 200))

	elseif action == "Winner" then
		-- STATE: Capture Complete
		-- arg1 = Player Name, arg2 = Reward Amount
		statusText.Text = arg1 .. " CAPTURED THE VAULT! (+" .. arg2 .. " Crystals)"
		statusText.TextColor3 = Color3.fromRGB(150, 50, 255) -- Epic Purple
		captureBg.Visible = false

		-- Memory Management: Keep the victory message on screen for exactly 
		-- 5 seconds, then hide the entire UI overlay completely.
		task.delay(5, function()
			vaultFrame.Visible = false
		end)
	end
end)
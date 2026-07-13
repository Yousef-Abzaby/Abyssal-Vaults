--[[
	================================================================================
	FILE: VaultController.client.lua
	DESCRIPTION: Manages the client-side UI for the global PvP Vault event. 
	             Procedurally generates the UI, listens for state changes 
	             broadcasted by the server, and provides real-time visual feedback.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local vaultEvent = ReplicatedStorage:WaitForChild("VaultEvent")

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("VaultGui")
if oldUI then 
    oldUI:Destroy() 
end

-- // PROCEDURAL UI SETUP \\ --

local gui = Instance.new("ScreenGui")
gui.Name = "VaultGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local vaultFrame = Instance.new("Frame")
vaultFrame.Name = "VaultFrame"
vaultFrame.Size = UDim2.new(0, 400, 0, 80)
vaultFrame.AnchorPoint = Vector2.new(0.5, 0)
vaultFrame.Position = UDim2.new(0.5, 0, 0.12, 0) -- Drops down from the top center
vaultFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
vaultFrame.Visible = false -- Hidden until an event starts
vaultFrame.Parent = gui

local vaultCorner = Instance.new("UICorner")
vaultCorner.CornerRadius = UDim.new(0, 8)
vaultCorner.Parent = vaultFrame

local vaultStroke = Instance.new("UIStroke")
vaultStroke.Color = Color3.fromRGB(0, 0, 0)
vaultStroke.Thickness = 2
vaultStroke.Parent = vaultFrame

local statusText = Instance.new("TextLabel")
statusText.Name = "StatusText"
statusText.Size = UDim2.new(1, 0, 0.5, 0)
statusText.Position = UDim2.new(0, 0, 0.05, 0)
statusText.BackgroundTransparency = 1
statusText.Text = "Loading Vault..."
statusText.TextColor3 = Color3.fromRGB(255, 215, 0)
statusText.Font = Enum.Font.GothamBlack
statusText.TextScaled = true
statusText.Parent = vaultFrame

local textStroke = Instance.new("UIStroke")
textStroke.Color = Color3.fromRGB(0, 0, 0)
textStroke.Thickness = 1
textStroke.Parent = statusText

local captureBg = Instance.new("Frame")
captureBg.Name = "CaptureBG"
captureBg.Size = UDim2.new(0.9, 0, 0.3, 0)
captureBg.Position = UDim2.new(0.05, 0, 0.6, 0)
captureBg.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
captureBg.BorderSizePixel = 0
captureBg.Visible = false
captureBg.Parent = vaultFrame

local bgCorner = Instance.new("UICorner")
bgCorner.CornerRadius = UDim.new(0, 6)
bgCorner.Parent = captureBg

local captureFill = Instance.new("Frame")
captureFill.Name = "CaptureFill"
captureFill.Size = UDim2.new(0, 0, 1, 0) -- Starts at 0%
captureFill.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
captureFill.BorderSizePixel = 0
captureFill.Parent = captureBg

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 6)
fillCorner.Parent = captureFill


-- // CORE LOGIC \\ --

local function updateProgressBar(current, max, color)
	captureBg.Visible = true
	local percentage = math.clamp(current / max, 0, 1)

	local tween = TweenService:Create(captureFill, TweenInfo.new(0.5, Enum.EasingStyle.Linear), {
		Size = UDim2.new(percentage, 0, 1, 0),
		BackgroundColor3 = color
	})
	
	tween:Play()
end


-- // EVENT CONNECTIONS \\ --

vaultEvent.OnClientEvent:Connect(function(action, arg1, arg2, arg3)
	vaultFrame.Visible = true

	if action == "Status" then
		statusText.Text = arg1
		statusText.TextColor3 = Color3.fromRGB(255, 215, 0) -- Gold
		captureBg.Visible = false 

	elseif action == "Progress" then
		statusText.Text = "Capturing: " .. arg1
		statusText.TextColor3 = Color3.fromRGB(50, 200, 50) -- Green
		updateProgressBar(arg2, arg3, Color3.fromRGB(50, 200, 50))

	elseif action == "Contested" then
		statusText.Text = "VAULT CONTESTED!"
		statusText.TextColor3 = Color3.fromRGB(200, 50, 50) -- Red
		captureFill.BackgroundColor3 = Color3.fromRGB(200, 50, 50)

	elseif action == "Decaying" then
		statusText.Text = "Vault Decaying..."
		statusText.TextColor3 = Color3.fromRGB(200, 200, 200) -- Gray
		updateProgressBar(arg2, arg3, Color3.fromRGB(200, 200, 200))

	elseif action == "Winner" then
		statusText.Text = arg1 .. " CAPTURED THE VAULT! (+" .. arg2 .. " Crystals)"
		statusText.TextColor3 = Color3.fromRGB(150, 50, 255) -- Epic Purple
		captureBg.Visible = false

		task.delay(5, function()
			vaultFrame.Visible = false
		end)
	end
end)
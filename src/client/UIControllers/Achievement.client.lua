--[[
	================================================================================
	FILE: Achievement.client.lua
	DESCRIPTION: Handles the client-side presentation of achievement unlocks. 
	             Procedurally generates its own popup frame and queues UI 
	             animations with synchronized audio feedback.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris") 

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local achievementEvent = ReplicatedStorage:WaitForChild("AchievementEvent")

-- // CONSTANTS & CONFIGURATION \\ --
local OFF_SCREEN_POS = UDim2.new(0.5, 0, -0.5, 0) 
local ON_SCREEN_POS = UDim2.new(0.5, 0, 0.05, 0)
local NOTIFICATION_DURATION = 3.5
local SOUND_ID = "rbxassetid://2865227271"

local isAnimating = false

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it
local oldUI = playerGui:FindFirstChild("AchievementPopupGui")
if oldUI then 
    oldUI:Destroy() 
end


-- // PROCEDURAL UI SETUP \\ --

local gui = Instance.new("ScreenGui")
gui.Name = "AchievementPopupGui"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local popupFrame = Instance.new("Frame")
popupFrame.Name = "PopupFrame"
popupFrame.Size = UDim2.new(0, 350, 0, 80)
popupFrame.Position = OFF_SCREEN_POS -- Starts hidden way above the screen
popupFrame.AnchorPoint = Vector2.new(0.5, 0)
popupFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
popupFrame.Parent = gui

local popupCorner = Instance.new("UICorner")
popupCorner.CornerRadius = UDim.new(0, 8)
popupCorner.Parent = popupFrame

local popupStroke = Instance.new("UIStroke")
popupStroke.Color = Color3.fromRGB(0, 0, 0)
popupStroke.Thickness = 2
popupStroke.Parent = popupFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "TitleText"
titleLabel.Size = UDim2.new(1, 0, 0.4, 0)
titleLabel.Position = UDim2.new(0, 0, 0.05, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextScaled = true
titleLabel.Parent = popupFrame

local descLabel = Instance.new("TextLabel")
descLabel.Name = "DescText"
descLabel.Size = UDim2.new(1, 0, 0.5, 0)
descLabel.Position = UDim2.new(0, 0, 0.45, 0)
descLabel.BackgroundTransparency = 1
descLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
descLabel.Font = Enum.Font.GothamBold
descLabel.TextScaled = true
descLabel.Parent = popupFrame


-- // CORE LOGIC \\ --

achievementEvent.OnClientEvent:Connect(function(achievementData)
	-- Queue System
	while isAnimating do 
		task.wait(0.5) 
	end 
	
	isAnimating = true

	-- 1. Update UI Elements
	titleLabel.Text = "ACHIEVEMENT UNLOCKED: " .. achievementData.Title
	descLabel.Text = achievementData.Desc

	-- 2. Audio Feedback
	local sound = Instance.new("Sound")
	sound.SoundId = SOUND_ID
	sound.Volume = 0.5
	sound.Parent = workspace
	sound:Play()
	Debris:AddItem(sound, 2) 

	-- 3. Entrance Animation
	local tweenUpInfo = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local tweenUp = TweenService:Create(popupFrame, tweenUpInfo, {Position = ON_SCREEN_POS})
	tweenUp:Play()

	task.wait(NOTIFICATION_DURATION)

	-- 4. Exit Animation
	local tweenDownInfo = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	local tweenDown = TweenService:Create(popupFrame, tweenDownInfo, {Position = OFF_SCREEN_POS})
	tweenDown:Play()
	
	tweenDown.Completed:Wait()
	isAnimating = false
end)
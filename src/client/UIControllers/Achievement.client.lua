--[[
	================================================================================
	FILE: Achievement.client.lua
	DESCRIPTION: Handles the client-side presentation of achievement unlocks. 
	             Listens for remote events from the server and queues UI popups 
	             with synchronized audio and tween animations.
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

-- // UI REFERENCES \\ --
-- Establishes connections to the physical GUI instantiated in the player's screen
local gui = playerGui:WaitForChild("AchievementGui") 
local popupFrame = gui:WaitForChild("PopupFrame")
local titleLabel = popupFrame:WaitForChild("TitleText")
local descLabel = popupFrame:WaitForChild("DescText")

-- // NETWORKING \\ --
local achievementEvent = ReplicatedStorage:WaitForChild("AchievementEvent")

-- // CONSTANTS & CONFIGURATION \\ --
-- Off-screen state: Hides the frame above the viewport (-0.5 Y) while keeping it centered
local OFF_SCREEN_POS = UDim2.new(0.5, 0, -0.5, 0) 

-- On-screen state: Drops the frame just below the top edge of the screen (0.05 Y)
local ON_SCREEN_POS = UDim2.new(0.5, 0, 0.05, 0)

-- Presentation configuration
local NOTIFICATION_DURATION = 3.5
local SOUND_ID = "rbxassetid://2865227271"

-- Tracks animation state to manage the UI queue sequence
local isAnimating = false

-- // CORE LOGIC \\ --

achievementEvent.OnClientEvent:Connect(function(achievementData)
	-- Queue System: Yields the thread if an achievement is already being displayed.
	-- This prevents UI overlapping if multiple achievements unlock simultaneously.
	while isAnimating do 
		task.wait(0.5) 
	end 
	
	isAnimating = true

	-- 1. Update UI Elements
	titleLabel.Text = "ACHIEVEMENT UNLOCKED: " .. achievementData.Title
	descLabel.Text = achievementData.Desc

	-- 2. Audio Feedback
	-- Dynamically instantiating the sound prevents audio cutoffs if the queue 
	-- processes multiple fast unlocks.
	local sound = Instance.new("Sound")
	sound.SoundId = SOUND_ID
	sound.Volume = 0.5
	sound.Parent = workspace
	sound:Play()
	
	-- Safely garbage collect the sound object after playback to prevent memory leaks
	Debris:AddItem(sound, 2) 

	-- 3. Entrance Animation
	-- EasingStyle.Back creates a slight "overshoot" or bounce effect for dynamic impact.
	local tweenUpInfo = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local tweenUp = TweenService:Create(popupFrame, tweenUpInfo, {Position = ON_SCREEN_POS})
	tweenUp:Play()

	-- Yield the thread to allow the player time to read the notification
	task.wait(NOTIFICATION_DURATION)

	-- 4. Exit Animation
	local tweenDownInfo = TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	local tweenDown = TweenService:Create(popupFrame, tweenDownInfo, {Position = OFF_SCREEN_POS})
	tweenDown:Play()
	
	-- Maintain the queue lock until the exit animation completely finishes
	tweenDown.Completed:Wait()

	isAnimating = false
end)
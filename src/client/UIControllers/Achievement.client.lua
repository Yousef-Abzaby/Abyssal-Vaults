-- Achievement.client.lua

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- 1. Grab the physical GUI from the player's screen
-- IMPORTANT: Change "PopupGui" to the exact name of your ScreenGui in StarterGui!
local gui = playerGui:WaitForChild("AchievementGui") 
local popupFrame = gui:WaitForChild("PopupFrame")
local titleLabel = popupFrame:WaitForChild("TitleText")
local descLabel = popupFrame:WaitForChild("DescText")

-- Grab the remote event
local achievementEvent = ReplicatedStorage:WaitForChild("AchievementEvent")

-- Pushes it WAY above the screen (-0.5) and centers it perfectly (0.5, 0)
local offScreenPosition = UDim2.new(0.5, 0, -0.5, 0) 

-- Drops it down just slightly from the top edge (0.05)
local onScreenPosition = UDim2.new(0.5, 0, 0.05, 0)

local isAnimating = false

-- 2. The Logic (Unchanged from your original script!)
achievementEvent.OnClientEvent:Connect(function(achievementData)
	print("UI SCRIPT RECEIVED ACHIEVEMENT:", achievementData.Title)
	
	-- If multiple achievements unlock at once, wait in line
	while isAnimating do task.wait(0.5) end 
	isAnimating = true

	-- Update the text
	titleLabel.Text = "ACHIEVEMENT UNLOCKED: " .. achievementData.Title
	descLabel.Text = achievementData.Desc

	-- Play a satisfying sound effect 
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://2865227271" 
	sound.Volume = 0.5
	sound.Parent = game.Workspace
	sound:Play()
	game.Debris:AddItem(sound, 2)

	-- Tween it UP onto the screen
	local tweenUp = TweenService:Create(popupFrame, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = onScreenPosition})
	tweenUp:Play()

	-- Let them read it for 3.5 seconds
	task.wait(3.5)

	-- Tween it DOWN off the screen
	local tweenDown = TweenService:Create(popupFrame, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Position = offScreenPosition})
	tweenDown:Play()
	tweenDown.Completed:Wait()

	isAnimating = false
end)
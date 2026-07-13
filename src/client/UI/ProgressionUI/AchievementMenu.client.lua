--[[
	================================================================================
	FILE: AchievementMenuController.client.lua
	DESCRIPTION: Manages the interactive Achievement Menu UI. Dynamically requests 
	             up-to-date achievement data from the server and procedurally 
	             generates the UI list elements to guarantee layout consistency 
	             across all screen resolutions.
	================================================================================
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local getAchievementsData = ReplicatedStorage:WaitForChild("GetAchievementsData")
local closeMenusEvent = ReplicatedStorage:WaitForChild("CloseMenusEvent")

-- // 1. PROCEDURAL UI SETUP \\ --

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AchievementGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- // THE BULLETPROOF CLEANUP \\ --
-- If an old version of this UI already exists, destroy it!
local oldUI = playerGui:FindFirstChild("PopupFrame")
if oldUI then 
    oldUI:Destroy() 
end

-- // PROCEDURAL POPUP FRAME \\ --
local popupFrame = Instance.new("Frame")
popupFrame.Name = "PopupFrame"
popupFrame.Size = UDim2.new(0, 300, 0, 80)
popupFrame.Position = UDim2.new(0.5, 0, 0.8, 0) -- Pops up near the bottom of the screen
popupFrame.AnchorPoint = Vector2.new(0.5, 0.5)
popupFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
popupFrame.Visible = false -- Stays hidden until your other script turns it on
popupFrame.Parent = screenGui


local popupCorner = Instance.new("UICorner")
popupCorner.CornerRadius = UDim.new(0, 8)
popupCorner.Parent = popupFrame

-- If your other script looks for title/description text labels inside the popup, 
-- we need to make sure they exist too!
local popupTitle = Instance.new("TextLabel")
popupTitle.Name = "TitleText"
popupTitle.Size = UDim2.new(1, 0, 0.4, 0)
popupTitle.BackgroundTransparency = 1
popupTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
popupTitle.Font = Enum.Font.GothamBlack
popupTitle.TextScaled = true
popupTitle.Parent = popupFrame

local popupDesc = Instance.new("TextLabel")
popupDesc.Name = "DescText"
popupDesc.Size = UDim2.new(1, 0, 0.6, 0)
popupDesc.Position = UDim2.new(0, 0, 0.4, 0)
popupDesc.BackgroundTransparency = 1
popupDesc.TextColor3 = Color3.fromRGB(255, 255, 255)
popupDesc.Font = Enum.Font.GothamBold
popupDesc.TextScaled = true
popupDesc.Parent = popupFrame

-- The Unified Sidebar Button
local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.new(0, 150, 0, 50)
openBtn.Position = UDim2.new(0, 20, 0.5, 120) -- Stacked exactly below Pets
openBtn.AnchorPoint = Vector2.new(0, 0.5)
openBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 50)
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.Font = Enum.Font.GothamBlack
openBtn.TextScaled = true
openBtn.Text = "ACHIEVEMENTS"
openBtn.Parent = screenGui

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 8)
btnCorner.Parent = openBtn

-- Main Frame
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 500, 0, 550) 
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
mainFrame.Visible = false
mainFrame.Parent = screenGui

closeMenusEvent.Event:Connect(function(openedMenu)
    if openedMenu ~= "Achievements" then mainFrame.Visible = false end
end)

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 12)
mainCorner.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, 0, 0, 60)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "ACHIEVEMENTS"
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.TextScaled = true
titleLabel.Parent = mainFrame

local listContainer = Instance.new("ScrollingFrame")
listContainer.Size = UDim2.new(0.9, 0, 1, -80)
listContainer.Position = UDim2.new(0.05, 0, 0, 70)
listContainer.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
listContainer.BorderSizePixel = 0
listContainer.ScrollBarThickness = 6
listContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
listContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
listContainer.Parent = mainFrame

local listCorner = Instance.new("UICorner")
listCorner.CornerRadius = UDim.new(0, 8)
listCorner.Parent = listContainer

local listLayout = Instance.new("UIListLayout")
listLayout.Parent = listContainer
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.Padding = UDim.new(0, 10)

local topPadding = Instance.new("UIPadding")
topPadding.Parent = listContainer
topPadding.PaddingTop = UDim.new(0, 10)


-- // CONSTANTS & THEMES \\ --
local COLOR_UNLOCKED_TEXT = Color3.fromRGB(50, 255, 100)
local COLOR_UNLOCKED_STROKE = Color3.fromRGB(50, 200, 255)
local COLOR_LOCKED_TEXT = Color3.fromRGB(255, 50, 50)
local COLOR_LOCKED_TITLE = Color3.fromRGB(150, 150, 150)
local COLOR_LOCKED_STROKE = Color3.fromRGB(100, 100, 100)


-- // 2. CORE LOGIC \\ --

local function loadAchievements()
	for _, child in ipairs(listContainer:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	local data = getAchievementsData:InvokeServer()
	local masterList = data.MasterList
	local unlockedData = data.Unlocked

	for achievementId, achData in pairs(masterList) do
		-- Procedurally build the achievement card
		local newFrame = Instance.new("Frame")
		newFrame.Size = UDim2.new(0.95, 0, 0, 80)
		newFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
		
		local cardCorner = Instance.new("UICorner")
		cardCorner.CornerRadius = UDim.new(0, 8)
		cardCorner.Parent = newFrame
		
		local cardStroke = Instance.new("UIStroke")
		cardStroke.Thickness = 2
		cardStroke.Parent = newFrame

		local titleText = Instance.new("TextLabel")
		titleText.Size = UDim2.new(0.65, 0, 0.4, 0)
		titleText.Position = UDim2.new(0, 15, 0, 10)
		titleText.BackgroundTransparency = 1
		titleText.TextXAlignment = Enum.TextXAlignment.Left
		titleText.Font = Enum.Font.GothamBold
		titleText.TextScaled = true
		titleText.Text = achData.Title
		titleText.Parent = newFrame

		local descText = Instance.new("TextLabel")
		descText.Size = UDim2.new(0.65, 0, 0.4, 0)
		descText.Position = UDim2.new(0, 15, 0.5, 0)
		descText.BackgroundTransparency = 1
		descText.TextXAlignment = Enum.TextXAlignment.Left
		descText.TextColor3 = Color3.fromRGB(200, 200, 200)
		descText.Font = Enum.Font.GothamMedium
		descText.TextScaled = true
		descText.Text = achData.Desc
		descText.Parent = newFrame

		local rewardText = Instance.new("TextLabel")
		rewardText.Size = UDim2.new(0.3, -15, 0.4, 0)
		rewardText.Position = UDim2.new(0.7, 0, 0, 10)
		rewardText.BackgroundTransparency = 1
		rewardText.TextXAlignment = Enum.TextXAlignment.Right
		rewardText.TextColor3 = Color3.fromRGB(255, 215, 0)
		rewardText.Font = Enum.Font.GothamBold
		rewardText.TextScaled = true
		rewardText.Text = "Reward: " .. tostring(achData.RewardCoins)
		rewardText.Parent = newFrame

		local statusText = Instance.new("TextLabel")
		statusText.Size = UDim2.new(0.3, -15, 0.4, 0)
		statusText.Position = UDim2.new(0.7, 0, 0.5, 0)
		statusText.BackgroundTransparency = 1
		statusText.TextXAlignment = Enum.TextXAlignment.Right
		statusText.Font = Enum.Font.GothamBlack
		statusText.TextScaled = true
		statusText.Parent = newFrame

		-- Apply state styling
		if unlockedData[achievementId] then
			statusText.Text = "UNLOCKED"
			statusText.TextColor3 = COLOR_UNLOCKED_TEXT
			cardStroke.Color = COLOR_UNLOCKED_STROKE
			titleText.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			statusText.Text = "LOCKED"
			statusText.TextColor3 = COLOR_LOCKED_TEXT
			cardStroke.Color = COLOR_LOCKED_STROKE
			titleText.TextColor3 = COLOR_LOCKED_TITLE 
		end

		newFrame.Parent = listContainer
	end
end

-- // 3. EVENT CONNECTIONS \\ --

openBtn.Activated:Connect(function()
    mainFrame.Visible = not mainFrame.Visible
    if mainFrame.Visible then
        closeMenusEvent:Fire("Achievements") -- Tells others to close!
        loadAchievements()
    end
end)
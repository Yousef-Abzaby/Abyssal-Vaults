--[[
	================================================================================
	FILE: AchievementMenuController.client.lua
	DESCRIPTION: Manages the interactive Achievement Menu UI. Dynamically requests 
	             up-to-date achievement data from the server and procedurally 
	             generates the UI list elements to guarantee layout consistency 
	             across all screen resolutions.
	================================================================================
]]

-- // DEPENDENCIES \\ --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- // ENVIRONMENT VARIABLES \\ --
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // UI REFERENCES \\ --
-- Wait for the UI to be replicated to the client before binding logic
local gui = playerGui:WaitForChild("AchievementMenuGui") 
local mainPanel = gui:WaitForChild("MainPanel")
local listContainer = mainPanel:WaitForChild("ListContainer")
local template = listContainer:WaitForChild("Template")
local openButton = gui:WaitForChild("OpenAchievementsBtn") 

-- // NETWORKING \\ --
-- Uses a RemoteFunction (InvokeServer) rather than an Event because the client 
-- must yield and wait for a data response before it can build the UI.
local getAchievementsData = ReplicatedStorage:WaitForChild("GetAchievementsData")

-- // CONSTANTS & THEMES \\ --
local COLOR_UNLOCKED_TEXT = Color3.fromRGB(50, 255, 100)
local COLOR_UNLOCKED_STROKE = Color3.fromRGB(50, 200, 255)
local COLOR_LOCKED_TEXT = Color3.fromRGB(255, 50, 50)
local COLOR_LOCKED_TITLE = Color3.fromRGB(150, 150, 150)
local COLOR_LOCKED_STROKE = Color3.fromRGB(100, 100, 100)

-- Initialize UI State
mainPanel.Visible = false

-- // CORE LOGIC \\ --

--[[
	Fetches the latest player data from the server and rebuilds the scrolling frame.
	Called every time the menu is opened to ensure data isn't stale.
]]
local function loadAchievements()
	-- 1. Memory Management & Cleanup
	-- Destroy all existing frames (except the template) to prevent duplicate 
	-- entries from stacking up every time the player opens the menu.
	for _, child in ipairs(listContainer:GetChildren()) do
		if child:IsA("Frame") and child.Name ~= "Template" then
			child:Destroy()
		end
	end

	-- 2. Data Fetching
	-- Halts the script locally until the server returns the requested tables.
	local data = getAchievementsData:InvokeServer()
	local masterList = data.MasterList
	local unlockedData = data.Unlocked

	-- 3. Procedural Generation
	for achievementId, achData in pairs(masterList) do
		local newFrame = template:Clone()
		newFrame.Name = achievementId
		newFrame.Visible = true

		-- ==========================================
		-- PROCEDURAL LAYOUT ENFORCEMENT
		-- ==========================================
		-- Hardcoding the UDim2 values via script ensures that no matter what screen 
		-- size the player has (Phone vs PC), the layout aspect ratio remains perfectly 
		-- locked and impossible to accidentally break in Studio.

		-- Title Constraints (Top Left)
		newFrame.TitleText.Size = UDim2.new(0.65, 0, 0.4, 0)
		newFrame.TitleText.Position = UDim2.new(0, 15, 0, 10)
		newFrame.TitleText.TextXAlignment = Enum.TextXAlignment.Left
		newFrame.TitleText.TextYAlignment = Enum.TextYAlignment.Top
		newFrame.TitleText.Text = achData.Title

		-- Description Constraints (Bottom Left)
		newFrame.DescText.Size = UDim2.new(0.65, 0, 0.4, 0)
		newFrame.DescText.Position = UDim2.new(0, 15, 0.5, 0)
		newFrame.DescText.TextXAlignment = Enum.TextXAlignment.Left
		newFrame.DescText.TextYAlignment = Enum.TextYAlignment.Top
		newFrame.DescText.TextWrapped = true
		newFrame.DescText.Text = achData.Desc

		-- Reward Constraints (Top Right)
		newFrame.RewardText.Size = UDim2.new(0.3, -15, 0.4, 0)
		newFrame.RewardText.Position = UDim2.new(0.7, 0, 0, 5)
		newFrame.RewardText.TextXAlignment = Enum.TextXAlignment.Right
		newFrame.RewardText.TextYAlignment = Enum.TextYAlignment.Top
		newFrame.RewardText.Text = "Reward: " .. tostring(achData.RewardCoins)

		-- Status Constraints (Bottom Right)
		newFrame.StatusText.Size = UDim2.new(0.3, -15, 0.4, 0)
		newFrame.StatusText.Position = UDim2.new(0.7, 0, 0.4, 0)
		newFrame.StatusText.TextXAlignment = Enum.TextXAlignment.Right
		newFrame.StatusText.TextYAlignment = Enum.TextYAlignment.Bottom

		-- ==========================================
		-- STATE STYLING (LOCKED VS UNLOCKED)
		-- ==========================================
		if unlockedData[achievementId] then
			-- Apply Active Theme
			newFrame.StatusText.Text = "UNLOCKED"
			newFrame.StatusText.TextColor3 = COLOR_UNLOCKED_TEXT

			if newFrame:FindFirstChild("UIStroke") then
				newFrame.UIStroke.Color = COLOR_UNLOCKED_STROKE
			end
		else
			-- Apply Inactive/Muted Theme
			newFrame.StatusText.Text = "LOCKED"
			newFrame.StatusText.TextColor3 = COLOR_LOCKED_TEXT
			newFrame.TitleText.TextColor3 = COLOR_LOCKED_TITLE 

			if newFrame:FindFirstChild("UIStroke") then
				newFrame.UIStroke.Color = COLOR_LOCKED_STROKE
			end
		end

		-- Finally, parent the completed frame to the ScrollingFrame to render it
		newFrame.Parent = listContainer
	end
end

-- // EVENT CONNECTIONS \\ --

-- Bind the toggle logic to the open button
openButton.MouseButton1Click:Connect(function()
	mainPanel.Visible = not mainPanel.Visible

	-- Only execute the expensive data fetch and UI rebuild if the panel is opening.
	-- This prevents unnecessary server strain when simply closing the menu.
	if mainPanel.Visible then
		loadAchievements()
	end
end)
-- AchievementMenuController.client.lua

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- 1. Grab the physical GUI from the player's screen
-- IMPORTANT: Change "AchievementsGui" to the exact name of your ScreenGui in StarterGui!
local gui = playerGui:WaitForChild("AchievementMenuGui") 
local mainPanel = gui:WaitForChild("MainPanel")
local listContainer = mainPanel:WaitForChild("ListContainer")
local template = listContainer:WaitForChild("Template")
local openButton = gui:WaitForChild("OpenAchievementsBtn") 

-- Grab the remote function
local getAchievementsData = ReplicatedStorage:WaitForChild("GetAchievementsData")

-- Hide the menu by default
mainPanel.Visible = false

-- 2. The Logic (Unchanged)
local function loadAchievements()
	-- Clear out any old achievements currently in the list
	for _, child in ipairs(listContainer:GetChildren()) do
		if child:IsA("Frame") and child.Name ~= "Template" then
			child:Destroy()
		end
	end

	-- Ask the server for the latest data 
	local data = getAchievementsData:InvokeServer()
	local masterList = data.MasterList
	local unlockedData = data.Unlocked

	-- Build a new frame for every achievement
	for achievementId, achData in pairs(masterList) do
		local newFrame = template:Clone()
		newFrame.Name = achievementId
		newFrame.Visible = true

		-- ==========================================
		-- SCRIPTED LAYOUT
		-- ==========================================
		-- Title: Top Left
		newFrame.TitleText.Size = UDim2.new(0.65, 0, 0.4, 0)
		newFrame.TitleText.Position = UDim2.new(0, 15, 0, 10)
		newFrame.TitleText.TextXAlignment = Enum.TextXAlignment.Left
		newFrame.TitleText.TextYAlignment = Enum.TextYAlignment.Top
		newFrame.TitleText.Text = achData.Title

		-- Description: Bottom Left
		newFrame.DescText.Size = UDim2.new(0.65, 0, 0.4, 0)
		newFrame.DescText.Position = UDim2.new(0, 15, 0.5, 0)
		newFrame.DescText.TextXAlignment = Enum.TextXAlignment.Left
		newFrame.DescText.TextYAlignment = Enum.TextYAlignment.Top
		newFrame.DescText.TextWrapped = true
		newFrame.DescText.Text = achData.Desc

		-- Reward: Top Right
		newFrame.RewardText.Size = UDim2.new(0.3, -15, 0.4, 0)
		newFrame.RewardText.Position = UDim2.new(0.7, 0, 0, 5)
		newFrame.RewardText.TextXAlignment = Enum.TextXAlignment.Right
		newFrame.RewardText.TextYAlignment = Enum.TextYAlignment.Top
		newFrame.RewardText.Text = "Reward: " .. tostring(achData.RewardCoins)

		-- Status: Bottom Right
		newFrame.StatusText.Size = UDim2.new(0.3, -15, 0.4, 0)
		newFrame.StatusText.Position = UDim2.new(0.7, 0, 0.4, 0)
		newFrame.StatusText.TextXAlignment = Enum.TextXAlignment.Right
		newFrame.StatusText.TextYAlignment = Enum.TextYAlignment.Bottom

		-- ==========================================
		-- UNLOCK LOGIC & COLORS
		-- ==========================================
		if unlockedData[achievementId] then
			-- UNLOCKED STYLING
			newFrame.StatusText.Text = "UNLOCKED"
			newFrame.StatusText.TextColor3 = Color3.fromRGB(50, 255, 100) -- Green

			-- If you added a UIStroke to the template, make it cyan:
			if newFrame:FindFirstChild("UIStroke") then
				newFrame.UIStroke.Color = Color3.fromRGB(50, 200, 255)
			end
		else
			-- LOCKED STYLING
			newFrame.StatusText.Text = "LOCKED"
			newFrame.StatusText.TextColor3 = Color3.fromRGB(255, 50, 50) -- Red
			newFrame.TitleText.TextColor3 = Color3.fromRGB(150, 150, 150) -- Dim title

			if newFrame:FindFirstChild("UIStroke") then
				newFrame.UIStroke.Color = Color3.fromRGB(100, 100, 100)
			end
		end

		newFrame.Parent = listContainer
	end
end

-- Toggle the menu open and closed
openButton.MouseButton1Click:Connect(function()
	mainPanel.Visible = not mainPanel.Visible

	-- Every time they open the menu, refresh the data so it's perfectly accurate!
	if mainPanel.Visible then
		loadAchievements()
	end
end)